--!strict

local Main, Apps, Lib, Settings, service

local function InitDeps(deps: any): ()
	Main, Apps, Lib, Settings, service = deps.Main, deps.Apps, deps.Lib, deps.Settings, deps.service
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local grid, palette, theme = Apps.InspectorGrid, Lib.Palette, Settings.Theme
	local Node, Bounds = grid.Node, grid.Bounds
	local hoverInfo = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local toolbarHeight = 32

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
		local toolbar = Node("Frame", content, "Tools", palette.Header)
		toolbar.Position = UDim2.fromOffset(0, skin.TabHeight)
		toolbar.Size = UDim2.new(1, 0, 0, toolbarHeight)
		local rule = Node("Frame", toolbar, "Divider", palette.Outline)
		rule.Position, rule.Size = UDim2.new(0, 0, 1, -1), UDim2.new(1, 0, 0, 1)
		local body = Node("Frame", content, "InspectorBody", skin.Border)
		body.Position = UDim2.fromOffset(0, skin.TabHeight + toolbarHeight)
		body.Size = UDim2.new(1, 0, 1, -skin.TabHeight - toolbarHeight - skin.FooterHeight)
		local status = Node("TextLabel", content, "Status", skin.Chrome)
		status.TextSize = 13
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
		local empty = true
		local fraction = 0.57
		local divider = Node("TextButton", body, "Splitter")
		divider.ZIndex = 6
		local drag
		local function Button(parent: any, name: string, text: string, tooltip: string, icon: string?): any
			local button = Node("TextButton", parent, name)
			button.Text, button.TextXAlignment = text, Enum.TextXAlignment.Center
			if parent == toolbar then
				button.BackgroundColor3, button.BackgroundTransparency = theme.TextBox, 0
				local hover = service.TweenService:Create(button, hoverInfo, { BackgroundColor3 = theme.ButtonHover })
				local rest = service.TweenService:Create(button, hoverInfo, { BackgroundColor3 = theme.TextBox })
				button.MouseEnter:Connect(function()
					rest:Cancel()
					hover:Play()
				end)
				button.MouseLeave:Connect(function()
					hover:Cancel()
					rest:Play()
				end)
			else
				Lib.PanelButtonHover(button)
			end
			if icon then
				local image = Lib.SetNativeIcon(button, icon, 16)
				if image and (name == "Back" or name == "Forward") then image.Rotation = -90 end
			end
			Lib.StudioTooltip(button, tooltip)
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
		local field = Node("Frame", toolbar, "SearchField", palette.Surface)
		field.BorderSizePixel, field.BorderMode = 1, Enum.BorderMode.Inset
		local input = Node("TextBox", field, "Search")
		local hovered = false
		local function PaintField(): ()
			field.BorderColor3 = if service.UserInputService:GetFocusedTextBox() == input then theme.Focus
				elseif hovered then palette.Pressed else palette.Outline
		end
		field.MouseEnter:Connect(function() hovered = true PaintField() end)
		field.MouseLeave:Connect(function() hovered = false PaintField() end)
		input.Focused:Connect(PaintField)
		input.FocusLost:Connect(PaintField)
		PaintField()
		input.ClearTextOnFocus = false
		input.PlaceholderColor3 = Settings.Theme.PlaceholderText
		input.Position = UDim2.fromOffset(7, 0)
		input.Size = UDim2.new(1, -55, 1, 0)
		local hint = Node("TextLabel", field, "Completion")
		hint.TextColor3 = Settings.Theme.PlaceholderText
		local completion, accepted, acceptedAt = nil, nil, 0
		local function DrawHint(): ()
			local width = math.ceil(input.TextBounds.X)
			hint.Visible = completion ~= nil and service.UserInputService:GetFocusedTextBox() == input
				and input.CursorPosition == #input.Text + 1 and input.SelectionStart < 1 and width < input.AbsoluteSize.X
			if hint.Visible then
				hint.Text = completion:sub(#input.Text + 1)
				Bounds(hint, 7 + width, 0, input.AbsoluteSize.X - width, 22)
			end
		end
		function view.Suggest(value: string?): ()
			completion = value
			DrawHint()
		end
		input:GetPropertyChangedSignal("TextBounds"):Connect(DrawHint)
		input:GetPropertyChangedSignal("AbsoluteSize"):Connect(DrawHint)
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
		local clear = Button(field, "Clear", "x", "Clear search", "explorer/clear")
		clear.Position, clear.Size = UDim2.new(1, -46, 0, 1), UDim2.fromOffset(22, 20)
		local history = Button(field, "History", "", "Recent searches and saved signatures", "explorer/history")
		history.Position, history.Size = UDim2.new(1, -24, 0, 1), UDim2.fromOffset(23, 20)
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
		local filter = Button(toolbar, "Filters", "", "Filter results")
		local caption = Node("TextLabel", filter, "Caption")
		caption.Position, caption.Size = UDim2.fromOffset(7, 0), UDim2.new(1, -29, 1, 0)
		local arrow = Node("ImageLabel", filter, "Dropdown")
		arrow.Position, arrow.Size = UDim2.new(1, -20, 0, 3), UDim2.fromOffset(16, 16)
		local asset = Lib.PanelAsset("dropdown")
		if asset then
			Main.SetIcon(arrow, asset)
		else
			for i = 0, 3 do Bounds(Node("Frame", arrow, "Line", palette.Text), 4 + i, 6 + i, 7 - i * 2, 1) end
		end
		Button(toolbar, "Refresh", "R", "Refresh data", "native/references/refresh")
		Button(toolbar, "Back", "<", "Go back", "native/editor/previous")
		Button(toolbar, "Forward", ">", "Go forward", "native/editor/next")
		Button(toolbar, "Script", "Open Script", "Open in Script Editor")
		Button(toolbar, "Find", "Find References", "Find references")
		Button(toolbar, "DetailsToggle", "Details", "Switch between results and details")
		local more = Button(details.Header, "Options", "...", "More actions", "explorer/options")
		more.Position, more.Size = UDim2.new(1, -26, 0, 0), UDim2.fromOffset(24, 23)
		local function Place(name: string, x: number, width: number, y: number?): ()
			local button = buttons[name]
			button.Visible = true
			Bounds(button, x, y or 5, width, 22)
		end
		function view.Layout(): ()
			if not active then return end
			local w = math.floor(body.AbsoluteSize.X)
			compact = w < 550
			local search = active.Mode == "Search" or active.Mode == "Threads"
			local stacked = w < 330 and (search or active.Mode == "Signature")
			local barHeight = if stacked then toolbarHeight + 27 else toolbarHeight
			if toolbar.Size.Y.Offset ~= barHeight then
				toolbar.Size = UDim2.new(1, 0, 0, barHeight)
				body.Position = UDim2.fromOffset(0, skin.TabHeight + barHeight)
				body.Size = UDim2.new(1, 0, 1, -skin.TabHeight - barHeight - skin.FooterHeight)
			end
			local h = math.floor(body.AbsoluteSize.Y)
			local toolsY = barHeight - 27
			buttons.Find.Text = if active.Mode == "Signature" then "Save Signature" else "Find References"
			for _, button in buttons do
				if button.Parent == toolbar then button.Visible = false end
			end
			local edge = w - 5
			if compact and not empty then
				buttons.DetailsToggle.Text = if detailMode then "List" else "Details"
				Place("DetailsToggle", edge - 51, 51, toolsY)
				edge -= 56
			end
			field.Visible, path.Visible = search, not search
			if search then
				Place("Refresh", edge - 22, 22, toolsY)
				local textWidth = service.TextService:GetTextSize(caption.Text, 14, Lib.StudioFont, Vector2.new(300, 22)).X
				local size = math.max(if compact then 68 else 88, math.ceil(textWidth) + 34)
				Place("Filters", if stacked then 5 else edge - 27 - size, if stacked then edge - 32 else size, toolsY)
				Bounds(field, 5, 5, if stacked then w - 10 else edge - 37 - size, 22)
			else
				Place("Back", 5, 22)
				Place("Forward", 32, 22)
				if compact and active.Mode == "Signature" then
					Place("Find", edge - 102, 102, toolsY)
					edge -= 107
				elseif not compact then
					Place("Find", edge - 110, 110)
					edge -= 115
					if active.Source then
						Place("Script", edge - 88, 88)
						edge -= 93
					else
						Place("Refresh", edge - 22, 22)
						edge -= 27
					end
				end
				Bounds(path, 59, 5, if stacked then w - 64 else edge - 59, 22)
			end
			local single = compact or empty
			local leftWidth = if single then w else math.clamp(math.floor(w * fraction), 255, w - 239)
			local detailX = if single then 0 else leftWidth + 1
			local top = if split then math.floor(h * 0.56) else h
			left.Pane.Visible = empty or not compact or not detailMode
			details.Pane.Visible = not empty and (not compact or detailMode == true)
			refs.Pane.Visible = split and left.Pane.Visible or false
			divider.Visible = not single
			Bounds(divider, leftWidth - 2, 0, 6, h)
			Bounds(left.Pane, 0, 0, leftWidth, top)
			Bounds(refs.Pane, 0, top + 2, leftWidth, h - top - 2)
			Bounds(details.Pane, detailX, 0, w - detailX, h)
		end
		function view.Empty(value: boolean): ()
			if empty == value then return end
			empty = value
			if empty then drag, detailMode = nil, false end
			view.Layout()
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
			close.Text, close.TextXAlignment = "x", Enum.TextXAlignment.Center
			Lib.SetNativeIcon(close, "nav/close", 14)
			Lib.PanelButtonHover(close)
			local line = Node("Frame", button, "Divider", skin.Border)
			line.Size = UDim2.new(0, 1, 1, -2)
			line.Position = UDim2.new(1, -1, 0, 1)
			local slot: any = { Button = button, Label = label, Close = close, Icon = grid.Icon(button) }
			button.Activated:Connect(function() events.Activate(slot.Tab) end)
			close.Activated:Connect(function() events.Close(slot.Tab) end)
			button.MouseEnter:Connect(function() button.BackgroundColor3 = palette.Hover end)
			button.MouseLeave:Connect(function()
				button.BackgroundColor3 = if active == slot.Tab then skin.Chrome else skin.Inactive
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
				local width = math.min(170, math.ceil(service.TextService:GetTextSize(tab.Name, 14, Lib.StudioFont,
					Vector2.new(2048, 22)).X) + 42 + (if tab.Fixed then 0 else 22))
				Bounds(slot.Button, x, 0, width, skin.TabHeight)
				slot.Button.Visible = true
				slot.Button.BackgroundColor3 = if tab == current then skin.Chrome else skin.Inactive
				slot.Icon(tab.Icon, 10, 5)
				slot.Label.Text = tab.Name
				slot.Label.TextColor3 = if tab == current then palette.MenuText else skin.Text
				Bounds(slot.Label, 30, 0, width - (if tab.Fixed then 34 else 56), skin.TabHeight)
				Bounds(slot.Close, width - 25, 2, 22, 22)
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
			caption.Text = if tab.Filter ~= "All" then tab.Filter elseif tab.Mode == "Threads" then "All states" else "Filters"
			path.Text = "  " .. breadcrumb
			view.Layout()
		end
		function view.Reset(): ()
			drag, detailMode, empty = nil, false, true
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
