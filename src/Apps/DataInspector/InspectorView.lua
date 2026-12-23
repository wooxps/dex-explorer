--!strict

local Main, Apps, Lib, Settings, service

local function InitDeps(deps: any): ()
	Main, Apps, Lib, Settings, service = deps.Main, deps.Apps, deps.Lib, deps.Settings, deps.service
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local grid, palette = Apps.InspectorGrid, Lib.Palette
	local Node, Bounds = grid.Node, grid.Bounds

	local function New(events: any): any
		local window = Lib.Window.new()
		window:SetTitle("Data Inspector")
		window.MinX, window.MinY = 300, 215
		window:Resize(796, 534)
		window:SetResizeHandleStyle("Dock")
		local skin = Apps.StudioEditorSkin
		local content = window.GuiElems.Content
		content.BackgroundColor3 = palette.Surface
		local strip = Node("ScrollingFrame", content, "InspectorTabs", skin.Inactive)
		strip.Size = UDim2.new(1, 0, 0, skin.TabHeight)
		strip.ScrollBarThickness = 2
		strip.ScrollBarImageColor3 = Settings.Theme.PlaceholderText
		strip.ScrollingDirection = Enum.ScrollingDirection.X
		strip.CanvasPosition = Vector2.new(0, 0)
		strip.CanvasSize = UDim2.fromOffset(0, 0)
		local toolbar = Node("Frame", content, "Tools", skin.Chrome)
		toolbar.Position = UDim2.fromOffset(0, skin.TabHeight)
		toolbar.Size = UDim2.new(1, 0, 0, 35)
		local body = Node("Frame", content, "InspectorBody", skin.Border)
		body.Position = UDim2.fromOffset(0, skin.TabHeight + 35)
		body.Size = UDim2.new(1, 0, 1, -skin.TabHeight - 35 - skin.FooterHeight)
		local status = Node("TextLabel", content, "Status", skin.Chrome)
		status.Position = UDim2.new(0, 0, 1, -skin.FooterHeight)
		status.Size = UDim2.new(1, 0, 0, skin.FooterHeight)
		local padding = Instance.new("UIPadding", status)
		padding.PaddingLeft = UDim.new(0, 8)
		local left = grid.New(body, "Results", events)
		local details = grid.New(body, "Details", events)
		local refs = grid.New(body, "References", events)
		local view: any = { Window = window, Left = left, Right = details, Refs = refs, Status = status }
		local tabButtons, buttons = {}, {}
		local active, split, compact, detailMode, updating
		local fraction = 0.57
		local divider = Node("TextButton", body, "Splitter")
		divider.ZIndex = 6
		local drag
		local function Button(parent: any, name: string, text: string, tooltip: string, icon: string?): any
			local button = Node("TextButton", parent, name)
			local plain = parent ~= toolbar
			button.Text, button.TextXAlignment = text, Enum.TextXAlignment.Center
			if not plain then
				button.BackgroundColor3 = palette.Outline
				button.BackgroundTransparency = 0
				Lib.StudioCorner(button, 3)
			end
			if icon then Lib.SetNativeIcon(button, icon, 16) end
			Lib.StudioTooltip(button, tooltip)
			button.MouseEnter:Connect(function()
				button.BackgroundTransparency = 0
				button.BackgroundColor3 = palette.Hover
			end)
			button.MouseLeave:Connect(function()
				button.BackgroundTransparency = if plain then 1 else 0
				button.BackgroundColor3 = palette.Outline
			end)
			button.Activated:Connect(function()
				if name == "DetailsToggle" then
					detailMode = not detailMode
					view.Layout()
				else
					events.Action(name, button)
				end
			end)
			buttons[name] = button
			return button
		end
		local field = Node("Frame", toolbar, "SearchField", Settings.Theme.TextBox)
		Lib.StudioCorner(field, 4)
		local input = Node("TextBox", field, "Search")
		input.ClearTextOnFocus = false
		input.PlaceholderColor3 = Settings.Theme.PlaceholderText
		input.Position = UDim2.fromOffset(6, 0)
		input.Size = UDim2.new(1, -54, 1, 0)
		local hint = Node("TextLabel", field, "Completion")
		hint.TextColor3 = Settings.Theme.PlaceholderText
		local completion, accepted, acceptedAt = nil, nil, 0
		local function DrawHint(): ()
			local width = math.ceil(input.TextBounds.X)
			hint.Visible = completion ~= nil and service.UserInputService:GetFocusedTextBox() == input
				and input.CursorPosition == #input.Text + 1 and input.SelectionStart < 1 and width < input.AbsoluteSize.X
			if hint.Visible then
				hint.Text = completion:sub(#input.Text + 1)
				Bounds(hint, 6 + width, 0, input.AbsoluteSize.X - width, 23)
			end
		end
		function view.Suggest(value: string?): ()
			completion = value
			DrawHint()
		end
		input:GetPropertyChangedSignal("TextBounds"):Connect(DrawHint)
		input:GetPropertyChangedSignal("CursorPosition"):Connect(DrawHint)
		input:GetPropertyChangedSignal("SelectionStart"):Connect(DrawHint)
		input.Focused:Connect(DrawHint)
		Main.TrackSignal(service.UserInputService.InputBegan, function(key: InputObject)
			if key.KeyCode ~= Enum.KeyCode.Tab or not hint.Visible or not completion
				or service.UserInputService:GetFocusedTextBox() ~= input then return end
			accepted, acceptedAt = completion, os.clock()
			input.Text = accepted
			input.CursorPosition, input.SelectionStart = #accepted + 1, -1
		end)
		local clear = Button(field, "Clear", "×", "Clear search", "explorer/clear")
		clear.Position, clear.Size = UDim2.new(1, -46, 0, 0), UDim2.fromOffset(22, 23)
		local history = Button(field, "History", "↶", "Recent searches and saved signatures", "explorer/history")
		history.Position, history.Size = UDim2.new(1, -24, 0, 0), UDim2.fromOffset(23, 23)
		input:GetPropertyChangedSignal("Text"):Connect(function()
			if not updating and accepted and os.clock() - acceptedAt < 0.25
				and (input.Text == accepted .. "\t" or input.Text == accepted .. "    ") then
				input.Text = accepted
				input.CursorPosition, input.SelectionStart = #accepted + 1, -1
				return
			end
			if completion and service.UserInputService:IsKeyDown(Enum.KeyCode.Tab)
				and (input.Text:sub(-1) == "\t" or input.Text:sub(-4) == "    ") then
				input.Text = completion
				input.CursorPosition, input.SelectionStart = #input.Text + 1, -1
			end
			view.Suggest(nil)
			clear.Visible = input.Text ~= ""
			if not updating and active and field.Visible then events.Search(input.Text) end
		end)
		input.FocusLost:Connect(function(enter: boolean)
			hint.Visible = false
			if enter then events.Remember(input.Text) end
		end)
		local path = Node("TextLabel", toolbar, "Path", palette.Surface)
		local filter = Button(toolbar, "Filters", "Filters  ▾", "Filter results")
		Button(toolbar, "Refresh", "↻", "Refresh data", "native/references/refresh")
		Button(toolbar, "Back", "←", "Go back")
		Button(toolbar, "Forward", "→", "Go forward")
		Button(toolbar, "Script", "Open Script", "Open in Script Editor")
		Button(toolbar, "Find", "Find References", "Find references")
		Button(toolbar, "DetailsToggle", "Details", "Switch between results and details")
		local more = Button(details.Header, "Options", "…", "More actions", "explorer/options")
		more.Position, more.Size = UDim2.new(1, -26, 0, 0), UDim2.fromOffset(24, 23)
		local function Place(name: string, x: number, width: number): ()
			local button = buttons[name]
			button.Visible = true
			Bounds(button, x, 6, width, 23)
		end
		function view.Layout(): ()
			if not active then return end
			local w, h = math.floor(body.AbsoluteSize.X), math.floor(body.AbsoluteSize.Y)
			compact = w < 550
			local search = active.Mode == "Search" or active.Mode == "Threads"
			buttons.Find.Text = if active.Mode == "Signature" then "Save Signature" else "Find References"
			for _, button in buttons do
				if button.Parent == toolbar then button.Visible = false end
			end
			local edge = w - 6
			if compact then
				buttons.DetailsToggle.Text = if detailMode then "List" else "Details"
				Place("DetailsToggle", edge - 49, 49)
				edge -= 54
			end
			field.Visible, path.Visible = search, not search
			if search then
				Place("Refresh", edge - 26, 26)
				local size = if compact then 73 else 96
				Place("Filters", edge - 31 - size, size)
				Bounds(field, 6, 6, edge - 42 - size, 23)
			else
				Place("Back", 5, 26)
				Place("Forward", 35, 26)
				if compact and active.Mode == "Signature" then
					Place("Find", edge - 102, 102)
					edge -= 107
				elseif not compact then
					Place("Find", edge - 110, 110)
					edge -= 115
					if active.Source then
						Place("Script", edge - 88, 88)
						edge -= 93
					else
						Place("Refresh", edge - 26, 26)
						edge -= 31
					end
				end
				Bounds(path, 66, 6, edge - 66, 23)
			end
			local leftWidth = if compact then w else math.clamp(math.floor(w * fraction), 255, w - 239)
			local detailX = if compact then 0 else leftWidth + 2
			local top = if split then math.floor(h * 0.56) else h
			left.Pane.Visible = not compact or not detailMode
			details.Pane.Visible = not compact or detailMode == true
			refs.Pane.Visible = split and left.Pane.Visible or false
			divider.Visible = not compact
			Bounds(divider, leftWidth - 2, 0, 6, h)
			Bounds(left.Pane, 0, 0, leftWidth, top)
			Bounds(refs.Pane, 0, top + 2, leftWidth, h - top - 2)
			Bounds(details.Pane, detailX, 0, w - detailX, h)
		end
		divider.InputBegan:Connect(function(inputObject: InputObject)
			local kind = inputObject.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then drag = inputObject end
		end)
		Main.TrackSignal(service.UserInputService.InputChanged, function(motion: InputObject)
			if not drag or compact or body.AbsoluteSize.X < 1 then return end
			if motion == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1
				and motion.UserInputType == Enum.UserInputType.MouseMovement) then
				fraction = math.clamp((motion.Position.X - body.AbsolutePosition.X) / body.AbsoluteSize.X, 0.15, 0.85)
				view.Layout()
			end
		end)
		Main.TrackSignal(service.UserInputService.InputEnded, function(released: InputObject)
			if released == drag then drag = nil end
		end)
		body:GetPropertyChangedSignal("AbsoluteSize"):Connect(view.Layout)
		local function TabButton(): any
			local button = Node("TextButton", strip, "Tab", skin.Inactive)
			local label = Node("TextLabel", button, "Title")
			local close = Node("TextButton", button, "Close")
			close.Text, close.TextXAlignment = "×", Enum.TextXAlignment.Center
			Lib.SetNativeIcon(close, "native/editor/close", 12)
			Lib.PanelButtonHover(close)
			local line = Node("Frame", button, "Divider", skin.Border)
			line.Size = UDim2.new(0, 1, 1, -2)
			line.Position = UDim2.new(1, -1, 0, 1)
			local slot: any = { Button = button, Label = label, Close = close, Icon = grid.Icon(button) }
			button.Activated:Connect(function() events.Activate(slot.Tab) end)
			close.Activated:Connect(function() events.Close(slot.Tab) end)
			button.MouseEnter:Connect(function() button.BackgroundColor3 = palette.Hover end)
			button.MouseLeave:Connect(function()
				button.BackgroundColor3 = if active == slot.Tab then palette.Hover else skin.Inactive
			end)
			return slot
		end
		function view.Tabs(tabs: any, current: any): ()
			local changed = current ~= active
			active = current
			if changed then detailMode = false end
			local x, first, last = 0, 0, 0
			for i, tab in tabs do
				local slot = tabButtons[i] or TabButton()
				tabButtons[i], slot.Tab = slot, tab
				local width = math.min(142, service.TextService:GetTextSize(tab.Name, 13, Lib.StudioFont,
					Vector2.new(2048, 22)).X + 39 + (if tab.Fixed then 0 else 19))
				Bounds(slot.Button, x, 1, width, skin.TabHeight - 1)
				slot.Button.Visible = true
				slot.Button.BackgroundColor3 = if tab == current then palette.Hover else skin.Inactive
				slot.Icon(tab.Icon, 7, 4)
				slot.Label.Text = tab.Name
				Bounds(slot.Label, 27, 0, width - (if tab.Fixed then 30 else 48), skin.TabHeight - 1)
				Bounds(slot.Close, width - 21, 3, 18, 18)
				slot.Close.Visible = not tab.Fixed
				if tab == current then first, last = x, x + width end
				x += width
			end
			for i = #tabs + 1, #tabButtons do
				tabButtons[i].Button.Visible, tabButtons[i].Tab = false, nil
			end
			strip.CanvasSize = UDim2.fromOffset(x, 0)
			strip.CanvasPosition = Vector2.new(math.clamp(strip.CanvasPosition.X,
				math.clamp(last - strip.AbsoluteSize.X, 0, first), first), 0)
		end
		function view.Tools(tab: any, hasSource: boolean, breadcrumb: string): ()
			split = hasSource
			updating = true
			view.Suggest(nil)
			if input.Text ~= tab.Query then input.Text = tab.Query end
			input.PlaceholderText = tab.SignatureName or tab.ScopeName or (if tab.Mode == "Threads" then "Search threads" else "Search data")
			clear.Visible = tab.Query ~= "" or tab.Scope ~= nil or tab.Signature ~= nil or tab.Filter ~= "All"
			updating = false
			filter.Text = (if tab.Filter ~= "All" then tab.Filter elseif tab.Mode == "Threads" then "All states" else "Filters") .. "  ▾"
			path.Text = "  " .. breadcrumb
			view.Layout()
		end
		function view.Reset(): ()
			drag, detailMode = nil, false
			view.Suggest(nil)
			left.Set({}, {}, "")
			details.Set({}, {}, "")
			refs.Set({}, {}, "")
		end
		return view
	end
	return table.freeze({ New = New })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
