--!strict

local Main, Apps, Lib, Settings, env

local function InitDeps(deps: any): ()
	Main, Apps, Lib, Settings, env = deps.Main, deps.Apps, deps.Lib, deps.Settings, deps.env
end

------------------------------ Helpers ------------------------------

local function Tab(name: string, mode: string, icon: string, id: string?): any
	return {
		Name = name, Mode = mode, Icon = icon, Id = id, Fixed = not id,
		Query = "", Filter = "All", Collapsed = {}, Expanded = {}, Sections = {}, Checked = {},
	}
end

local function Count(n: number, word: string, plural: string?): string
	return tostring(n) .. " " .. (if n == 1 then word else plural or word .. "s")
end

local function DocumentObject(doc: any): Instance?
	return doc.script or (if typeof(doc.id) == "Instance" then doc.id else nil)
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local app: any = {}
	local events: any = {}
	local search = Tab("Search", "Search", "Search")
	local threads = Tab("Threads", "Threads", "Threads")
	local tabs = { search, threads }
	local past, future, history = {}, {}, {}
	local active, view, menu, index = search, nil, nil, nil
	local open, revision, inputRevision = false, 0, 0
	local renderRevision = 0
	local identities, nextId = setmetatable({}, { __mode = "k" }), 0
	local registrations, runs = {}, {}
	local requested, chosenScript, gameData
	local includeProject, project, projectLoading, threadsLoaded, refreshLoading = false, nil, false, false, false
	local gameSource = Apps.InspectorGame
	local watching, queued = {}, false
	local rows = Apps.InspectorRows
	local Refresh, Render, Activate

	local function Identity(key: any): string
		if not identities[key] then
			nextId += 1
			identities[key] = tostring(nextId)
		end
		return identities[key]
	end
	local function Message(text: string): ()
		if view then view.Status.Text = text end
	end
	local function Selected(): any
		return index and (index.ById[active.Selected] or index.ById[active.Id])
	end
	local function OpenSource(item: any, line: number?): ()
		if not item then return end
		local root = item.Root
		local viewer = Apps.ScriptViewer
		if not root.Source then
			local object = item.ScriptObject or root.Object
			if root.Runtime and typeof(object) == "Instance" then viewer.ViewScript(object) end
			return
		end
		local doc = viewer.OpenDocument(if root.Document then root.Document.id else root.Object,
			root.Name, root.Source, root.Object)
		if not doc then return end
		if viewer.CodeFrame:GetText() ~= root.Source then
			Message("The document changed. Refresh to update line numbers.")
			return
		end
		viewer.GoToLine(line or item.Line or 1)
	end
	local function Details(item: any): ()
		view.Empty(item == nil)
		local fields, format = rows.Details(item, active)
		view.Right.Set({ { if item then item.Name else "Details", 0 }, { "", 0.46 } },
			fields, "", nil, if item then item.Icon or item.Kind else nil, format)
		events.Viewport()
	end
	local function LoadThreadFrames(item: any): ()
		if not item or item.Kind ~= "Thread" or not item.Raw or item.Frames or item.FramesPending then return end
		item.FramesPending = true
		local snapshot = revision
		task.defer(function()
			local deadline = os.clock() + 0.004
			local function Current(): boolean
				if os.clock() >= deadline then
					task.wait()
					deadline = os.clock() + 0.004
				end
				return open and snapshot == revision
			end
			local ok, frames = pcall(Apps.InspectorData.ReadThreadFrames, item.Raw, Current)
			item.FramesPending = nil
			if not ok or not frames or not Current() then return end
			item.Frames = frames
			if active.Mode == "Inspect" and active.Id == item.Id then
				Render()
			elseif Selected() == item then
				Details(item)
			end
		end)
	end
	local function Disconnect(): ()
		for _, disconnect in watching do disconnect() end
		table.clear(watching)
	end
	local function UpdateVisible(): ()
		if not open or not index then queued = false return end
		local selected = Selected()
		local visible = {}
		local visibleThreads = {}
		if selected and selected.Suffix then visible[selected] = true end
		for _, slot in view.Left.Slots do
			local row = slot.Item
			if row and row.Tree and row.Item.Suffix then visible[row.Item] = true end
			if active == threads and row and row.Item and row.Item.Kind == "Thread" then
				visibleThreads[row.Item] = true
			end
		end
		for item, disconnect in watching do
			if not visible[item] then
				disconnect()
				watching[item] = nil
			end
		end
		local changed, refilter = false, false
		for item in visible do
			if not watching[item] then
				local ok, disconnect = pcall(gameSource.Watch, item, events.Viewport)
				if ok then watching[item] = disconnect end
			end
			if gameSource.Sync(item) then
				changed = true
				if active == search and not Apps.InspectorData.Match(item, active.Query:lower(), active.Filter) then
					refilter = true
				end
			end
		end
		local snapshot, deadline = revision, os.clock() + 0.004
		for item in visibleThreads do
			if not open or snapshot ~= revision or active ~= threads then queued = false return end
			if os.clock() >= deadline then
				task.wait()
				deadline = os.clock() + 0.004
			end
			if not open or snapshot ~= revision or active ~= threads then queued = false return end
			if gameSource.ResolveThreadOwner(item) then
				changed = true
				if active.Query ~= "" then refilter = true end
			end
		end
		if refilter then
			queued = false
			Render()
			return
		elseif changed then
			view.Left.Redraw()
			Details(selected)
		end
		queued = false
	end
	function events.Viewport(): ()
		if queued or not open or not index then return end
		queued = true
		task.defer(UpdateVisible)
	end
	local function SearchResults(checkpoint: () -> boolean): boolean
		local result = rows.Search(index, active, checkpoint)
		if not result then return false end
		local output, count, groupCount = result.Items, result.Count, result.Groups
		local isThread = active == threads
		local sources = rows.SourceSearch(active)
		local showValues = not sources and gameData and #gameData.Roots > 0
			and (not active.Scope or (index.ById[active.Scope] or {}).Game)
		local columns = if isThread then { { "Name", 0 }, { "Source", 0.4 }, { "State", 0.72 } }
			elseif showValues then { { "Name", 0 }, { "Type", 0.51 }, { "Value", 0.73 } }
			else { { "Name", 0 }, { "Type", 0.62 } }
		view.Suggest(result.Completion)
		local first = if not isThread and output[2] and output[2].Parent then output[2] else output[1]
		local item = result.Selected or first
		active.Selected = item and item.Id
		local empty = "No matches"
		if isThread and #index.Threads == 0 then
			empty = "No threads available"
		elseif sources and not active.Scope and not index.Project then
			empty = "Reading script sources..."
		elseif sources and not active.Scope and #index.Project.Roots == 0 and #index.Functions == 0
			and index.Project.Unavailable > 0 then
			empty = "No readable script source"
		elseif not sources and #index.Roots == 0 then
			empty = "No data available"
		end
		view.Left.Set(columns, output, empty, active.Selected, nil, result.Format)
		Details(item)
		LoadThreadFrames(item)
		if sources and not active.Scope and not index.Project and not projectLoading then
			includeProject = true
			Refresh()
		elseif sources and not active.Scope and not index.Project then
			Message("Reading script sources...")
		elseif isThread then
			Message(Count(count, "thread"))
		elseif sources then
			local status = Count(count, "match", "matches")
			if active.Signature then status ..= " for " .. active.SignatureName end
			if index.GCStatus == "Reading" then status ..= " (reading runtime functions)"
			elseif index.GCStatus == "Unavailable" then status ..= " (runtime function scan unavailable)" end
			if not active.Scope and index.Project then
				if index.Project.Limited or index.Project.Skipped > 0 then
					status ..= " (source limit reached)"
				elseif index.Project.Unavailable > 0 then
					status ..= " (" .. index.Project.Unavailable .. " unavailable)"
				end
			end
			Message(status)
		elseif active.Query == "" and active.Filter == "All" then
			Message(Count(count, "source"))
		else
			Message(Count(count, "match", "matches") .. " in " .. Count(groupCount, "source"))
		end
		return true
	end
	Render = function(): boolean
		if not index or not open then return false end
		renderRevision += 1
		local ticket, input, snapshot = renderRevision, inputRevision, revision
		local deadline = os.clock() + 0.004
		local function Current(): boolean
			if os.clock() >= deadline then
				task.wait()
				deadline = os.clock() + 0.004
			end
			return open and ticket == renderRevision and input == inputRevision and snapshot == revision
		end
		local item = index.ById[active.Id]
		local source = item and (item.Root.Source ~= nil or item.DecompiledSource ~= nil)
		local preview = active.Mode == "Inspect" and source and item.Kind ~= "Table"
			and (item ~= item.Root or item.DecompiledSource ~= nil)
		active.Source = source or (item and item.Root.Runtime
			and (typeof(item.ScriptObject) == "Instance" or typeof(item.Root.Object) == "Instance"))
		local scope = index.ById[active.Scope]
		active.ScopeName = scope and ("Search " .. scope.Name)
		view.Tabs(tabs, active)
		view.Tools(active, preview == true, item and item.Path or "")
		if active.Fixed then
			if not SearchResults(Current) then return false end
		elseif not item then
			view.Left.Set({}, {}, "This item is no longer available.")
			Details(nil)
			Message("Source unavailable")
		elseif active.Mode == "Signature" then
			local choices = {}
			for i, value in item.Constants or {} do
				choices[i] = { if active.Checked[value] then "x" else "", value, Constant = value, Key = i,
					Checked = active.Checked[value] == true }
			end
			view.Left.Set({ { "Use", 0 }, { "Constant", 0.15 } }, choices, "No constants")
			Details(item)
			Message("Choose constants to match together, then save the signature.")
		elseif active.Mode == "References" then
			view.Left.Set({ { "Name", 0 }, { "Location", 0.5 } }, rows.References(item), "No references found", active.Ref)
			Details(Selected())
			Message(item.ReferenceStatus or (if item.ReferencesScanned and item.Raw
				then Count(#item.References, "observed reference") else Count(#item.References, "reference")))
		elseif preview then
			view.Left.Set({ { "Line", 0 }, { "Source", 0.13 } }, rows.Source(item), "Source preview unavailable")
			view.Refs.Set({ { "References (" .. #item.References .. ")", 0 }, { "Location", 0.5 } },
				rows.References(item), "No references found", active.Ref)
			Details(item)
			Message(if item.Last and item.Last - item.Line >= 400 then "Showing the first 400 lines"
				else Count(#item.References, "reference"))
		elseif item.Suffix then
			local fields, format = rows.Instance(item, active)
			view.Left.Set({ { "Field", 0 }, { "Type", 0.45 }, { "Value", 0.65 } },
				fields, "No fields", active.Selected or item.Id, nil, format)
			Details(Selected())
			Message(item.Location)
		elseif item.Kind == "Thread" then
			local stack = {}
			for i, frame in item.Frames or {} do
				stack[i] = { frame.Name, frame.Location, Icon = "Function", Key = i, Frame = frame }
			end
			view.Left.Set({ { "Call Stack", 0 }, { "Location", 0.5 } }, stack, "No stack frames available")
			Details(item)
			Message(item.State)
		else
			local children, format = rows.Table(item, active, Current)
			if not children then return false end
			if #children == 0 and item ~= item.Root and item.Kind ~= "Table" then
				view.Left.Set({ { "Name", 0 }, { "Location", 0.5 } }, rows.References(item), "No references found")
			else
				view.Left.Set({ { "Key", 0 }, { "Type", 0.45 }, { "Value", 0.65 } },
					children, "No entries", active.Selected, nil, format)
			end
			Details(Selected())
			Message(Count(#item.Children, "entry", "entries"))
		end
		if rows.SourceSearch(active) and not index.Limited and index.Skipped == 0 then return true end
		if index.SharedLimited and active == search and (not active.Scope or active.Scope == "shared") then
			Message("Some shared tables reached the nesting limit.")
		elseif index.Limited then Message("Inspection limit reached. Select a smaller source.")
		elseif index.Skipped > 0 then Message("Skipped " .. Count(index.Skipped, "large document"))
		elseif index.Changed then Message("A table changed during inspection. Refresh to try again.") end
		return true
	end
	local function EnsureGCScan(): ()
		if not open or refreshLoading or not index or not index.Project or not index.ModulesLoaded or index.GCStatus
			or active ~= search or not rows.SourceSearch(active) or active.Scope
			or not gameSource.CanScanFunctions() then return end
		local result, ticket = index, revision
		result.GCStatus = "Reading"
		Message("Reading runtime functions...")
		task.defer(function()
			local deadline = os.clock() + 0.004
			local function Current(): boolean
				if os.clock() >= deadline then
					task.wait()
					deadline = os.clock() + 0.004
				end
				return open and ticket == revision and index == result and active == search
					and rows.SourceSearch(active) and not active.Scope
			end
			local function Cancel(): ()
				if not open or ticket ~= revision or index ~= result then return end
				result.GCStatus = nil
				if active == search and rows.SourceSearch(active) and not active.Scope then
					task.defer(EnsureGCScan)
				end
			end
			if not Current() then Cancel() return end
			local valid, functions = pcall(gameSource.FunctionCandidates)
			if not Current() then Cancel() return end
			if not valid or type(functions) ~= "table" then
				result.GCStatus = "Unavailable"
				Render()
				return
			end
			for _, value in functions do
				if not Current() then Cancel() return end
				Apps.InspectorData.AddGCFunction(result, value, Identity, Current)
			end
			if not Current() then Cancel() return end
			result.GCStatus = "Done"
			Render()
		end)
	end
	local function Push(stack: any, tab: any): ()
		if #stack >= 64 then table.remove(stack, 1) end
		table.insert(stack, tab)
	end
	Activate = function(tab: any, navigating: boolean?): ()
		if not tab or not table.find(tabs, tab) then return end
		local previous = active
		if tab ~= active then
			if not navigating then
				Push(past, active)
				table.clear(future)
			end
			active.Scroll = view.Left.List.CanvasPosition.Y
			active = tab
			inputRevision += 1
		end
		if tab.Project and index and not index.ById[tab.Id] then
			includeProject = true
			if not refreshLoading then Refresh() end
			view.Tabs(tabs, active)
			view.Tools(active, false, "")
			view.Left.Set({}, {}, "Reading script sources...")
			Details(nil)
			Message("Reading script sources...")
			return
		end
		if not Render() then return end
		view.Left.Scroll(tab.Scroll or 0)
		view.Right.Scroll(0)
		view.Refs.Scroll(0)
		if tab == threads and previous ~= threads and not threadsLoaded then Refresh() end
		EnsureGCScan()
	end
	events.Activate = Activate
	function events.Close(tab: any): ()
		local i = table.find(tabs, tab)
		if not i or tab.Fixed then return end
		if tab.Mode == "References" and index then
			local item = index.ById[tab.Id]
			if item and item.ReferenceStatus == "Finding runtime references..." then
				item.ReferencesScanned, item.ReferenceStatus = nil, nil
			end
		end
		table.remove(tabs, i)
		for _, stack in { past, future } do
			for j = #stack, 1, -1 do
				if stack[j] == tab then table.remove(stack, j) end
			end
		end
		if active == tab then Activate(table.remove(past) or tabs[i - 1], true) else view.Tabs(tabs, active) end
	end
	local function Inspect(item: any, mode: string?): ()
		if not item then return end
		item = item.Target or item
		mode = mode or "Inspect"
		local tab
		for _, existing in tabs do
			if existing.Id == item.Id and existing.Mode == mode then tab = existing break end
		end
		if not tab then
			local title = if mode == "References" then "Refs: " .. item.Name elseif mode == "Signature" then "Signature" else item.Name
			tab = Tab(title, mode, item.Icon or item.Kind, item.Id)
			tab.Project = item.Root.Source ~= nil and item.Root.Location ~= nil
			if mode == "Signature" then
				for i, value in item.Constants do
					if i <= 16 then tab.Checked[value] = true end
				end
			end
			table.insert(tabs, tab)
		end
		Activate(tab)
		if mode == "Inspect" then LoadThreadFrames(item) end
		local function LoadDetails(): ()
			local scriptObject = item == item.Root and item.Root.Runtime and typeof(item.Object) == "Instance"
				and item.Object:IsA("LuaSourceContainer")
			if item.FunctionDetailsAttempted or not item.Function and item.Kind ~= "Thread" and not scriptObject then return end
			item.FunctionDetailsAttempted = true
			Message(if item.Function then "Reading function..." elseif scriptObject then "Reading script..." else "Reading thread...")
			local snapshot = revision
			task.defer(function()
				task.wait()
				if not open or snapshot ~= revision or not table.find(tabs, tab) then
					item.FunctionDetailsAttempted = nil
					return
				end
				if item.Function then
					local ok, environment = pcall(Apps.InspectorFunctionEnvironment.Read, item.Function)
					if ok and type(environment) == "table" and open and snapshot == revision then
						item.FunctionEnvironment = Apps.InspectorData.AttachRuntime(index, environment, Identity)
						if not item.Root.Location then
							item.ScriptObject, item.ScriptPath = gameSource.ScriptFromEnvironment(environment)
						end
					end
					local success, source = pcall(gameSource.Decompile, item.Function)
					if success and source and source ~= "" then item.DecompiledSource = source end
				elseif scriptObject then
					local success, source = pcall(gameSource.Decompile, item.Object)
					if success and source and source ~= "" then item.DecompiledSource = source end
				elseif item.Kind == "Thread" and item.Raw then
					gameSource.ResolveThreadOwner(item)
					local ok, environment = pcall(gameSource.GetThreadEnvironment, item.Raw)
					if ok and type(environment) == "table" then
						item.ThreadEnvironment = Apps.InspectorData.AttachRuntime(index, environment, Identity)
					end
				end
				if not open or snapshot ~= revision or not table.find(tabs, tab) then
					item.FunctionDetailsAttempted = nil
					return
				end
				if active == tab then Render() end
			end)
		end
		if mode == "References" and item.Raw and not item.ReferencesScanned then
			item.ReferencesScanned = true
			item.ReferenceStatus = "Finding runtime references..."
			Render()
			local snapshot = revision
			task.defer(function()
				local deadline = os.clock() + 0.004
				local function Current(): boolean
					if os.clock() >= deadline then
						task.wait()
						deadline = os.clock() + 0.004
					end
					return open and snapshot == revision and table.find(tabs, tab) ~= nil
				end
				if not Current() then return end
				local complete, status = Apps.InspectorData.FindRuntimeReferences(index, item, Current, Identity)
				if not complete or not Current() then
					if snapshot == revision then item.ReferencesScanned, item.ReferenceStatus = nil, nil end
					return
				end
				item.ReferenceStatus = status
				if active == tab then Render() end
			end)
		end
		if mode == "Inspect" and item.GCShallow and not item.ExpansionPending then
			item.ExpansionPending = true
			local snapshot = revision
			task.defer(function()
				local deadline = os.clock() + 0.004
				local function Current(): boolean
					if os.clock() >= deadline then
						task.wait()
						deadline = os.clock() + 0.004
					end
					return open and snapshot == revision and table.find(tabs, tab) ~= nil
				end
				if not Current() or not Apps.InspectorData.ExpandRuntime(index, item, Current) then
					item.ExpansionPending = nil
					return
				end
				item.ExpansionPending = nil
				if active == tab then Render() end
				LoadDetails()
			end)
		end
		if mode == "Inspect" then LoadDetails() end
	end
	function events.Toggle(row: any): ()
		if row.Section then
			active.Sections[row.Key] = not row.Expanded
			Details(Selected())
			return
		end
		if row.Item == row.Item.Root then active.Collapsed[row.Key] = row.Expanded
		else active.Expanded[row.Key] = not row.Expanded end
		Render()
	end
	function events.Select(row: any, double: boolean, pane: string): ()
		if row.Constant then
			active.Checked[row.Constant] = not active.Checked[row.Constant]
			Render()
			return
		end
		local item = row.Item
		if not item then return end
		if pane == "Details" then
			if row.Line then OpenSource(item, row.Line) else Inspect(item) end
		elseif row.Code then
			if double then OpenSource(item, row.Line) end
		elseif row.Reference then
			active.Ref = row.Key
			if double then
				if row.Reference.Line then OpenSource(item, row.Reference.Line) else Inspect(item) end
			elseif pane == "References" then
				view.Refs.Select(row.Key)
			else
				active.Selected = item.Id
				view.Left.Select(row.Key)
				Details(item)
			end
		elseif double then
			Inspect(item)
		else
			active.Selected = item.Id
			view.Left.Select(row.Key)
			view.Right.Scroll(0)
			Details(item)
			LoadThreadFrames(item)
		end
	end
	function events.Search(query: string): ()
		active.Query = query
		active.Signature, active.SignatureName = nil, nil
		active.Scroll = 0
		inputRevision += 1
		local ticket = inputRevision
		task.delay(0.1, function()
			if not open or ticket ~= inputRevision then return end
			if Render() then view.Left.Scroll(0) end
		end)
	end
	function events.Remember(query: string): ()
		if not query:find("%S") or #query > 256 then return end
		local old = table.find(history, query)
		if old then table.remove(history, old) end
		table.insert(history, 1, query)
		if #history > 10 then table.remove(history) end
	end

------------------------------ Commands ------------------------------

	local function Menu(): any
		if not menu then
			menu = Apps.ContextMenu.CreateCompact()
			menu.Width = 210
		end
		menu:Hide()
		menu:Clear()
		menu.Iconless = false
		return menu
	end
	local function Copy(text: string): ()
		local ok = type(env.setclipboard) == "function" and pcall(env.setclipboard, text)
		Message(if ok then "Copied to clipboard" else "Clipboard unavailable")
	end
	function events.Context(row: any, pane: string, button: any?): ()
		if row.Section then return end
		local item = row.Item
		local actions = Menu()
		actions.Iconless = true
		local function Add(name: string, callback: () -> ()): ()
			actions:Add({ Name = name, OnClick = callback })
		end
		if item then
			Add("Open in New Tab", function() Inspect(item) end)
			if not item.Game then Add("Find References", function() Inspect(item, "References") end) end
			if item.Root.Source or (item.Root.Runtime and typeof(item.Root.Object) == "Instance") then
				Add("Open Script", function() OpenSource(item, row.Line or (row.Reference and row.Reference.Line)) end)
			end
			if item.Constants and not item.TopLevel and #item.Constants > 0 then
				Add("Create Signature", function() Inspect(item, "Signature") end)
			end
			if item.Object and typeof(item.Object) == "Instance" then
				Add("Show in Explorer", function()
					if Apps.Explorer.SelectObject(item.Object) then Apps.Explorer.Window:Show() end
				end)
				Add("Find Instance References", function() Apps.ReferenceFinder.Open(item.Object) end)
			end
			actions:AddDivider()
		end
		if row[1] then Add("Copy Key", function() Copy(row[1]) end) end
		local value = if row.Code and item then string.split(item.DecompiledSource or item.Root.Source, "\n")[row.Line]
			elseif pane == "Details" or row.Constant then row[2] elseif item then item.Copy or item.Value else row[2]
		if value ~= nil then Add("Copy Value", function() Copy(value) end) end
		if item then
			Add("Copy Path", function()
				Copy(if item.Game then gameSource.CopyPath(item) else item.Path)
			end)
		end
		if button then actions:ShowAtButton(button, true) else actions:Show() end
	end
	local function Filters(button: any): ()
		local popup = Menu()
		local types = if active == threads then { "All", "Running", "Suspended", "Normal", "Dead" }
			else { "All", "Game", "Function", "Table", "String", "Number", "Boolean", "Thread", "Constants", "Upvalues" }
		for _, kind in types do
			popup:Add({ Name = kind, Checked = active.Filter == kind, OnClick = function()
				active.Filter = kind
				active.Scroll = 0
				if rows.SourceSearch(active) then
					includeProject = true
					if index and ((index.Project and index.ModulesLoaded) or projectLoading) then
						Activate(active)
					else
						Refresh()
					end
				else
					Activate(active)
				end
			end })
		end
		if active == search and index then
			local sources = { { Name = "All sources", Checked = not search.Scope, OnClick = function()
				search.Scope = nil
				Activate(search)
			end } }
			for _, root in index.Roots do
				table.insert(sources, { Name = root.Name, Checked = search.Scope == root.Id, OnClick = function()
					search.Scope = root.Id
					search.Scroll = 0
					Activate(search)
				end })
			end
			popup:AddDivider()
			popup:Add({ Name = "Source", Submenu = sources })
		end
		popup:ShowAtButton(button, true)
	end
	local function Signatures(): any
		if type(Settings.InspectorSignatures) ~= "table" then Settings.InspectorSignatures = {} end
		return Settings.InspectorSignatures
	end
	local function UseSignature(signature: any): ()
		search.Signature, search.SignatureName = signature.Values, signature.Name
		search.Query, search.Filter, search.Scope, search.Scroll = "", "All", nil, 0
		Activate(search)
	end
	local function SaveSignature(): ()
		local item = index.ById[active.Id]
		if not item or not item.Constants then return end
		local values = {}
		for _, value in item.Constants do
			if active.Checked[value] then table.insert(values, value) end
		end
		if #values < 1 or #values > 32 then Message("Choose 1 to 32 constants.") return end
		local list = Signatures()
		local signature = { Name = item.Path, Values = values }
		for i = #list, 1, -1 do
			if list[i].Name == signature.Name then table.remove(list, i) end
		end
		table.insert(list, 1, signature)
		if #list > 32 then table.remove(list) end
		local saved = Main.SaveSettings and Main.SaveSettings()
		UseSignature(signature)
		if not saved then Message("Signature saved for this session.") end
	end
	local function History(button: any): ()
		local popup = Menu()
		local count = 0
		if active == search then
			for i, signature in Signatures() do
				if type(signature) ~= "table" or type(signature.Name) ~= "string"
					or type(signature.Values) ~= "table" then continue end
				count += 1
				popup:Add({ Name = signature.Name, Icon = Main.GetStudioIcon("native/editor/completion/function"),
					Submenu = {
						{ Name = "Find Matches", OnClick = function() UseSignature(signature) end },
						{ Name = "Remove Signature", OnClick = function()
							table.remove(Signatures(), i)
							if Main.SaveSettings then Main.SaveSettings() end
							if active.Signature == signature.Values then events.Action("Clear") end
						end },
					},
				})
			end
		end
		if count > 0 and #history > 0 then popup:AddDivider() end
		for _, value in history do
			popup:Add({ Name = value, OnClick = function()
				active.Query, active.Signature, active.SignatureName, active.Scroll = value, nil, nil, 0
				Activate(active)
			end })
		end
		if count == 0 and #history == 0 then Message("No recent searches or saved signatures.") return end
		popup:ShowAtButton(button, true)
	end
	function events.Action(action: string, button: any?): ()
		if action == "Refresh" then Refresh(true) return end
		if action == "Filters" then Filters(button) return end
		if action == "History" then History(button) return end
		if action == "Clear" then
			active.Query, active.Signature, active.SignatureName, active.Scope, active.Filter, active.Scroll = "", nil, nil, nil, "All", 0
			Activate(active)
			return
		end
		if action == "Back" or action == "Forward" then
			local stack = if action == "Back" then past else future
			local tab = table.remove(stack)
			if tab then
				Push(if action == "Back" then future else past, active)
				Activate(tab, true)
			end
			return
		end
		local item = Selected()
		if not item then return end
		if action == "Script" then OpenSource(index.ById[active.Id] or item)
		elseif action == "Find" and active.Mode == "Signature" then SaveSignature()
		elseif action == "Find" and item.Game then Apps.ReferenceFinder.Open(item.Object)
		elseif action == "Find" then Inspect(item, "References")
		elseif action == "Options" then events.Context({ item.Name, Item = item }, "Options", button) end
	end

------------------------------ Session ------------------------------

	local function Collect(): (any, any, any)
		local docs, inputs, known = {}, {}, {}
		local viewer = Apps.ScriptViewer
		local function Include(doc: any): ()
			local object = DocumentObject(doc)
			local key = object or doc
			if known[key] then return end
			known[key] = true
			local source = if viewer.ActiveDocument == doc then viewer.CodeFrame:GetText() else doc.text
			if not source or source == "" then return end
			table.insert(docs, {
				Name = doc.title, Id = Identity(key), Object = object, Source = source, Document = doc,
				Kind = if object then object.ClassName else "Script",
			})
		end
		if viewer.ActiveDocument then Include(viewer.ActiveDocument) end
		for _, doc in rawget(viewer, "Documents") or {} do Include(doc) end
		if chosenScript and not known[chosenScript] then
			local source = gameSource.SourceReader()(chosenScript)
			if source and source ~= "" then
				known[chosenScript] = true
				table.insert(docs, 1, { Name = chosenScript.Name, Id = Identity(chosenScript),
					Object = chosenScript, Kind = chosenScript.ClassName, Source = source })
			end
		end
		for _, input in registrations do table.insert(inputs, input) end
		for _, run in runs do
			table.insert(inputs, run.Thread)
			if run.Result then table.insert(inputs, run.Result) end
		end
		return docs, inputs, known
	end
	Refresh = function(rescan: boolean?): ()
		if not open then return end
		if rescan then gameData, project = nil, nil end
		revision += 1
		local ticket = revision
		local loadThreads = active == threads
		local loadSources = rows.SourceSearch(active)
		local useProject = includeProject and not loadThreads and (loadSources or active.Project)
		local loadProject = useProject and not project
		projectLoading, threadsLoaded, refreshLoading = loadProject, false, true
		Message(if loadProject then "Reading script sources..." else "Reading data...")
		task.defer(function()
			local deadline = os.clock() + 0.004
			local function Current(): boolean
				if os.clock() >= deadline then
					task.wait()
					deadline = os.clock() + 0.004
				end
				return ticket == revision and open and Main.Alive ~= false
			end
			if not Current() then return end
			local ok, result = pcall(function()
				if not gameData then
					local snapshot = gameSource.Scan(Current, Identity)
					if not snapshot or not Current() then return nil end
					gameData = snapshot
				end
				local docs, inputs, known = Collect()
				local runtime = gameSource.RuntimeInputs(Current, Identity, loadThreads, loadSources)
				if not runtime then return nil end
				for _, input in runtime do table.insert(inputs, input) end
				local data = Apps.InspectorData
				local built = data.Build(docs, inputs, Current, gameData)
				if not built or not useProject then return built end
				built.ModulesLoaded = loadSources
				if not project then
					local scripts = data.Project(known, Current, Identity)
					if not scripts or not Current() then return nil end
					project = scripts
				end
				if not data.Attach(built, project, known, Current) then return nil end
				return built
			end)
			if not Current() then return end
			projectLoading, refreshLoading = false, false
			if not ok then Message("Could not read data: " .. tostring(result)) return end
			if not result then return end
			threadsLoaded = loadThreads
			Disconnect()
			index = result
			if menu then menu:Hide() menu:Clear() end
			if search.Scope and not index.ById[search.Scope] then search.Scope = nil end
			if not useProject and active.Project and not index.ById[active.Id] then
				Activate(active)
				return
			end
			if requested then
				local root = index.ById[requested]
				requested = nil
				search.Scope = root and root.Id
				search.Query, search.Signature, search.SignatureName, search.Filter, search.Scroll = "", nil, nil, "All", 0
				if root then search.Collapsed[root.Id], search.Selected = nil, root.Id end
				Activate(search)
				if not root then Message("Source unavailable. Open the script in Script Editor first.") end
			else
				Render()
			end
			EnsureGCScan()
		end)
	end
	function app.Register(name: string, value: any): () -> ()
		assert(type(name) == "string" and name:find("%S") and #name <= 100, "Provide an inspector label.")
		local record: any = { Name = name, Kind = "Plugin", Value = value }
		record.Id = Identity(record)
		table.insert(registrations, record)
		Refresh()
		return function()
			local i = table.find(registrations, record)
			if not i then return end
			table.remove(registrations, i)
			record.Value = nil
			Refresh()
		end
	end
	local function BeginRun(doc: any, thread: thread): any
		if not open or not doc then return nil end
		local run: any = { Thread = { Name = doc.title, Kind = "Run", Label = doc.title, Value = thread } }
		run.Thread.Id = Identity(run.Thread)
		table.insert(runs, 1, run)
		if #runs > 12 then table.remove(runs) end
		Refresh()
		return function(value: any)
			if not open or not table.find(runs, run) then return end
			if value ~= nil then
				run.Result = { Id = Identity(run), Name = doc.title, Kind = "Return", Label = "Result", Value = value }
			end
			Refresh()
		end
	end
	local function Stop(): ()
		open = false
		revision += 1
		inputRevision += 1
		Apps.ScriptViewer.InspectorRun = nil
		Disconnect()
		index, chosenScript, requested, gameData, project = nil, nil, nil, nil, nil
		projectLoading, threadsLoaded, refreshLoading = false, false, false
		includeProject = rows.SourceSearch(active) and not active.Scope
		for _, tab in tabs do
			if tab.Project then includeProject = true break end
		end
		if menu then menu:Hide() menu:Clear() end
		if view then view.Reset() end
		table.clear(runs)
	end
	local function Start(): ()
		open = true
		Apps.ScriptViewer.InspectorRun = BeginRun
		view.Tabs(tabs, active)
		view.Tools(active, false, "")
		Refresh()
	end
	function app.Open(): ()
		if not view then
			view = Apps.InspectorView.New(events)
			app.Window = view.Window
			Main.TrackSignal(app.Window.OnDeactivate, Stop)
			Main.TrackSignal(app.Window.OnActivate, Start)
			Main.TrackSignal(app.Window.OnMinimize, Stop)
			Main.TrackSignal(app.Window.OnRestore, Start)
		end
		app.Window:Show()
		if not open then Start() elseif requested then Refresh() end
	end
	function app.Hide(): ()
		if app.Window then app.Window:Close() end
	end
	local function ShowRequested(): ()
		local panel = Main.MenuApps and Main.MenuApps["Data Inspector"]
		if panel and panel.OpenPanel then panel.OpenPanel() else app.Open() end
		if open then Refresh() end
	end
	function app.InspectScript(object: Instance): ()
		chosenScript, requested = object, Identity(object)
		ShowRequested()
	end
	function app.InspectDocument(doc: any): ()
		requested = Identity(DocumentObject(doc) or doc)
		ShowRequested()
	end
	Main.AddCleanup(function()
		Stop()
		if menu then menu:Destroy() end
		table.clear(registrations)
	end)
	return app
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
