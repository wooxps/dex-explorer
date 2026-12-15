--!strict

local Lib, Settings, service, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Lib = deps.Lib
	Settings = deps.Settings
	service = deps.service
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local funcs = {}

	local function new()
		local newMt = setmetatable({}, {})

		newMt.OnSelect = Lib.Signal.new()
		newMt.OnCancel = Lib.Signal.new()
		newMt.OnPreview = Lib.Signal.new()

		local function buildColorPicker(): Frame
			local content = Create("Frame", {
				Name = "Content",
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Position = UDim2.fromOffset(0, 20),
				Size = UDim2.new(1, 0, 1, -20),
			})
			local basicColors = Create("Frame", {
				Name = "BasicColors",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(5, 5),
				Size = UDim2.fromOffset(180, 200),
			})
			Create("TextLabel", {
				Name = "Title",
				Parent = basicColors,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(0, -5),
				Size = UDim2.new(1, 0, 0, 26),
				Text = "Basic Colors",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local function addChannel(name: string, position: UDim2, initialText: string): ()
				local channel = Create("Frame", {
					Name = name,
					Parent = content,
					BackgroundColor3 = Color3.fromRGB(38, 38, 38),
					BorderColor3 = Color3.fromRGB(32, 32, 32),
					Position = position,
					Size = UDim2.fromOffset(52, 16),
				})
				local input = Create("TextBox", {
					Name = "Input",
					Parent = channel,
					BackgroundColor3 = Color3.fromRGB(64, 64, 64),
					BackgroundTransparency = 1,
					BorderColor3 = Color3.fromRGB(96, 96, 96),
					Font = Enum.Font.BuilderSans,
					Position = UDim2.fromOffset(2, 0),
					Size = UDim2.fromOffset(50, 16),
					Text = initialText,
					TextColor3 = Color3.fromRGB(220, 220, 220),
					TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
				local arrowFrame = Create("Frame", {
					Name = "ArrowFrame",
					Parent = input,
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(1, -16, 0, 0),
					Size = UDim2.new(0, 16, 1, 0),
				})
				local up = Create("TextButton", {
					Name = "Up",
					Parent = arrowFrame,
					AutoButtonColor = false,
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Font = Enum.Font.BuilderSans,
					Size = UDim2.new(1, 0, 0, 8),
					Text = "",
					TextSize = 14,
				})
				local arrow = Create("Frame", {
					Name = "Arrow",
					Parent = up,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(16, 8),
				})
				for step = 0, 2 do
					Create("Frame", {
						Parent = arrow,
						BackgroundColor3 = Color3.fromRGB(220, 220, 220),
						BorderSizePixel = 0,
						Position = UDim2.fromOffset(8 - step, 3 + step),
						Size = UDim2.fromOffset(1 + 2 * step, 1),
					})
				end
				local down = Create("TextButton", {
					Name = "Down",
					Parent = arrowFrame,
					AutoButtonColor = false,
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Font = Enum.Font.BuilderSans,
					Position = UDim2.fromOffset(0, 8),
					Size = UDim2.new(1, 0, 0, 8),
					Text = "",
					TextSize = 14,
				})
				local downArrow = Create("Frame", {
					Name = "Arrow",
					Parent = down,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(16, 8),
				})
				for step = 0, 2 do
					Create("Frame", {
						Parent = downArrow,
						BackgroundColor3 = Color3.fromRGB(220, 220, 220),
						BorderSizePixel = 0,
						Position = UDim2.fromOffset(8 - step, 5 - step),
						Size = UDim2.fromOffset(1 + 2 * step, 1),
					})
				end
				Create("TextLabel", {
					Name = "Title",
					Parent = channel,
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 1,
					Font = Enum.Font.BuilderSans,
					Position = UDim2.fromOffset(-40, 0),
					Size = UDim2.new(0, 34, 1, 0),
					Text = name .. ":",
					TextColor3 = Color3.fromRGB(220, 220, 220),
					TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Right,
				})
			end

			addChannel("Blue", UDim2.new(1, -63, 0, 255), "0")
			local colorSpaceFrame = Create("Frame", {
				Name = "ColorSpaceFrame",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(55, 55, 55),
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Position = UDim2.new(1, -261, 0, 4),
				Size = UDim2.fromOffset(222, 202),
			})
			local colorSpace = Create("ImageLabel", {
				Name = "ColorSpace",
				Parent = colorSpaceFrame,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderColor3 = Color3.fromRGB(96, 96, 96),
				BorderSizePixel = 0,
				Image = "rbxassetid://1072518406",
				Position = UDim2.fromOffset(1, 1),
				Size = UDim2.fromOffset(220, 200),
			})
			local scope = Create("Frame", {
				Name = "Scope",
				Parent = colorSpace,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(210, 190),
				Size = UDim2.fromOffset(20, 20),
			})
			Create("Frame", {
				Name = "Line",
				Parent = scope,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(9, 0),
				Size = UDim2.fromOffset(2, 20),
			})
			Create("Frame", {
				Name = "Line",
				Parent = scope,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 9),
				Size = UDim2.fromOffset(20, 2),
			})
			local customColors = Create("Frame", {
				Name = "CustomColors",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(5, 210),
				Size = UDim2.fromOffset(180, 90),
			})
			Create("TextLabel", {
				Name = "Title",
				Parent = customColors,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Size = UDim2.new(1, 0, 0, 20),
				Text = "Custom Colors (RC = Set)",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			addChannel("Green", UDim2.new(1, -63, 0, 233), "0")
			addChannel("Hue", UDim2.new(1, -180, 0, 211), "0")
			Create("Frame", {
				Name = "Preview",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				Position = UDim2.new(1, -260, 0, 211),
				Size = UDim2.new(0, 35, 1, -245),
			})
			addChannel("Red", UDim2.new(1, -63, 0, 211), "0")
			addChannel("Sat", UDim2.new(1, -180, 0, 233), "0")
			addChannel("Val", UDim2.new(1, -180, 0, 255), "255")
			Create("TextButton", {
				Name = "Cancel",
				Parent = content,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(60, 60, 60),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -105, 1, -28),
				Size = UDim2.fromOffset(100, 25),
				Text = "Cancel",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
			})
			Create("TextButton", {
				Name = "Ok",
				Parent = content,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(60, 60, 60),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -210, 1, -28),
				Size = UDim2.fromOffset(100, 25),
				Text = "OK",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
			})
			Create("ImageLabel", {
				Name = "ColorStrip",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				Image = "rbxassetid://1072518502",
				Position = UDim2.new(1, -30, 0, 5),
				Size = UDim2.fromOffset(13, 200),
			})
			local contentArrowFrame = Create("Frame", {
				Name = "ArrowFrame",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(80, 80, 80),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -16, 0, 1),
				Size = UDim2.fromOffset(5, 208),
			})
			local contentArrowFrameArrow = Create("Frame", {
				Name = "Arrow",
				Parent = contentArrowFrame,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(-2, -4),
				Size = UDim2.fromOffset(8, 16),
			})
			Create("Frame", {
				Parent = contentArrowFrameArrow,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(2, 8),
				Size = UDim2.fromOffset(1, 1),
			})
			Create("Frame", {
				Parent = contentArrowFrameArrow,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(3, 7),
				Size = UDim2.fromOffset(1, 3),
			})
			Create("Frame", {
				Parent = contentArrowFrameArrow,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(4, 6),
				Size = UDim2.fromOffset(1, 5),
			})
			Create("Frame", {
				Parent = contentArrowFrameArrow,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(5, 5),
				Size = UDim2.fromOffset(1, 7),
			})
			Create("Frame", {
				Parent = contentArrowFrameArrow,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(6, 4),
				Size = UDim2.fromOffset(1, 9),
			})
			return content
		end
		local guiContents = buildColorPicker()
		local window = Lib.Window.new()
		window.Resizable = false
		window.Alignable = false
		window:SetTitle("Select Color")
		window:Resize(524, 430)
		for i, v in pairs(guiContents:GetChildren()) do
			v.Parent = window.GuiElems.Content
		end
		newMt.Window = window
		newMt.Gui = window.Gui
		local pickerGui = window.Gui.Main
		local pickerTopBar = pickerGui.TopBar
		local pickerFrame = pickerGui.Content
		local colorSpace = pickerFrame.ColorSpaceFrame.ColorSpace
		local colorStrip = pickerFrame.ColorStrip
		local previewFrame = pickerFrame.Preview
		local basicColorsFrame = pickerFrame.BasicColors
		local customColorsFrame = pickerFrame.CustomColors
		local okButton = pickerFrame.Ok
		local cancelButton = pickerFrame.Cancel
		local closeButton = pickerTopBar.Close

		pickerFrame.BackgroundColor3 = Settings.Theme.Main1
		pickerTopBar.BackgroundColor3 = Color3.fromRGB(242, 242, 242)
		pickerTopBar.Title.TextColor3 = Color3.fromRGB(20, 20, 20)
		pickerTopBar.Title.Position = UDim2.fromOffset(30, 0)
		pickerTopBar.Title.TextXAlignment = Enum.TextXAlignment.Left
		pickerTopBar.Minimize.Visible = false
		pickerTopBar.Close.ImageLabel.ImageColor3 = Color3.fromRGB(20, 20, 20)
		basicColorsFrame.Position = UDim2.fromOffset(12, 8)
		basicColorsFrame.Size = UDim2.fromOffset(224, 164)
		basicColorsFrame.Title.Text = "Basic colors"
		customColorsFrame.Position = UDim2.fromOffset(12, 250)
		customColorsFrame.Size = UDim2.fromOffset(224, 68)
		customColorsFrame.Title.Text = "Custom colors"
		pickerFrame.ColorSpaceFrame.Position = UDim2.fromOffset(248, 20)
		colorStrip.Position = UDim2.fromOffset(487, 21)
		pickerFrame.ArrowFrame.Position = UDim2.fromOffset(501, 17)
		previewFrame.Position = UDim2.fromOffset(248, 244)
		previewFrame.Size = UDim2.fromOffset(58, 107)
		for i, name in ipairs({ "Hue", "Sat", "Val", "Red", "Green", "Blue" }) do
			local field = pickerFrame[name]
			field.Position = UDim2.fromOffset(i <= 3 and 363 or 462, 244 + ((i - 1) % 3) * 27)
			field.Size = UDim2.fromOffset(43, 21)
			field.BackgroundColor3 = Settings.Theme.TextBox
			field.BorderSizePixel = 0
			field.Input.Size = UDim2.new(1, -2, 1, 0)
		end
		for _, child in ipairs(pickerFrame:GetDescendants()) do
			if child:IsA("TextLabel") or child:IsA("TextBox") or child:IsA("TextButton") then
				Lib.StudioText(child)
				child.TextSize = 12
			end
		end
		local function action(name, text, x, y, w)
			local b = Create("TextButton", {
				Name = name,
				Parent = pickerFrame,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, 25),
				Text = text,
				AutoButtonColor = false,
				BorderSizePixel = 0,
				BackgroundColor3 = Settings.Theme.Button,
			})
			Lib.StudioText(b)
			b.TextSize = 12
			return b
		end
		local pickScreen = action("PickScreen", "Pick Part Color", 12, 183, 224)
		local addCustom = action("AddCustom", "Add to Custom Colors", 12, 327, 224)
		okButton.Position = UDim2.fromOffset(355, 364)
		okButton.Size = UDim2.fromOffset(75, 25)
		cancelButton.Position = UDim2.fromOffset(436, 364)
		cancelButton.Size = UDim2.fromOffset(75, 25)
		for _, b in ipairs({ okButton, cancelButton }) do
			b.BackgroundColor3 = Settings.Theme.Button
			b.BorderSizePixel = 0
		end
		local hexInput = Create("TextBox", {
			Name = "Hex",
			Parent = pickerFrame,
			Position = UDim2.fromOffset(363, 332),
			Size = UDim2.fromOffset(92, 20),
			BackgroundColor3 = Settings.Theme.TextBox,
			BorderColor3 = Settings.Theme.Outline2,
			ClearTextOnFocus = false,
			Text = "#000000",
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Lib.StudioText(hexInput)
		hexInput.TextSize = 12
		local hexLabel = Create("TextLabel", {
			Parent = pickerFrame,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(326, 332),
			Size = UDim2.fromOffset(32, 20),
			Text = "Hex:",
		})
		Lib.StudioText(hexLabel)
		hexLabel.TextSize = 12

		local colorScope = colorSpace.Scope
		local colorArrow = pickerFrame.ArrowFrame.Arrow

		local hueInput = pickerFrame.Hue.Input
		local satInput = pickerFrame.Sat.Input
		local valInput = pickerFrame.Val.Input

		local redInput = pickerFrame.Red.Input
		local greenInput = pickerFrame.Green.Input
		local blueInput = pickerFrame.Blue.Input

		local user = service.UserInputService
		local mouse = service.Players.LocalPlayer:GetMouse()

		local hue, sat, val = 0, 0, 1
		local red, green, blue = 1, 1, 1
		local chosenColor = Color3.new(0, 0, 0)

		local basicColors = {
			Color3.new(0, 0, 0),
			Color3.new(0.66666668653488, 0, 0),
			Color3.new(0, 0.33333334326744, 0),
			Color3.new(0.66666668653488, 0.33333334326744, 0),
			Color3.new(0, 0.66666668653488, 0),
			Color3.new(0.66666668653488, 0.66666668653488, 0),
			Color3.new(0, 1, 0),
			Color3.new(0.66666668653488, 1, 0),
			Color3.new(0, 0, 0.49803924560547),
			Color3.new(0.66666668653488, 0, 0.49803924560547),
			Color3.new(0, 0.33333334326744, 0.49803924560547),
			Color3.new(0.66666668653488, 0.33333334326744, 0.49803924560547),
			Color3.new(0, 0.66666668653488, 0.49803924560547),
			Color3.new(0.66666668653488, 0.66666668653488, 0.49803924560547),
			Color3.new(0, 1, 0.49803924560547),
			Color3.new(0.66666668653488, 1, 0.49803924560547),
			Color3.new(0, 0, 1),
			Color3.new(0.66666668653488, 0, 1),
			Color3.new(0, 0.33333334326744, 1),
			Color3.new(0.66666668653488, 0.33333334326744, 1),
			Color3.new(0, 0.66666668653488, 1),
			Color3.new(0.66666668653488, 0.66666668653488, 1),
			Color3.new(0, 1, 1),
			Color3.new(0.66666668653488, 1, 1),
			Color3.new(0.33333334326744, 0, 0),
			Color3.new(1, 0, 0),
			Color3.new(0.33333334326744, 0.33333334326744, 0),
			Color3.new(1, 0.33333334326744, 0),
			Color3.new(0.33333334326744, 0.66666668653488, 0),
			Color3.new(1, 0.66666668653488, 0),
			Color3.new(0.33333334326744, 1, 0),
			Color3.new(1, 1, 0),
			Color3.new(0.33333334326744, 0, 0.49803924560547),
			Color3.new(1, 0, 0.49803924560547),
			Color3.new(0.33333334326744, 0.33333334326744, 0.49803924560547),
			Color3.new(1, 0.33333334326744, 0.49803924560547),
			Color3.new(0.33333334326744, 0.66666668653488, 0.49803924560547),
			Color3.new(1, 0.66666668653488, 0.49803924560547),
			Color3.new(0.33333334326744, 1, 0.49803924560547),
			Color3.new(1, 1, 0.49803924560547),
			Color3.new(0.33333334326744, 0, 1),
			Color3.new(1, 0, 1),
			Color3.new(0.33333334326744, 0.33333334326744, 1),
			Color3.new(1, 0.33333334326744, 1),
			Color3.new(0.33333334326744, 0.66666668653488, 1),
			Color3.new(1, 0.66666668653488, 1),
			Color3.new(0.33333334326744, 1, 1),
			Color3.new(1, 1, 1),
		}
		local customColors = Lib.CustomColors or {}
		Lib.CustomColors = customColors
		local customSlots, customIndex = {}, 1

		local function updateColor(noupdate)
			red = math.clamp(red, 0, 1)
			green = math.clamp(green, 0, 1)
			blue = math.clamp(blue, 0, 1)
			local relativeX, relativeY, relativeStripY = 219 - hue * 219, 199 - sat * 199, 199 - val * 199

			if noupdate == 2 or not noupdate then
				hueInput.Text = tostring(math.ceil(359 * hue))
				satInput.Text = tostring(math.ceil(255 * sat))
				valInput.Text = tostring(math.floor(255 * val))
			end
			if noupdate == 1 or not noupdate then
				redInput.Text = tostring(math.floor(255 * red))
				greenInput.Text = tostring(math.floor(255 * green))
				blueInput.Text = tostring(math.floor(255 * blue))
			end

			chosenColor = Color3.new(red, green, blue)
			colorScope.Position = UDim2.new(0, (relativeX - 9), 0, (relativeY - 9))
			colorStrip.ImageColor3 = Color3.fromHSV(hue, sat, 1)
			colorArrow.Position = UDim2.new(0, -2, 0, (relativeStripY - 4))
			previewFrame.BackgroundColor3 = chosenColor

			hexInput.Text = "#" .. chosenColor:ToHex():upper()
			newMt.Color = chosenColor
			newMt.OnPreview:Fire(chosenColor)
		end

		local heldInput, moveEvent, endEvent, focusEvent
		local function stopInput()
			heldInput = nil
			if moveEvent then moveEvent:Disconnect() moveEvent = nil end
			if endEvent then endEvent:Disconnect() endEvent = nil end
			if focusEvent then focusEvent:Disconnect() focusEvent = nil end
		end

		local function beginInput(input, move)
			local touch = input.UserInputType == Enum.UserInputType.Touch
			if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return false end
			stopInput()
			heldInput = input
			endEvent = user.InputEnded:Connect(function(other)
				if other == input or (not touch and other.UserInputType == Enum.UserInputType.MouseButton1) then
					stopInput()
				end
			end)
			focusEvent = user.WindowFocusReleased:Connect(stopInput)
			if move then
				moveEvent = user.InputChanged:Connect(function(other)
					if touch and other == input then
						move(other.Position)
					elseif not touch and other.UserInputType == Enum.UserInputType.MouseMovement then
						move(mouse)
					end
				end)
				move(if touch then input.Position else mouse)
			end
			return true
		end

		local function colorSpaceInput(position)
			local relativeX = position.X - colorSpace.AbsolutePosition.X
			local relativeY = position.Y - colorSpace.AbsolutePosition.Y

			if relativeX < 0 then
				relativeX = 0
			elseif relativeX > 219 then
				relativeX = 219
			end
			if relativeY < 0 then
				relativeY = 0
			elseif relativeY > 199 then
				relativeY = 199
			end

			hue = (219 - relativeX) / 219
			sat = (199 - relativeY) / 199
			if val == 0 then
				val = 1
			end

			local hsvColor = Color3.fromHSV(hue, sat, val)
			red, green, blue = hsvColor.R, hsvColor.G, hsvColor.B
			updateColor()
		end

		local function colorStripInput(position)
			local relativeY = position.Y - colorStrip.AbsolutePosition.Y

			if relativeY < 0 then
				relativeY = 0
			elseif relativeY > 199 then
				relativeY = 199
			end

			val = (199 - relativeY) / 199

			local hsvColor = Color3.fromHSV(hue, sat, val)
			red, green, blue = hsvColor.R, hsvColor.G, hsvColor.B
			updateColor()
		end

		colorSpace.InputBegan:Connect(function(input)
			beginInput(input, colorSpaceInput)
		end)
		colorStrip.InputBegan:Connect(function(input)
			beginInput(input, colorStripInput)
		end)
		window.OnDeactivate:Connect(stopInput)
		window.OnMinimize:Connect(stopInput)

		local function hookButtons(frame, func)
			local function step(input, delta)
				local value = tonumber(frame.Text)
				if not value or not beginInput(input) then return end
				repeat
					value += delta
					func(value)
					task.wait(0.3)
				until heldInput ~= input
			end
			frame.ArrowFrame.Up.InputBegan:Connect(function(input)
				step(input, 1)
			end)
			frame.ArrowFrame.Down.InputBegan:Connect(function(input)
				step(input, -1)
			end)
		end

		local function updateHue(str)
			local num = tonumber(str)
			if num then
				hue = math.clamp(math.floor(num), 0, 359) / 359
				local hsvColor = Color3.fromHSV(hue, sat, val)
				red, green, blue = hsvColor.r, hsvColor.g, hsvColor.b

				hueInput.Text = tostring(hue * 359)
				updateColor(1)
			end
		end
		hueInput.FocusLost:Connect(function()
			updateHue(hueInput.Text)
		end)
		hookButtons(hueInput, updateHue)

		local function updateSat(str)
			local num = tonumber(str)
			if num then
				sat = math.clamp(math.floor(num), 0, 255) / 255
				local hsvColor = Color3.fromHSV(hue, sat, val)
				red, green, blue = hsvColor.r, hsvColor.g, hsvColor.b
				satInput.Text = tostring(sat * 255)
				updateColor(1)
			end
		end
		satInput.FocusLost:Connect(function()
			updateSat(satInput.Text)
		end)
		hookButtons(satInput, updateSat)

		local function updateVal(str)
			local num = tonumber(str)
			if num then
				val = math.clamp(math.floor(num), 0, 255) / 255
				local hsvColor = Color3.fromHSV(hue, sat, val)
				red, green, blue = hsvColor.r, hsvColor.g, hsvColor.b
				valInput.Text = tostring(val * 255)
				updateColor(1)
			end
		end
		valInput.FocusLost:Connect(function()
			updateVal(valInput.Text)
		end)
		hookButtons(valInput, updateVal)

		local function updateRed(str)
			local num = tonumber(str)
			if num then
				red = math.clamp(math.floor(num), 0, 255) / 255
				local newColor = Color3.new(red, green, blue)
				hue, sat, val = Color3.toHSV(newColor)
				redInput.Text = tostring(red * 255)
				updateColor(2)
			end
		end
		redInput.FocusLost:Connect(function()
			updateRed(redInput.Text)
		end)
		hookButtons(redInput, updateRed)

		local function updateGreen(str)
			local num = tonumber(str)
			if num then
				green = math.clamp(math.floor(num), 0, 255) / 255
				local newColor = Color3.new(red, green, blue)
				hue, sat, val = Color3.toHSV(newColor)
				greenInput.Text = tostring(green * 255)
				updateColor(2)
			end
		end
		greenInput.FocusLost:Connect(function()
			updateGreen(greenInput.Text)
		end)
		hookButtons(greenInput, updateGreen)

		local function updateBlue(str)
			local num = tonumber(str)
			if num then
				blue = math.clamp(math.floor(num), 0, 255) / 255
				local newColor = Color3.new(red, green, blue)
				hue, sat, val = Color3.toHSV(newColor)
				blueInput.Text = tostring(blue * 255)
				updateColor(2)
			end
		end
		blueInput.FocusLost:Connect(function()
			updateBlue(blueInput.Text)
		end)
		hookButtons(blueInput, updateBlue)

		local colorChoice = Instance.new("TextButton")
		colorChoice.Name = "Choice"
		colorChoice.Size = UDim2.new(0, 20, 0, 16)
		colorChoice.BorderColor3 = Color3.fromRGB(55, 55, 55)
		colorChoice.Text = ""
		colorChoice.AutoButtonColor = false

		local row = 0
		local column = 0
		for i, v in basicColors do
			local newColor = colorChoice:Clone()
			newColor.BackgroundColor3 = v
			newColor.Position = UDim2.new(0, 4 + 28 * column, 0, 28 + 24 * row)

			newColor.MouseButton1Click:Connect(function()
				red, green, blue = v.r, v.g, v.b
				local newColor = Color3.new(red, green, blue)
				hue, sat, val = Color3.toHSV(newColor)
				updateColor()
			end)

			newColor.Parent = basicColorsFrame
			column = column + 1
			if column == 8 then
				row = row + 1
				column = 0
			end
		end

		row = 0
		column = 0
		for i = 1, 16 do
			local color = customColors[i] or Color3.new(1, 1, 1)
			local newColor = colorChoice:Clone()
			newColor.BackgroundColor3 = color
			newColor.Position = UDim2.new(0, 4 + 28 * column, 0, 28 + 24 * row)

			newColor.MouseButton1Click:Connect(function()
				customIndex = i
				local curColor = customColors[i] or Color3.new(1, 1, 1)
				red, green, blue = curColor.r, curColor.g, curColor.b
				hue, sat, val = Color3.toHSV(curColor)
				updateColor()
			end)

			newColor.MouseButton2Click:Connect(function()
				customColors[i] = chosenColor
				newColor.BackgroundColor3 = chosenColor
			end)

			newColor.Parent = customColorsFrame
			customSlots[i] = newColor
			column = column + 1
			if column == 8 then
				row = row + 1
				column = 0
			end
		end

		hexInput.FocusLost:Connect(function()
			local hex = hexInput.Text:gsub("^#", "")
			if #hex == 6 and hex:match("^%x+$") then
				local color = Color3.fromRGB(
					tonumber(hex:sub(1, 2), 16),
					tonumber(hex:sub(3, 4), 16),
					tonumber(hex:sub(5, 6), 16)
				)
				red, green, blue = color.R, color.G, color.B
				hue, sat, val = color:ToHSV()
			end
			updateColor()
		end)
		addCustom.Activated:Connect(function()
			customColors[customIndex] = chosenColor
			customSlots[customIndex].BackgroundColor3 = chosenColor
			customIndex = customIndex % 16 + 1
		end)
		local picking
		pickScreen.Activated:Connect(function()
			if picking then
				picking:Disconnect()
				picking = nil
				pickScreen.Text = "Pick Part Color"
				return
			end
			pickScreen.Text = "Pick a part · Esc to cancel"
			picking = user.InputBegan:Connect(function(input)
				if
					input.KeyCode == Enum.KeyCode.Escape
					or input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then
					local target = mouse.Target
					if input.UserInputType == Enum.UserInputType.Touch then
						local camera = workspace.CurrentCamera
						if not camera then return end
						local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
						local hit = workspace:Raycast(ray.Origin, ray.Direction * 10000)
						target = hit and hit.Instance
					end
					if input.KeyCode ~= Enum.KeyCode.Escape and target and target:IsA("BasePart") then
						newMt:SetColor(target.Color)
					end
					picking:Disconnect()
					picking = nil
					pickScreen.Text = "Pick Part Color"
				end
			end)
		end)
		window.OnDeactivate:Connect(function()
			if picking then
				picking:Disconnect()
				picking = nil
			end
			pickScreen.Text = "Pick Part Color"
		end)

		okButton.MouseButton1Click:Connect(function()
			newMt.OnSelect:Fire(chosenColor)
			window:Close()
		end)
		okButton.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				okButton.BackgroundTransparency = 0.4
			end
		end)
		okButton.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				okButton.BackgroundTransparency = 0
			end
		end)

		cancelButton.MouseButton1Click:Connect(function()
			newMt.OnCancel:Fire()
			window:Close()
		end)
		cancelButton.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				cancelButton.BackgroundTransparency = 0.4
			end
		end)
		cancelButton.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				cancelButton.BackgroundTransparency = 0
			end
		end)

		updateColor()

		newMt.SetColor = function(self, color)
			red = math.clamp(color.R, 0, 1)
			green = math.clamp(color.G, 0, 1)
			blue = math.clamp(color.B, 0, 1)
			hue, sat, val = Color3.toHSV(Color3.new(red, green, blue))
			updateColor()
		end

		newMt.Show = function(self)
			self.Window:Show()
		end

		return newMt
	end

	return table.freeze({ new = new })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
