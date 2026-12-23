--!strict

do
	local originalIsA = methods.IsA
	function methods:IsA(kind)
		return (kind == "ValueBase" and self.ClassName:sub(-5) == "Value") or originalIsA(self, kind)
	end
	function methods:GetAttributes()
		local fields = {}
		for key, value in self._props do
			if key:sub(1, 5) == "attr_" then fields[key:sub(6)] = value end
		end
		return fields
	end
	function methods:GetAttributeChangedSignal(key)
		return self:GetPropertyChangedSignal("attr_" .. key)
	end
	local app, viewer = Apps.DataInspector, Apps.ScriptViewer
	local amount = Instance.new("IntValue", workspace)
	amount.Name, amount.Value = "InspectorBalance", 930
	amount:SetAttribute("Available", false)
	amount:SetAttribute("Value", "")
	game.DescendantAdded:Fire(amount)
	local running = coroutine.create(function() coroutine.yield() end)
	assert(coroutine.resume(running))
	shared.GameLoop = { TickWorker = running, Count = 3 }
	shared.GameLoop.Loop = shared.GameLoop
	flushTasks()
	local previous = viewer.ActiveDocument
	local doc = viewer.OpenDocument({}, "InventoryFixture", [[local coins = 25
local inventory = { Slots = { Sword = 5 }, Count = 2 }
local function ChangeBalance(amount)
	coins += amount
	return "Coins"
end
ChangeBalance(3)]])
	assert(not app.Window, "the inspector is built on demand")
	app.Open()
	flushTasks()
	local window = assert(app.Window)
	local content = window.GuiElems.Content
	local body, toolbar, strip = content.InspectorBody, content.Tools, content.InspectorTabs
	local results = body.Results.Rows
	local function row(list, label)
		for _, item in list:GetChildren() do
			if item.Visible and item.Cell1.Text == label then return item end
		end
		error("Missing " .. label .. " in " .. list.Parent.Name .. " (" .. content.Status.Text .. ")")
	end
	local function tab(name)
		for _, item in strip:GetChildren() do
			if item.Visible and item.Title.Text == name then return item end
		end
		error("Missing tab " .. name)
	end
	local function doubleClick(item)
		item.Activated:Fire()
		item.Activated:Fire()
	end
	local search = toolbar.SearchField.Search
	local function query(value)
		search.Text = value
		search:GetPropertyChangedSignal("Text"):Fire()
		flushTasks()
	end
	local ids = {}
	local function identity(object)
		if not ids[object] then ids[object] = tostring(#ids + 1) table.insert(ids, object) end
		return ids[object]
	end
	local function snapshot()
		local data = Apps.InspectorGame.Scan(function() return true end, identity)
		for _, root in data.Roots do
			if root.Object == workspace then return root.Children end
		end
		error("Missing workspace values")
	end
	local secondAmount = Instance.new("IntValue", workspace)
	secondAmount.Name, secondAmount.Value = amount.Name, 377
	game.DescendantAdded:Fire(secondAmount)
	flushTasks()
	local byId = {}
	for _, value in snapshot() do
		if value.Object == amount or value.Object == secondAmount then
			assert(not byId[value.Id])
			byId[value.Id] = value
			if value.Attribute == "Value" then
				assert(Apps.InspectorGame.CopyPath(value):find(':GetAttribute("Value")', 1, true))
			end
		end
	end
	local found = 0
	for _, value in snapshot() do
		if value.Object ~= amount and value.Object ~= secondAmount then continue end
		assert(byId[value.Id].Object == value.Object and byId[value.Id].Attribute == value.Attribute)
		found += 1
	end
	assert(found == 4)
	game.DescendantRemoving:Fire(secondAmount)
	secondAmount:Destroy()
	flushTasks()
	assert(row(results, "shared") and row(results, "GameLoop").Cell2.Text == "Table")
	tab("Threads").Activated:Fire()
	assert(row(results, "TickWorker").Cell3.Text == "Suspended")
	tab("Search").Activated:Fire()
	query("inspectorbalance")
	assert(row(results, "InspectorBalance.Available").Cell3.Text == "false")
	assert(row(results, "InspectorBalance.Value").Cell3.Text == '""')
	local entry = row(results, "InspectorBalance")
	assert(entry.Cell3.Text == "930")
	entry.Activated:Fire()
	amount.Value = 931
	amount:GetPropertyChangedSignal("Value"):Fire()
	flushTasks()
	assert(row(body.Details.Rows, "Value").Cell2.Text == "931" and entry.Cell3.Text == "931")
	row(results, "InspectorBalance.Available").Activated:Fire()
	amount:SetAttribute("Available", true)
	amount:GetAttributeChangedSignal("Available"):Fire()
	flushTasks()
	assert(row(body.Details.Rows, "Value").Cell2.Text == "true")
	query("931")
	assert(row(results, "InspectorBalance"))
	amount.Value = 932
	amount:GetPropertyChangedSignal("Value"):Fire()
	flushTasks()
	assert(body.Results.Empty.Visible, "changed values stop matching the previous query")
	query("inspectorbalance")
	shared.GameLoop = nil
	game.DescendantRemoving:Fire(amount)
	amount.Parent = nil
	amount.AncestryChanged:Fire(amount, nil)
	flushTasks()
	assert(row(results, "InspectorBalance").Cell2.Text == "Removed")
	amount:Destroy()
	toolbar.Refresh.Activated:Fire()
	flushTasks()
	assert(body.Results.Empty.Visible)
	do
		local values = Instance.new("Folder", workspace)
		values.Name = "BulkFixture"
		for i = 1, 12500 do values:SetAttribute("Field" .. i, i) end
		local tail = Instance.new("IntValue", values)
		tail.Name, tail.Value = "BulkFixtureTail", 98765
		game.DescendantAdded:Fire(values)
		game.DescendantAdded:Fire(tail)
		flushTasks()
		local calls = 0
		local partial = Apps.InspectorGame.Scan(function()
			calls += 1
			return calls < 4
		end, identity)
		assert(not partial and calls == 4)
		toolbar.Refresh.Activated:Fire()
		flushTasks()
		query("bulkfixture")
		assert(results.CanvasSize.Y.Offset == 12502 * 21 and #results:GetChildren() < 36, content.Status.Text)
		results.CanvasPosition = Vector2.new(0, results.CanvasSize.Y.Offset - results.AbsoluteSize.Y)
		results:GetPropertyChangedSignal("CanvasPosition"):Fire()
		flushTasks()
		local final = row(results, "BulkFixtureTail")
		assert(final.Cell3.Text == "98765")
		final.Activated:Fire()
		flushTasks()
		tail.Value = 98766
		tail:GetPropertyChangedSignal("Value"):Fire()
		flushTasks()
		assert(final.Cell3.Text == "98766" and row(body.Details.Rows, "Value").Cell2.Text == "98766")
		final.Activated:Fire()
		assert(row(results, "Value").Cell3.Text == "98766" and results.CanvasSize.Y.Offset == 21)
		tab("BulkFixtureTail").Close.Activated:Fire()
		query("bulkfixturetail")
		assert(row(results, "BulkFixtureTail") and results.CanvasPosition.Y == 0)
		game.DescendantRemoving:Fire(tail)
		game.DescendantRemoving:Fire(values)
		tail:Destroy()
		values:Destroy()
		toolbar.Refresh.Activated:Fire()
		flushTasks()
		assert(body.Results.Empty.Visible)
		print("PASS: 12,501 public game values, cancellation, last-row scrolling, live updates, drill-down and removal")
	end
	query("")
	app.InspectDocument(doc)
	flushTasks()
	assert(row(results, "InventoryFixture") and row(results, "coins"))
	search:CaptureFocus()
	search.Text = "changebal"
	search.CursorPosition, search.SelectionStart = #search.Text + 1, -1
	search:GetPropertyChangedSignal("Text"):Fire()
	flushTasks()
	assert(toolbar.SearchField.Completion.Visible and toolbar.SearchField.Completion.Text == "ance")
	service.UserInputService.InputBegan:Fire({ KeyCode = Enum.KeyCode.Tab, UserInputType = Enum.UserInputType.Keyboard })
	assert(search.Text == "ChangeBalance")
	search.Text ..= "\t"
	search:GetPropertyChangedSignal("Text"):Fire()
	assert(search.Text == "ChangeBalance", "the native Tab must not indent a completion")
	search:ReleaseFocus()
	flushTasks()
	local match = row(results, "ChangeBalance")
	assert(match.Cell2.Text == "Function")
	doubleClick(match)
	assert(tab("ChangeBalance") and body.References.Visible and row(results, "3"))
	assert(row(body.Details.Rows, "coins").Cell2.Text == "25")
	toolbar.Script.Activated:Fire()
	assert(viewer.ActiveDocument == doc and viewer.CodeFrame.CursorY == 2)
	toolbar.Find.Activated:Fire()
	assert(tab("Refs: ChangeBalance") and row(results, "InventoryFixture").Cell2.Text == "InventoryFixture:7")
	toolbar.Back.Activated:Fire()
	assert(body.References.Visible)
	toolbar.Forward.Activated:Fire()
	tab("Refs: ChangeBalance").Close.Activated:Fire()
	local menu, original = nil, Apps.ContextMenu
	Apps.ContextMenu = setmetatable({ CreateCompact = function()
		menu = original.CreateCompact()
		return menu
	end }, { __index = original })
	body.Details.Header.Options.Activated:Fire()
	Apps.ContextMenu = original
	assert(menu.Iconless)
	for _, option in menu.Items do assert(not option.Icon) end
	local function command(name)
		for _, option in menu.Items do
			if option.Name == name then return option end
		end
		error("Missing menu item " .. name)
	end
	command("Create Signature").OnClick()
	menu:Hide()
	assert(tab("Signature") and toolbar.Find.Text == "Save Signature")
	local constant = row(results, "x")
	assert(constant.Checkbox.Visible and not constant.Cell1.Visible)
	constant.Activated:Fire()
	assert(constant.Cell1.Text == "")
	constant.Activated:Fire()
	toolbar.Find.Activated:Fire()
	assert(Settings.InspectorSignatures[1].Values[1] == "Coins" and row(results, "ChangeBalance"))
	toolbar.SearchField.History.Activated:Fire()
	assert(not menu.Iconless)
	command(Settings.InspectorSignatures[1].Name).Submenu[2].OnClick()
	menu:Hide()
	assert(#Settings.InspectorSignatures == 0)
	tab("Search").Activated:Fire()
	toolbar.SearchField.Clear.Activated:Fire()
	local inventory = row(results, "inventory")
	doubleClick(inventory)
	row(results, "Slots").Expand.Activated:Fire()
	assert(row(results, "Sword").Cell3.Text == "5")
	window:Resize(340, 445)
	body:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	assert(not body.Details.Visible and toolbar.DetailsToggle.Visible)
	toolbar.DetailsToggle.Activated:Fire()
	assert(body.Details.Visible and not body.Results.Visible)
	window:Resize(790, 535)
	body:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	assert(body.Details.Visible and body.Results.Visible)
	local worker = coroutine.create(function() coroutine.yield() end)
	assert(coroutine.resume(worker))
	local remove = app.Register("Sample", { Worker = worker, Many = table.create(1000, 42) })
	tab("Threads").Activated:Fire()
	flushTasks()
	assert(row(results, "Worker").Cell3.Text == "Suspended")
	assert(toolbar.Filters.Caption.Text == "All states" and toolbar.Filters.Text == "")
	assert(toolbar.Filters.Dropdown.Image == Lib.PanelAsset("dropdown"))
	assert(tab("Threads").TypeIcon.Threads.Visible and row(results, "Worker").TypeIcon.Thread.Visible)
	assert(toolbar.Size.Y.Offset == 32 and toolbar.Refresh.Size.Y.Offset == 22)
	assert(not toolbar.Filters:FindFirstChildOfClass("UICorner") and toolbar.SearchField.History.BackgroundTransparency == 1)
	window:Resize(200, 445)
	body:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	results:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	assert(toolbar.Filters.Position.Y.Offset >= toolbar.SearchField.Size.Y.Offset + 5)
	assert(toolbar.SearchField.Size.X.Offset >= 180)
	assert(not body.Results.Header.Column2.Visible and not row(results, "Worker").Cell2.Visible)
	assert(row(results, "Worker").Cell3.Size.X.Offset >= 64)
	window:Resize(790, 535)
	body:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	results:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	assert(body.Results.Header.Column2.Visible and row(results, "Worker").Cell2.Visible)
	tab("Search").Activated:Fire()
	search.Text = "many"
	search:GetPropertyChangedSignal("Text"):Fire()
	flushTasks()
	doubleClick(row(results, "Sample.Many"))
	assert(#results:GetChildren() < 36 and row(results, "1"))
	results.CanvasPosition = Vector2.new(0, 995 * 21)
	results:GetPropertyChangedSignal("CanvasPosition"):Fire()
	assert(row(results, "999").Cell3.Text == "42")
	tab("Search").Activated:Fire()
	toolbar.SearchField.Clear.Activated:Fire()
	tab("Threads").Activated:Fire()
	remove()
	flushTasks()
	assert(body.Results.Empty.Visible and body.Results.Empty.Text == "No threads available")
	assert(not body.Details.Visible and not body.Splitter.Visible and not toolbar.DetailsToggle.Visible)
	local finish = viewer.InspectorRun(doc, worker)
	finish({ Example = false })
	flushTasks()
	assert(row(results, "InventoryFixture").Cell3.Text == "Suspended")
	tab("Search").Activated:Fire()
	assert(row(results, "Result").Cell2.Text == "Table")
	assert(#results:GetChildren() < 36, "the tree only allocates the visible rows and overscan")
	local scriptObject = Instance.new("ModuleScript")
	scriptObject.Name = "DirectSource"
	scriptObject.Source = "local DirectValue = 42\nreturn DirectValue"
	app.InspectScript(scriptObject)
	flushTasks()
	assert(row(results, "DirectValue").Cell2.Text == "Number")
	scriptObject:Destroy()
	app.Hide()
	assert(window.Closed and not viewer.InspectorRun)
	do
		local runtimeScript = Instance.new("LocalScript", workspace)
		runtimeScript.Name = "RuntimeFixture"
		local callbackOwner = Instance.new("BindableFunction", workspace)
		callbackOwner.Name = "RuntimeCallback"
		local runtimeThread = coroutine.create(function() coroutine.yield() end)
		assert(coroutine.resume(runtimeThread))
		local otherThread = coroutine.create(function() coroutine.yield() end)
		assert(coroutine.resume(otherThread))
		local function runtimeClosure() end
		local function gcClosure() end
		local runtimeEnvironment = { LiveScore = 73 }
		local functionEnvironment = { Secret = 17, script = runtimeScript }
		local owner, path = Apps.InspectorGame.ScriptFromEnvironment(functionEnvironment)
		assert(owner == runtimeScript and path == runtimeScript:GetFullName())
		local previousMetatableReader = deps.env.getrawmetatable
		deps.env.getrawmetatable = getmetatable
		local inherited = setmetatable({}, { __index = { script = runtimeScript } })
		assert(Apps.InspectorGame.ScriptFromEnvironment(inherited) == runtimeScript)
		deps.env.getrawmetatable = previousMetatableReader
		local runtimeKeys = { "getrunningscripts", "getloadedmodules", "getsenv", "getscriptclosure",
			"getscriptthread", "getallthreads", "getscriptfromthread", "getconstants", "getupvalues",
			"gettenv", "decompile", "getcallbackvalue", "getrendersteppedlist", "filtergc" }
		local previousRuntime = {}
		local previousEnvironmentReader = Apps.InspectorFunctionEnvironment
		Apps.InspectorFunctionEnvironment = { Read = function(value)
			assert(value == runtimeClosure)
			return functionEnvironment
		end }
		for _, key in runtimeKeys do previousRuntime[key] = deps.env[key] end
		local scriptScans = 0
		deps.env.getrunningscripts = function()
			scriptScans += 1
			return { runtimeScript }
		end
		deps.env.getloadedmodules = function() return {} end
		deps.env.getsenv = function(script) assert(script == runtimeScript) return runtimeEnvironment end
		deps.env.getscriptclosure = function(script) assert(script == runtimeScript) return runtimeClosure end
		deps.env.getscriptthread = function(script) assert(script == runtimeScript) return runtimeThread end
		local allThreads = { runtimeThread, otherThread }
		for _ = 1, 200 do
			local thread = coroutine.create(function() coroutine.yield() end)
			assert(coroutine.resume(thread))
			table.insert(allThreads, thread)
		end
		local threadScans = 0
		deps.env.getallthreads = function()
			threadScans += 1
			return allThreads
		end
		local threadOwnerReads = 0
		deps.env.getscriptfromthread = function(thread)
			threadOwnerReads += 1
			return if thread == runtimeThread or thread == otherThread then runtimeScript else nil
		end
		deps.env.getconstants = function(value)
			if value == gcClosure then return { "GCUnique" } end
			assert(value == runtimeClosure)
			return { "RuntimeToken" }
		end
		deps.env.getupvalues = function(value)
			if value == gcClosure then return { "GCValue" } end
			assert(value == runtimeClosure)
			return { 73 }
		end
		local previousGC = deps.env.getgc
		local filteredOwner = { Callback = runtimeClosure }
		deps.env.filtergc = function(_, options)
			if options.Values then return { filteredOwner } end
			if options.Keys then error("unsupported key filter") end
			return {}
		end
		deps.env.getgc = function() error("unexpected broad GC scan") end
		local filtered, filterWarning = Apps.InspectorGame.ReferenceCandidates(runtimeClosure)
		assert(table.find(filtered, filteredOwner) and filterWarning:find("Some GC filters unavailable"))
		deps.env.getgc = previousGC
		local gcScans = 0
		deps.env.filtergc = function(kind, options)
			if kind == "function" and options.IgnoreExecutor then
				gcScans += 1
				return { gcClosure }
			end
			return {}
		end
		deps.env.gettenv = function(value) assert(value == runtimeThread) return { ThreadScore = 5 } end
		deps.env.decompile = function(value)
			if value == runtimeClosure then return "return 'DecompiledRuntime'" end
			assert(value == runtimeScript)
			return "return 'DecompiledScript'"
		end
		deps.env.getcallbackvalue = function(object, property)
			return if object == callbackOwner and property == "OnInvoke" then runtimeClosure else nil
		end
		deps.env.getrendersteppedlist = function()
			return { { Function = runtimeClosure, Name = "RenderFixture" } }
		end
		game.DescendantAdded:Fire(runtimeScript)
		game.DescendantAdded:Fire(callbackOwner)
		local callbackNodes = Apps.Explorer.GetNodes()
		local previousCallbackNode = callbackNodes[callbackOwner]
		callbackNodes[callbackOwner] = { Obj = callbackOwner }
		local callbacks = Apps.InspectorGame.CallbackOwners(runtimeClosure, function() return true end)
		assert(#callbacks == 2 and callbacks[1].Object == callbackOwner)
		app.Open()
		flushTasks()
		tab("Search").Activated:Fire()
		toolbar.SearchField.Clear.Activated:Fire()
		query("runtimetoken")
		assert(row(results, "Closure") and row(body.Details.Rows, "Data").Cell2.Text == "Runtime")
		doubleClick(row(results, "Closure"))
		flushTasks()
		assert(row(results, "1") and row(results, "1").Cell2.Text:find("DecompiledRuntime"))
		assert(row(body.Details.Rows, "Environment"))
		toolbar.Find.Activated:Fire()
		flushTasks()
		assert(row(results, "OnInvoke"))
		assert(row(results, "BindToRenderStep: RenderFixture"))
		tab("Closure").Activated:Fire()
		local environmentName = row(body.Details.Rows, "Environment").Cell2.Text
		row(body.Details.Rows, "Environment").Activated:Fire()
		flushTasks()
		assert(row(results, "Secret").Cell3.Text == "17")
		tab("Search").Activated:Fire()
		local beforeSourceScans = scriptScans
		local originalData = Apps.InspectorData
		local projectCalls = 0
		Apps.InspectorData = setmetatable({ Project = function(...)
			projectCalls += 1
			if projectCalls == 1 then tab("Closure").Activated:Fire() end
			return originalData.Project(...)
		end }, { __index = originalData })
		toolbar.Filters.Activated:Fire()
		command("Constants").OnClick()
		menu:Hide()
		flushTasks()
		assert(projectCalls == 1)
		Apps.InspectorData = originalData
		tab("Search").Activated:Fire()
		query("gcunique")
		for _ = 1, 20 do
			if not content.Status.Text:find("reading runtime functions", 1, true) then break end
			flushTasks()
		end
		assert(content.Status.Text:find("1 match") and row(body.Details.Rows, "Name").Cell2.Text:find("Function"))
		assert(scriptScans == beforeSourceScans + 1 and gcScans == 1)
		toolbar.Filters.Activated:Fire()
		command("Upvalues").OnClick()
		menu:Hide()
		flushTasks()
		toolbar.Filters.Activated:Fire()
		command("Constants").OnClick()
		menu:Hide()
		flushTasks()
		assert(scriptScans == beforeSourceScans + 1 and gcScans == 1,
			"switching source filters must reuse loaded runtime data")
		toolbar.SearchField.Clear.Activated:Fire()
		query("livescore")
		assert(row(results, "Environment.LiveScore").Cell2.Text == "Number")
		assert(row(body.Details.Rows, "Value").Cell2.Text == "73")
		doubleClick(row(results, "RuntimeFixture"))
		flushTasks()
		assert(row(results, "1") and row(results, "1").Cell2.Text:find("DecompiledScript"))
		tab("Search").Activated:Fire()
		tab("RuntimeFixture").Close.Activated:Fire()
		tab("Threads").Activated:Fire()
		flushTasks()
		assert(row(results, "RuntimeFixture").Cell3.Text == "Suspended")
		assert(content.Status.Text == "202 threads" and threadOwnerReads < 100,
			"thread loading must resolve only visible owners")
		query("RuntimeFixture")
		assert(content.Status.Text == "2 threads")
		toolbar.SearchField.Clear.Activated:Fire()
		local scans = threadScans
		tab("Search").Activated:Fire()
		tab("Threads").Activated:Fire()
		flushTasks()
		assert(threadScans == scans, "returning to a loaded Threads tab must reuse its index")
		doubleClick(row(results, "RuntimeFixture"))
		flushTasks()
		assert(row(body.Details.Rows, "Thread environment"))
		tab("Search").Activated:Fire()
		tab("Closure").Close.Activated:Fire()
		tab("Refs: Closure").Close.Activated:Fire()
		tab("RuntimeFixture").Close.Activated:Fire()
		tab(environmentName).Close.Activated:Fire()
		app.Hide()
		for _, key in runtimeKeys do deps.env[key] = previousRuntime[key] end
		Apps.InspectorFunctionEnvironment = previousEnvironmentReader
		game.DescendantRemoving:Fire(runtimeScript)
		game.DescendantRemoving:Fire(callbackOwner)
		callbackNodes[callbackOwner] = previousCallbackNode
		runtimeScript:Destroy()
		callbackOwner:Destroy()
		flushTasks()
		print("PASS: runtime scripts, closure values, environments and VM threads")
	end
	do
		local originalService, originalEditor = service.RunService, service.ScriptEditorService
		local closed = Instance.new("LocalScript", workspace)
		local other = Instance.new("ModuleScript", folder)
		local edited = Instance.new("Script", workspace)
		local restricted = Instance.new("ModuleScript", workspace)
		closed.Name, other.Name = "ClosedShop", "ClosedShop"
		closed.Source = "print('OldSourceOnly')"
		other.Source = "local function Other() return 'PlainSourceFallback' end"
		edited.Source = "print('ClearedInDex')"
		local blank = viewer.OpenDocument(edited, "Blank", "")
		for _, script in { closed, other, edited, restricted } do game.DescendantAdded:Fire(script) end
		flushTasks()
		local reads = {}
		local studioText = [[local storeCredit = 9
print("ShopLoaded")
local function Checkout()
	return "PaidForOrder", storeCredit
end]]
		service.RunService = setmetatable({ IsStudio = function() return true end }, { __index = originalService })
		service.ScriptEditorService = { GetEditorSource = function(_, script)
			reads[script] = (reads[script] or 0) + 1
			if script == closed then return studioText end
			error("Source unavailable")
		end }
		app.Open()
		flushTasks()
		tab("Search").Activated:Fire()
		toolbar.SearchField.Clear.Activated:Fire()
		local function filter(kind)
			toolbar.Filters.Activated:Fire()
			command(kind).OnClick()
			menu:Hide()
			flushTasks()
		end
		local count = #viewer.Documents
		assert(not reads[closed], "opening the inspector must not parse every source")
		filter("Constants")
		query("paidfororder")
		assert(row(results, "Checkout") and row(body.Details.Rows, "Data").Cell2.Text == "Source")
		assert(reads[closed] == 1 and reads[restricted] == 1 and not reads[edited])
		query("clearedindex")
		assert(body.Results.Empty.Visible)
		query("oldsourceonly")
		assert(body.Results.Empty.Visible)
		query("shoploaded")
		assert(row(results, "Top level"))
		query("plainsourcefallback")
		assert(row(results, "Other"))
		filter("Upvalues")
		query("storecredit")
		assert(row(results, "Checkout") and row(body.Details.Rows, "storeCredit").Cell2.Text == "9")
		assert(#viewer.Documents == count and viewer.ActiveDocument == blank and reads[closed] == 1)
		studioText = studioText:gsub("storeCredit", "walletBalance")
		toolbar.Refresh.Activated:Fire()
		flushTasks()
		assert(body.Results.Empty.Visible and reads[closed] == 2)
		query("walletbalance")
		doubleClick(row(results, "Checkout"))
		assert(viewer.ActiveDocument == blank and body.References.Visible)
		tab("Threads").Activated:Fire()
		app.Hide()
		app.Open()
		flushTasks()
		tab("Checkout").Activated:Fire()
		flushTasks()
		assert(body.References.Visible and row(results, "3") and reads[closed] == 3)
		toolbar.Script.Activated:Fire()
		assert(viewer.ActiveDocument.script == closed and viewer.CodeFrame.CursorY == 2)
		viewer.CloseDocument(viewer.ActiveDocument)
		viewer.CloseDocument(blank)
		tab("Checkout").Close.Activated:Fire()
		tab("Search").Activated:Fire()
		toolbar.SearchField.Clear.Activated:Fire()
		app.Hide()
		service.RunService, service.ScriptEditorService = originalService, originalEditor
		for _, script in { closed, other, edited, restricted } do
			game.DescendantRemoving:Fire(script)
			script:Destroy()
		end
		flushTasks()
		print("PASS: automatic constants and upvalues search, Studio drafts, empty buffers, caching, refresh and closed-script navigation")
	end
	viewer.SelectDocument(previous)
	viewer.CloseDocument(doc)
	methods.IsA, methods.GetAttributes, methods.GetAttributeChangedSignal = originalIsA, nil, nil
	print("PASS: existing shared threads and game data, live updates, refresh, toolbar icons and narrow docks")
	print("PASS: actual Data Inspector UI, scoped searches, drill-down, source navigation, threads, narrow docks, run results and cleanup")
end
