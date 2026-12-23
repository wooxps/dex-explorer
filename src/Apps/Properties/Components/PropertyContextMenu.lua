--!strict

local Main, Apps, Settings, env

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main, Apps, Settings, env = deps.Main, deps.Apps, deps.Settings, deps.env
end

------------------------------ Helpers ------------------------------

local function DisplayText(row: any, value: any): string
	local prop = row.BoundProperty
	if type(value) == "string" then return value end
	if value == nil or type(value) == "boolean" or prop.ValueType.Name == "PhysicalProperties" then
		return tostring(value)
	end
	if prop.FontRoot and prop.SubName == ".Style" then return value.Name end
	return row.GuiElems.ValueBox.Text
end

local function Copy(text: string?): ()
	if not text or type(env.setclipboard) ~= "function" then return end
	local ok, reason = pcall(env.setclipboard, text)
	if not ok then warn("[Dex Explorer] Could not copy property value: " .. tostring(reason)) end
end

local function Reveal(target: Instance): ()
	local explorer = Apps.Explorer
	local node = explorer.GetNodes()[target]
	if not node or node.Del then return end
	Apps.Properties.CancelObjectSelection()
	explorer.Window:Show()
	if explorer.Query and explorer.Query ~= "" and not explorer.IsNodeVisible(node) then
		explorer.ClearSearch()
	end
	if Settings.Explorer.ExpandHierarchy == false then explorer.MakeNodeVisible(node) end
	if explorer.SelectObject(target) then explorer.Window:Focus() end
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Context = {}
	local menu
	local display: string?
	local source: string?
	local target: Instance?

	local function Hide(): ()
		if menu.Shown then menu:Hide() end
	end

	local function Initialize(): ()
		menu = Apps.ContextMenu.CreateCompact()
		local window = Apps.Properties.Window
		Main.TrackSignal(window.OnDeactivate, Hide)
		Main.TrackSignal(window.OnMinimize, Hide)
		Main.TrackSignal(Apps.Explorer.Selection.Changed, Hide)
		Main.TrackSignal(Apps.ContextMenu.VisibilityChanged, function(): ()
			if not menu.Shown then display, source, target = nil, nil, nil end
		end)
		Main.AddCleanup(function(): () menu:Destroy() end)
	end

	function Context.Show(row: any): ()
		local prop = row.BoundProperty
		if menu then Hide() end
		if not prop or not prop.ValueType or prop.CategoryName or prop.SpecialRow
			or prop.ValueType.Name == "SoundPlayer" or not row.Gui.Visible then return end
		if not menu then Initialize() end
		menu:Clear()
		display, source, target = nil, nil, nil
		local shared, value = Apps.Properties.GetSharedValue(row)
		if shared and typeof(value) == "Instance" and value ~= game then target = value end
		if shared and type(env.setclipboard) == "function" then
			display = DisplayText(row, value)
			local ok, expression = pcall(Apps.PropertyValueCodec.ToLuau, value, Apps.Explorer.GetInstancePath)
			if ok then source = expression end
		end
		menu:Add({ Text = "Copy Value", Disabled = display == nil, OnClick = function(): () Copy(display) end })
		menu:Add({ Text = "Copy Value as Luau", Disabled = source == nil, OnClick = function(): () Copy(source) end })
		if target then
			local node = Apps.Explorer.GetNodes()[target]
			menu:AddDivider()
			menu:Add({
				Text = "Show in Explorer",
				Disabled = not node or node.Del == true,
				OnClick = function(): ()
					local object = target
					if object then Reveal(object) end
				end,
			})
		end
		menu:Show()
	end

	return table.freeze(Context)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
