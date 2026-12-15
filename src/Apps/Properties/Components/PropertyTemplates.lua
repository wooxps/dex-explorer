--!strict

local Main, Lib, Settings, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	Settings = deps.Settings
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Templates = {}

	local function buttonIcon(button: TextButton, key: string): ()
		Create("ImageLabel", {
			Name = "Native",
			Parent = button,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(16, 16),
			Image = Main.GetStudioIcon(key) or "",
			ScaleType = Enum.ScaleType.Fit,
		})
	end

	function Templates.Input(): Frame
		local inputBox = Create("Frame", {
			Name = "InputBox",
			BackgroundColor3 = Settings.Theme.TextBox,
			ClipsDescendants = true,
			BorderMode = Enum.BorderMode.Inset,
			BorderColor3 = Settings.Theme.Focus,
			BorderSizePixel = 1,
			Size = UDim2.fromOffset(200, 22),
			Visible = false,
			ZIndex = 4,
		})
		Create("TextBox", {
			Parent = inputBox,
			BackgroundColor3 = Color3.fromRGB(45, 45, 45),
			BackgroundTransparency = 1,
			BorderColor3 = Color3.fromRGB(16, 132, 255),
			BorderSizePixel = 0,
			ClearTextOnFocus = false,
			Font = Enum.Font.BuilderSans,
			PlaceholderColor3 = Color3.fromRGB(178, 178, 178),
			Position = UDim2.fromOffset(3, 0),
			Size = UDim2.new(1, -6, 1, 0),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 4,
		})
		return inputBox
	end

	function Templates.Row(): TextButton
		local entry = Create("TextButton", {
			Name = "Entry",
			AutoButtonColor = false,
			BackgroundColor3 = Lib.Palette.Surface,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			BorderColor3 = Color3.fromRGB(33, 33, 33),
			Font = Enum.Font.BuilderSans,
			Position = UDim2.fromOffset(1, 1),
			Size = UDim2.fromOffset(250, 22),
			Text = "",
			TextSize = 14,
		})
		local nameFrame = Create("Frame", {
			Name = "NameFrame",
			Parent = entry,
			BackgroundColor3 = Color3.fromRGB(11, 90, 175),
			BackgroundTransparency = 1,
			BorderColor3 = Color3.fromRGB(86, 125, 188),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(20, 0),
			Size = UDim2.new(1, -40, 1, 0),
		})
		Create("TextLabel", {
			Name = "PropName",
			Parent = nameFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Font = Enum.Font.SourceSans,
			Position = UDim2.fromOffset(2, 0),
			Size = UDim2.new(1, -2, 1, 0),
			Text = "Anchored",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			TextTransparency = 0,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local expand = Create("TextButton", {
			Name = "Expand",
			Parent = nameFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Font = Enum.Font.BuilderSans,
			Position = UDim2.fromOffset(-20, 1),
			Size = UDim2.fromOffset(20, 20),
			Text = "",
			TextSize = 14,
			Visible = false,
		})
		Create("ImageLabel", {
			Name = "Icon",
			Parent = expand,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Image = "rbxassetid://5642383285",
			ImageRectOffset = Vector2.new(144, 16),
			ImageRectSize = Vector2.new(16, 16),
			Position = UDim2.fromOffset(2, 2),
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.fromOffset(16, 16),
		})
		Create("TextButton", {
			Name = "ToggleAttributes",
			Parent = nameFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSansBold,
			Position = UDim2.new(1, -85, 0, 0),
			Size = UDim2.fromOffset(85, 22),
			Text = "",
			AutoButtonColor = false,
			TextScaled = false,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			TextTransparency = 0.10000000149012,
			Visible = false,
		})
		local valueFrame = Create("Frame", {
			Name = "ValueFrame",
			Parent = entry,
			BackgroundColor3 = Color3.fromRGB(11, 90, 175),
			BackgroundTransparency = 1,
			BorderColor3 = Color3.fromRGB(86, 125, 188),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -100, 0, 0),
			Size = UDim2.new(0, 80, 1, 0),
		})
		Create("Frame", {
			Name = "Line",
			Parent = valueFrame,
			BackgroundColor3 = Lib.Palette.Header,
			BorderColor3 = Color3.fromRGB(86, 125, 188),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 0),
			ZIndex = 2,
			Size = UDim2.new(0, 1, 1, 0),
		})
		local colorButton = Create("TextButton", {
			Name = "ColorButton",
			Parent = valueFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			Size = UDim2.fromOffset(20, 22),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			Visible = false,
		})
		local colorPreview = Create("Frame", {
			Name = "ColorPreview",
			Parent = colorButton,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderColor3 = Color3.fromRGB(0, 0, 0),
			Position = UDim2.fromOffset(5, 6),
			Size = UDim2.fromOffset(10, 10),
		})
		Create("UIGradient", {
			Parent = colorPreview,
		})
		local enumArrow = Create("Frame", {
			Name = "EnumArrow",
			Parent = valueFrame,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -17, 0, 2),
			Size = UDim2.fromOffset(16, 16),
			Visible = false,
		})
		local arrowImage = Lib.PanelAsset("dropdown")
		if arrowImage then
			Create("ImageLabel", {
				Name = "Native",
				Parent = enumArrow,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(2, 2),
				Size = UDim2.fromOffset(12, 12),
				Image = arrowImage,
				ImageColor3 = Color3.fromRGB(202, 204, 215),
			})
		else
			for i = 0, 2 do
				Create("Frame", {
					Parent = enumArrow,
					BackgroundColor3 = Color3.fromRGB(220, 220, 220),
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(8 - i, 9 - i),
					Size = UDim2.fromOffset(1 + 2 * i, 1),
				})
			end
		end
		Create("TextButton", {
			Name = "ValueBox",
			Parent = valueFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Font = Enum.Font.SourceSans,
			Position = UDim2.fromOffset(4, 0),
			Size = UDim2.new(1, -8, 1, 0),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			TextTransparency = 0,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Create("TextButton", {
			Name = "RightButton",
			Parent = valueFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			Position = UDim2.new(1, -20, 0, 0),
			Size = UDim2.fromOffset(20, 22),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			Visible = false,
		})
		Create("TextButton", {
			Name = "SettingsButton",
			Parent = valueFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			Position = UDim2.new(1, -20, 0, 0),
			Size = UDim2.fromOffset(20, 22),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			Visible = false,
		})
		local soundPreview = Create("Frame", {
			Name = "SoundPreview",
			Parent = valueFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
		})
		local controlButton = Create("TextButton", {
			Name = "ControlButton",
			Parent = soundPreview,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			AutoButtonColor = false,
			Position = UDim2.fromOffset(1, 2),
			Size = UDim2.fromOffset(16, 16),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
		})
		Create("ImageLabel", {
			Name = "Icon",
			Parent = controlButton,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Image = "rbxassetid://5642383285",
			ImageRectOffset = Vector2.new(144, 16),
			ImageRectSize = Vector2.new(16, 16),
			Position = UDim2.fromOffset(0, 0),
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.fromOffset(16, 16),
		})
		local timeLine = Create("Frame", {
			Name = "TimeLine",
			Parent = soundPreview,
			BackgroundColor3 = Lib.Palette.Field,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(17, 2),
			Size = UDim2.new(1, -17, 0, 17),
		})
		local travel = Create("Frame", {
			Name = "Travel",
			Parent = timeLine,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 2,
			Position = UDim2.fromOffset(1, 2),
			Size = UDim2.new(1, -11, 0, 13),
		})
		local editAttributeButton = Create("TextButton", {
			Name = "EditAttributeButton",
			Parent = entry,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			Position = UDim2.new(1, -20, 0, 0),
			Size = UDim2.fromOffset(20, 22),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
		})
		Create("ImageLabel", {
			Name = "Icon",
			Parent = editAttributeButton,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Image = "rbxassetid://5034718180",
			ImageTransparency = 0.20000000298023,
			Position = UDim2.fromOffset(2, 3),
			Size = UDim2.fromOffset(16, 16),
		})
		Create("TextButton", {
			Name = "RowButton",
			Parent = entry,
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(60, 60, 60),
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			Size = UDim2.fromScale(1, 1),
			Text = "Add Attribute",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			TextTransparency = 0.10000000149012,
			Visible = false,
		})
		Create("Frame", {
			Name = "Slider",
			Parent = travel,
			BackgroundColor3 = Lib.Palette.Hover,
			BorderColor3 = Lib.Palette.Field,
			BorderSizePixel = 1,
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.fromOffset(9, 13),
			ZIndex = 2,
		})
		Create("UISizeConstraint", {
			Parent = entry.ValueFrame.SoundPreview,
			MaxSize = Vector2.new(101, 100),
		})
		Create("Frame", {
			Parent = entry.ValueFrame.SoundPreview.TimeLine,
			Name = "Groove",
			BackgroundColor3 = Lib.Palette.ReadOnly,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 8),
			Size = UDim2.new(1, 0, 0, 3),
		})
		Create("Frame", {
			Name = "RowDivider",
			Parent = entry,
			BackgroundColor3 = Lib.Palette.Header,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 1, -1),
			ZIndex = 3,
			Size = UDim2.new(1, 0, 0, 1),
		})
		local add = entry.NameFrame.ToggleAttributes
		for _, size in { Vector2.new(8, 2), Vector2.new(2, 8) } do
			Create("Frame", {
				Parent = add,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(size.X, size.Y),
				BorderSizePixel = 0,
				BackgroundColor3 = Settings.Theme.Text,
			})
		end
		local emptyAttributes = Create("TextLabel", {
			Name = "EmptyAttributes",
			Parent = entry,
			Visible = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(20, 0),
			Size = UDim2.new(1, -44, 1, 0),
			Text = "No Attributes have been added yet",
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Lib.StudioText(emptyAttributes)
		emptyAttributes.Font = Enum.Font.SourceSans
		emptyAttributes.TextSize = 14
		emptyAttributes.TextColor3 = Lib.Palette.ReadOnly
		local removeTag = Create("TextButton", {
			Name = "TagRemove",
			Parent = entry,
			Visible = false,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(1, -22, 0, 0),
			Size = UDim2.fromOffset(20, 22),
			Text = "×",
		})
		Lib.StudioText(removeTag)
		removeTag.TextSize = 18
		Lib.SetNativeIcon(removeTag, "nav/close")
		local gear = entry.EditAttributeButton.Icon
		local gearAsset = Main.GetStudioIcon("nav/settings")
		if gearAsset then Main.SetIcon(gear, gearAsset) end
		gear.ScaleType = Enum.ScaleType.Fit
		Lib.StudioChevron(entry.NameFrame.Expand, false, false)
		buttonIcon(entry.ValueFrame.RightButton, "explorer/options")
		buttonIcon(entry.ValueFrame.SettingsButton, "nav/settings")
		return entry
	end

	return table.freeze(Templates)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
