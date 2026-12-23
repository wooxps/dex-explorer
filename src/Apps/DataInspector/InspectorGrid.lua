--!strict

local Main, Lib, Settings, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main, Lib, Settings, Create = deps.Main, deps.Lib, deps.Settings, deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local palette = Lib.Palette
	local colors = {
		Function = Color3.fromRGB(198, 142, 255), Table = Color3.fromRGB(92, 215, 243),
		Thread = Color3.fromRGB(201, 139, 254), Number = Color3.fromRGB(255, 211, 93),
		String = Color3.fromRGB(136, 219, 88), Boolean = Color3.fromRGB(136, 219, 88),
		Running = Color3.fromRGB(80, 196, 94), Suspended = Color3.fromRGB(251, 194, 62), Dead = palette.Text,
	}
	local assets = {
		Search = "bridge/search", Function = "native/editor/completion/function",
		Boolean = "class/BoolValue", Plugin = "native/plugins/manage", Run = "class/LocalScript",
		Return = "native/editor/completion/property", Expression = "native/editor/completion/keyword",
		Nil = "native/editor/completion/keyword", Game = "native/asset-manager/ExperienceFolder",
	}
	local glyphs = { Number = "#", String = "ABC" }
	local height = 21

	local function Node(class: string, parent: any, name: string, color: Color3?): any
		local object = Create(class, {
			Parent = parent, Name = name, BackgroundColor3 = color or palette.Surface,
			BackgroundTransparency = if color then 0 else 1, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
		})
		if class == "TextButton" or class == "TextLabel" or class == "TextBox" then
			Lib.StudioText(object)
			object.Text = ""
			object.TextXAlignment = Enum.TextXAlignment.Left
			object.TextTruncate = Enum.TextTruncate.AtEnd
			if class == "TextButton" then object.AutoButtonColor = false end
		end
		return object
	end

	local function Bounds(gui: any, x: number, y: number, width: number, h: number): ()
		gui.Position = UDim2.fromOffset(x, y)
		gui.Size = UDim2.fromOffset(math.max(0, width), math.max(0, h))
	end

	local function Icon(parent: any): any
		local label = Node("TextLabel", parent, "TypeIcon")
		label.TextXAlignment = Enum.TextXAlignment.Center
		local image = Node("ImageLabel", label, "Image")
		image.ScaleType = Enum.ScaleType.Fit
		local shapes = {}
		local function Shape(kind: string): any
			local frame = Node("Frame", label, kind)
			if kind == "Table" then
				for i = 0, 3 do
					Bounds(Node("Frame", frame, "Row", colors.Table), 2, 2 + i * 4, 13, 1)
					Bounds(Node("Frame", frame, "Column", colors.Table), 2 + i * 4, 2, 1, 13)
				end
			else
				for y = 3, 11, 4 do
					if kind == "Threads" then
						Bounds(Node("Frame", frame, "Bullet", palette.MenuText), 1, y, 2, 2)
						Bounds(Node("Frame", frame, "Line", palette.MenuText), 5, y, 10, 2)
					else
						Bounds(Node("Frame", frame, "Line", colors.Thread), 2, y, 12, 2)
					end
				end
			end
			shapes[kind] = frame
			return frame
		end
		local previous
		return function(kind: string?, x: number, y: number): ()
			Bounds(label, x, y, 16, 16)
			label.Visible = kind ~= nil
			if not kind or previous == kind then return end
			previous = kind
			for _, shape in shapes do shape.Visible = false end
			image.Visible, label.Text = false, ""
			if kind == "Table" or kind == "Threads" or kind == "Thread" then
				local frame = shapes[kind] or Shape(kind)
				frame.Visible = true
			elseif glyphs[kind] then
				label.Text = glyphs[kind]
				label.TextSize = if kind == "String" then 9 else 16
				label.TextColor3 = colors[kind]
			else
				local asset = Main.GetStudioIcon(assets[kind] or "class/" .. kind)
					or Main.GetStudioIcon("native/editor/completion/property")
				if asset then
					Main.SetIcon(image, asset)
					image.Visible = true
				end
			end
		end
	end

	local function New(parent: any, name: string, events: any): any
		local pane = Node("Frame", parent, name, palette.Surface)
		pane.ClipsDescendants = true
		local details = name == "Details"
		local header = Node("Frame", pane, "Header", if details then palette.Header else palette.Field)
		header.Size = UDim2.new(1, 0, 0, 23)
		local headerIcon = Icon(header)
		local titles, rules = {}, {}
		for i = 1, 3 do
			titles[i] = Node("TextLabel", header, "Column" .. i)
			titles[i].TextColor3 = palette.MenuText
			rules[i] = Node("Frame", header, "Rule", palette.Hover)
		end
		local list = Node("ScrollingFrame", pane, "Rows")
		list.Position = UDim2.fromOffset(0, 23)
		list.Size = UDim2.new(1, 0, 1, -23)
		list.CanvasSize = UDim2.fromOffset(0, 0)
		list.CanvasPosition = Vector2.new(0, 0)
		list.ScrollBarThickness = 5
		list.ScrollBarImageColor3 = Settings.Theme.PlaceholderText
		list.ScrollingDirection = Enum.ScrollingDirection.Y
		local empty = Node("TextLabel", pane, "Empty")
		empty.Position = UDim2.fromOffset(12, 26)
		empty.Size = UDim2.new(1, -24, 1, -30)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		empty.TextTruncate = Enum.TextTruncate.None
		empty.TextWrapped = true
		empty.TextColor3 = palette.Text
		local grid: any = { Pane = pane, List = list, Header = header, Items = {}, Columns = {}, Slots = {} }
		local selected, previousStart, previousWidth, previousHeight
		local clickItem, clickTime = nil, 0

		local function Paint(slot: any): ()
			local row = slot.Item
			local active = row and selected ~= nil and row.Key == selected
			local band = row and (row.Section or row.Current)
			local fill = if active then Settings.Theme.ListSelection elseif slot.Hover then palette.Hover
				elseif band then palette.Header else palette.Surface
			slot.Button.BackgroundColor3 = fill
			for i, cell in slot.Cells do
				cell.TextColor3 = if active then Settings.Theme.SelectedText or Color3.new(1, 1, 1)
					elseif i == 1 or band then palette.MenuText else palette.Text
			end
		end
		local function Slot(): any
			local button = Node("TextButton", list, "Row", palette.Surface)
			button.ClipsDescendants = true
			if name == "Results" then Lib.StudioCorner(button, 5) end
			local slot: any = { Button = button, Cells = {}, Icon = Icon(button) }
			local arrow = Node("TextButton", button, "Expand")
			arrow.TextXAlignment = Enum.TextXAlignment.Center
			slot.Arrow = arrow
			slot.Dot = Node("Frame", button, "State", palette.Text)
			slot.Checkbox = Node("ImageLabel", button, "Checkbox")
			slot.Checkbox.ScaleType = Enum.ScaleType.Fit
			Lib.StudioCorner(slot.Dot, 5)
			slot.Rule = Node("Frame", button, "Rule", palette.Outline)
			slot.Line = Node("Frame", button, "Line", palette.Header)
			slot.Guide = Node("Frame", button, "Indent", palette.Outline)
			slot.Branch = Node("Frame", button, "Branch", palette.Outline)
			for i = 1, 3 do
				slot.Cells[i] = Node("TextLabel", button, "Cell" .. i)
			end
			button.MouseEnter:Connect(function() slot.Hover = true Paint(slot) end)
			button.MouseLeave:Connect(function() slot.Hover = false Paint(slot) end)
			arrow.Activated:Connect(function()
				if slot.Item then events.Toggle(slot.Item) end
			end)
			button.Activated:Connect(function()
				local item = slot.Item
				if not item then return end
				if item.Section then events.Toggle(item) return end
				local now = os.clock()
				local target = if grid.Format then item.Item or item else item
				local double = clickItem == target and now - clickTime < 0.4
				clickItem, clickTime = if double then nil else target, now
				events.Select(item, double, name)
			end)
			button.MouseButton2Click:Connect(function()
				if slot.Item then events.Context(slot.Item, name) end
			end)
			return slot
		end
		local function RowAt(index: number): any
			local item = grid.Items[index]
			return if item and grid.Format then grid.Format(item) else item
		end
		local function Render(force: boolean?): ()
			local margin = if name == "Results" then 4 else 0
			local width = math.max(0, math.floor(pane.AbsoluteSize.X) - 5 - margin * 2)
			local h = list.AbsoluteSize.Y
			local start = math.max(1, math.floor(list.CanvasPosition.Y / height) + 1)
			if not force and start == previousStart and width == previousWidth and h == previousHeight then return end
			previousStart, previousWidth, previousHeight = start, width, h
			local columns = grid.Columns
			local narrow = width < 310 and columns[3] ~= nil
			local x = { 0, width, width, width }
			if narrow then
				x[2] = math.floor(width * (if columns[3][1] == "State" then 0.51 else 0.59))
				x[3] = x[2]
			else
				for i = 2, #columns do x[i] = math.floor(columns[i][2] * width) end
			end
			for i = 1, 3 do
				local col = columns[i]
				local visible = col ~= nil and (not narrow or i ~= 2)
				titles[i].Visible = visible and (not details or i == 1)
				rules[i].Visible = visible and i > 1 and not details
				if col then
					local pad = if i == 1 and grid.HeaderIcon then 28 else 8
					Bounds(titles[i], margin + x[i] + pad, 0, (if details then width - 26 else x[i+1]) - x[i] - pad - 4, 23)
					Bounds(rules[i], margin + x[i], 0, 1, 23)
					titles[i].Text = col[1]
				end
			end
			headerIcon(grid.HeaderIcon, 6, 3)
			local count = math.min(math.ceil(h / height) + 1, #grid.Items - start + 1)
			local following = RowAt(start)
			for i = 1, math.max(count, #grid.Slots) do
				local index = start + i - 1
				local item = if i <= count then following else nil
				local slot = grid.Slots[i] or Slot()
				grid.Slots[i], slot.Item = slot, item
				slot.Button.Visible = item ~= nil
				if not item then slot.Hover = false continue end
				Bounds(slot.Button, margin, (index - 1) * height, width, height)
				local inset = math.min((item.Depth or 0) * 16, math.max(0, x[2] - 80))
				slot.Guide.Visible = inset > 0
				slot.Branch.Visible = inset > 0
				following = RowAt(index + 1)
				local continues = inset > 0 and following and (following.Depth or 0) >= item.Depth
				Bounds(slot.Guide, inset - 5, 0, 1, if continues then height else 11)
				Bounds(slot.Branch, inset - 5, 10, 7, 1)
				slot.Arrow.Visible = item.Expanded ~= nil
				if item.Expanded ~= nil then
					Bounds(slot.Arrow, inset + 2, 0, 17, height)
					local icon = Lib.StudioChevron(slot.Arrow, item.Expanded, false, item.Section)
					slot.Arrow.Text = if icon then "" elseif item.Expanded then "-" else "+"
				end
				local pad = inset + (if item.Expanded ~= nil or (item.Tree and not narrow) then 20 elseif item.Field then 22 else 7)
				slot.Icon(item.Icon, pad, 2)
				if item.Icon then pad += 20 end
				local checkbox
				if item.Checked ~= nil then
					checkbox = Main.GetStudioIcon(if item.Checked then "prop/checkbox_on" else "prop/checkbox_off")
				end
				slot.Checkbox.Visible = checkbox ~= nil
				if checkbox then
					Main.SetIcon(slot.Checkbox, checkbox)
					Bounds(slot.Checkbox, (if item.Field then x[2] else 0) + 6, 2, 16, 16)
				end
				slot.Dot.Visible = item.State ~= nil
				if item.State then
					slot.Dot.BackgroundColor3 = colors[item.State] or palette.Text
					Bounds(slot.Dot, x[3] + 7, 7, 7, 7)
				end
				slot.Rule.Visible = item.Field == true
				slot.Line.Visible = item.Field == true or item.Section == true
				Bounds(slot.Rule, x[2], 0, 1, height)
				local startLine = if item.Field then 22 else 0
				Bounds(slot.Line, startLine, height - 1, width - startLine, 1)
				for j, cell in slot.Cells do
					local text = if columns[j] and (not narrow or j ~= 2) then item[j] else nil
					cell.Visible = text ~= nil and not (checkbox and j == (if item.Field then 2 else 1))
					if text == nil then continue end
					local left = x[j] + (if j == 1 then pad elseif j == 3 and item.State then 20 else 8)
					Bounds(cell, left, 0, (if item.Section then width else x[j+1]) - left - 4, height)
					cell.Font = if item.Code then Enum.Font.Code else Lib.StudioFont
					cell.RichText = item.Code and j == 2 and item.Rich == true or false
					cell.Text = text
				end
				Paint(slot)
			end
			if name == "Results" and events.Viewport then events.Viewport() end
		end
		function grid.Redraw(): ()
			Render(true)
		end
		function grid.Set(columns: any, items: any, message: string, key: any?, icon: string?, format: any?): ()
			clickItem = nil
			grid.Format = format
			grid.Columns, grid.Items, grid.HeaderIcon, selected = columns, items, icon, key
			empty.Visible, empty.Text = #items == 0, message
			list.CanvasSize = UDim2.fromOffset(0, #items * height)
			local limit = math.max(0, #items * height - list.AbsoluteSize.Y)
			if list.CanvasPosition.Y > limit then list.CanvasPosition = Vector2.new(0, limit) end
			Render(true)
		end
		function grid.Select(key: any): ()
			selected = key
			for _, slot in grid.Slots do Paint(slot) end
		end
		function grid.Scroll(y: number): ()
			local limit = math.max(0, #grid.Items * height - list.AbsoluteSize.Y)
			list.CanvasPosition = Vector2.new(0, math.clamp(y, 0, limit))
			Render(true)
		end
		list:GetPropertyChangedSignal("CanvasPosition"):Connect(function() Render(false) end)
		list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Render(false) end)
		return grid
	end

	return table.freeze({ New = New, Node = Node, Bounds = Bounds, Icon = Icon })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
