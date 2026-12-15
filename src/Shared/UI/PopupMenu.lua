--!strict

local Main, Lib, Settings, service, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	Settings = deps.Settings
	service = deps.service
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local funcs = {}
	local mouse

	local function createGui(self)
		local function buildContextMenu(): ScreenGui
			local context = Create("ScreenGui", {
				Name = "Context",
				DisplayOrder = 1000000,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			})
			local main = Create("Frame", {
				Name = "Main",
				Parent = context,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(36, 36, 36),
				BorderColor3 = Color3.fromRGB(36, 36, 36),
				Position = UDim2.new(0.5, -100, 0.5, -150),
				Size = UDim2.fromOffset(200, 100),
			})
			Create("UICorner", {
				Parent = main,
				CornerRadius = UDim.new(0, 4),
			})
			local container = Create("Frame", {
				Name = "Container",
				Parent = main,
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				Position = UDim2.fromOffset(1, 1),
				Size = UDim2.new(1, -2, 1, -2),
			})
			Create("UICorner", {
				Parent = container,
				CornerRadius = UDim.new(0, 4),
			})
			local list = Create("ScrollingFrame", {
				Name = "List",
				Parent = container,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(52, 52, 52),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				CanvasSize = UDim2.fromOffset(0, 0),
				Position = UDim2.fromOffset(2, 2),
				ScrollBarImageColor3 = Color3.fromRGB(0, 0, 0),
				ScrollBarThickness = 4,
				Size = UDim2.new(1, -4, 1, -4),
				VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			})
			Create("UIListLayout", {
				Parent = list,
				SortOrder = Enum.SortOrder.LayoutOrder,
			})
			local searchFrame = Create("Frame", {
				Name = "SearchFrame",
				Parent = container,
				BackgroundColor3 = Color3.fromRGB(52, 52, 52),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 24),
				Visible = false,
			})
			local searchContainer = Create("Frame", {
				Name = "SearchContainer",
				Parent = searchFrame,
				BackgroundColor3 = Color3.fromRGB(38, 38, 38),
				BorderColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.new(1, -6, 0, 18),
			})
			Create("TextBox", {
				Name = "SearchBox",
				Parent = searchContainer,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				PlaceholderColor3 = Color3.fromRGB(100, 100, 100),
				PlaceholderText = "Search",
				Position = UDim2.fromOffset(4, 0),
				Size = UDim2.new(1, -8, 0, 18),
				Text = "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Create("UICorner", {
				Parent = searchContainer,
				CornerRadius = UDim.new(0, 2),
			})
			Create("Frame", {
				Name = "Line",
				Parent = searchFrame,
				BackgroundColor3 = Color3.fromRGB(36, 36, 36),
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 1),
			})
			local entry = Create("TextButton", {
				Name = "Entry",
				Parent = context,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(52, 52, 52),
				BackgroundTransparency = 1,
				BorderColor3 = Color3.fromRGB(86, 125, 188),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Size = UDim2.new(1, 0, 0, 22),
				Text = "",
				TextSize = 14,
				Visible = false,
			})
			Create("TextLabel", {
				Name = "EntryName",
				Parent = entry,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(24, 0),
				Size = UDim2.new(1, -24, 1, 0),
				Text = "Duplicate",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Create("TextLabel", {
				Name = "Shortcut",
				Parent = entry,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(24, 0),
				Size = UDim2.new(1, -30, 1, 0),
				Text = "Ctrl+D",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			Create("ImageLabel", {
				Name = "Icon",
				Parent = entry,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				ImageRectOffset = Vector2.new(304, 0),
				ImageRectSize = Vector2.new(16, 16),
				Position = UDim2.fromOffset(2, 3),
				ScaleType = Enum.ScaleType.Crop,
				Size = UDim2.fromOffset(16, 16),
			})
			Create("UICorner", {
				Parent = entry,
				CornerRadius = UDim.new(0, 4),
			})
			local divider = Create("Frame", {
				Name = "Divider",
				Parent = context,
				BackgroundColor3 = Color3.fromRGB(55, 55, 55),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 20),
				Size = UDim2.new(1, 0, 0, 7),
				Visible = false,
			})
			Create("Frame", {
				Name = "Line",
				Parent = divider,
				BackgroundColor3 = Color3.fromRGB(52, 52, 52),
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, 0, 0, 1),
			})
			Create("TextLabel", {
				Name = "DividerName",
				Parent = divider,
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(0, 2, 0.5, 0),
				Size = UDim2.new(1, -4, 1, 0),
				Text = "Objects",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
				TextTransparency = 0.60000002384186,
				TextXAlignment = Enum.TextXAlignment.Left,
				Visible = false,
			})
			return context
		end
		local contextGui = buildContextMenu()

		contextGui.Main.BorderSizePixel = 0
		contextGui.Main.BackgroundColor3 = Settings.Theme.Outline1
		Lib.StudioCorner(contextGui.Main, 7)
		contextGui.Main.Container.BorderSizePixel = 0
		contextGui.Main.Container.BackgroundColor3 = Settings.Theme.Menu
		Lib.StudioCorner(contextGui.Main.Container, 7)
		contextGui.Entry.Size = UDim2.new(1, 0, 0, 28)
		contextGui.Entry.Icon.Position = UDim2.fromOffset(6, 5)
		contextGui.Entry.EntryName.Position = UDim2.fromOffset(30, 0)
		contextGui.Entry.EntryName.Size = UDim2.new(1, -36, 1, 0)
		contextGui.Entry.Shortcut.TextColor3 = Settings.Theme.PlaceholderText
		contextGui.Main.Container.List.ScrollBarImageColor3 = Settings.Theme.PlaceholderText
		local search = contextGui.Main.Container.SearchFrame
		search.Size = UDim2.new(1, 0, 0, 38)
		search.BackgroundColor3 = Settings.Theme.Menu
		search.SearchContainer.Position = UDim2.fromOffset(6, 5)
		search.SearchContainer.Size = UDim2.new(1, -12, 0, 28)
		search.SearchContainer.BackgroundColor3 = Settings.Theme.TextBox
		Lib.StudioCorner(search.SearchContainer, 5)
		search.SearchContainer.SearchBox.Size = UDim2.new(1, -16, 1, 0)
		search.SearchContainer.SearchBox.Position = UDim2.fromOffset(8, 0)
		search.SearchContainer.SearchBox.PlaceholderColor3 = Settings.Theme.PlaceholderText
		search.SearchContainer.SearchBox.ClearTextOnFocus = false
		self.GuiElems.Main = contextGui.Main
		self.GuiElems.List = contextGui.Main.Container.List
		self.GuiElems.Entry = contextGui.Entry
		self.GuiElems.Divider = contextGui.Divider
		self.GuiElems.SearchFrame = contextGui.Main.Container.SearchFrame
		self.GuiElems.SearchBar = self.GuiElems.SearchFrame.SearchContainer.SearchBox
		Lib.ViewportTextBox.convert(self.GuiElems.SearchBar)

		self.GuiElems.SearchBar:GetPropertyChangedSignal("Text"):Connect(function()
			local lower, find = string.lower, string.find
			local searchText = lower(self.GuiElems.SearchBar.Text)
			local items = self.Items
			local map = self.ItemToEntryMap

			if searchText ~= "" then
				local results = {}
				local count = 1
				for i = 1, #items do
					local item = items[i]
					local entry = map[item]
					if entry then
						if not item.Divider and find(lower(item.Name), searchText, 1, true) then
							results[count] = item
							count = count + 1
						else
							entry.Visible = false
						end
					end
				end
				table.sort(results, function(a, b)
					return a.Name < b.Name
				end)
				for i = 1, #results do
					local entry = map[results[i]]
					entry.LayoutOrder = i
					entry.Visible = true
				end
			else
				for i = 1, #items do
					local entry = map[items[i]]
					if entry then
						entry.LayoutOrder = i
						entry.Visible = true
					end
				end
			end

			local toSize = self.GuiElems.List.UIListLayout.AbsoluteContentSize.Y + 6
			self.GuiElems.List.CanvasSize = UDim2.new(0, 0, 0, toSize - 6)
		end)

		return contextGui
	end

	funcs.Add = function(self, item)
		local newItem = {
			Name = item.Name or "Item",
			Icon = item.Icon or "",
			Shortcut = item.Shortcut or "",
			OnClick = item.OnClick,
			OnHover = item.OnHover,
			Disabled = item.Disabled or false,
			DisabledIcon = item.DisabledIcon or "",
			IconMap = item.IconMap,
			OnRightClick = item.OnRightClick,
		}

		newItem.DisabledIcon = newItem.Icon

		if self.QueuedDivider then
			local text = self.QueuedDividerText and #self.QueuedDividerText > 0 and self.QueuedDividerText
			self:AddDivider(text)
		end
		self.Items[#self.Items + 1] = newItem
		self.Updated = nil
	end

	funcs.AddRegistered = function(self, name, disabled)
		if not self.Registered[name] then
			error(name .. " is not registered")
		end

		if self.QueuedDivider then
			local text = self.QueuedDividerText and #self.QueuedDividerText > 0 and self.QueuedDividerText
			self:AddDivider(text)
		end
		self.Registered[name].Disabled = disabled
		self.Items[#self.Items + 1] = self.Registered[name]
		self.Updated = nil
	end

	funcs.Register = function(self, name, item)
		self.Registered[name] = {
			Name = item.Name or "Item",
			Icon = item.Icon or "",
			Shortcut = item.Shortcut or "",
			OnClick = item.OnClick,
			OnHover = item.OnHover,
			DisabledIcon = item.DisabledIcon or "",
			IconMap = item.IconMap,
			OnRightClick = item.OnRightClick,
		}
	end

	funcs.UnRegister = function(self, name)
		self.Registered[name] = nil
	end

	funcs.AddDivider = function(self, text)
		self.QueuedDivider = false
		local textWidth = text
				and service.TextService:GetTextSize(text, 14, Enum.Font.BuilderSans, Vector2.new(999999999, 20)).X
			or nil
		table.insert(self.Items, { Divider = true, Text = text, TextSize = textWidth and textWidth + 4 })
		self.Updated = nil
	end

	funcs.QueueDivider = function(self, text)
		self.QueuedDivider = true
		self.QueuedDividerText = text or ""
	end

	funcs.Clear = function(self)
		self.Items = {}
		self.Updated = nil
	end

	funcs.Refresh = function(self)
		for i, v in pairs(self.GuiElems.List:GetChildren()) do
			if not v:IsA("UIListLayout") then
				v:Destroy()
			end
		end
		local map = {}
		self.ItemToEntryMap = map

		local dividerFrame = self.GuiElems.Divider
		local contextList = self.GuiElems.List
		local entryFrame = self.GuiElems.Entry
		local items = self.Items

		for i = 1, #items do
			local item = items[i]
			if item.Divider then
				local newDivider = dividerFrame:Clone()
				newDivider.Line.BackgroundColor3 = self.Theme.DividerColor
				if item.Text then
					newDivider.Size = UDim2.new(1, 0, 0, 20)
					newDivider.Line.Position = UDim2.new(0, item.TextSize, 0.5, 0)
					newDivider.Line.Size = UDim2.new(1, -item.TextSize, 0, 1)
					newDivider.DividerName.TextColor3 = self.Theme.TextColor
					newDivider.DividerName.Text = item.Text
					newDivider.DividerName.Visible = true
				end
				newDivider.Visible = true
				map[item] = newDivider
				newDivider.Parent = contextList
			else
				local newEntry = entryFrame:Clone()
				newEntry.BackgroundColor3 = self.Theme.HighlightColor
				newEntry.EntryName.TextColor3 = self.Theme.TextColor
				newEntry.EntryName.Text = item.Name
				newEntry.Shortcut.Text = Lib.ShortcutText(item.Shortcut)
				local shortcutWidth = item.Shortcut ~= ""
						and service.TextService:GetTextSize(
							newEntry.Shortcut.Text,
							14,
							Lib.StudioFont,
							Vector2.new(1000, 26)
						).X + 16
					or 0
				newEntry.EntryName.Size = UDim2.new(1, -36 - shortcutWidth, 1, 0)
				newEntry.EntryName.TextTruncate = Enum.TextTruncate.AtEnd
				if item.Disabled then
					newEntry.EntryName.TextColor3 = Color3.new(150 / 255, 150 / 255, 150 / 255)
					newEntry.Shortcut.TextColor3 = Color3.new(150 / 255, 150 / 255, 150 / 255)
				end

				if self.Iconless then
					newEntry.EntryName.Position = UDim2.new(0, 12, 0, 0)
					newEntry.EntryName.Size = UDim2.new(1, -18, 1, 0)
					newEntry.Icon.Visible = false
				else
					local iconIndex
					if item.Disabled and item.DisabledIcon then
						iconIndex = item.DisabledIcon
					elseif item.Icon then
						iconIndex = item.Icon
					end

					if item.IconMap then
						if type(iconIndex) == "number" then
							item.IconMap:Display(newEntry.Icon, iconIndex)
						elseif type(iconIndex) == "string" then
							item.IconMap:DisplayByKey(newEntry.Icon, iconIndex)
						end
					elseif type(iconIndex) == "string" or type(iconIndex) == "table" then
						Main.SetIcon(newEntry.Icon, iconIndex)
					end
				end

				if not item.Disabled then
					if item.OnClick then
						newEntry.MouseButton1Click:Connect(function()
							item.OnClick(item.Name)
							if not item.NoHide then
								self:Hide()
							end
						end)
					end

					if item.OnRightClick then
						newEntry.MouseButton2Click:Connect(function()
							item.OnRightClick(item.Name)
							if not item.NoHide then
								self:Hide()
							end
						end)
					end
				end

				newEntry.InputBegan:Connect(function(input)
					if
						input.UserInputType == Enum.UserInputType.MouseMovement
						or input.UserInputType == Enum.UserInputType.Touch
					then
						newEntry.BackgroundTransparency = 0
					end
				end)

				newEntry.InputEnded:Connect(function(input)
					if
						input.UserInputType == Enum.UserInputType.MouseMovement
						or input.UserInputType == Enum.UserInputType.Touch
					then
						newEntry.BackgroundTransparency = 1
					end
				end)

				newEntry.Visible = true
				map[item] = newEntry
				newEntry.Parent = contextList
			end
		end
		self.Updated = true
	end

	funcs.Show = function(self, x, y)
		if self.OpenTween then
			self.OpenTween:Cancel()
		end
		local elems = self.GuiElems
		elems.SearchFrame.Visible = self.SearchEnabled
		elems.List.Position = UDim2.new(0, 2, 0, 2 + (self.SearchEnabled and 38 or 0))
		elems.List.Size = UDim2.new(1, -4, 1, -4 - (self.SearchEnabled and 38 or 0))
		if self.SearchEnabled and self.ClearSearchOnShow then
			elems.SearchBar.Text = ""
		end
		self.GuiElems.List.CanvasPosition = Vector2.new(0, 0)

		if not self.Updated then
			self:Refresh()
		end

		local x, y = x or mouse.X, y or mouse.Y
		local maxX, maxY = mouse.ViewSizeX, mouse.ViewSizeY

		if x + self.Width > maxX then
			x = self.ReverseX and x - self.Width or maxX - self.Width
		end
		elems.Main.Position = UDim2.new(0, x, 0, y)
		elems.Main.Size = UDim2.new(0, self.Width, 0, 0)
		self.Gui.DisplayOrder = Main.DisplayOrders.Menu
		Lib.ShowGui(self.Gui)

		local contentHeight = elems.List.UIListLayout.AbsoluteContentSize.Y
		local searchHeight = self.SearchEnabled and 38 or 0
		local limit = math.max(0, math.min(self.MaxHeight or maxY - 8, maxY - 8))
		local toSize = math.min(contentHeight + 6 + searchHeight, limit)
		elems.List.CanvasSize = UDim2.fromOffset(0, contentHeight)
		x = math.clamp(x, 0, math.max(0, maxX - self.Width))
		y = math.clamp(y, 0, math.max(0, maxY - 8))
		elems.Main.Position = UDim2.fromOffset(x, y)
		local goals = { Size = UDim2.fromOffset(self.Width, toSize) }
		if y + toSize > maxY then
			local bottom = y - (self.ReverseYOffset or 0)
			elems.Main.Position = UDim2.fromOffset(x, bottom)
			goals.Position = UDim2.fromOffset(x, math.max(0, bottom - toSize))
		end

		local closable
		if self.CloseEvent then
			self.CloseEvent:Disconnect()
		end
		self.CloseEvent = Main.TrackSignal(service.UserInputService.InputBegan, function(input)
			if not closable then
				return
			end

			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				local touch = input.UserInputType == Enum.UserInputType.Touch and input.Position or nil
				if not Lib.CheckMouseInGui(elems.Main, touch) then
					self:Hide()
				end
			end
		end)

		local info = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		local tween = service.TweenService:Create(elems.Main, info, goals)
		self.OpenTween = tween
		tween:Play()
		Lib.FastWait()
		if self.OpenTween ~= tween or not self.Gui.Parent then
			return
		end
		if self.SearchEnabled and self.FocusSearchOnShow then
			elems.SearchBar:CaptureFocus()
		end
		closable = true
	end

	funcs.Hide = function(self)
		if self.OpenTween then
			self.OpenTween:Cancel()
			self.OpenTween = nil
		end
		if self.CloseEvent then
			self.CloseEvent:Disconnect()
			self.CloseEvent = nil
		end
		self.Gui.Parent = nil
	end

	funcs.ApplyTheme = function(self, data)
		local theme = self.Theme
		theme.ContentColor = data.ContentColor or Settings.Theme.Menu
		theme.OutlineColor = data.OutlineColor or Settings.Theme.Menu
		theme.DividerColor = data.DividerColor or Settings.Theme.Outline2
		theme.TextColor = data.TextColor or Settings.Theme.Text
		theme.HighlightColor = data.HighlightColor or Settings.Theme.Main1

		self.GuiElems.Main.BackgroundColor3 = theme.OutlineColor
		self.GuiElems.Main.Container.BackgroundColor3 = theme.ContentColor
	end

	local mt = { __index = funcs }
	local function new()
		if not mouse then
			mouse = Main.Mouse or service.Players.LocalPlayer:GetMouse()
		end

		local obj = setmetatable({
			Width = 248,
			MaxHeight = nil,
			Iconless = false,
			SearchEnabled = false,
			ClearSearchOnShow = true,
			FocusSearchOnShow = true,
			Updated = false,
			QueuedDivider = false,
			QueuedDividerText = "",
			Items = {},
			Registered = {},
			GuiElems = {},
			Theme = {},
		}, mt)
		obj.Gui = createGui(obj)
		obj:ApplyTheme({})
		return obj
	end

	return table.freeze({ new = new })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
