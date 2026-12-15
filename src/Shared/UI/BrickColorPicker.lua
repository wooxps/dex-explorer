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
	local mouse = service.Players.LocalPlayer:GetMouse()
	local hexStartX = 4
	local hexSizeX = 27
	local hexTriangleStart = 1
	local hexTriangleSize = 8

	local bottomColors = {
		Color3.fromRGB(17, 17, 17),
		Color3.fromRGB(99, 95, 98),
		Color3.fromRGB(163, 162, 165),
		Color3.fromRGB(205, 205, 205),
		Color3.fromRGB(223, 223, 222),
		Color3.fromRGB(237, 234, 234),
		Color3.fromRGB(27, 42, 53),
		Color3.fromRGB(91, 93, 105),
		Color3.fromRGB(159, 161, 172),
		Color3.fromRGB(202, 203, 209),
		Color3.fromRGB(231, 231, 236),
		Color3.fromRGB(248, 248, 248),
	}

	local function isMouseInHexagon(hex, touchPos)
		local relativeX = touchPos.X - hex.AbsolutePosition.X
		local relativeY = touchPos.Y - hex.AbsolutePosition.Y
		if relativeX >= hexStartX and relativeX < hexStartX + hexSizeX then
			relativeX = relativeX - 4
			local relativeWidth = (13 - math.min(relativeX, 26 - relativeX)) / 13
			if
				relativeY >= hexTriangleStart + hexTriangleSize * relativeWidth
				and relativeY < hex.AbsoluteSize.Y - hexTriangleStart - hexTriangleSize * relativeWidth
			then
				return true
			end
		end
		return false
	end

	local function hexInput(self, hex, color)
		hex.MouseLeave:Connect(function()
			if self.Hovered == hex then
				self.Hover(nil)
			end
		end)
		hex.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				if isMouseInHexagon(hex, input.Position) then
					self.OnSelect:Fire(color)
					self:Close()
				end
			end
		end)

		hex.InputChanged:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				if isMouseInHexagon(hex, input.Position) then
					self.Hover(hex, color)
					self.OnPreview:Fire(color)
				elseif self.Hovered == hex then
					self.Hover(nil)
				end
			end
		end)
	end

	local function createGui(self)
		local paletteCount = 0
		self.Swatches = {}
		local function buildBrickPalette(): ScreenGui
			local brickColor = Create("ScreenGui", {
				Name = "BrickColor",
				ZIndexBehavior = Enum.ZIndexBehavior.Global,
			})
			local frame = Create("Frame", {
				Parent = brickColor,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				BorderColor3 = Color3.fromRGB(33, 33, 33),
				Position = UDim2.fromScale(0.40000000596046, 0.40000000596046),
				Size = UDim2.fromOffset(376, 400),
			})
			Create("TextButton", {
				Name = "MoreColors",
				Parent = frame,
				BackgroundColor3 = Color3.fromRGB(60, 60, 60),
				BorderColor3 = Color3.fromRGB(55, 55, 55),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(0, 10, 1, -36),
				Size = UDim2.new(1, -20, 0, 30),
				Text = "More Colors",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
			})
			Create("ImageLabel", {
				Name = "Hex",
				Parent = frame,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Image = "rbxassetid://1281023007",
				ImageColor3 = Color3.fromRGB(85, 85, 127),
				Size = UDim2.fromOffset(35, 35),
				Visible = false,
			})
			return brickColor
		end
		local gui = buildBrickPalette()
		local colorFrame = gui.Frame
		local hex = colorFrame.Hex
		local hexAsset = Main.GetStudioIcon and Main.GetStudioIcon("color/hex")
		if hexAsset then Main.SetIcon(hex, hexAsset) end
		hex.ScaleType = Enum.ScaleType.Fit
		colorFrame.BackgroundColor3 = Settings.Theme.Main1
		colorFrame.BorderColor3 = Settings.Theme.Outline2
		colorFrame.MoreColors.BackgroundColor3 = Settings.Theme.Button
		Lib.StudioText(colorFrame.MoreColors)
		colorFrame.MoreColors.TextSize = 12
		hex.ZIndex = 3
		local ring = hex:Clone()
		ring.Name = "SelectedOutline"
		ring.Size = UDim2.fromOffset(39, 39)
		ring.ImageColor3 = Color3.fromRGB(255, 145, 0)
		ring.ZIndex = 1
		ring.Parent = colorFrame
		local inner = ring:Clone()
		inner.Name = "SelectedRing"
		inner.Size = UDim2.fromOffset(37, 37)
		inner.ImageColor3 = Color3.fromRGB(255, 240, 0)
		inner.ZIndex = 2
		inner.Parent = colorFrame
		local hover = ring:Clone()
		hover.Name = "HoverOutline"
		hover.ImageColor3 = Color3.fromRGB(40, 140, 255)
		hover.Visible = false
		hover.Parent = colorFrame
		local hoverInner = inner:Clone()
		hoverInner.ImageColor3 = Color3.new(1, 1, 1)
		hoverInner.Name = "HoverRing"
		hoverInner.Visible = false
		hoverInner.Parent = colorFrame
		local selectedAsset = Main.GetStudioIcon and Main.GetStudioIcon("color/selected")
		local hoverAsset = Main.GetStudioIcon and Main.GetStudioIcon("color/hover")
		if selectedAsset then
			Main.SetIcon(ring, selectedAsset)
			ring.ImageColor3 = Color3.new(1, 1, 1)
			ring.Size = UDim2.fromScale(1, 1)
			ring.ZIndex = 8
			inner.ImageTransparency = 1
		end
		if hoverAsset then
			Main.SetIcon(hover, hoverAsset)
			hover.ImageColor3 = Color3.new(1, 1, 1)
			hover.Size = UDim2.fromScale(1, 1)
			hover.ZIndex = 9
			hoverInner.ImageTransparency = 1
		end
		local hoverRevision = 0
		local tip = Create("TextLabel", {
			Name = "ColorName",
			Parent = colorFrame,
			BackgroundColor3 = Settings.Theme.Menu,
			BorderColor3 = Settings.Theme.Outline2,
			ZIndex = 10,
			Visible = false,
		})
		Lib.StudioText(tip)
		tip.TextSize = 12
		self.Hover = function(swatch, color)
			if self.Hovered == swatch then
				return
			end
			hoverRevision += 1
			local revision = hoverRevision
			self.Hovered = swatch
			hover.Visible = swatch ~= nil
			hoverInner.Visible = swatch ~= nil
			tip.Visible = false
			if not swatch then
				return
			end
			if hoverAsset then
				hover.Parent = swatch
				hover.Position = UDim2.fromOffset(0, 0)
			else
				hover.Position = UDim2.fromOffset(swatch.Position.X.Offset - 2, swatch.Position.Y.Offset - 2)
			end
			hoverInner.Position = UDim2.fromOffset(swatch.Position.X.Offset - 1, swatch.Position.Y.Offset - 1)
			tip.Text = BrickColor.new(color).Name
			local width = service.TextService:GetTextSize(tip.Text, 12, Lib.StudioFont, Vector2.new(500, 30)).X + 12
			tip.Size = UDim2.fromOffset(width, 24)
			tip.Position = UDim2.fromOffset(
				math.clamp(swatch.Position.X.Offset + 16, 0, 376 - width),
				swatch.Position.Y.Offset + 28
			)
			task.delay(1, function()
				if revision == hoverRevision and self.Hovered == swatch and self.Gui.Parent then
					tip.Visible = true
				end
			end)
		end
		self.Highlight = function(color)
			local best, distance
			for _, swatch in self.Swatches do
				local value = swatch.ImageColor3
				local d = (value.R - color.R) ^ 2 + (value.G - color.G) ^ 2 + (value.B - color.B) ^ 2
				if not distance or d < distance then
					best = swatch
					distance = d
				end
			end
			if best then
				if selectedAsset then
					ring.Parent = best
					ring.Position = UDim2.fromOffset(0, 0)
				else
					ring.Position = UDim2.fromOffset(best.Position.X.Offset - 2, best.Position.Y.Offset - 2)
				end
				inner.Position = UDim2.fromOffset(best.Position.X.Offset - 1, best.Position.Y.Offset - 1)
				ring.Visible = true
				inner.Visible = true
			end
		end

		local edgeAsset = Main.GetStudioIcon and Main.GetStudioIcon("color/edge")
		if edgeAsset then
			Create("ImageLabel", {
				Name = "SwatchBorder",
				Parent = hex,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 0),
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Image = edgeAsset,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 4,
			})
		end
		for row = 1, 13 do
			local columns = math.min(row, 14 - row) + 6
			for column = 1, columns do
				local nextColor = BrickColor.palette(paletteCount).Color
				local newHex = hex:Clone()
				newHex.Position = UDim2.new(0, (column - 1) * 28 - (columns - 7) * 14 + 88, 0, (row - 1) * 24 + 4)
				newHex.ImageColor3 = nextColor
				newHex.Visible = true
				hexInput(self, newHex, nextColor)
				newHex.Parent = colorFrame
				self.Swatches[#self.Swatches + 1] = newHex
				paletteCount = paletteCount + 1
			end
		end

		for column = 1, 12 do
			local nextColor = bottomColors[column]
			local newHex = hex:Clone()
			newHex.Position = UDim2.new(0, (column - 1) * 28 + 18, 0, 320)
			newHex.ImageColor3 = nextColor
			newHex.Visible = true
			hexInput(self, newHex, nextColor)
			newHex.Parent = colorFrame
			self.Swatches[#self.Swatches + 1] = newHex
			paletteCount = paletteCount + 1
		end

		colorFrame.MoreColors.MouseButton1Click:Connect(function()
			self:Close()
			self.OnMoreColors:Fire()
		end)

		self.Gui = gui
	end

	funcs.SetMoreColorsVisible = function(self, vis)
		local colorFrame = self.Gui.Frame
		colorFrame.Size = UDim2.new(0, 376, 0, 400 - (not vis and 40 or 0))
		colorFrame.MoreColors.Visible = vis
	end

	funcs.Show = function(self, x, y, prevColor)
		self.PrevColor = prevColor or self.PrevColor
		self.Highlight(self.PrevColor)
		self.Hover(nil)

		local reverseY = false

		local x, y = x or mouse.X, y or mouse.Y
		local maxX, maxY = mouse.ViewSizeX, mouse.ViewSizeY
		Lib.ShowGui(self.Gui)
		local sizeX, sizeY = self.Gui.Frame.AbsoluteSize.X, self.Gui.Frame.AbsoluteSize.Y

		if x + sizeX > maxX then
			x = self.ReverseX and x - sizeX or maxX - sizeX
		end
		if y + sizeY > maxY then
			reverseY = true
		end

		local closable = false
		if self.CloseEvent then
			self.CloseEvent:Disconnect()
		end

		self.CloseEvent = Main.TrackSignal(service.UserInputService.InputBegan, function(input)
			if
				not closable
				or (
					input.UserInputType ~= Enum.UserInputType.MouseButton1
					and input.UserInputType ~= Enum.UserInputType.Touch
				)
			then
				return
			end

			if not Lib.CheckMouseInGui(self.Gui.Frame) then
				self.CloseEvent:Disconnect()
				self:Close()
			end
		end)

		if reverseY then
			local newY = y - sizeY - (self.ReverseYOffset or 0)
			y = newY >= 0 and newY or 0
		end

		self.Gui.Frame.Position = UDim2.new(0, x, 0, y)

		Lib.FastWait()
		closable = true
	end

	funcs.Close = function(self)
		if self.CloseEvent then
			self.CloseEvent:Disconnect()
			self.CloseEvent = nil
		end
		self.Hover(nil)
		self.Gui.Parent = nil
		self.OnCancel:Fire()
	end

	local mt = { __index = funcs }

	local function new()
		local obj = setmetatable({
			OnPreview = Lib.Signal.new(),
			OnSelect = Lib.Signal.new(),
			OnCancel = Lib.Signal.new(),
			OnMoreColors = Lib.Signal.new(),
			PrevColor = Color3.new(0, 0, 0),
		}, mt)
		createGui(obj)
		return obj
	end

	return table.freeze({ new = new })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
