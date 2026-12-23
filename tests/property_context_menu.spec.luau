--!strict

do
	local originalTypeof = typeof
	typeof = function(value)
		if type(value) == "table" and rawget(value, "Kind") then return value.Kind end
		return originalTypeof(value)
	end
	local function encode(value)
		return Apps.PropertyValueCodec.ToLuau(value, Explorer.GetInstancePath)
	end
	local function decode(value)
		local expression = assert(encode(value))
		return assert(loadstring("return " .. expression))()
	end
	for _, value in { false, true, 0, 1/3, -math.huge, "", 'A "quote"\\and\nnew line\t\0002', "café" } do
		assert(decode(value) == value, "Luau clipboard text must preserve the original value")
	end
	assert(encode(nil) == "nil" and encode({}) == nil)
	local vec = decode({ Kind = "Vector3", X = 0.125, Y = -3, Z = 4 })
	assert(vec.X == 0.125 and vec.Y == -3 and vec.Z == 4)
	local size = UDim2.new(0.5, 22, 1, -3)
	size.Kind = "UDim2"
	assert(decode(size) == size)
	local frame = { Kind = "CFrame", GetComponents = function() return 4, 5, 6, 0, -1, 0, 1, 0, 0, 0, 0, 1 end }
	assert(encode(frame) == "CFrame.new(4, 5, 6, 0, -1, 0, 1, 0, 0, 0, 0, 1)")
	assert(encode({ Kind = "NumberSequence", Keypoints = {
		{ Time = 0, Value = 1, Envelope = 0.25 }, { Time = 1, Value = 0, Envelope = 0 },
	} }) == "NumberSequence.new({NumberSequenceKeypoint.new(0, 1, 0.25), NumberSequenceKeypoint.new(1, 0, 0)})")
	local color = Color3.fromRGB(255, 128, 0)
	color.Kind = "Color3"
	assert(encode(color) == "Color3.fromRGB(255, 128, 0)")
	assert(encode({ Kind = "Color3", R = 0.125, G = 0, B = 0 }) == "Color3.new(0.125, 0, 0)")

	local copied, menu, shown, focused, cancelled
	local env = { setclipboard = function(text) copied = text end }
	local properties = propertyApi
	properties.Window = Lib.Window.new()
	properties.CancelObjectSelection = function() cancelled = true end
	local api = table.clone(Apps)
	api.Properties = properties
	api.ContextMenu = {
		VisibilityChanged = Apps.ContextMenu.VisibilityChanged,
		CreateCompact = function()
			menu = Apps.ContextMenu.CreateCompact()
			return menu
		end,
	}
	local control = (function()
		-- PropertyContextMenu
	end)()
	control.InitDeps({ Main = Main, Apps = api, Settings = Settings, env = env })
	local context = control.Main()
	local row = { Gui = { Visible = true }, GuiElems = { ValueBox = {} } }
	local function show(name, value, kind, label, category)
		row.BoundObject = { [name] = value }
		row.BoundProperty = { Name = name, ValueType = { Name = kind, Category = category }, Tags = { ReadOnly = true } }
		row.GuiElems.ValueBox.Text = label
		context.Show(row)
		assert(menu.Shown and menu.Theme.Compact and menu.Items[1].Name == "Copy Value")
		assert(menu.Items[2].Name == "Copy Value as Luau")
	end
	local function copy(index, expected)
		copied = nil
		assert(not menu.Items[index].Disabled)
		menu.Items[index].OnClick()
		assert(copied == expected, tostring(copied))
	end
	show("Enabled", false, "bool", "")
	copy(1, "false")
	copy(2, "false")
	show("Transparency", 0.12345678, "float", "0.123")
	copy(1, "0.123")
	copy(2, "0.12345678")
	row.BoundProperty = { Name = "Position", SubName = ".X", ValueType = { Name = "float" } }
	row.BoundObject = { Position = Vector3.new(4.25, 3, 2) }
	row.GuiElems.ValueBox.Text = "4.25"
	context.Show(row)
	copy(2, "4.25")
	local attributed = Instance.new("Folder")
	attributed:SetAttribute("Caption", 'A "quote"')
	row.BoundProperty = { IsAttribute = true, AttributeName = "Caption", ValueType = { Name = "string" } }
	row.BoundObject = attributed
	context.Show(row)
	copy(1, 'A "quote"')
	copy(2, encode('A "quote"'))
	attributed:Destroy()
	show("Unknown", {}, "Unsupported", "preview")
	copy(1, "preview")
	assert(menu.Items[2].Disabled, "unsupported types cannot produce a misleading expression")
	show("Color", color, "Color3", "[255, 128, 0]")
	copy(1, "[255, 128, 0]")
	copy(2, "Color3.fromRGB(255, 128, 0)")
	local text = string.rep("a", 2100) .. "\nB"
	show("Text", text, "string", Apps.PropertyValueCell.PreviewText(text))
	copy(1, text)
	copy(2, encode(text))
	show("Parent", nil, "Instance", "", "Class")
	copy(2, "nil")
	assert(#menu.Items == 2)
	row.BoundObject = nil
	context.Show(row)
	assert(menu.Items[1].Disabled and menu.Items[2].Disabled, "no first-object fallback for conflicting values")
	local physical = { Name = "CustomPhysicalProperties", Class = "BasePart", ValueType = { Name = "PhysicalProperties" } }
	local first = { CustomPhysicalProperties = { Density = 1 } }
	local second = { CustomPhysicalProperties = { Density = 2 } }
	Explorer.Selection:SetTable({ nodes[folder], nodes[model] })
	properties.ClassLists = { BasePart = { first, second } }
	properties.Refresh = function() end
	local savedProperties = Settings.Properties
	Settings.Properties = { MaxConflictCheck = 0 }
	properties.ComputeConflicts(physical)
	Settings.Properties = savedProperties
	row.BoundProperty, row.BoundObject = physical, first
	context.Show(row)
	assert(menu.Items[1].Disabled and menu.Items[2].Disabled, "checked boxes can have different physical values")
	row.BoundProperty = { CategoryName = "Data" }
	context.Show(row)
	assert(not menu.Shown)

	local parent = Instance.new("Folder", workspace)
	parent.Name = "Menu Test"
	local target = Instance.new("Part", parent)
	target.Name = 'Door "A"'
	Explorer.SyncHistoryObject(parent)
	Explorer.SyncHistoryObject(target)
	local window, expand = Explorer.Window, Settings.Explorer.ExpandHierarchy
	local previousShow, previousFocus = window.Show, window.Focus
	window.Show = function() shown = true end
	window.Focus = function() focused = true end
	Settings.Explorer.ExpandHierarchy = false
	Explorer.Expanded[nodes[parent]] = nil
	Explorer.DoSearch("ImpossibleMenuQuery")
	show("Part0", target, "BasePart", target.Name, "Class")
	copy(1, target.Name)
	copy(2, Explorer.GetInstancePath(target, true))
	assert(menu.Items[3].Divider and menu.Items[4].Name == "Show in Explorer")
	local original = row.BoundObject
	row.BoundObject = { Part0 = workspace }
	menu.Items[4].OnClick()
	assert(original.Part0 == target and Explorer.Selection.List[1].Obj == target)
	assert(cancelled and shown and focused and not menu.Shown)
	assert(Explorer.Query == "" and Explorer.Expanded[nodes[parent]], "an explicit reveal expands the path and clears a hiding filter")
	env.setclipboard = nil
	Explorer.DoSearch("Door")
	show("Part0", target, "BasePart", target.Name, "Class")
	assert(menu.Items[1].Disabled and menu.Items[2].Disabled and not menu.Items[4].Disabled)
	menu.Items[4].OnClick()
	assert(Explorer.Query == "Door", "a search that shows the target stays active")
	Explorer.ClearSearch()
	show("Part0", target, "BasePart", target.Name, "Class")
	properties.Window.OnMinimize:Fire()
	assert(not menu.Shown)
	window.Show, window.Focus = previousShow, previousFocus
	Settings.Explorer.ExpandHierarchy = expand
	Explorer.Selection:Clear()
	parent.Parent = nil
	Explorer.SyncHistoryObject(parent)
	Explorer.CleanDeletedChildren()
	Explorer.ForceUpdate()
	typeof = originalTypeof
	print("PASS: property copies, Luau expressions, conflicts and non-mutating Explorer navigation")
end
