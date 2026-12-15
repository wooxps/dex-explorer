--!strict

local Main, Lib, Settings, service, plr, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	Settings = deps.Settings
	service = deps.service
	plr = deps.plr
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local funcs = {}
	local user = service.UserInputService
	local mouse = plr:GetMouse()
	local checkMouseInGui = Lib.CheckMouseInGui
	local createArrow = Lib.CreateArrow

	local function drawThumb(self)
		local total = self.TotalSpace
		local visible = self.VisibleSpace
		local index = self.Index
		local scrollThumb = self.GuiElems.ScrollThumb
		local scrollThumbFrame = self.GuiElems.ScrollThumbFrame

		if not (self:CanScrollUp() or self:CanScrollDown()) then
			scrollThumb.Visible = false
		else
			scrollThumb.Visible = true
		end

		local ratio = total > 0 and math.clamp(visible / total, 0, 1) or 1
		local percent = (total > visible and self:GetScrollPercent()) or 0
		local track = self.TrackLength or math.max(0, scrollThumbFrame.AbsoluteSize[self.Horizontal and "X" or "Y"])
		local length = math.min(track, math.max(self.MinimumThumbLength or 24, math.floor(track * ratio)))
		local offset = math.floor(percent * math.max(0, track - length) + 0.5)
		if self.Horizontal then
			scrollThumb.Size = UDim2.fromOffset(length, self.ThumbThickness or 6)
			scrollThumb.Position = UDim2.fromOffset(offset, self.ThumbInset or 2)
		else
			scrollThumb.Size = UDim2.fromOffset(self.ThumbThickness or 6, length)
			scrollThumb.Position = UDim2.fromOffset(self.ThumbInset or 2, offset)
		end
	end

	local function createFrame(self)
		local newFrame = Create("Frame", {
			Style = 0,
			Active = true,
			AnchorPoint = Vector2.new(0, 0),
			BackgroundColor3 = Settings.Theme.Main2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			Draggable = false,
			Position = UDim2.new(1, -10, 0, 0),
			Rotation = 0,
			Selectable = false,
			Size = UDim2.new(0, 10, 1, 0),
			SizeConstraint = 0,
			Visible = true,
			ZIndex = 12,
			Name = "ScrollBar",
		})
		local button1, button2

		if self.Horizontal then
			newFrame.Size = UDim2.new(1, 0, 0, 10)
			button1 = Create("ImageButton", {
				Parent = newFrame,
				Name = "Left",
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
			})
			createArrow(16, 4, "left").Parent = button1
			button2 = Create("ImageButton", {
				Parent = newFrame,
				Name = "Right",
				Position = UDim2.new(1, -16, 0, 0),
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
			})
			createArrow(16, 4, "right").Parent = button2
		else
			newFrame.Size = UDim2.new(0, 10, 1, 0)
			button1 = Create("ImageButton", {
				Parent = newFrame,
				Name = "Up",
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
			})
			createArrow(16, 4, "up").Parent = button1
			button2 = Create("ImageButton", {
				Parent = newFrame,
				Name = "Down",
				Position = UDim2.new(0, 0, 1, -16),
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
			})
			createArrow(16, 4, "down").Parent = button2
		end

		local scrollThumbFrame = Create("ImageButton", {
			BackgroundTransparency = 1,
			Parent = newFrame,
		})
		button1.Visible = false
		button2.Visible = false
		button1.Size = UDim2.fromOffset(0, 0)
		button2.Size = UDim2.fromOffset(0, 0)
		scrollThumbFrame.Position = UDim2.fromOffset(0, 0)
		scrollThumbFrame.Size = UDim2.fromScale(1, 1)

		local buttonPress = false
		local thumbPress = false
		local thumbFramePress = false

		local scrollThumb = Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(112, 112, 116),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			Parent = scrollThumbFrame,
		})
		Lib.StudioCorner(scrollThumb, 3)
		local function paintLegacyThumb(color)
			if service.TweenService and TweenInfo then
				service.TweenService:Create(scrollThumb, TweenInfo.new(0.1), { BackgroundColor3 = color }):Play()
			else
				scrollThumb.BackgroundColor3 = color
			end
		end
		scrollThumb.MouseEnter:Connect(function()
			if self.LegacyStudio or not thumbPress then
				scrollThumb.BackgroundTransparency = self.LegacyStudio and 0 or 0.08
				if self.LegacyStudio then
					paintLegacyThumb(self.LegacyHoverColor)
				end
			end
		end)
		scrollThumb.MouseLeave:Connect(function()
			if self.LegacyStudio or not thumbPress then
				scrollThumb.BackgroundTransparency = self.LegacyStudio and 0 or 0.25
				if self.LegacyStudio then
					paintLegacyThumb(self.ThumbColor)
				end
			end
		end)

		local markerFrame = Create("Frame", {
			BackgroundTransparency = 1,
			Name = "Markers",
			Size = UDim2.new(1, 0, 1, 0),
			Parent = scrollThumbFrame,
		})

		local function handleButtonPress(button, scrollDirection)
			if self:CanScroll(scrollDirection) then
				button.BackgroundTransparency = self.LegacyStudio and 0 or 0.5
				self:ScrollToDirection(scrollDirection)
				self.Scrolled:Fire()
				local buttonTick = tick()
				local releaseEvent
				releaseEvent = user.InputEnded:Connect(function(input)
					if
						input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch
					then
						releaseEvent:Disconnect()
						button.BackgroundTransparency = self.LegacyStudio and 0
							or (checkMouseInGui(button) and 0.8 or 1)
						buttonPress = false
					end
				end)
				while buttonPress do
					if tick() - buttonTick >= 0.25 and self:CanScroll(scrollDirection) then
						self:ScrollToDirection(scrollDirection)
						self.Scrolled:Fire()
					end
					task.wait()
				end
			end
		end

		button1.MouseButton1Down:Connect(function(input)
			buttonPress = true
			handleButtonPress(button1, "Up")
		end)

		button1.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				button1.BackgroundTransparency = self.LegacyStudio and 0 or 1
			end
		end)

		button2.MouseButton1Down:Connect(function(input)
			buttonPress = true
			handleButtonPress(button2, "Down")
		end)

		button2.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				button2.BackgroundTransparency = self.LegacyStudio and 0 or 1
			end
		end)

		scrollThumb.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				local dir = self.Horizontal and "X" or "Y"
				local lastThumbPos = nil
				thumbPress = true
				scrollThumb.BackgroundTransparency = 0
				local pointer = input.UserInputType == Enum.UserInputType.Touch and input.Position[dir]
					or mouse[dir]
				local mouseOffset = pointer - scrollThumb.AbsolutePosition[dir]
				local releaseEvent
				local mouseEvent

				releaseEvent = user.InputEnded:Connect(function(input)
					if
						input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch
					then
						releaseEvent:Disconnect()
						if mouseEvent then
							mouseEvent:Disconnect()
						end
						scrollThumb.BackgroundTransparency = self.LegacyStudio and 0
							or (checkMouseInGui(scrollThumb) and 0.08 or 0.25)
						thumbPress = false
					end
				end)

				mouseEvent = user.InputChanged:Connect(function(input)
					if
						(
							input.UserInputType == Enum.UserInputType.MouseMovement
							or input.UserInputType == Enum.UserInputType.Touch
						) and thumbPress
					then
						local thumbFrameSize =
							math.max(0, scrollThumbFrame.AbsoluteSize[dir] - scrollThumb.AbsoluteSize[dir])
						if thumbFrameSize == 0 then
							return
						end
						local pointer = input.UserInputType == Enum.UserInputType.Touch and input.Position[dir]
							or mouse[dir]
						local pos = pointer - scrollThumbFrame.AbsolutePosition[dir] - mouseOffset
						if pos > thumbFrameSize then
							pos = thumbFrameSize
						elseif pos < 0 then
							pos = 0
						end
						if lastThumbPos ~= pos then
							lastThumbPos = pos
							self:ScrollTo(
								math.floor(0.5 + pos / thumbFrameSize * (self.TotalSpace - self.VisibleSpace))
							)
						end
					end
				end)
			end
		end)

		scrollThumb.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				if not thumbPress then
					scrollThumb.BackgroundTransparency = self.LegacyStudio and 0
						or (checkMouseInGui(scrollThumb) and 0.08 or 0.25)
				end
			end
		end)

		scrollThumbFrame.InputBegan:Connect(function(input)
			if
				(
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				) and not checkMouseInGui(scrollThumb)
			then
				local dir = self.Horizontal and "X" or "Y"
				local scrollDir = (mouse[dir] >= scrollThumb.AbsolutePosition[dir] + scrollThumb.AbsoluteSize[dir])
						and 1
					or 0
				local function doTick()
					local scrollSize = math.max(1, self.VisibleSpace - 1)
					if scrollDir == 0 and mouse[dir] < scrollThumb.AbsolutePosition[dir] then
						self:ScrollTo(self.Index - scrollSize)
					elseif
						scrollDir == 1
						and mouse[dir] >= scrollThumb.AbsolutePosition[dir] + scrollThumb.AbsoluteSize[dir]
					then
						self:ScrollTo(self.Index + scrollSize)
					end
				end

				thumbPress = false
				thumbFramePress = true
				doTick()
				local thumbFrameTick = tick()
				local releaseEvent
				releaseEvent = user.InputEnded:Connect(function(input)
					if
						input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch
					then
						releaseEvent:Disconnect()
						thumbFramePress = false
					end
				end)

				while thumbFramePress do
					if tick() - thumbFrameTick >= 0.3 and checkMouseInGui(scrollThumbFrame) then
						doTick()
					end
					task.wait()
				end
			end
		end)

		newFrame.MouseWheelForward:Connect(function()
			self:ScrollTo(self.Index - self.WheelIncrement)
		end)

		newFrame.MouseWheelBackward:Connect(function()
			self:ScrollTo(self.Index + self.WheelIncrement)
		end)

		self.GuiElems.ScrollThumb = scrollThumb
		self.GuiElems.ScrollThumbFrame = scrollThumbFrame
		self.GuiElems.Button1 = button1
		self.GuiElems.Button2 = button2
		self.GuiElems.MarkerFrame = markerFrame

		return newFrame
	end

	funcs.UseLegacyStudioStyle = function(self)
		self.LegacyStudio = true
		self.ThumbThickness = 12
		self.ThumbInset = 1
		self.MinimumThumbLength = 16
		self.ThumbColor = Color3.fromRGB(53, 55, 65)
		self.LegacyHoverColor = Color3.fromRGB(66, 68, 78)
		self.Gui.BackgroundColor3 = Color3.fromRGB(25, 26, 31)
		self.Gui.BackgroundTransparency = 0
		local layer = self.Gui.ZIndex or 12
		local thumb = self.GuiElems.ScrollThumb
		thumb.BackgroundColor3 = self.ThumbColor
		thumb.BackgroundTransparency = 0
		thumb.ZIndex = layer + 2
		local corner = thumb:FindFirstChildOfClass("UICorner")
		if corner then
			corner:Destroy()
		end
		local track = self.GuiElems.ScrollThumbFrame
		track.AutoButtonColor = false
		track.BackgroundColor3 = Color3.fromRGB(39, 41, 48)
		track.BackgroundTransparency = 0
		track.BorderSizePixel = 0
		track.ClipsDescendants = true
		if not self.LegacyTrackResize then
			self.LegacyTrackResize = track:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				drawThumb(self)
			end)
		end
		track.ZIndex = layer + 1
		self.GuiElems.MarkerFrame.ZIndex = layer + 3
		track.Position = self.Horizontal and UDim2.fromOffset(16, 1) or UDim2.fromOffset(1, 16)
		track.Size = self.Horizontal and UDim2.new(1, -32, 1, -2) or UDim2.new(1, -2, 1, -32)
		for i, button in ipairs({ self.GuiElems.Button1, self.GuiElems.Button2 }) do
			button.Visible = true
			button.Size = self.Horizontal and UDim2.fromOffset(16, 14) or UDim2.fromOffset(14, 16)
			button.BackgroundTransparency = 0
			button.ZIndex = layer + 1
			button.Position = self.Horizontal and (i == 1 and UDim2.fromOffset(0, 1) or UDim2.new(1, -16, 0, 1))
				or (i == 1 and UDim2.fromOffset(1, 0) or UDim2.new(0, 1, 1, -16))
			button.BackgroundColor3 = self.ThumbColor
			button.Arrow.Visible = false
			local image = Instance.new("ImageLabel")
			image.Name = "StudioArrow"
			image.BackgroundTransparency = 1
			image.ZIndex = layer + 2
			image.Size = UDim2.fromOffset(16, 16)
			Main.SetIcon(image, Main.GetStudioIcon(i == 1 and "native/scroll/up" or "native/scroll/down") or "")
			image.Position = self.Horizontal and UDim2.fromOffset(0, -1) or UDim2.fromOffset(-1, 0)
			image.ImageColor3 = Color3.fromRGB(213, 215, 221)
			image.ImageTransparency = 0
			image.Rotation = self.Horizontal and -90 or 0
			image.Parent = button
		end
		self:Update()
	end

	funcs.Update = function(self, nocallback)
		local total = self.TotalSpace
		local visible = self.VisibleSpace
		local index = self.Index
		local button1 = self.GuiElems.Button1
		local button2 = self.GuiElems.Button2

		self.Index = math.clamp(self.Index, 0, math.max(0, total - visible))

		if self.LastTotalSpace ~= self.TotalSpace then
			self.LastTotalSpace = self.TotalSpace
			self:UpdateMarkers()
		end

		if self:CanScrollUp() then
			for i, v in pairs(button1.Arrow:GetChildren()) do
				v.BackgroundTransparency = 0
			end
		else
			button1.BackgroundTransparency = self.LegacyStudio and 0 or 1
			for i, v in pairs(button1.Arrow:GetChildren()) do
				v.BackgroundTransparency = 0.5
			end
		end
		if self:CanScrollDown() then
			for i, v in pairs(button2.Arrow:GetChildren()) do
				v.BackgroundTransparency = 0
			end
		else
			button2.BackgroundTransparency = self.LegacyStudio and 0 or 1
			for i, v in pairs(button2.Arrow:GetChildren()) do
				v.BackgroundTransparency = 0.5
			end
		end

		drawThumb(self)
	end

	funcs.UpdateMarkers = function(self)
		local markerFrame = self.GuiElems.MarkerFrame
		markerFrame:ClearAllChildren()

		for i, v in self.Markers do
			if i < self.TotalSpace then
				Create("Frame", {
					BackgroundTransparency = 0,
					BackgroundColor3 = v,
					BorderSizePixel = 0,
					Position = self.Horizontal and UDim2.new(i / self.TotalSpace, 0, 1, -6)
						or UDim2.new(1, -6, i / self.TotalSpace, 0),
					Size = self.Horizontal and UDim2.new(0, 1, 0, 6) or UDim2.new(0, 6, 0, 1),
					Name = "Marker" .. tostring(i),
					Parent = markerFrame,
				})
			end
		end
	end

	funcs.AddMarker = function(self, ind, color)
		self.Markers[ind] = color or Color3.new(0, 0, 0)
	end
	funcs.ScrollTo = function(self, ind, nocallback)
		self.Index = ind
		self:Update()
		if not nocallback then
			self.Scrolled:Fire()
		end
	end
	funcs.ScrollUp = function(self)
		self.Index = self.Index - self.Increment
		self:Update()
	end
	funcs.CanScroll = function(self, direction)
		if direction == "Up" then
			return self:CanScrollUp()
		elseif direction == "Down" then
			return self:CanScrollDown()
		end
		return false
	end
	funcs.ScrollDown = function(self)
		self.Index = self.Index + self.Increment
		self:Update()
	end
	funcs.CanScrollUp = function(self)
		return self.Index > 0
	end
	funcs.CanScrollDown = function(self)
		return self.Index + self.VisibleSpace < self.TotalSpace
	end
	funcs.GetScrollPercent = function(self)
		return self.Index / (self.TotalSpace - self.VisibleSpace)
	end
	funcs.SetScrollPercent = function(self, perc)
		self.Index = math.floor(perc * (self.TotalSpace - self.VisibleSpace))
		self:Update()
	end
	funcs.ScrollToDirection = function(self, Direaction)
		if Direaction == "Up" then
			self:ScrollUp()
		elseif Direaction == "Down" then
			self:ScrollDown()
		end
	end

	funcs.Texture = function(self, data)
		self.ThumbColor = data.ThumbColor or Color3.new(0, 0, 0)
		self.ThumbSelectColor = data.ThumbSelectColor or Color3.new(0, 0, 0)
		self.GuiElems.ScrollThumb.BackgroundColor3 = data.ThumbColor or Color3.new(0, 0, 0)
		self.Gui.BackgroundColor3 = data.FrameColor or Color3.new(0, 0, 0)
		self.GuiElems.Button1.BackgroundColor3 = data.ButtonColor or Color3.new(0, 0, 0)
		self.GuiElems.Button2.BackgroundColor3 = data.ButtonColor or Color3.new(0, 0, 0)
		for i, v in pairs(self.GuiElems.Button1.Arrow:GetChildren()) do
			v.BackgroundColor3 = data.ArrowColor or Color3.new(0, 0, 0)
		end
		for i, v in pairs(self.GuiElems.Button2.Arrow:GetChildren()) do
			v.BackgroundColor3 = data.ArrowColor or Color3.new(0, 0, 0)
		end
	end

	funcs.SetScrollFrame = function(self, frame)
		if self.ScrollUpEvent then
			self.ScrollUpEvent:Disconnect()
			self.ScrollUpEvent = nil
		end
		if self.ScrollDownEvent then
			self.ScrollDownEvent:Disconnect()
			self.ScrollDownEvent = nil
		end
		self.ScrollUpEvent = frame.MouseWheelForward:Connect(function()
			if not self.WheelFilter or self.WheelFilter() then
				self:ScrollTo(self.Index - self.WheelIncrement)
			end
		end)
		self.ScrollDownEvent = frame.MouseWheelBackward:Connect(function()
			if not self.WheelFilter or self.WheelFilter() then
				self:ScrollTo(self.Index + self.WheelIncrement)
			end
		end)
	end

	local mt = {}
	mt.__index = funcs

	local function new(hor)
		local obj = setmetatable({
			Index = 0,
			VisibleSpace = 0,
			TotalSpace = 0,
			Increment = 1,
			WheelIncrement = 1,
			Markers = {},
			GuiElems = {},
			Horizontal = hor,
			LastTotalSpace = 0,
			Scrolled = Lib.Signal.new(),
		}, mt)
		obj.Gui = createFrame(obj)
		obj:Texture({
			ThumbColor = Color3.fromRGB(112, 112, 116),
			ThumbSelectColor = Color3.fromRGB(145, 145, 150),
			ArrowColor = Color3.new(1, 1, 1),
			FrameColor = Color3.fromRGB(40, 40, 40),
			ButtonColor = Color3.fromRGB(75, 75, 75),
		})
		obj.Gui.BackgroundTransparency = 1
		obj.GuiElems.ScrollThumb.BackgroundTransparency = 0.25
		return obj
	end

	return table.freeze({ new = new })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
