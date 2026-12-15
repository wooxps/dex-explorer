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
	local function new()
		local newMt = setmetatable({}, {})
		newMt.OnSelect = Lib.Signal.new()
		newMt.OnCancel = Lib.Signal.new()
		newMt.OnPreview = Lib.Signal.new()
		newMt.OnPickColor = Lib.Signal.new()

		local function buildColorSequence(): Frame
			local content = Create("Frame", {
				Name = "Content",
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Position = UDim2.fromOffset(0, 20),
				Size = UDim2.new(1, 0, 1, -20),
			})
			local colorLine = Create("Frame", {
				Name = "ColorLine",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				Position = UDim2.fromOffset(10, 5),
				Size = UDim2.new(1, -20, 0, 70),
			})
			local gradient = Create("Frame", {
				Name = "Gradient",
				Parent = colorLine,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
			})
			Create("UIGradient", {
				Parent = gradient,
			})
			Create("Frame", {
				Name = "Arrows",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(1, 73),
				Size = UDim2.new(1, -2, 0, 16),
			})
			Create("Frame", {
				Name = "Cursor",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.fromOffset(1, 80),
			})
			local time = Create("Frame", {
				Name = "Time",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(38, 38, 38),
				BorderColor3 = Color3.fromRGB(32, 32, 32),
				Position = UDim2.fromOffset(40, 95),
				Size = UDim2.fromOffset(100, 20),
			})
			Create("TextBox", {
				Name = "Input",
				Parent = time,
				BackgroundColor3 = Color3.fromRGB(64, 64, 64),
				BackgroundTransparency = 1,
				BorderColor3 = Color3.fromRGB(96, 96, 96),
				ClipsDescendants = true,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(2, 0),
				Size = UDim2.fromOffset(98, 20),
				Text = "0",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Create("TextLabel", {
				Name = "Title",
				Parent = time,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(-40, 0),
				Size = UDim2.new(0, 34, 1, 0),
				Text = "Time",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			local colorBox = Create("Frame", {
				Name = "ColorBox",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				Position = UDim2.fromOffset(220, 95),
				Size = UDim2.fromOffset(20, 20),
			})
			Create("TextLabel", {
				Name = "Title",
				Parent = colorBox,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(-40, 0),
				Size = UDim2.new(0, 34, 1, 0),
				Text = "Color",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			Create("TextButton", {
				Name = "Close",
				Parent = content,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(60, 60, 60),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -90, 0, 95),
				Size = UDim2.fromOffset(80, 20),
				Text = "Close",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
			})
			Create("TextButton", {
				Name = "Reset",
				Parent = content,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(60, 60, 60),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -180, 0, 95),
				Size = UDim2.fromOffset(80, 20),
				Text = "Reset",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
			})
			Create("TextButton", {
				Name = "Delete",
				Parent = content,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(60, 60, 60),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(280, 95),
				Size = UDim2.fromOffset(80, 20),
				Text = "Delete",
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 14,
			})
			local arrow = Create("Frame", {
				Name = "Arrow",
				Parent = content,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(16, 16),
				Visible = false,
			})
			Create("Frame", {
				Parent = arrow,
				BackgroundColor3 = Color3.fromRGB(220, 220, 220),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(8, 3),
				Size = UDim2.fromOffset(1, 2),
			})
			Create("Frame", {
				Parent = arrow,
				BackgroundColor3 = Color3.fromRGB(220, 220, 220),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(7, 5),
				Size = UDim2.fromOffset(3, 2),
			})
			Create("Frame", {
				Parent = arrow,
				BackgroundColor3 = Color3.fromRGB(220, 220, 220),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(6, 7),
				Size = UDim2.fromOffset(5, 2),
			})
			Create("Frame", {
				Parent = arrow,
				BackgroundColor3 = Color3.fromRGB(220, 220, 220),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(5, 9),
				Size = UDim2.fromOffset(7, 2),
			})
			Create("Frame", {
				Parent = arrow,
				BackgroundColor3 = Color3.fromRGB(220, 220, 220),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(4, 11),
				Size = UDim2.fromOffset(9, 2),
			})
			return content
		end
		local guiContents = buildColorSequence()
		local window = Lib.Window.new()
		window.Resizable = false
		window:Resize(650, 150)
		window:SetTitle("ColorSequence Editor")
		newMt.Window = window
		newMt.Gui = window.Gui
		for i, v in pairs(guiContents:GetChildren()) do
			v.Parent = window.GuiElems.Content
		end
		local gui = window.Gui
		local pickerGui = gui.Main
		local pickerFrame = pickerGui.Content
		pickerFrame.BackgroundColor3 = Settings.Theme.Main1
		for _, child in ipairs(pickerFrame:GetDescendants()) do
			if child:IsA("TextLabel") or child:IsA("TextBox") or child:IsA("TextButton") then
				Lib.StudioText(child)
				child.TextSize = 12
				if child:IsA("TextButton") then
					child.BackgroundColor3 = Settings.Theme.Button
					child.BorderSizePixel = 0
				end
				if child:IsA("TextBox") and child.Parent:IsA("Frame") then
					child.Parent.BackgroundColor3 = Settings.Theme.TextBox
					child.Parent.BorderColor3 = Settings.Theme.Outline2
				end
			end
		end
		local colorLine = pickerFrame.ColorLine
		local gradient = colorLine.Gradient.UIGradient
		local arrowFrame = pickerFrame.Arrows
		local arrow = pickerFrame.Arrow
		local cursor = pickerFrame.Cursor
		local timeBox = pickerFrame.Time.Input
		local colorBox = pickerFrame.ColorBox
		local deleteButton = pickerFrame.Delete
		local resetButton = pickerFrame.Reset
		local closeButton = pickerFrame.Close

		local user = service.UserInputService
		local mouse = service.Players.LocalPlayer:GetMouse()

		local colors = {
			{ Color3.new(1, 0, 1), 0 },
			{ Color3.new(0.2, 0.9, 0.2), 0.2 },
			{ Color3.new(0.4, 0.5, 0.9), 0.7 },
			{ Color3.new(0.6, 1, 1), 1 },
		}
		local resetSequence = nil

		local beginPoint = colors[1]
		local endPoint = colors[#colors]

		local currentlySelected = nil
		local currentPoint = nil

		local sequenceLine = Instance.new("Frame")
		sequenceLine.BorderSizePixel = 0
		sequenceLine.Size = UDim2.new(0, 1, 1, 0)

		newMt.Sequence = ColorSequence.new(Color3.new(1, 1, 1))
		local function buildSequence(noupdate)
			local newPoints = {}
			table.sort(colors, function(a, b)
				return a[2] < b[2]
			end)
			for i, v in colors do
				table.insert(newPoints, ColorSequenceKeypoint.new(v[2], v[1]))
			end
			newMt.Sequence = ColorSequence.new(newPoints)
			if not noupdate then
				newMt.OnSelect:Fire(newMt.Sequence)
			end
		end

		local function round(num, places)
			local multi = 10 ^ places
			return math.floor(num * multi + 0.5) / multi
		end

		local function updateInputs(point)
			if point then
				currentPoint = point
				local raw = point[2]
				timeBox.Text = round(raw, (raw < 0.01 and 5) or (raw < 0.1 and 4) or 3)
				colorBox.BackgroundColor3 = point[1]
			end
		end

		local function placeArrow(ind, point)
			local newArrow = arrow:Clone()
			newArrow.Position = UDim2.new(0, ind - 1, 0, 0)
			newArrow.Visible = true
			newArrow.Parent = arrowFrame

			newArrow.InputBegan:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				then
					cursor.Visible = true
					cursor.Position = UDim2.new(0, 9 + newArrow.Position.X.Offset, 0, 0)
				end

				if
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then
					updateInputs(point)
					if point == beginPoint or point == endPoint or currentlySelected then
						return
					end

					local mouseEvent, releaseEvent
					currentlySelected = true

					releaseEvent = user.InputEnded:Connect(function(input)
						if
							input.UserInputType ~= Enum.UserInputType.MouseButton1
							and input.UserInputType ~= Enum.UserInputType.Touch
						then
							return
						end
						mouseEvent:Disconnect()
						releaseEvent:Disconnect()
						currentlySelected = nil
						cursor.Visible = false
					end)

					mouseEvent = user.InputChanged:Connect(function(input)
						if
							input.UserInputType == Enum.UserInputType.MouseMovement
							or input.UserInputType == Enum.UserInputType.Touch
						then
							local maxSize = colorLine.AbsoluteSize.X - 1
							local relativeX = (input.Position.X - colorLine.AbsolutePosition.X)
							if relativeX < 0 then
								relativeX = 0
							end
							if relativeX > maxSize then
								relativeX = maxSize
							end
							local raw = relativeX / maxSize
							point[2] = relativeX / maxSize
							updateInputs(point)
							cursor.Visible = true
							cursor.Position = UDim2.new(0, 9 + newArrow.Position.X.Offset, 0, 0)
							buildSequence()
							newMt:Redraw()
						end
					end)
				end
			end)

			newArrow.InputEnded:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				then
					cursor.Visible = false
				end
			end)

			return newArrow
		end

		local function placeArrows()
			for i, v in colors do
				v[3] = placeArrow(math.floor((colorLine.AbsoluteSize.X - 1) * v[2]) + 1, v)
			end
		end

		local function redraw(self)
			gradient.Color = newMt.Sequence or ColorSequence.new(Color3.new(1, 1, 1))

			for i = 2, #colors do
				local nextColor = colors[i]
				local endPos = math.floor((colorLine.AbsoluteSize.X - 1) * nextColor[2]) + 1
				nextColor[3].Position = UDim2.new(0, endPos, 0, 0)
			end
		end
		newMt.Redraw = redraw

		local pickerPoint
		local function closePicker()
			pickerPoint = nil
			local picker = newMt.ColorPicker
			if picker and not picker.Window.Closed then picker.Window:Close(true) end
		end
		window.OnDeactivate:Connect(closePicker)

		local function loadSequence(self, seq)
			closePicker()
			resetSequence = seq
			for i, v in colors do
				if v[3] then
					v[3]:Destroy()
				end
			end
			colors = {}
			currentlySelected = nil
			for i, v in seq.Keypoints do
				local newPoint = { v.Value, v.Time }
				newPoint[3] = placeArrow(v.Time, newPoint)
				table.insert(colors, newPoint)
			end
			beginPoint = colors[1]
			endPoint = colors[#colors]
			currentlySelected = nil
			updateInputs(colors[1])
			buildSequence(true)
			redraw()
		end
		newMt.SetSequence = loadSequence

		local function buttonAnimations(button, inverse)
			button.InputBegan:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				then
					button.BackgroundTransparency = (inverse and 0.5 or 0.4)
				end
			end)
			button.InputEnded:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				then
					button.BackgroundTransparency = (inverse and 1 or 0)
				end
			end)
		end

		colorLine.InputBegan:Connect(function(input)
			if
				(
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				) and #colors < 20
			then
				local maxSize = colorLine.AbsoluteSize.X - 1
				local relativeX = (input.Position.X - colorLine.AbsolutePosition.X)
				if relativeX < 0 then
					relativeX = 0
				end
				if relativeX > maxSize then
					relativeX = maxSize
				end

				if maxSize <= 0 then return end
				local raw = relativeX / maxSize
				local fromColor = nil
				local toColor = nil
				for i, col in colors do
					if col[2] == raw then
						updateInputs(col)
						return
					end
					if col[2] > raw then
						fromColor = colors[i - 1]
						toColor = colors[i]
						break
					end
				end
				local lerpColor = fromColor[1]:Lerp(toColor[1], (raw - fromColor[2]) / (toColor[2] - fromColor[2]))
				local newPoint = { lerpColor, raw }
				newPoint[3] = placeArrow(newPoint[2], newPoint)
				table.insert(colors, newPoint)
				updateInputs(newPoint)
				buildSequence()
				redraw()
			end
		end)

		colorLine.InputChanged:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				local maxSize = colorLine.AbsoluteSize.X - 1
				local relativeX = (input.Position.X - colorLine.AbsolutePosition.X)
				if relativeX < 0 then
					relativeX = 0
				end
				if relativeX > maxSize then
					relativeX = maxSize
				end
				cursor.Visible = true
				cursor.Position = UDim2.new(0, 10 + relativeX, 0, 0)
			end
		end)

		colorLine.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				local inArrow = false
				for i, v in colors do
					if Lib.CheckMouseInGui(v[3]) then
						inArrow = v[3]
					end
				end
				cursor.Visible = inArrow and true or false
				if inArrow then
					cursor.Position = UDim2.new(0, 9 + inArrow.Position.X.Offset, 0, 0)
				end
			end
		end)

		timeBox:GetPropertyChangedSignal("Text"):Connect(function()
			if not timeBox:IsFocused() then return end
			local point = currentPoint
			local num = tonumber(timeBox.Text)
			if point and num and point ~= beginPoint and point ~= endPoint then
				num = math.clamp(num, 0, 1)
				point[2] = num
				buildSequence()
				redraw()
			end
		end)

		colorBox.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				if not currentPoint then return end
				local editor = newMt.ColorPicker
				if not editor then
					editor = Lib.ColorPicker.new()
					editor.Window:SetTitle("ColorSequence Color Picker")

					editor.OnSelect:Connect(function(col)
						local target = pickerPoint
						pickerPoint = nil
						if not target or not table.find(colors, target) then return end
						target[1] = col
						if currentPoint == target then colorBox.BackgroundColor3 = col end
						buildSequence()
						redraw()
					end)

					newMt.ColorPicker = editor
				end

				pickerPoint = currentPoint
				editor:SetColor(pickerPoint[1])
				editor.Window:ShowAndFocus()
			end
		end)

		deleteButton.MouseButton1Click:Connect(function()
			if currentPoint and currentPoint ~= beginPoint and currentPoint ~= endPoint then
				if pickerPoint == currentPoint then closePicker() end
				for i, v in colors do
					if v == currentPoint then
						v[3]:Destroy()
						table.remove(colors, i)
						break
					end
				end
				currentlySelected = nil
				updateInputs(beginPoint)
				buildSequence()
				redraw()
			end
		end)

		resetButton.MouseButton1Click:Connect(function()
			if resetSequence then
				newMt:SetSequence(resetSequence)
				newMt.OnSelect:Fire(resetSequence)
			end
		end)

		closeButton.MouseButton1Click:Connect(function()
			window:Close()
		end)

		buttonAnimations(deleteButton)
		buttonAnimations(resetButton)
		buttonAnimations(closeButton)

		placeArrows()
		redraw()

		newMt.Show = function(self)
			window:Show()
		end

		return newMt
	end

	return table.freeze({ new = new })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
