--!strict

do
	local app, viewer = Apps.DataInspector, Apps.ScriptViewer
	local previous = viewer.ActiveDocument
	local doc = viewer.OpenDocument({}, "InventoryFixture", [[local coins = 25
local inventory = { Slots = { Sword = 5 }, Count = 2 }
local function ChangeBalance(amount)
	coins += amount
	return "Coins"
end
ChangeBalance(3)]])
	assert(not app.Window, "the inspector is built on demand")
	app.InspectDocument(doc)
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
	assert(row(results, "InventoryFixture") and row(results, "coins"))
	local search = toolbar.SearchField.Search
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
	local function command(name)
		for _, option in menu.Items do
			if option.Name == name then return option end
		end
		error("Missing menu item " .. name)
	end
	command("Create Signature").OnClick()
	menu:Hide()
	assert(tab("Signature") and toolbar.Find.Text == "Save Signature")
	local constant = row(results, "✓")
	constant.Activated:Fire()
	assert(constant.Cell1.Text == "")
	constant.Activated:Fire()
	toolbar.Find.Activated:Fire()
	assert(Settings.InspectorSignatures[1].Values[1] == "Coins" and row(results, "ChangeBalance"))
	toolbar.SearchField.History.Activated:Fire()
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
	assert(body.Results.Empty.Visible)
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
	viewer.SelectDocument(previous)
	viewer.CloseDocument(doc)
	print("PASS: actual Data Inspector UI, scoped searches, drill-down, source navigation, threads, narrow docks, run results and cleanup")
end
