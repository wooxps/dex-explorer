--!strict

local Main, Lib, service, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	service = deps.service
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local funcs = {}
	local c3 = Color3.fromRGB
	local v2 = Vector2.new
	local ud2s = UDim2.fromScale
	local ud2o = UDim2.fromOffset
	local ud = UDim.new
	local max = math.max
	local new = Instance.new
	local ti = TweenInfo.new
	local corners = { "TLH", "TLV", "TRH", "TRV", "BLH", "BLV", "BRH", "BRV" }

	local function SetSize(self: any, object: GuiObject, size: UDim2, info: TweenInfo?): ()
		local tweens = self.SizeTweens
		if tweens and tweens[object] then
			tweens[object]:Cancel()
			tweens[object] = nil
		end
		if not info then
			object.Size = size
			return
		end
		if not tweens then
			tweens = {}
			self.SizeTweens = tweens
		end
		local tween = service.TweenService:Create(object, info, { Size = size })
		tweens[object] = tween
		tween:Play()
	end

	local function ripple(object, color)
		local circle = new("Frame")
		circle.BackgroundColor3 = color
		circle.BackgroundTransparency = 0.75
		circle.BorderSizePixel = 0
		circle.AnchorPoint = v2(0.5, 0.5)
		circle.Size = ud2o()
		circle.Position = ud2s(0.5, 0.5)
		circle.Parent = object
		local rounding = new("UICorner")
		rounding.CornerRadius = ud(1)
		rounding.Parent = circle

		local abssz = object.AbsoluteSize
		local size = max(abssz.X, abssz.Y) * 5 / 3

		service.TweenService
			:Create(circle, ti(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = ud2o(size, size) })
			:Play()
		service.TweenService
			:Create(
				circle,
				ti(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
				{ BackgroundTransparency = 1 }
			)
			:Play()

		service.Debris:AddItem(circle, 0.4)
	end

	local function buildStyle0()
		local checkbox = Create("ImageButton", {
			Name = "Checkbox",
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.fromOffset(16, 16),
		})
		Create("Frame", {
			Name = "ripples",
			Parent = checkbox,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
		})
		local outline = Create("Frame", {
			Name = "outline",
			Parent = checkbox,
			BackgroundColor3 = Color3.fromRGB(26, 26, 26),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(16, 16),
		})
		local filler = Create("Frame", {
			Name = "filler",
			Parent = outline,
			BackgroundColor3 = Color3.fromRGB(36, 36, 36),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(1, 1),
			Size = UDim2.fromOffset(14, 14),
		})
		Create("Frame", {
			Name = "top",
			Parent = filler,
			BackgroundColor3 = Color3.fromRGB(230, 230, 230),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(16, 0),
		})
		Create("Frame", {
			Name = "bottom",
			Parent = filler,
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = Color3.fromRGB(230, 230, 230),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 14),
			Size = UDim2.fromOffset(16, 0),
		})
		Create("Frame", {
			Name = "left",
			Parent = filler,
			BackgroundColor3 = Color3.fromRGB(230, 230, 230),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(0, 16),
		})
		Create("Frame", {
			Name = "right",
			Parent = filler,
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Color3.fromRGB(230, 230, 230),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.fromOffset(0, 16),
		})
		local checkmark = Create("Frame", {
			Name = "checkmark",
			Parent = filler,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(0, 20),
		})
		Create("ImageLabel", {
			Parent = checkmark,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = "rbxassetid://6234266378",
			Position = UDim2.fromScale(0.5, 0.5),
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(15, 11),
		})
		Create("Frame", {
			Name = "checkmark2",
			Parent = filler,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(12, 12),
			Visible = false,
		})
		Create("Frame", {
			Name = "middle",
			Parent = filler,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
		})
		Create("UICorner", {
			Parent = outline,
			CornerRadius = UDim.new(0, 2),
		})
		return checkbox
	end

	local function buildStyle1()
		local checkbox = Create("ImageButton", {
			Name = "Checkbox",
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.fromOffset(16, 16),
		})
		Create("Frame", {
			Name = "ripples",
			Parent = checkbox,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Size = UDim2.fromScale(1, 1),
		})
		local outline = Create("Frame", {
			Name = "outline",
			Parent = checkbox,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(16, 16),
		})
		local boxOutline = Create("Frame", {
			Name = "boxOutline",
			Parent = outline,
			BackgroundColor3 = c3(0, 0, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(16, 16),
		})
		local filler = Create("Frame", {
			Name = "filler",
			Parent = boxOutline,
			BackgroundColor3 = c3(36, 39, 45),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.fromOffset(16, 16),
		})
		Create("ImageLabel", {
			Name = "stateImage",
			Parent = outline,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			Image = (Main.GetStudioIcon and Main.GetStudioIcon("prop/checkbox_off")) or "",
			ScaleType = Enum.ScaleType.Fit,
			Visible = false,
		})
		Create("Frame", {
			Name = "tl_h",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(1, 1),
			Size = UDim2.fromOffset(2, 1),
		})
		Create("Frame", {
			Name = "tl_v",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(1, 1),
			Size = UDim2.fromOffset(1, 2),
		})
		Create("Frame", {
			Name = "tr_h",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -3, 0, 1),
			Size = UDim2.fromOffset(2, 1),
		})
		Create("Frame", {
			Name = "tr_v",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -2, 0, 1),
			Size = UDim2.fromOffset(1, 2),
		})
		Create("Frame", {
			Name = "bl_h",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.new(0, 1, 1, -2),
			Size = UDim2.fromOffset(2, 1),
		})
		Create("Frame", {
			Name = "bl_v",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.new(0, 1, 1, -3),
			Size = UDim2.fromOffset(1, 2),
		})
		Create("Frame", {
			Name = "br_h",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -3, 1, -2),
			Size = UDim2.fromOffset(2, 1),
		})
		Create("Frame", {
			Name = "br_v",
			Parent = filler,
			BackgroundColor3 = c3(118, 124, 136),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -2, 1, -3),
			Size = UDim2.fromOffset(1, 2),
		})
		return checkbox
	end

	local function initGui(self, frame)
		local checkbox = frame or ((self.Style == 0) and buildStyle0() or buildStyle1())
		local outline = checkbox:FindFirstChild("outline")
		local boxOutline = outline and outline:FindFirstChild("boxOutline")
		local filler = outline and outline:FindFirstChild("filler")
			or (boxOutline and boxOutline:FindFirstChild("filler"))
		if not outline or not filler then
			error("Checkbox visual hierarchy is missing outline/filler")
		end
		local checkmark = filler:FindFirstChild("checkmark")
		local ripples_container = checkbox:FindFirstChild("ripples")

		self.Gui = checkbox
		self.GuiElems = {
			Top = filler:FindFirstChild("top"),
			Bottom = filler:FindFirstChild("bottom"),
			Left = filler:FindFirstChild("left"),
			Right = filler:FindFirstChild("right"),
			Outline = outline,
			Filler = filler,
			BoxOutline = boxOutline,
			Checkmark = checkmark,
			Checkmark2 = filler:FindFirstChild("checkmark2"),
			Middle = filler:FindFirstChild("middle"),
			StateImage = outline:FindFirstChild("stateImage"),
			TLH = filler:FindFirstChild("tl_h"),
			TLV = filler:FindFirstChild("tl_v"),
			TRH = filler:FindFirstChild("tr_h"),
			TRV = filler:FindFirstChild("tr_v"),
			BLH = filler:FindFirstChild("bl_h"),
			BLV = filler:FindFirstChild("bl_v"),
			BRH = filler:FindFirstChild("br_h"),
			BRV = filler:FindFirstChild("br_v"),
			CornerTL = outline:FindFirstChild("cornerTL"),
			CornerTR = outline:FindFirstChild("cornerTR"),
			CornerBL = outline:FindFirstChild("cornerBL"),
			CornerBR = outline:FindFirstChild("cornerBR"),
		}

		checkbox.Activated:Connect(function()
			if self.Style == 0 then
				ripple(ripples_container, self.Disabled and self.Colors.Disabled or self.Colors.Primary)
			end
			if self.Disabled then
				return
			end
			self:SetState(not self.Toggled, true)
			self.OnInput:Fire()
		end)

		self:Paint()
	end

	local function SetEdges(self: any, collapsed: boolean, anim: boolean?): ()
		local elems = self.GuiElems
		if not elems.Top then
			return
		end
		local direction = collapsed and Enum.EasingDirection.In or Enum.EasingDirection.InOut
		local info = anim and ti(4 / 15, Enum.EasingStyle.Quart, direction) or nil
		local thickness = collapsed and 14 or 0
		local horizontal, vertical = ud2o(14, thickness), ud2o(thickness, 14)
		SetSize(self, elems.Top, horizontal, info)
		SetSize(self, elems.Bottom, horizontal, info)
		SetSize(self, elems.Left, vertical, info)
		SetSize(self, elems.Right, vertical, info)
	end

	funcs.Collapse = function(self, anim)
		SetEdges(self, true, anim)
	end

	funcs.Expand = function(self, anim)
		SetEdges(self, false, anim)
	end

	local function SetStateImage(self: any, key: string): ()
		local disabled = self.Disabled and Main.GetStudioIcon and Main.GetStudioIcon(key .. "_disabled")
		local asset = disabled or (Main.GetStudioIcon and Main.GetStudioIcon(key))
		if asset then
			Main.SetIcon(self.GuiElems.StateImage, asset)
			self.GuiElems.StateImage.ImageTransparency = if self.Disabled and not disabled then 0.5 else 0
			self.PendingImage = nil
		else
			self.PendingImage = key
		end
	end

	funcs.Paint = function(self)
		local guiElems = self.GuiElems

		if self.Style == 0 then
			local color_base = self.Disabled and self.Colors.Disabled
			guiElems.Outline.BackgroundColor3 = color_base
				or (self.Toggled and self.Colors.Primary)
				or self.Colors.Secondary
			local walls_color = color_base or self.Colors.Primary
			guiElems.Top.BackgroundColor3 = walls_color
			guiElems.Bottom.BackgroundColor3 = walls_color
			guiElems.Left.BackgroundColor3 = walls_color
			guiElems.Right.BackgroundColor3 = walls_color
		else
			local isUnchecked = self.Toggled == false
			local accent = self.Disabled and self.Colors.DisabledAccent or self.Colors.Highlight
			local fill = self.Disabled and self.Colors.DisabledBackground or self.Colors.Background

			if guiElems.BoxOutline then
				guiElems.BoxOutline.Visible = isUnchecked
				guiElems.BoxOutline.BackgroundTransparency = 1
			end
			if guiElems.Filler then
				guiElems.Filler.Visible = isUnchecked
				guiElems.Filler.BackgroundColor3 = fill
			end
			for _, key in corners do
				local seg = guiElems[key]
				if seg then
					seg.Visible = isUnchecked
					seg.BackgroundColor3 = accent
				end
			end

			self.PaintedState = self.Toggled
			self.PaintedDisabled = self.Disabled
			self.PaintedAccent = accent
			self.PaintedFill = fill
			self.PendingImage = nil
			if guiElems.StateImage then
				guiElems.StateImage.Visible = not isUnchecked
				if not isUnchecked then
					local key = if self.Toggled == true then "prop/checkbox_on"
						elseif self.Toggled == nil then "prop/checkbox_mix" else "prop/checkbox_off"
					SetStateImage(self, key)
				end
			end
		end
	end

	funcs.SetState = function(self, val, anim)
		self.Toggled = val
		if self.Style ~= 0 then
			if self.PaintedState ~= val or self.PaintedDisabled ~= self.Disabled
				or self.PaintedAccent ~= (self.Disabled and self.Colors.DisabledAccent or self.Colors.Highlight)
				or self.PaintedFill ~= (self.Disabled and self.Colors.DisabledBackground or self.Colors.Background)
			then
				self:Paint()
			elseif self.PendingImage then
				SetStateImage(self, self.PendingImage)
			end
			return
		end

		if self.OutlineColorTween then
			self.OutlineColorTween:Cancel()
			self.OutlineColorTween = nil
		end
		local size = ud2o(val and 14 or 0, 20)
		if anim then
			local direction = val and Enum.EasingDirection.Out or Enum.EasingDirection.In
			local tween = service.TweenService:Create(
				self.GuiElems.Outline,
				ti(4 / 15, Enum.EasingStyle.Circular, direction),
				{ BackgroundColor3 = val and self.Colors.Primary or self.Colors.Secondary }
			)
			self.OutlineColorTween = tween
			tween:Play()
			task.delay(0.15, function()
				if self.OutlineColorTween ~= tween then
					return
				end
				self:Paint()
				local style = val and Enum.EasingStyle.Bounce or Enum.EasingStyle.Quad
				SetSize(self, self.GuiElems.Checkmark, size, ti(val and 2 / 15 or 1 / 15, style, Enum.EasingDirection.Out))
			end)
		else
			self:Paint()
			SetSize(self, self.GuiElems.Checkmark, size, nil)
		end
		if val then
			self:Collapse(anim)
		else
			self:Expand(anim)
		end
	end

	local mt = { __index = funcs }

	local function new(style)
		local obj = setmetatable({
			Toggled = false,
			Disabled = false,
			OnInput = Lib.Signal.new(),
			Style = style or 0,
			Colors = {
				Background = c3(36, 39, 45),
				CheckedBackground = c3(243, 246, 250),
				Primary = c3(31, 34, 39),
				Secondary = c3(78, 84, 95),
				CheckedOutline = c3(171, 177, 186),
				Highlight = c3(118, 124, 136),
				CheckedHighlight = c3(255, 255, 255),
				Middle = c3(171, 177, 186),
				BoxOutline = c3(60, 65, 73),
				Disabled = c3(71, 74, 80),
				DisabledBackground = c3(44, 47, 53),
				DisabledCheck = c3(102, 106, 114),
				DisabledAccent = c3(84, 88, 96),
				DisabledBoxOutline = c3(55, 59, 65),
			},
		}, mt)
		initGui(obj)
		return obj
	end

	local function fromFrame(frame)
		local obj = setmetatable({
			Toggled = false,
			Disabled = false,
			OnInput = Lib.Signal.new(),
			Style = 1,
			Colors = {
				Background = c3(36, 39, 45),
				CheckedBackground = c3(243, 246, 250),
				Primary = c3(31, 34, 39),
				Secondary = c3(78, 84, 95),
				CheckedOutline = c3(171, 177, 186),
				Highlight = c3(118, 124, 136),
				CheckedHighlight = c3(255, 255, 255),
				Middle = c3(171, 177, 186),
				BoxOutline = c3(60, 65, 73),
				Disabled = c3(71, 74, 80),
				DisabledBackground = c3(44, 47, 53),
				DisabledCheck = c3(102, 106, 114),
				DisabledAccent = c3(84, 88, 96),
				DisabledBoxOutline = c3(55, 59, 65),
			},
		}, mt)
		initGui(obj, frame)
		return obj
	end

	return table.freeze({ new = new, fromFrame = fromFrame })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
