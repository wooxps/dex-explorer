--!strict

local Main, Apps, Settings, service, Create

------------------------------ Types ------------------------------

type SearchOptions = {
	PixelBorder: boolean?,
	PersistentBorder: boolean?,
	BackgroundColor: Color3?,
	HoverBackgroundColor: Color3?,
	BorderColor: Color3?,
	HoverBorderColor: Color3?,
}

------------------------------ Constants ------------------------------

local Palette = table.freeze({
	Surface = Color3.fromRGB(25, 26, 31),
	Header = Color3.fromRGB(32, 34, 39),
	Field = Color3.fromRGB(40, 41, 49),
	Outline = Color3.fromRGB(43, 45, 54),
	Hover = Color3.fromRGB(53, 55, 65),
	Pressed = Color3.fromRGB(66, 68, 78),
	Text = Color3.fromRGB(188, 190, 200),
	MenuText = Color3.fromRGB(214, 216, 225),
	ReadOnly = Color3.fromRGB(73, 77, 90),
	DropdownSelection = Color3.fromRGB(19, 35, 93),
	RowSelection = Color3.fromRGB(24, 40, 98),
})

local ButtonTips = table.freeze({
	History = "Recent searches",
	Options = "Explorer options",
	Previous = "Previous match",
	Next = "Next match",
	SelectAll = "Select all matches",
	Refresh = "Refresh results",
})
local ButtonIcons = table.freeze({
	Insert = "explorer/insert",
	History = "explorer/history",
	Options = "explorer/options",
	Previous = "explorer/previous",
	Next = "explorer/next",
	SelectAll = "explorer/selectall",
	Refresh = "explorer/refresh",
	Sidebar = "sidebar/collapse",
})
local ButtonGlyphs = table.freeze({
	Insert = "+",
	History = "↶",
	Options = "•••",
	Previous = "‹",
	Next = "›",
	SelectAll = "□",
	Refresh = "↻",
	Sidebar = "‹",
})

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Apps = deps.Apps
	Settings = deps.Settings
	service = deps.service
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Lib = { Palette = Palette }
	Lib.StudioFont = Enum.Font.BuilderSans
	Lib.StudioBold = Enum.Font.BuilderSansBold
	local frameTasks, frameConnection = {}, nil
	local function stopIdleFrames(): ()
		if frameConnection and next(frameTasks) == nil then
			frameConnection:Disconnect()
			frameConnection = nil
		end
	end
	Lib.FrameTask = function(callback: (any) -> ()): any
		local item = { Version = 0 }
		function item:Cancel()
			self.Version += 1
			frameTasks[self] = nil
			self.Value = nil
			stopIdleFrames()
		end
		function item:Flush()
			if not frameTasks[self] then
				return
			end
			if Main.Alive == false then
				self:Cancel()
				return
			end
			frameTasks[self] = nil
			local value = self.Value
			self.Value = nil
			local ok, problem = pcall(callback, value)
			stopIdleFrames()
			if not ok then
				warn("[Dex Explorer] Frame update: " .. tostring(problem))
			end
		end
		function item:Push(value)
			if Main.Alive == false then
				return
			end
			self.Version += 1
			self.Value = value
			frameTasks[self] = self.Version
			if not frameConnection then
				frameConnection = service.RunService.RenderStepped:Connect(function()
					if next(frameTasks) == nil then
						stopIdleFrames()
						return
					end
					local batch = frameTasks
					frameTasks = {}
					for job, version in batch do
						if Main.Alive == false then
							job.Value = nil
							continue
						end
						if job.Version ~= version then
							continue
						end
						local value = job.Value
						job.Value = nil
						local ok, problem = pcall(job.Callback, value)
						if not ok then
							warn("[Dex Explorer] Frame update: " .. tostring(problem))
						end
					end
					stopIdleFrames()
				end)
			end
		end
		item.Callback = callback
		return item
	end
	Main.AddCleanup(function()
		for item in frameTasks do
			item.Value = nil
		end
		table.clear(frameTasks)
		stopIdleFrames()
	end)
	Lib.StudioText = function(obj: TextLabel | TextButton | TextBox): ()
		obj.Font = Lib.StudioFont
		obj.TextSize = 14
		obj.TextColor3 = Settings.Theme.Text
	end
	Lib.StudioCorner = function(obj: GuiObject, _radius: number?): ()
		local corner = obj:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", obj)
		corner.CornerRadius = UDim.new(0, _radius or 4)
	end
	Lib.StudioTooltip = function(button: GuiObject, text: string): any
		return Apps.TooltipActions.Bind(button, text)
	end
	Lib.StudioButton = function(parent: Instance, name: string, text: string, position: UDim2, _size: UDim2?): TextButton
		local button = Create("TextButton", {
			Name = name,
			Parent = parent,
			Text = text,
			Position = position,
			Size = _size or UDim2.fromOffset(26, 26),
			AutoButtonColor = false,
			BackgroundColor3 = Settings.Theme.ButtonHover,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 3,
		})
		Lib.StudioText(button)
		Lib.StudioCorner(button, 4)
		Lib.StudioIcon(button, name)
		button.MouseEnter:Connect(function()
			if not button:GetAttribute("NoHoverFill") then
				button.BackgroundTransparency = 0
			end
		end)
		button.MouseLeave:Connect(function()
			button.BackgroundTransparency = 1
		end)
		if ButtonTips[name] then
			Lib.StudioTooltip(button, ButtonTips[name])
		end
		return button
	end
	Lib.StudioIcon = function(button: TextButton, kind: string): any
		local key = ButtonIcons[kind]
		if not key then
			return
		end
		local asset = Main.GetStudioIcon and Main.GetStudioIcon(key)
		local old = button:FindFirstChild("StudioIcon")
		if old then
			old:Destroy()
		end
		if not asset then
			button.Text = ButtonGlyphs[kind] or ""
			return
		end
		button.Text = ""
		local layer = (button.ZIndex or 1) + 1
		local size = kind == "Insert" and 14 or 16
		local icon = Create("Frame", {
			Name = "StudioIcon",
			Parent = button,
			ZIndex = layer,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
		})
		Create("ImageLabel", {
			Name = "Native",
			Parent = icon,
			ZIndex = layer,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = asset,
			ScaleType = Enum.ScaleType.Fit,
		})
		return icon
	end

	Lib.SetNativeIcon = function(button: TextButton, key: string, _size: number?): ImageLabel?
		local asset = Main.GetStudioIcon and Main.GetStudioIcon(key)
		if not asset then
			return nil
		end
		local icon = button:FindFirstChild("NativeIcon")
		if not icon then
			icon = Create("ImageLabel", {
				Name = "NativeIcon",
				Parent = button,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = (button.ZIndex or 1) + 1,
				ScaleType = Enum.ScaleType.Fit,
			})
		end
		button.Text = ""
		Main.SetIcon(icon, asset)
		local size = _size or 16
		icon.Size = UDim2.fromOffset(size, size)
		return icon
	end

	Lib.SetSidebarIcon = function(button: TextButton, hidden: boolean, rightSide: boolean): ()
		local old = button:FindFirstChild("StudioIcon")
		if old then
			old:Destroy()
		end
		button.Text = ""
		local icon = button:FindFirstChild("DockChevron")
		local asset = Main.GetStudioIcon and Main.GetStudioIcon("native/sidebar/left")
		if not asset then
			if icon then
				icon.Visible = false
			end
			button.Text = (hidden ~= rightSide) and "›" or "‹"
			return
		end
		if not icon then
			icon = Create("ImageLabel", {
				Name = "DockChevron",
				Parent = button,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 16),
				Image = asset,
				ScaleType = Enum.ScaleType.Fit,
			})
		end
		icon.Visible = true
		icon.Rotation = (hidden ~= rightSide) and 180 or 0
	end

	Lib.StudioChevron = function(target: GuiObject, expanded: boolean, hovered: boolean, _category: boolean?): any
		local category = _category == true
		local legacy = target:FindFirstChild("Icon")
		local asset = Main.GetStudioIcon
			and Main.GetStudioIcon(
				if category then (if expanded then "properties/down" else "properties/right")
				else (if expanded then "explorer/expanded" else "explorer/collapsed")
			)
		local icon = target:FindFirstChild("StudioChevron")
		if not asset then
			if icon then
				icon.Visible = false
			end
			if legacy and legacy:IsA("ImageLabel") then
				legacy.Visible = true
			end
			return legacy
		end
		if legacy and legacy:IsA("ImageLabel") then
			legacy.Visible = false
		end
		if not icon then
			icon = Create("ImageLabel", {
				Name = "StudioChevron",
				Parent = target,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 16),
				ZIndex = (target.ZIndex or 1) + 1,
				ScaleType = Enum.ScaleType.Fit,
			})
		end
		icon.Visible = true
		Main.SetIcon(icon, asset)
		icon.Rotation = 0
		icon.ImageColor3 = if category and expanded and not hovered then Color3.fromRGB(46, 46, 46) else Color3.new(1, 1, 1)
		icon.ImageTransparency = if hovered then 0 elseif category then (if expanded then 0 else 0.18) else 0.08
		return icon
	end

	Lib.PanelAsset = function(name: string): any
		local theme = Settings.Theme.IconTheme == "Light" and "light" or "dark"
		return Main.GetStudioIcon("native/panel-v2/" .. name .. "-" .. theme)
	end
	Lib.PanelButtonHover = function(button: GuiButton): any
		local enabled, hovered, pressed = true, false, false
		local function paint(): ()
			button.BackgroundTransparency = enabled and (hovered or pressed) and 0 or 1
			button.BackgroundColor3 = pressed and Palette.Pressed or Palette.Hover
		end
		button.AutoButtonColor = false
		button.BorderSizePixel = 0
		local corner = button:FindFirstChildOfClass("UICorner")
		if corner then
			corner:Destroy()
		end
		button.MouseEnter:Connect(function()
			hovered = true
			paint()
		end)
		button.MouseLeave:Connect(function()
			hovered = false
			pressed = false
			paint()
		end)
		button.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				pressed = true
				paint()
			end
		end)
		button.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				pressed = false
				paint()
			end
		end)
		paint()
		return {
			Enable = function()
				enabled = true
				paint()
			end,
			Disable = function()
				enabled = false
				hovered = false
				pressed = false
				paint()
			end,
		}
	end

	Lib.StudioSearch = function(toolbar: any, placeholder: string, _reserved: number?, _options: SearchOptions?): TextBox
		local options = _options or {}
		toolbar.BackgroundColor3 = Settings.Theme.Main2
		toolbar.Size = UDim2.new(1, 0, 0, 38)
		local frame = toolbar.SearchFrame
		frame.Position = UDim2.fromOffset(6, 5)
		frame.Size = UDim2.new(1, -12 - (_reserved or 0), 0, 28)
		frame.BackgroundColor3 = Settings.Theme.TextBox
		if options.PixelBorder then
			local corner = frame:FindFirstChildOfClass("UICorner")
			if corner then
				corner:Destroy()
			end
		else
			Lib.StudioCorner(frame, 6)
		end
		local stroke = frame:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", frame)
		stroke.Thickness = 1
		stroke.Color = options.BorderColor or Settings.Theme.Focus
		stroke.Enabled = options.PersistentBorder == true
		local box = frame.SearchBox
		Lib.StudioText(box)
		box.PlaceholderText = placeholder
		box.PlaceholderColor3 = Settings.Theme.PlaceholderText
		box.Position = UDim2.fromOffset(8, 0)
		box.Size = UDim2.new(1, -36, 1, 0)
		box.ClearTextOnFocus = false
		local hovered = false
		local function paintBorder(): ()
			local focused = box:IsFocused()
			local color = focused and Settings.Theme.Focus
				or (hovered and options.HoverBorderColor or options.BorderColor or Settings.Theme.Focus)
			if options.BackgroundColor then
				frame.BackgroundColor3 = hovered and options.HoverBackgroundColor or options.BackgroundColor
			end
			if options.PixelBorder then
				stroke.Enabled = false
				frame.BorderSizePixel = 1
				frame.BorderMode = Enum.BorderMode.Inset
				frame.BorderColor3 = color
			else
				stroke.Enabled = focused or options.PersistentBorder == true
				stroke.Color = color
			end
		end
		if options.PixelBorder then
			paintBorder()
		end
		box.Focused:Connect(paintBorder)
		box.FocusLost:Connect(paintBorder)
		if options.HoverBorderColor then
			frame.MouseEnter:Connect(function()
				hovered = true
				paintBorder()
			end)
			frame.MouseLeave:Connect(function()
				hovered = false
				paintBorder()
			end)
		end
		local reset = frame.Reset
		reset.Position = UDim2.new(1, -26, 0, 1)
		reset.Size = UDim2.fromOffset(24, 26)
		reset.Text = ""
		local clearIcon = reset:FindFirstChild("ImageLabel")
		if clearIcon then
			local clearAsset = Main.GetStudioIcon and Main.GetStudioIcon("explorer/clear")
			if clearAsset then
				Main.SetIcon(clearIcon, clearAsset)
			end
			clearIcon.Visible = true
			clearIcon.ImageColor3 = Color3.new(1, 1, 1)
			clearIcon.ImageTransparency = 0.15
			clearIcon.Position = UDim2.fromOffset(4, 5)
			clearIcon.Size = UDim2.fromOffset(16, 16)
			clearIcon.ScaleType = Enum.ScaleType.Fit
		end
		reset.Visible = box.Text ~= ""
		box:GetPropertyChangedSignal("Text"):Connect(function()
			reset.Visible = box.Text ~= ""
		end)
		return box
	end

	return table.freeze(Lib)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
