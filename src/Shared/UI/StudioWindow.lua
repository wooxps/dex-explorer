--!strict

local Main, Lib, Apps, Settings, service, plr, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	Apps = deps.Apps
	Settings = deps.Settings
	service = deps.service
	plr = deps.plr
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local funcs = {}
	local static =
		{ MinWidth = 200, FreeWidth = 200, DragThreshold = 7, BeforeSideVisibilityChange = Lib.Signal.new() }
	local mouse = plr:GetMouse()
	local sidesGui, alignIndicator
	local visibleWindows = {}
	local leftSide = { Width = 340, Windows = {}, ResizeCons = {}, Hidden = true }
	local rightSide = { Width = 340, Windows = {}, ResizeCons = {}, Hidden = true }

	local displayOrderStart
	local sideDisplayOrder
	local sideTweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tweens = {}
	local isA = game.IsA

	local theme = {
		MainColor1 = Color3.fromRGB(52, 52, 52),
		MainColor2 = Color3.fromRGB(45, 45, 45),
		Button = Color3.fromRGB(60, 60, 60),
	}

	local inputService = service.UserInputService
	local resizeCursorOwner
	local resizeDragOwner, resizeDragDirection
	local resizeTargets = setmetatable({}, { __mode = "k" })

	local function resizeCursorInfo(dir)
		if dir == "N" or dir == "S" or dir == "V" then
			return "cursor/qt_split_vertical_32", 0, 32
		elseif dir == "E" or dir == "W" or dir == "H" then
			return "cursor/qt_split_horizontal_32", 0, 32
		elseif dir == "NE" or dir == "SW" then
			return "cursor/windows_resize_nesw_32", 0, 32, 8, 8
		end
		return "cursor/windows_resize_nwse_32", 0, 32, 8, 8
	end

	local function currentMousePosition(fallback)
		local ok, pos = pcall(function()
			return inputService:GetMouseLocation()
		end)
		if ok and pos then
			return pos
		end
		if fallback then
			return fallback
		end
		return Vector2.new(mouse.X or 0, mouse.Y or 0)
	end

	local cursorOwner, cursorKey, cursorIcon, cursorSurface, cursorDetector
	local cursorTarget, cursorProperty, previousIcon, previousEnabled
	local function clearCursor(owner)
		if not cursorOwner or (owner and cursorOwner ~= owner) then return end
		if cursorDetector then cursorDetector:Destroy() end
		cursorSurface, cursorDetector = nil, nil
		if cursorTarget[cursorProperty] == cursorIcon then
			cursorTarget[cursorProperty] = previousIcon
		end
		if not previousEnabled then inputService.MouseIconEnabled = false end
		cursorOwner, cursorKey = nil, nil
	end
	local function setCursor(owner, key, fallback, surface)
		if cursorOwner == owner and cursorKey == key and cursorSurface == surface then return true end
		local icon = fallback or (Main.GetStudioAsset and Main.GetStudioAsset(key))
		if not icon then return false end
		if not cursorOwner then
			local ok, saved = pcall(function()
				local original = inputService.MouseIcon
				inputService.MouseIcon = icon
				return original
			end)
			if ok then
				cursorTarget, cursorProperty, previousIcon = inputService, "MouseIcon", saved
			else
				cursorTarget, cursorProperty, previousIcon = mouse, "Icon", mouse.Icon
				mouse.Icon = icon
			end
			previousEnabled = inputService.MouseIconEnabled
			if not previousEnabled then inputService.MouseIconEnabled = true end
		else
			local current = cursorTarget[cursorProperty]
			if current ~= cursorIcon then previousIcon = current end
			cursorTarget[cursorProperty] = icon
		end
		if cursorSurface ~= surface then
			if cursorDetector then cursorDetector:Destroy() end
			cursorDetector = nil
			cursorSurface = surface
			if surface then
				cursorDetector = Instance.new("UIDragDetector")
				cursorDetector.ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset
				cursorDetector.CursorIcon = icon
				cursorDetector.ActivatedCursorIcon = icon
				cursorDetector.Parent = surface
			end
		elseif cursorDetector then
			cursorDetector.CursorIcon = icon
			cursorDetector.ActivatedCursorIcon = icon
		end
		cursorOwner, cursorKey, cursorIcon = owner, key, icon
		return true
	end
	static.SetTextCursor = function(owner, enabled)
		if enabled and not resizeCursorOwner and not resizeDragOwner then
			setCursor(owner, "cursor/text_ibeam", "rbxasset://textures/Cursors/KeyboardMouse/IBeamCursor.png", owner)
		else
			clearCursor(owner)
		end
	end
	static.SetHandleCursor = function(owner, key, surface)
		if key and not resizeCursorOwner and not resizeDragOwner and setCursor(owner, key, nil, surface) then return end
		clearCursor(owner)
	end
	local resizeCursorDirection, resizeCursorGui, resizeCursorImage
	local resizeCursorPreviousEnabled, resizeCursorPreviousIcon

	local function ensureResizeCursorGui()
		if resizeCursorGui and resizeCursorGui.Parent and resizeCursorImage then
			return true
		end
		resizeCursorGui = Create("ScreenGui", {
			Name = "DeXResizeCursor",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = (Main.DisplayOrders.Core or Main.DisplayOrders.Menu or 100000) + 100,
		})
		resizeCursorGui:SetAttribute("DexCursorOverlay", true)
		resizeCursorImage = Create("ImageLabel", {
			Name = "Cursor",
			Parent = resizeCursorGui,
			Visible = false,
			Active = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(32, 32),
			ZIndex = 1000,
			ScaleType = Enum.ScaleType.Fit,
			ResampleMode = Enum.ResamplerMode.Pixelated,
		})
		Lib.ShowGui(resizeCursorGui)
		return resizeCursorGui.Parent ~= nil
	end

	local function readMouseIcon()
		local ok, current = pcall(function()
			return inputService.MouseIcon
		end)
		if ok and type(current) == "string" then
			return current
		end
		ok, current = pcall(function()
			return mouse.Icon
		end)
		return ok and current or ""
	end

	local function readMouseIconEnabled()
		local ok, current = pcall(function()
			return inputService.MouseIconEnabled
		end)
		return ok and current ~= false
	end

	local function restoreNativeCursor()
		local enabled = resizeCursorPreviousEnabled
		local icon = resizeCursorPreviousIcon or ""
		pcall(function()
			inputService.MouseIcon = icon
		end)
		pcall(function()
			mouse.Icon = icon
		end)
		if enabled ~= nil then
			pcall(function()
				inputService.MouseIconEnabled = enabled
			end)
		end
	end

	local function moveResizeCursor(pos)
		if not resizeCursorImage or not resizeCursorImage.Visible then
			return
		end
		pos = currentMousePosition(pos)
		resizeCursorImage.Position = UDim2.fromOffset(math.floor(pos.X + 0.5), math.floor(pos.Y + 0.5))
	end
	local function showResizeCursor(owner, dir, pos)
		if
			resizeCursorOwner == owner
			and resizeCursorDirection == dir
			and resizeCursorImage
			and resizeCursorImage.Visible
		then
			pcall(function()
				inputService.MouseIconEnabled = false
			end)
			moveResizeCursor(pos)
			return
		end
		local key, rotation, size, hotX, hotY = resizeCursorInfo(dir)
		local asset = Main.GetStudioIcon and Main.GetStudioIcon(key)
		if not asset or not ensureResizeCursorGui() then
			return
		end
		if not resizeCursorOwner then
			clearCursor()
			resizeCursorPreviousEnabled = readMouseIconEnabled()
			resizeCursorPreviousIcon = readMouseIcon()
		end
		resizeCursorOwner = owner
		resizeCursorDirection = dir
		Main.SetIcon(resizeCursorImage, asset)
		resizeCursorImage.Size = UDim2.fromOffset(size, size)
		resizeCursorImage.AnchorPoint = Vector2.new((hotX or size / 2) / size, (hotY or size / 2) / size)
		resizeCursorImage.Rotation = rotation
		resizeCursorImage.Visible = true
		pcall(function()
			inputService.MouseIconEnabled = false
		end)
		moveResizeCursor(pos)
	end

	local function clearResizeCursor(owner, force)
		if not resizeCursorOwner or not force and resizeCursorOwner ~= owner then
			return
		end
		resizeCursorOwner = nil
		resizeCursorDirection = nil
		if resizeCursorImage then
			resizeCursorImage.Visible = false
		end
		restoreNativeCursor()
		resizeCursorPreviousEnabled = nil
		resizeCursorPreviousIcon = nil
	end

	local function registerResizeTarget(resizer, dir, enabled)
		resizeTargets[resizer] = { Dir = dir, Enabled = enabled }
	end
	static.BindSplitterCursor = function(gui, enabled)
		registerResizeTarget(gui, "H", enabled)
		local control = {}
		function control:Begin(pos)
			resizeDragOwner = gui
			resizeDragDirection = "H"
			showResizeCursor(gui, "H", pos)
		end
		function control:End()
			if resizeDragOwner == gui then
				resizeDragOwner = nil
				resizeDragDirection = nil
			end
			clearResizeCursor(gui)
		end
		Main.AddCleanup(function()
			control:End()
			resizeTargets[gui] = nil
		end)
		return control
	end

	local function ContainsResizePoint(resizer: GuiObject, pos: Vector2, corner: GuiObject?): boolean
		if not resizer.Parent or not resizer.Visible then return false end
		local p, size = resizer.AbsolutePosition, resizer.AbsoluteSize
		local x, y = pos.X - p.X, pos.Y - p.Y
		if x < 0 or x >= size.X or y < 0 or y >= size.Y then return false end
		if not corner then return true end
		local inset = corner.AbsoluteSize
		return x <= inset.X or y <= inset.Y or x >= size.X - inset.X - 1 or y >= size.Y - inset.Y - 1
	end

	local function pointInResizeTarget(resizer, pos, corner)
		local ok, result = pcall(ContainsResizePoint, resizer, pos, corner)
		return ok and result or false
	end

	local function refreshResizeCursor(pos)
		if resizeDragOwner then
			showResizeCursor(resizeDragOwner, resizeDragDirection, pos)
			return
		end
		if not pos then
			return
		end
		for _, window in visibleWindows do
			if not window.Resizable or not window.ResizableInternal or window.Closed then continue end
			local controls = window.GuiElems.ResizeControls
			if not pointInResizeTarget(controls, pos, window.ResizeCorner) then continue end
			for handle, direction in window.ResizeDirections do
				if pointInResizeTarget(handle, pos) then
					showResizeCursor(handle, direction, pos)
					return
				end
			end
		end
		for resizer, data in resizeTargets do
			local enabled = true
			if data.Enabled then
				local ok, result = pcall(data.Enabled)
				enabled = ok and result
			end
			if enabled and pointInResizeTarget(resizer, pos) then
				showResizeCursor(resizer, data.Dir, pos)
				return
			end
		end
		if resizeCursorOwner then
			clearResizeCursor(resizeCursorOwner)
		end
	end

	Main.TrackSignal(inputService.InputChanged, function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if resizeDragOwner then
				return
			end
			refreshResizeCursor(input.Position)
		end
	end)

	Main.AddCleanup(function()
		clearCursor()
		resizeDragOwner = nil
		resizeDragDirection = nil
		clearResizeCursor(nil, true)
		if resizeCursorGui then
			pcall(function()
				resizeCursorGui:Destroy()
			end)
		end
		resizeCursorGui = nil
		resizeCursorImage = nil
		clearCursor()
	end)

	local function stopTweens()
		for i = 1, #tweens do
			tweens[i]:Cancel()
		end
		tweens = {}
	end

	local function setResizeHover(self, resizer, hovered)
		if self.ResizeHandleStyle == "Dock" then
			resizer.BackgroundTransparency = 1
			local bar = resizer:FindFirstChild("ResizeBar")
			if bar then
				bar.Visible = true
				bar.BackgroundColor3 = hovered and theme.MainColor2 or theme.Button
			end
			if #resizer.Name > 5 then
				local controls = self.GuiElems.ResizeControls
				for _, edge in ipairs({ "North", "South", "East", "West" }) do
					if resizer.Name:find(edge, 1, true) then
						local strip = controls[edge]:FindFirstChild("ResizeBar")
						if strip then
							strip.BackgroundColor3 = hovered and theme.MainColor2 or theme.Button
						end
					end
				end
			end
		else
			resizer.BackgroundTransparency = hovered and 0.5 or 1
		end
	end
	local function resizeHook(self, resizer, dir)
		self.ResizeDirections = self.ResizeDirections or {}
		self.ResizeDirections[resizer] = dir
		if dir == "NW" then self.ResizeCorner = resizer end

		local guiMain = self.GuiElems.Main

		resizer.MouseEnter:Connect(function()
			if resizeDragOwner and resizeDragOwner ~= resizer then
				return
			end
			setResizeHover(self, resizer, true)
			if self.Resizable and self.ResizableInternal then
				showResizeCursor(resizer, dir)
			end
		end)
		resizer.MouseLeave:Connect(function()
			if self.Resizing ~= resizer then
				clearResizeCursor(resizer)
			end
			if self.ResizeHandleStyle == "Dock" and self.Resizing ~= resizer then
				setResizeHover(self, resizer, false)
			end
		end)
		resizer.InputBegan:Connect(function(input)
			if
				not resizeDragOwner
				and not self.Dragging
				and not self.Resizing
				and self.Resizable
				and self.ResizableInternal
			then
				local isH = dir:find("[WE]") and true
				local isV = dir:find("[NS]") and true
				local signX = dir:find("W", 1, true) and -1 or 1
				local signY = dir:find("N", 1, true) and -1 or 1

				if self.Minimized and isV then
					return
				end

				if
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then
					local releaseEvent, mouseEvent, resizeFrame

					local touch = input.UserInputType == Enum.UserInputType.Touch and input or nil
					local startPointer = touch and touch.Position or currentMousePosition(input.Position)
					local startSizeX, startSizeY = self.SizeX, self.SizeY
					local startPosition = guiMain.Position
					local startTop = guiMain.AbsolutePosition.Y

					self.Resizing = resizer
					resizeDragOwner = resizer
					resizeDragDirection = dir
					showResizeCursor(resizer, dir, input.Position)
					self:StopTweens()

					releaseEvent = Main.TrackSignal(service.UserInputService.InputEnded, function(input)
						if
							input == touch or (not touch and input.UserInputType == Enum.UserInputType.MouseButton1)
						then
							if resizeFrame then
								resizeFrame:Flush()
								resizeFrame:Cancel()
							end
							releaseEvent:Disconnect()
							if mouseEvent then
								mouseEvent:Disconnect()
							end
							self.Resizing = false
							resizeDragOwner = nil
							resizeDragDirection = nil
							setResizeHover(self, resizer, false)
							refreshResizeCursor(input.Position)
						end
					end)

					resizeFrame = Lib.FrameTask(function(position)
						if
							self.Resizing == resizer
							and not self.Closed
							and resizer.Parent
							and self.Resizable
							and self.ResizableInternal
						then
							local pointer = touch and position or currentMousePosition(position)
							if not touch then
								showResizeCursor(resizer, dir, pointer)
							end
							local deltaX = math.floor(pointer.X - startPointer.X + 0.5)
							local deltaY = math.floor(pointer.Y - startPointer.Y + 0.5)
							if startSizeX + deltaX * signX < self.MinX then
								deltaX = signX * (self.MinX - startSizeX)
							end
							if startSizeY + deltaY * signY < self.MinY then
								deltaY = signY * (self.MinY - startSizeY)
							end
							if signY < 0 and startTop + deltaY < 0 then
								deltaY = -startTop
							end
							local position = startPosition
								+ UDim2.new(0, signX < 0 and deltaX or 0, 0, signY < 0 and deltaY or 0)
							self.SizeX = startSizeX + (isH and deltaX * signX or 0)
							self.SizeY = startSizeY + (isV and deltaY * signY or 0)
							local size = UDim2.new(
								0,
								self.SizeX,
								0,
								self.Minimized and (self.TitleBarHeight or 28) or self.SizeY
							)
							if guiMain.Position ~= position then
								guiMain.Position = position
							end
							if guiMain.Size ~= size then
								guiMain.Size = size
								if self.OnResizeApplied then
									self:OnResizeApplied()
								end
							end
						end
					end)
					mouseEvent = Main.TrackSignal(service.UserInputService.InputChanged, function(input)
						if
							input == touch
							or (not touch and input.UserInputType == Enum.UserInputType.MouseMovement)
						then
							resizeFrame:Push(input.Position)
						end
					end)
				end
			end
		end)

		resizer.InputEnded:Connect(function(input)
			if
				(
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				) and self.Resizing ~= resizer
			then
				setResizeHover(self, resizer, false)
			end
		end)
	end

	local updateWindows

	local function moveToTop(window: any): ()
		if window.Closed or window.Aligned or visibleWindows[1] == window then return end
		local found = table.find(visibleWindows, window)
		if not found then return end
		table.remove(visibleWindows, found)
		table.insert(visibleWindows, 1, window)
		local top = displayOrderStart + #visibleWindows
		for index = 1, found do
			visibleWindows[index].Gui.DisplayOrder = top - index
		end
	end

	local function measureSide(windows)
		local height = math.max(0, sidesGui.AbsoluteSize.Y - math.max(0, #windows - 1) * 4)
		local sizes, total, current, needed, minimum = {}, 0, 0, 0, 0
		for _, win in windows do
			total += win.SizeY
			minimum += win.MinY or 100
		end
		if minimum > height then
			local used = 0
			for i, win in windows do
				used += win.MinY or 100
				local edge = math.round(height * used / minimum)
				sizes[i] = edge - current
				current = edge
			end
			return sizes
		end
		for i, win in ipairs(windows) do
			if i == #windows then
				sizes[i] = height - current
				needed = math.max(0, (win.MinY or 100) - sizes[i])
			else
				sizes[i] = math.max(math.floor(win.SizeY * height / math.max(1, total)), win.MinY or 100)
			end
			current += sizes[i]
		end
		if needed > 0 then
			for i = #windows - 1, 1, -1 do
				local size = math.max(sizes[i] - needed, windows[i].MinY or 100)
				needed -= sizes[i] - size
				sizes[i] = size
			end
			sizes[#windows] = (windows[#windows].MinY or 100) - needed
		end
		return sizes
	end

	local function previewDock(side, window, pos)
		local windows = table.clone(side.Windows)
		table.insert(windows, pos, window)
		local sizes = measureSide(windows)
		local y = 0
		for i = 1, pos - 1 do
			y += sizes[i] + 4
		end
		local inset = side.EdgeInset or 0
		local x = if side == leftSide then inset else sidesGui.AbsoluteSize.X - side.Width - inset
		alignIndicator.Indicator.Position = UDim2.fromOffset(x, y)
		alignIndicator.Indicator.Size = UDim2.fromOffset(side.Width, sizes[pos])
	end

	local function sideHasRoom(side, neededSize)
		if #side.Windows >= Apps.WindowLayout.MaxPanes then return false end
		local maxY = sidesGui.AbsoluteSize.Y - (#side.Windows * 4)
		local inc = 0
		for i, v in side.Windows do
			inc = inc + (v.MinY or 100)
			if inc > maxY - neededSize then
				return false
			end
		end

		return true
	end

	local function getSideInsertPos(side: any, curY: number): number
		for index, window in side.Windows do
			if curY <= window.PosY + window.SizeY / 2 then return index end
		end
		return #side.Windows + 1
	end

	local dockSides = { leftSide, rightSide }
	local guides, shown = {}, {}
	local dragOwner

	local function ShowGuide(name: string, x: number, y: number, px: number, py: number, split: boolean): number?
		local show = guides[name]
		if not show then
			show = Apps.WindowLayout.CreateDockGuide(alignIndicator, name)
			guides[name] = show
		end
		shown[name] = true
		return show(x, y, px, py, split)
	end

	local function DockTarget(window: any, x: number, y: number): any
		local screen = sidesGui.AbsoluteSize
		table.clear(shown)
		local target
		for _, side in dockSides do
			local left = side == leftSide
			local inset = side.EdgeInset or 0
			local empty = #side.Windows == 0 or side.Hidden
			local edge = if left then inset else screen.X - inset
			local distance = if left then x - edge else edge - x
			local room = sideHasRoom(side, window.MinY or 100)
			if not window.Dock then
				if room and distance <= (if empty then 48 else side.Width) then
					local index = getSideInsertPos(side, y)
					previewDock(side, window, index)
					target = { Side = side, Index = index }
					break
				end
			elseif empty then
				local cx = if left then edge + 32 else edge - 32
				if room and ShowGuide(if left then "Left" else "Right", cx, math.floor(screen.Y / 2), x, y, false) == 0 then
					local index = getSideInsertPos(side, y)
					previewDock(side, window, index)
					target = { Side = side, Index = index }
				end
			elseif distance >= 0 and distance <= side.Width then
				for index, peer in side.Windows do
					local main = peer.GuiElems.Main
					local pos, size = main.AbsolutePosition, main.AbsoluteSize
					if y < pos.Y or y >= pos.Y + size.Y or x < pos.X or x >= pos.X + size.X then continue end
					local cx, cy = math.floor(pos.X + size.X / 2), math.floor(pos.Y + size.Y / 2)
					if not peer.Dock then window.Dock:Attach(peer) end
					local available = peer.SizeY - 4
					local maximum = available - (peer.MinY or 100)
					local minimum = window.MinY or 100
					local direction = ShowGuide("Group", cx, cy, x, y, room)
					if direction == 0 then
						alignIndicator.Indicator.Position = UDim2.fromOffset(pos.X, pos.Y)
						alignIndicator.Indicator.Size = UDim2.fromOffset(size.X, size.Y)
						target = { Side = side, Group = peer }
					elseif direction and maximum < minimum then
						local insert = if direction == -1 then index else index + 1
						previewDock(side, window, insert)
						target = { Side = side, Index = insert }
					elseif direction then
						local above = direction == -1
						local height = math.clamp(math.floor(available / 2), minimum, maximum)
						target = {
							Side = side, Index = if above then index else index + 1,
							Anchor = peer, Height = height, Remaining = available - height,
						}
						local top = if above then pos.Y else pos.Y + target.Remaining + 4
						alignIndicator.Indicator.Position = UDim2.fromOffset(pos.X, top)
						alignIndicator.Indicator.Size = UDim2.fromOffset(side.Width, height)
					end
					break
				end
			end
		end
		for name in guides do alignIndicator[name].Visible = shown[name] == true end
		return target
	end

	local function BeginWindowDrag(self: any, input: InputObject, fromTab: any?): ()
		local touch = input.UserInputType == Enum.UserInputType.Touch
		if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if dragOwner or self.Closed or not self.Draggable or leftSide.Resizing or rightSide.Resizing then return end
		local main = self.GuiElems.Main
		local source = if fromTab then fromTab.GuiElems.Main else main
		local start, origin, width = input.Position, source.AbsolutePosition, source.AbsoluteSize.X
		local offX, offY = start.X - origin.X, start.Y - origin.Y
		if not fromTab and self.GuiElems.Close and offX >= width - 42 then return end
		local inputService = service.UserInputService
		local connections, heights = {}, {}
		local side, slot, order, height = self.Side, self.DockSlot, self.SidePos, self.SizeY
		local peer, tabIndex, prior, edgeIndex, target
		dragOwner = self

		local function Finish(cancelled: boolean): ()
			if dragOwner ~= self then return end
			dragOwner = nil
			for _, connection in connections do connection:Disconnect() end
			if not self.Dragging then
				if fromTab and fromTab.FinishTab then fromTab.FinishTab(cancelled) end
				return
			end
			self.Dragging = false
			alignIndicator.Parent = nil
			if self.Closed then return end
			if cancelled then
				if peer and peer.Side == side then
					self.Dock:Join(self, peer, tabIndex)
					if prior ~= self and prior.DockSlot then self.Dock:Select(prior) end
				elseif edgeIndex then
					self:SetAligned(true)
					self.Side, self.SidePos, self.SizeY = side, order, height
					self.Dock:Park(self, true, edgeIndex)
					updateWindows(true)
					self.Dock:Peek(self.DockSlot)
				elseif side then
					self:AlignTo(side, order, height, true)
					for member, saved in heights do member.SizeY = saved end
					updateWindows(true)
				else
					main.Position = UDim2.fromOffset(origin.X, origin.Y)
				end
			elseif target and target.Group then
				if target.Group.Side == target.Side then self.Dock:Join(self, target.Group) end
			elseif target then
				if target.Anchor and target.Anchor.Side == target.Side then
					target.Anchor.SizeY = target.Remaining
				end
				self:AlignTo(target.Side, target.Index, target.Height)
			end
			if not self.Aligned then
				self.PosX, self.PosY = main.Position.X.Offset, main.Position.Y.Offset
				self:MoveInBoundary()
			end
		end

		connections[1] = Main.TrackSignal(inputService.InputEnded, function(ended: InputObject)
			if ended == input or (not touch and ended.UserInputType == Enum.UserInputType.MouseButton1) then
				Finish(ended.UserInputState == Enum.UserInputState.Cancel)
			end
		end)
		connections[2] = Main.TrackSignal(inputService.InputBegan, function(key: InputObject)
			if key.KeyCode == Enum.KeyCode.Escape then Finish(true) end
		end)
		connections[3] = Main.TrackSignal(inputService.WindowFocusReleased, function() Finish(true) end)
		connections[4] = Main.TrackSignal(inputService.InputChanged, function(moved: InputObject)
			if touch then
				if moved ~= input then return end
			elseif moved.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
			if self.Closed or not self.Draggable then Finish(true) return end
			local x, y = moved.Position.X, moved.Position.Y
			if not self.Dragging then
				local distance = math.abs(x - start.X) + math.abs(y - start.Y)
				local threshold = Settings.Window.DragThreshold or Lib.Window.DragThreshold or 7
				if fromTab then
					if self.DockSlot ~= slot or slot.Active ~= fromTab or not fromTab.MoveTab then Finish(true) return end
					if math.abs(y - start.Y) <= fromTab.TabStrip.Size.Y.Offset then
						if distance > threshold or fromTab.TabMoved then fromTab.MoveTab(self, x - start.X) end
						return
					end
					fromTab.FinishTab(true)
				elseif distance <= threshold then
					return
				end
				self.Dragging = true
				if self.Alignable and not self.Dock and leftSide.Dock then leftSide.Dock:Attach(self) end
				self:StopTweens()
				if not side then
					self:Resize()
				else
					for _, member in side.Windows do heights[member] = member.SizeY end
					if slot then
						prior = slot.Active
						if slot.Edge then edgeIndex = table.find(side.Edges, slot) end
						tabIndex = table.find(slot.Tabs, self)
						peer = slot.Tabs[if tabIndex == 1 then 2 else 1]
						if prior ~= self then self.Dock:Select(self) end
					end
					self:SetAligned(false)
					if width > 0 then offX = math.round(offX * self.SizeX / width) end
					if fromTab then offY = math.floor((self.TitleBarHeight or 28) / 2) end
				end
			end
			main.Position = UDim2.fromOffset(x - offX, math.max(0, y - offY))
			if not self.Alignable then return end
			target = DockTarget(self, x, y)
			alignIndicator.Indicator.Visible = target ~= nil
			if self.Dock or target then
				if not alignIndicator.Parent then Lib.ShowGui(alignIndicator) end
			else
				alignIndicator.Parent = nil
			end
		end)
	end

	local function focusInput(self, obj)
		if isA(obj, "GuiButton") then
			obj.MouseButton1Down:Connect(function()
				moveToTop(self)
			end)
		elseif isA(obj, "TextBox") then
			obj.Focused:Connect(function()
				moveToTop(self)
			end)
		end
	end

	local createGui = function(self)
		local function buildWindow(): ScreenGui
			local window = Create("ScreenGui", {
				Name = "Window",
			})
			local main = Create("Frame", {
				Name = "Main",
				Parent = window,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0.40000000596046, 0.40000000596046),
				Size = UDim2.fromOffset(300, 300),
			})
			local content = Create("Frame", {
				Name = "Content",
				Parent = main,
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 20),
				Size = UDim2.new(1, 0, 1, -20),
				ClipsDescendants = true,
			})
			Create("Frame", {
				Name = "Line",
				Parent = content,
				BackgroundColor3 = Color3.fromRGB(33, 33, 33),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 1),
			})
			local topBar = Create("TextButton", {
				Name = "TopBar",
				Parent = main,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(52, 52, 52),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 20),
				Text = "",
			})
			Create("TextLabel", {
				Name = "Title",
				Parent = topBar,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.fromOffset(5, 0),
				Size = UDim2.new(1, -10, 0, 20),
				Text = "Window",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local close = Create("TextButton", {
				Name = "Close",
				Parent = topBar,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(32, 32, 32),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -18, 0, 2),
				Size = UDim2.fromOffset(16, 16),
				Text = "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
			})
			Create("ImageLabel", {
				Parent = close,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Image = Lib.PanelAsset("close") or "",
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.fromOffset(10, 10),
			})
			Create("UICorner", {
				Parent = main,
				CornerRadius = UDim.new(0, 4),
			})
			local minimize = Create("TextButton", {
				Name = "Minimize",
				Parent = topBar,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(32, 32, 32),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -36, 0, 2),
				Size = UDim2.fromOffset(16, 16),
				Text = "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
			})
			Create("ImageLabel", {
				Parent = minimize,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Image = Lib.PanelAsset("pin") or "rbxassetid://5034768003",
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.fromOffset(10, 10),
			})
			Create("UICorner", {
				Parent = minimize,
				CornerRadius = UDim.new(0, 4),
			})
			Create("ImageLabel", {
				Name = "Outlines",
				Parent = main,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Image = "rbxassetid://1427967925",
				Position = UDim2.fromOffset(-5, -5),
				ScaleType = Enum.ScaleType.Slice,
				Size = UDim2.new(1, 10, 1, 10),
				SliceCenter = Rect.new(6, 6, 25, 25),
				TileSize = UDim2.fromOffset(20, 20),
			})
			local resizeControls = Create("Frame", {
				Name = "ResizeControls",
				Parent = main,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(-5, -5),
				Size = UDim2.new(1, 10, 1, 10),
			})
			Create("Frame", {
				Name = "North",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -20, 0, 10),
			})
			Create("Frame", {
				Name = "South",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 10, 1, -10),
				Size = UDim2.new(1, -20, 0, 10),
			})
			Create("Frame", {
				Name = "NorthEast",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -10, 0, 0),
				Size = UDim2.fromOffset(10, 10),
			})
			Create("Frame", {
				Name = "East",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -10, 0, 10),
				Size = UDim2.new(0, 10, 1, -20),
			})
			Create("Frame", {
				Name = "West",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 10),
				Size = UDim2.new(0, 10, 1, -20),
			})
			Create("Frame", {
				Name = "SouthEast",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -10, 1, -10),
				Size = UDim2.fromOffset(10, 10),
			})
			Create("Frame", {
				Name = "NorthWest",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(10, 10),
			})
			Create("Frame", {
				Name = "SouthWest",
				Parent = resizeControls,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(70, 70, 70),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 1, -10),
				Size = UDim2.fromOffset(10, 10),
			})
			return window
		end
		local gui = buildWindow()

		local guiMain = gui.Main
		guiMain.Content.Position = UDim2.fromOffset(0, 28)
		guiMain.Content.Size = UDim2.new(1, 0, 1, -28)
		guiMain.Content.BackgroundColor3 = Settings.Theme.Main2
		guiMain.Content.Line.BackgroundColor3 = Settings.Theme.Outline2
		guiMain.TopBar.Size = UDim2.new(1, 0, 0, 28)
		guiMain.TopBar.BackgroundColor3 = Settings.Theme.Main1
		Lib.StudioText(guiMain.TopBar.Title)
		guiMain.TopBar.Title.TextColor3 = Settings.Theme.PlaceholderText
		guiMain.TopBar.Title.Position = UDim2.fromOffset(52, 0)
		guiMain.TopBar.Title.Size = UDim2.new(1, -104, 1, 0)
		guiMain.TopBar.Title.TextTruncate = Enum.TextTruncate.AtEnd
		for i, name in { "Close", "Minimize" } do
			local button = guiMain.TopBar[name]
			button.Position = UDim2.new(1, -20 * i, 0, 6)
			button.Size = UDim2.fromOffset(16, 16)
			button.ImageLabel.Position = UDim2.fromOffset(0, 0)
			button.ImageLabel.Size = UDim2.fromOffset(16, 16)
			button.ImageLabel.ScaleType = Enum.ScaleType.Fit
			button.ImageLabel.ImageColor3 = Color3.new(1, 1, 1)
			button.ZIndex = (guiMain.TopBar.ZIndex or 1) + 1
			button.ImageLabel.ZIndex = button.ZIndex + 1
		end
		guiMain.Outlines.ImageColor3 = Settings.Theme.Outline2
		local guiTopBar = guiMain.TopBar
		local guiResizeControls = guiMain.ResizeControls
		local focusStroke = Create("UIStroke", {
			Name = "FocusIndicator",
			Parent = guiMain,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Settings.Theme.Focus,
			Thickness = 2,
			Transparency = 1,
		})

		self.GuiElems.Main = guiMain
		self.GuiElems.TopBar = guiMain.TopBar
		self.GuiElems.Content = guiMain.Content
		self.GuiElems.Line = guiMain.Content.Line
		self.GuiElems.Outlines = guiMain.Outlines
		self.GuiElems.Title = guiTopBar.Title
		self.GuiElems.Close = guiTopBar.Close
		self.GuiElems.Minimize = guiTopBar.Minimize
		self.GuiElems.ResizeControls = guiResizeControls
		self.GuiElems.FocusIndicator = focusStroke
		self.ContentPane = guiMain.Content
		if Main.RegisterGuiFocusOwner then
			Main.RegisterGuiFocusOwner(gui, self)
			Main.RegisterGuiFocusOwner(guiMain, self)
		end
		if Main.RegisterFocusIndicator then
			Main.RegisterFocusIndicator(self, function(visible)
				if focusStroke.Parent then
					focusStroke.Transparency = visible and 0 or 1
				end
			end)
		end



		local ButtonDown = false
		guiTopBar.MouseButton1Down:Connect(function()
			ButtonDown = true
		end)
		guiTopBar.MouseButton1Up:Connect(function()
			ButtonDown = false
		end)

		if Settings.Window.TitleOnMiddle then
			self.GuiElems.Title.TextXAlignment = 2
			self.GuiElems.Title.Size = UDim2.new(1, -104, 1, 0)
		end

		if Settings.Window.Transparency then
			self.GuiElems.Content.BackgroundTransparency = Settings.Window.Transparency
		end

		guiTopBar.InputBegan:Connect(function(input)
			BeginWindowDrag(self, input)
		end)
		self.BeginTabDrag = BeginWindowDrag

		guiTopBar.Close.MouseButton1Click:Connect(function()
			if self.Closed then
				return
			end
			self:Close()
		end)

		guiTopBar.Minimize.MouseButton1Click:Connect(function()
			if self.Closed then
				return
			end
			if self.Aligned and self.Dock then
				self.Dock:Pin(self)
			elseif self.Aligned then
				self:SetAligned(false)
			else
				self:SetMinimized()
			end
		end)

		guiTopBar.Minimize.MouseButton2Click:Connect(function()
			if self.Closed then
				return
			end
			if self.Aligned and self.Dock then
				self:SetAligned(false)
			elseif not self.Aligned then
				self:SetMinimized(nil, 2)
				guiTopBar.Minimize.BackgroundTransparency = 1
			end
		end)

		guiMain.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				moveToTop(self)
			end
		end)

		guiMain:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			if self.TemporaryGeometry or (self.DockSlot and self.DockSlot.Edge) then return end
			local absPos = guiMain.AbsolutePosition
			self.PosX = absPos.X
			self.PosY = absPos.Y
		end)

		resizeHook(self, guiResizeControls.North, "N")
		resizeHook(self, guiResizeControls.NorthEast, "NE")
		resizeHook(self, guiResizeControls.East, "E")
		resizeHook(self, guiResizeControls.SouthEast, "SE")
		resizeHook(self, guiResizeControls.South, "S")
		resizeHook(self, guiResizeControls.SouthWest, "SW")
		resizeHook(self, guiResizeControls.West, "W")
		resizeHook(self, guiResizeControls.NorthWest, "NW")

		guiMain.Size = UDim2.new(0, self.SizeX, 0, self.SizeY)

		gui.DescendantAdded:Connect(function(obj)
			focusInput(self, obj)
		end)
		local descs = gui:GetDescendants()
		for i = 1, #descs do
			focusInput(self, descs[i])
		end

		self.MinimizeAnim = Lib.PanelButtonHover(guiTopBar.Minimize)
		self.CloseAnim = Lib.PanelButtonHover(guiTopBar.Close)

		return gui
	end

	local function getSideFramePos(side)
		local hidden = #side.Windows == 0 or side.Hidden
		local inset = side.EdgeInset or 0
		if side == leftSide then
			return UDim2.fromOffset(if hidden then -side.Width - 10 else inset, 0)
		end
		return UDim2.new(1, if hidden then 10 else -side.Width - inset, 0, 0)
	end

	local function updateSideFrames(noTween)
		stopTweens()
		leftSide.Frame.Size = UDim2.new(0, leftSide.Width, 1, 0)
		rightSide.Frame.Size = UDim2.new(0, rightSide.Width, 1, 0)
		leftSide.Frame.Resizer.Position = UDim2.new(0, leftSide.Width, 0, 0)
		rightSide.Frame.Resizer.Position = UDim2.new(0, -5, 0, 0)


		local leftHidden = #leftSide.Windows == 0 or leftSide.Hidden
		local rightHidden = #rightSide.Windows == 0 or rightSide.Hidden
		local leftPos = getSideFramePos(leftSide)
		local rightPos = getSideFramePos(rightSide)

		sidesGui.LeftToggle.Text = ""
		sidesGui.RightToggle.Text = ""
		Lib.SetSidebarIcon(sidesGui.LeftToggle, leftHidden, false)
		Lib.SetSidebarIcon(sidesGui.RightToggle, rightHidden, true)

		if not noTween then
			local function insertTween(...)
				local tween = service.TweenService:Create(...)
				tweens[#tweens + 1] = tween
				tween:Play()
			end
			insertTween(leftSide.Frame, sideTweenInfo, { Position = leftPos })
			insertTween(rightSide.Frame, sideTweenInfo, { Position = rightPos })
			insertTween(
				sidesGui.LeftToggle,
				sideTweenInfo,
				{ Position = UDim2.new(0, #leftSide.Windows == 0 and -28 or 4, 0, -32) }
			)
			insertTween(
				sidesGui.RightToggle,
				sideTweenInfo,
				{ Position = UDim2.new(1, #rightSide.Windows == 0 and 4 or -28, 0, -32) }
			)
		else
			leftSide.Frame.Position = leftPos
			rightSide.Frame.Position = rightPos
			sidesGui.LeftToggle.Position = UDim2.new(0, #leftSide.Windows == 0 and -28 or 4, 0, -32)
			sidesGui.RightToggle.Position = UDim2.new(1, #rightSide.Windows == 0 and 4 or -28, 0, -32)
		end
	end

	local function sideResized(side)
		if static.Dock then static.Dock:PositionEdges() end
		side.LayoutApplying = true
		local currentPos = 0
		local sideFramePos = getSideFramePos(side)
		local resizedWindows
		for i, v in side.Windows do
			v.SizeX = side.Width
			local main = v.GuiElems.Main
			local size = UDim2.fromOffset(side.Width, v.SizeY)
			local resized = main.Size ~= size
			if resized then
				main.Size = size
			end
			local position = UDim2.new(sideFramePos.X.Scale, sideFramePos.X.Offset, 0, currentPos)
			if main.Position ~= position then
				main.Position = position
			end
			if resized and v.OnResizeApplied then
				resizedWindows = resizedWindows or {}
				resizedWindows[#resizedWindows + 1] = v
			end
			currentPos = currentPos + v.SizeY + 4
			local divider = side.Dividers and side.Dividers[i]
			if divider then
				divider.Position = UDim2.new(1, -side.Width, 0, currentPos - 4)
			end
		end
		if side.UpdateSeams then
			side.UpdateSeams(true)
		end
		side.LayoutApplying = false
		if resizedWindows then
			for _, window in ipairs(resizedWindows) do
				window:OnResizeApplied()
			end
		end
	end

	local function sideResizerHook(resizer, dir, side, pos)
		registerResizeTarget(resizer, dir, function()
			return not side.Hidden and #side.Windows > 0
		end)

		local windows = side.Windows

		resizer.MouseEnter:Connect(function()
			if resizeDragOwner and resizeDragOwner ~= resizer then
				return
			end
			resizer.BackgroundColor3 = theme.MainColor2
			showResizeCursor(resizer, dir)
		end)
		resizer.MouseLeave:Connect(function()
			if side.Resizing ~= resizer then
				clearResizeCursor(resizer)
			end
		end)
		resizer.InputBegan:Connect(function(input)
			if not resizeDragOwner and not side.Resizing then
				if
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				then
					resizer.BackgroundColor3 = theme.MainColor2
				end
				if
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then
					local releaseEvent, mouseEvent, resizeFrame

					local touch = input.UserInputType == Enum.UserInputType.Touch and input or nil
					local startPointer = touch and touch.Position or currentMousePosition(input.Position)
					local startWidth = side.Width
					local startHeights = {}
					for i, window in ipairs(windows) do
						startHeights[i] = window.SizeY
					end

					side.Resizing = resizer
					resizeDragOwner = resizer
					resizeDragDirection = dir
					showResizeCursor(resizer, dir, input.Position)
					resizer.BackgroundColor3 = theme.MainColor2

					releaseEvent = Main.TrackSignal(service.UserInputService.InputEnded, function(input)
						if
							input == touch or (not touch and input.UserInputType == Enum.UserInputType.MouseButton1)
						then
							if resizeFrame then
								resizeFrame:Flush()
								resizeFrame:Cancel()
							end
							releaseEvent:Disconnect()
							mouseEvent:Disconnect()
							side.Resizing = false
							resizeDragOwner = nil
							resizeDragDirection = nil
							resizer.BackgroundColor3 = theme.Button
							refreshResizeCursor(input.Position)
						end
					end)

					resizeFrame = Lib.FrameTask(function(position)
						if not resizer.Parent then
							releaseEvent:Disconnect()
							mouseEvent:Disconnect()
							side.Resizing = false
							resizeDragOwner = nil
							resizeDragDirection = nil
							clearResizeCursor(resizer)
							return
						end
						if side.Resizing == resizer then
							local pointer = touch and position or currentMousePosition(position)
							if not touch then
								showResizeCursor(resizer, dir, pointer)
							end
							if dir == "V" then
								local delta = math.floor(pointer.Y - startPointer.Y + 0.5)
								for i, window in ipairs(windows) do
									window.SizeY = startHeights[i]
								end

								if delta > 0 then
									local neededSize = delta
									for i = pos + 1, #windows do
										local window = windows[i]
										local newSize = math.max(window.SizeY - neededSize, (window.MinY or 100))
										neededSize = neededSize - (window.SizeY - newSize)
										window.SizeY = newSize
									end
									windows[pos].SizeY = windows[pos].SizeY + math.max(0, delta - neededSize)
								else
									local neededSize = -delta
									for i = pos, 1, -1 do
										local window = windows[i]
										local newSize = math.max(window.SizeY - neededSize, (window.MinY or 100))
										neededSize = neededSize - (window.SizeY - newSize)
										window.SizeY = newSize
									end
									windows[pos + 1].SizeY = windows[pos + 1].SizeY
										+ math.max(0, -delta - neededSize)
								end

								updateSideFrames(true)
								sideResized(side)
							elseif dir == "H" then
								local rails = (leftSide.EdgeInset or 0) + (rightSide.EdgeInset or 0)
								local maxWidth = math.max(2 * static.MinWidth, sidesGui.AbsoluteSize.X - static.FreeWidth - rails)
								local otherSide = (side == leftSide and rightSide or leftSide)
								local delta = math.floor(pointer.X - startPointer.X + 0.5)
								delta = (side == leftSide and delta or -delta)

								local proposedSize = math.max(static.MinWidth, startWidth + delta)
								if proposedSize + otherSide.Width <= maxWidth then
									side.Width = proposedSize
								else
									local newOtherSize = maxWidth - proposedSize
									if newOtherSize >= static.MinWidth then
										side.Width = proposedSize
										otherSide.Width = newOtherSize
									else
										side.Width = maxWidth - static.MinWidth
										otherSide.Width = static.MinWidth
									end
								end

								updateSideFrames(true)
								sideResized(side)
								sideResized(otherSide)
							end
						end
					end)
					mouseEvent = Main.TrackSignal(service.UserInputService.InputChanged, function(input)
						if
							input == touch
							or (not touch and input.UserInputType == Enum.UserInputType.MouseMovement)
						then
							resizeFrame:Push(input.Position)
						end
					end)
				end
			end
		end)

		resizer.InputEnded:Connect(function(input)
			if
				(
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				) and side.Resizing ~= resizer
			then
				resizer.BackgroundColor3 = theme.Button
			end
		end)
	end

	local function updateSideSeams(side, logical)
		local rail = side.Frame.Resizer
		local line = rail.Line
		if not side.SeamSizeConnection then
			side.SeamSizeConnection = Main.TrackSignal(rail:GetPropertyChangedSignal("AbsoluteSize"), function()
				if not side.LayoutApplying then
					updateSideSeams(side)
				end
			end)
		end
		local segments = side.SeamSegments or {}
		side.SeamSegments = segments
		if #side.Windows <= 1 then
			line.Visible = true
			for _, frame in ipairs(segments) do
				frame.Visible = false
			end
			return
		end
		local height = math.max(0, rail.AbsoluteSize.Y)
		local cursor, count = 0, 0
		local function segment(first, last)
			if last <= first then
				return
			end
			count += 1
			local frame = segments[count]
			if not frame then
				frame = Create("Frame", {
					Name = "SeamLine",
					Parent = rail,
					Active = false,
					BorderSizePixel = 0,
					BackgroundColor3 = line.BackgroundColor3,
					ZIndex = line.ZIndex,
				})
				segments[count] = frame
			end
			local pos = UDim2.new(line.Position.X.Scale, line.Position.X.Offset, 0, first)
			local size = UDim2.fromOffset(1, last - first)
			if frame.Position ~= pos then
				frame.Position = pos
			end
			if frame.Size ~= size then
				frame.Size = size
			end
			frame.Visible = true
		end
		local logicalTop = 0
		for i = 1, #side.Windows - 1 do
			local gui = side.Windows[i].GuiElems.Main
			local boundary = logical and logicalTop + side.Windows[i].SizeY
				or gui.Position.Y.Offset + gui.Size.Y.Offset
			local start = math.clamp(math.floor(boundary + 0.5), cursor, height)
			logicalTop = boundary + 4
			segment(cursor, start)
			cursor = math.min(height, start + 4)
		end
		segment(cursor, height)
		line.Visible = false
		for i = count + 1, #segments do
			segments[i].Visible = false
		end
	end

	local function renderSide(side, noTween)
		local currentPos = 0
		local sideFramePos = getSideFramePos(side)
		local template = side.WindowResizer:Clone()
		for i, v in side.ResizeCons do
			v:Disconnect()
		end
		for i, v in pairs(side.Frame:GetChildren()) do
			if v.Name == "WindowResizer" then
				resizeTargets[v] = nil
				clearResizeCursor(v)
				v:Destroy()
			end
		end
		side.ResizeCons = {}
		side.Dividers = {}
		side.UpdateSeams = function(logical)
			updateSideSeams(side, logical)
		end
		side.Resizing = nil

		for i, v in side.Windows do
			v.SidePos, v.SizeX = i, side.Width
			local isEnd = i == #side.Windows
			local size = UDim2.new(0, side.Width, 0, v.SizeY)
			local pos = UDim2.new(sideFramePos.X.Scale, sideFramePos.X.Offset, 0, currentPos)
			Lib.ShowGui(v.Gui)
			if noTween then
				v.GuiElems.Main.Size = size
				v.GuiElems.Main.Position = pos
			else
				local tween =
					service.TweenService:Create(v.GuiElems.Main, sideTweenInfo, { Size = size, Position = pos })
				tweens[#tweens + 1] = tween
				tween:Play()
			end
			currentPos = currentPos + v.SizeY + 4

			if not isEnd then
				local newTemplate = template:Clone()
				side.Dividers[i] = newTemplate
				newTemplate.Position = UDim2.new(1, -side.Width, 0, currentPos - 4)
				side.ResizeCons[#side.ResizeCons + 1] = v.Gui.Main
					:GetPropertyChangedSignal("Size")
					:Connect(function()
						if side.LayoutApplying then
							return
						end
						newTemplate.Position = UDim2.new(
							1,
							-side.Width,
							0,
							v.GuiElems.Main.Position.Y.Offset + v.GuiElems.Main.Size.Y.Offset
						)
						updateSideSeams(side)
					end)
				side.ResizeCons[#side.ResizeCons + 1] = v.Gui.Main
					:GetPropertyChangedSignal("Position")
					:Connect(function()
						if side.LayoutApplying then
							return
						end
						newTemplate.Position = UDim2.new(
							1,
							-side.Width,
							0,
							v.GuiElems.Main.Position.Y.Offset + v.GuiElems.Main.Size.Y.Offset
						)
						updateSideSeams(side)
					end)
				sideResizerHook(newTemplate, "V", side, i)
				newTemplate.Parent = side.Frame
			end
		end

		updateSideSeams(side)
	end

	local function updateSide(side, noTween)
		local sizes = measureSide(side.Windows)
		for i, win in ipairs(side.Windows) do
			win.SizeY = sizes[i]
		end
		renderSide(side, noTween)
	end

	updateWindows = function(noTween)
		updateSideFrames(noTween)
		updateSide(leftSide, noTween)
		updateSide(rightSide, noTween)
		if static.Dock then static.Dock:PositionEdges() end
		local count = 0
		for i = #visibleWindows, 1, -1 do
			visibleWindows[i].Gui.DisplayOrder = displayOrderStart + count
			Lib.ShowGui(visibleWindows[i].Gui)
			count = count + 1
		end

	end

	funcs.SetMinimized = function(self, set, mode)
		local titleHeight = self.TitleBarHeight or 28
		local oldVal = self.Minimized
		local newVal
		if set == nil then
			newVal = not self.Minimized
		else
			newVal = set
		end
		self.Minimized = newVal
		if not mode then
			mode = 1
		end

		local resizeControls = self.GuiElems.ResizeControls
		local minimizeControls = { "North", "NorthEast", "NorthWest", "South", "SouthEast", "SouthWest" }
		for i = 1, #minimizeControls do
			local control = resizeControls:FindFirstChild(minimizeControls[i])
			if control then
				control.Visible = not newVal
			end
		end

		if self.Tweens and #self.Tweens > 0 then
			self:StopTweens()
		end
		local size = UDim2.fromOffset(self.SizeX, newVal and titleHeight or self.SizeY)
		if mode == 1 or mode == 2 then
			local goals = { Size = size }
			if mode == 2 then
				local maxY = sidesGui.AbsoluteSize.Y
				local y = newVal and math.min(maxY - titleHeight, self.PosY + self.SizeY - titleHeight)
					or math.max(0, self.PosY - self.SizeY + titleHeight)
				goals.Position = UDim2.fromOffset(self.PosX, y)
			end
			local info = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
			self:DoTween(self.GuiElems.Main, info, goals)
		else
			self.GuiElems.Main.Size = size
		end
		local pin = if newVal then Lib.PanelAsset("pinned") or "rbxassetid://5060023708"
			else Lib.PanelAsset("pin") or "rbxassetid://5034768003"
		Main.SetIcon(self.GuiElems.Minimize.ImageLabel, pin)

		if oldVal ~= newVal then
			if newVal then
				self.OnMinimize:Fire()
			else
				self.OnRestore:Fire()
			end
		end
	end

	funcs.Resize = function(self: any, sizeX: number?, sizeY: number?): ()
		self.SizeX = sizeX or self.SizeX
		self.SizeY = sizeY or self.SizeY
		local height = if self.Minimized then self.TitleBarHeight or 28 else self.SizeY
		self.GuiElems.Main.Size = UDim2.fromOffset(self.SizeX, height)
	end

	funcs.SetSize = funcs.Resize

	funcs.SetTitle = function(self, title)
		if self.GuiElems.Title.Text == title then return end
		self.GuiElems.Title.Text = title
		if self.DockSlot and self.DockSlot.Edge and self.DockSlot.Active == self then
			self.Dock:PositionEdges()
		end
	end

	funcs.SetTitleBarHeight = function(self, height)
		height = math.clamp(math.floor(height), 20, 48)
		self.TitleBarHeight = height
		self.GuiElems.TopBar.Size = UDim2.new(1, 0, 0, height)
		self.GuiElems.Content.Position = UDim2.fromOffset(0, height)
		self.GuiElems.Content.Size = UDim2.new(1, 0, 1, -height - (self.TabStrip and self.TabStrip.Size.Y.Offset or 0))
		for _, name in ipairs({ "Close", "Minimize" }) do
			local button = self.GuiElems[name]
			button.Position =
				UDim2.new(button.Position.X.Scale, button.Position.X.Offset, 0, math.floor((height - 16) / 2))
		end
		if self.Minimized then
			self.GuiElems.Main.Size = UDim2.fromOffset(self.SizeX, height)
		end
	end

	funcs.SetResizeHandleStyle = function(self, style)
		self.ResizeHandleStyle = style
		local controls = self.GuiElems.ResizeControls
		for _, name in ipairs({
			"North",
			"South",
			"East",
			"West",
			"NorthEast",
			"NorthWest",
			"SouthEast",
			"SouthWest",
		}) do
			local handle = controls[name]
			local bar = handle:FindFirstChild("ResizeBar")
			if bar then
				bar:Destroy()
			end
			handle.BackgroundTransparency = 1
			if style == "Dock" and (name == "North" or name == "South" or name == "East" or name == "West") then
				local horizontal = name == "North" or name == "South"
				bar = Create("Frame", {
					Name = "ResizeBar",
					Parent = handle,
					Active = false,
					BorderSizePixel = 0,
					Visible = true,
					BackgroundColor3 = theme.Button,
					ZIndex = handle.ZIndex + 1,
					Position = horizontal and UDim2.fromOffset(-10, name == "North" and 0 or 5)
						or UDim2.fromOffset(name == "West" and 0 or 5, -5),
					Size = horizontal and UDim2.new(1, 20, 0, 5) or UDim2.new(0, 5, 1, 10),
				})
				Create("Frame", {
					Name = "Line",
					Parent = bar,
					Active = false,
					BorderSizePixel = 0,
					BackgroundColor3 = Color3.fromRGB(36, 36, 36),
					ZIndex = bar.ZIndex + 1,
					Position = name == "South" and UDim2.new(0, 0, 1, -1)
						or name == "East" and UDim2.new(1, -1, 0, 0)
						or UDim2.fromOffset(0, 0),
					Size = horizontal and UDim2.new(1, 0, 0, 1) or UDim2.new(0, 1, 1, 0),
				})
				if horizontal then
					for _, right in ipairs({ false, true }) do
						Create("Frame", {
							Name = right and "RightBorder" or "LeftBorder",
							Parent = bar,
							Active = false,
							BorderSizePixel = 0,
							BackgroundColor3 = Color3.fromRGB(36, 36, 36),
							ZIndex = bar.ZIndex + 1,
							Position = right and UDim2.new(1, -1, 0, 0) or UDim2.fromOffset(0, 0),
							Size = UDim2.new(0, 1, 1, 0),
						})
					end
				end
			end
		end
	end
	funcs.SetResizable = function(self, val)
		self.Resizable = val
		self.GuiElems.ResizeControls.Visible = self.Resizable and self.ResizableInternal
	end

	funcs.SetResizableInternal = function(self, val)
		self.ResizableInternal = val
		self.GuiElems.ResizeControls.Visible = self.Resizable and self.ResizableInternal
	end

	funcs.SetAligned = function(self, val)
		if not val and self.DockSlot then self.Dock:Detach(self) end
		self.Aligned = val
		self:SetResizableInternal(not val)
		self.GuiElems.Main.Active = not val
		self.GuiElems.Main.Outlines.Visible = not val
		if not val then
			for i, v in leftSide.Windows do
				if v == self then
					table.remove(leftSide.Windows, i)
					break
				end
			end
			for i, v in rightSide.Windows do
				if v == self then
					table.remove(rightSide.Windows, i)
					break
				end
			end
			if not table.find(visibleWindows, self) then
				table.insert(visibleWindows, 1, self)
			end
			Main.SetIcon(self.GuiElems.Minimize.ImageLabel, Lib.PanelAsset("pin") or "rbxassetid://5034768003")
			self.Side = nil
			if self.FloatSize then
				local screen = sidesGui.AbsoluteSize
				self:Resize(
					math.min(self.FloatSize.X, math.max(self.MinX, screen.X)),
					math.min(self.FloatSize.Y, math.max(self.MinY, screen.Y))
				)
				self:MoveInBoundary()
			end
			updateWindows(self.Dragging or self.Dock ~= nil)
		else
			self:SetMinimized(false, 3)
			for i, v in visibleWindows do
				if v == self then
					table.remove(visibleWindows, i)
					break
				end
			end
			Main.SetIcon(self.GuiElems.Minimize.ImageLabel, Lib.PanelAsset("pinned") or "rbxassetid://5448127505")
		end
	end

	funcs.Add = function(self, obj, name)
		if type(obj) == "table" and obj.Gui and obj.Gui:IsA("GuiObject") then
			obj.Gui.Parent = self.ContentPane
		else
			obj.Parent = self.ContentPane
		end
		if name then
			self.Elements[name] = obj
		end
	end

	funcs.GetElement = function(self, obj, name)
		return self.Elements[name]
	end

	funcs.AlignTo = function(self, side, pos, size, silent)
		if table.find(side.Windows, self) or self.Closed then
			return
		end

		if not self.Aligned and (not silent or not self.FloatSize) then
			self.FloatSize = Vector2.new(self.SizeX, self.SizeY)
		end
		size = size or self.SizeY
		if size > 0 and size <= 1 then
			local totalSideHeight = 0
			for i, v in side.Windows do
				totalSideHeight = totalSideHeight + v.SizeY
			end
			self.SizeY = (totalSideHeight > 0 and totalSideHeight * size * 2) or size
		else
			self.SizeY = (size > 0 and size or 100)
		end

		self:SetAligned(true)
		self.Side = side
		self.SizeX = side.Width
		self.Gui.DisplayOrder = sideDisplayOrder + 1
		for i, v in side.Windows do
			v.Gui.DisplayOrder = sideDisplayOrder
		end
		pos = math.min(#side.Windows + 1, pos or 1)
		self.SidePos = pos
		if side.Dock then
			side.Dock:InsertPane(self, pos)
		else
			table.insert(side.Windows, pos, self)
		end

		if not silent then
			side.Hidden = false
		end
		updateWindows(silent)
	end

	local function CloseWindow(self: any, instant: boolean?, destroy: boolean): ()
		if self.CloseToken and not destroy and not instant then return end
		local token = {}
		self.CloseToken = token
		if not self.Closed then self.Placed = true end
		if self.DockSlot then self.Dock:Detach(self) end
		self.Closed = true
		self:StopTweens()
		self:SetResizableInternal(false)

		Lib.FindAndRemove(leftSide.Windows, self)
		Lib.FindAndRemove(rightSide.Windows, self)
		Lib.FindAndRemove(visibleWindows, self)

		self.MinimizeAnim.Disable()
		self.CloseAnim.Disable()
		self.ClosedSide = self.Side or self.ClosedSide
		self.Side = nil
		self.OnDeactivate:Fire()
		if self.CloseToken ~= token then return end

		if instant ~= true and not self.Aligned then
			local ti = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			self:DoTween(self.GuiElems.Main, ti, { Size = UDim2.fromOffset(self.SizeX, self.TitleBarHeight or 28) })
			self:DoTween(self.GuiElems.Title, ti, { TextTransparency = 1 })
			self:DoTween(self.GuiElems.Minimize.ImageLabel, ti, { ImageTransparency = 1 })
			self:DoTween(self.GuiElems.Close.ImageLabel, ti, { ImageTransparency = 1 })
			Lib.FastWait(0.2)
			if self.CloseToken ~= token then return end

			self:DoTween(self.GuiElems.TopBar, ti, { BackgroundTransparency = 1 })
			self:DoTween(self.GuiElems.Outlines, ti, { ImageTransparency = 1 })
			Lib.FastWait(0.2)
			if self.CloseToken ~= token then return end
		end

		self.CloseToken = nil
		self.Aligned = false
		if destroy then
			self.Gui:Destroy()
		else
			self.Gui.Parent = nil
		end
		updateWindows(true)
	end

	funcs.Close = function(self, instant)
		CloseWindow(self, instant, false)
	end

	funcs.Destroy = function(self)
		CloseWindow(self, false, true)
	end

	funcs.Hide = funcs.Close

	funcs.IsVisible = function(self)
		if self.DockSlot then return not self.Closed and self.Dock:IsVisible(self) end
		return not self.Closed and ((self.Side and not self.Side.Hidden) or not self.Side)
	end

	funcs.IsContentVisible = function(self)
		return self:IsVisible() and not self.Minimized
	end

	funcs.Focus = function(self)
		moveToTop(self)
	end

	funcs.MoveInBoundary = function(self)
		if self.TemporaryGeometry then return end
		local posX, posY = self.PosX, self.PosY
		local maxX, maxY = sidesGui.AbsoluteSize.X, sidesGui.AbsoluteSize.Y
		posX = math.max(0, math.min(posX, maxX - self.SizeX))
		posY = math.max(0, math.min(posY, maxY - (self.TitleBarHeight or 28)))
		self.GuiElems.Main.Position = UDim2.new(0, posX, 0, posY)
	end

	funcs.DoTween = function(self, ...)
		local tween = service.TweenService:Create(...)
		self.Tweens[#self.Tweens + 1] = tween
		tween:Play()
	end

	funcs.StopTweens = function(self)
		for _, tween in self.Tweens do
			tween:Cancel()
		end
		table.clear(self.Tweens)
	end

	funcs.Show = function(self, data)
		return static.ShowWindow(self, data)
	end

	funcs.ShowAndFocus = function(self, data)
		static.ShowWindow(self, data)
		service.RunService.RenderStepped:Wait()
		if self:IsVisible() then
			self:Focus()
		end
	end

	static.ShowWindow = function(window, data)
		data = data or {}
		local align = data.Align
		local pos = data.Pos
		local size = data.Size
		local targetSide = (align == "left" and leftSide) or (align == "right" and rightSide)

		if not window.Closed then
			if window.DockSlot and not data.Silent then
				window.Dock:Select(window)
				if window.DockSlot.Edge then return end
			end
			if not window.Aligned then
				window:SetMinimized(false)
			elseif window.Side and not data.Silent then
				static.SetSideVisible(window.Side, true)
			end
			return
		end

		window.Closed = false
		window.CloseToken = nil
		window:StopTweens()
		window.GuiElems.Title.TextTransparency = 0
		window.GuiElems.Minimize.ImageLabel.ImageTransparency = 0
		window.GuiElems.Close.ImageLabel.ImageTransparency = 0
		window.GuiElems.TopBar.BackgroundTransparency = 0
		window.GuiElems.Outlines.ImageTransparency = 0
		Main.SetIcon(window.GuiElems.Minimize.ImageLabel, Lib.PanelAsset("pin") or "rbxassetid://5034768003")
		window.GuiElems.Main.Active = true
		window.GuiElems.Main.Outlines.Visible = true
		window:SetMinimized(false, 3)
		window:SetResizableInternal(true)
		window.MinimizeAnim.Enable()
		window.CloseAnim.Enable()

		if align then
			window:AlignTo(targetSide, pos, size, data.Silent)
		else
			if align == nil and window.ClosedSide then
				window:AlignTo(window.ClosedSide, window.SidePos, size, true)
				static.SetSideVisible(window.ClosedSide, true)
			else
				if table.find(visibleWindows, window) then
					return
				end

				window.SizeY = size or window.SizeY
				window.GuiElems.Main.Size = UDim2.fromOffset(window.SizeX, window.TitleBarHeight or 28)
				local ti = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				window:DoTween(window.GuiElems.Main, ti, { Size = UDim2.fromOffset(window.SizeX, window.SizeY) })

				table.insert(visibleWindows, 1, window)
				updateWindows()
			end
		end

		window.ClosedSide = nil
		window.OnActivate:Fire()
	end

	static.ToggleSide = function(name)
		local side = (name == "left" and leftSide or rightSide)
		return static.SetSideVisible(side, side.Hidden)
	end

	static.SetSideVisible = function(s, vis)
		local side = (type(s) == "table" and s) or (s == "left" and leftSide or rightSide)
		if side.Hidden == not vis then
			return true
		end
		local transition = { Side = side == leftSide and "left" or "right", Visible = vis, Cancel = false }
		static.BeforeSideVisibilityChange:Fire(transition)
		if transition.Cancel then
			return false
		end
		if static.Dock then static.Dock:Collapse() end
		side.Hidden = not vis
		for i, v in side.Windows do
			if side.Hidden then
				v.OnDeactivate:Fire()
			else
				v.OnActivate:Fire()
			end
		end
		updateWindows()
		if static.Layout then
			static.Layout:Schedule()
		end
		return true
	end

	static.ConfigureLayoutPersistence = function(windows)
		local sides = { left = leftSide, right = rightSide }
		static.Layout = Apps.WindowLayout.Create(windows, sides, updateWindows)
		static.Dock = Apps.WindowLayout.ConnectPanels(windows, sides, updateWindows, sidesGui, function()
			static.Layout:Schedule()
		end)
		return static.Layout
	end

	static.Init = function()
		displayOrderStart = Main.DisplayOrders.Window
		sideDisplayOrder = Main.DisplayOrders.SideWindow

		sidesGui = Instance.new("ScreenGui")
		local function buildDockSide(name: string, lineOffset: number): Frame
			local leftSide = Create("Frame", {
				Name = name,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				BorderSizePixel = 0,
			})
			local resizer = Create("Frame", {
				Name = "Resizer",
				Parent = leftSide,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(65, 65, 65),
				BorderSizePixel = 0,
				Size = UDim2.new(0, 5, 1, 0),
			})
			Create("Frame", {
				Name = "Line",
				Parent = resizer,
				BackgroundColor3 = Color3.fromRGB(36, 36, 36),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(lineOffset, 0),
				Size = UDim2.new(0, 1, 1, 0),
			})
			local windowResizer = Create("Frame", {
				Name = "WindowResizer",
				Parent = leftSide,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(65, 65, 65),
				BorderSizePixel = 0,
				Position = UDim2.new(1, -300, 0, 0),
				Size = UDim2.new(1, 0, 0, 4),
			})
			Create("Frame", {
				Name = "Line",
				Parent = windowResizer,
				BackgroundColor3 = Color3.fromRGB(36, 36, 36),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 1),
			})
			return leftSide
		end
		local leftFrame = buildDockSide("LeftSide", 0)
		leftSide.Frame = leftFrame
		leftFrame.Position = UDim2.new(0, -leftSide.Width - 10, 0, 0)
		leftSide.WindowResizer = leftFrame.WindowResizer
		leftFrame.WindowResizer.Parent = nil
		leftFrame.Parent = sidesGui

		local rightFrame = buildDockSide("RightSide", 4)
		rightSide.Frame = rightFrame
		rightFrame.Position = UDim2.new(1, 10, 0, 0)
		rightSide.WindowResizer = rightFrame.WindowResizer
		rightFrame.WindowResizer.Parent = nil
		rightFrame.Parent = sidesGui

		if Settings.Window.Transparency and Settings.Window.Transparency > 0 then
			leftSide.BackgroundTransparency = 1
			rightSide.BackgroundTransparency = 1

			leftFrame.BackgroundTransparency = 1
			rightFrame.BackgroundTransparency = 1
		end

		sideResizerHook(leftFrame.Resizer, "H", leftSide)
		sideResizerHook(rightFrame.Resizer, "H", rightSide)

		alignIndicator = Instance.new("ScreenGui")
		alignIndicator.DisplayOrder = Main.DisplayOrders.Menu + 1
		local indicator = Instance.new("Frame", alignIndicator)
		indicator.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
		indicator.BorderSizePixel = 0
		indicator.BackgroundTransparency = 0.8
		indicator.Name = "Indicator"
		local corner = Instance.new("UICorner", indicator)
		corner.CornerRadius = UDim.new(0, 2)
		Create("UIStroke", { Parent = indicator, Color = Settings.Theme.Focus, Thickness = 1 })

		local leftToggle = Create("TextButton", {
			Name = "LeftToggle",
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(52, 52, 52),
			BorderColor3 = Color3.fromRGB(36, 36, 36),
			BorderMode = Enum.BorderMode.Inset,
			Font = Enum.Font.Code,
			Position = UDim2.fromOffset(0, -36),
			Size = UDim2.fromOffset(16, 36),
			Text = "<",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
		})
		local rightToggle = leftToggle:Clone()
		for _, button in ipairs({ leftToggle, rightToggle }) do
			button.Size = UDim2.fromOffset(24, 28)
			button.BorderSizePixel = 0
			button.BackgroundColor3 = Settings.Theme.Main1
			Lib.StudioCorner(button, 4)
			Lib.StudioIcon(button, "Sidebar")
			Lib.StudioTooltip(button, "Show or hide sidebar")
		end
		rightToggle.Name = "RightToggle"
		rightToggle.Position = UDim2.new(1, -16, 0, -36)
		Lib.ButtonAnim(leftToggle, { Mode = 2, PressColor = Color3.fromRGB(32, 32, 32) })
		Lib.ButtonAnim(rightToggle, { Mode = 2, PressColor = Color3.fromRGB(32, 32, 32) })

		leftToggle.MouseButton1Click:Connect(function()
			static.ToggleSide("left")
		end)

		rightToggle.MouseButton1Click:Connect(function()
			static.ToggleSide("right")
		end)

		leftToggle.Parent = sidesGui
		rightToggle.Parent = sidesGui

		sidesGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local rails = (leftSide.EdgeInset or 0) + (rightSide.EdgeInset or 0)
			local maxWidth = math.max(2 * static.MinWidth, sidesGui.AbsoluteSize.X - static.FreeWidth - rails)
			leftSide.Width = math.max(static.MinWidth, math.min(leftSide.Width, maxWidth - rightSide.Width))
			rightSide.Width = math.max(static.MinWidth, math.min(rightSide.Width, maxWidth - leftSide.Width))
			for i = 1, #visibleWindows do
				visibleWindows[i]:MoveInBoundary()
			end
			updateWindows(true)
		end)

		sidesGui.DisplayOrder = sideDisplayOrder - 1
		Lib.ShowGui(sidesGui)
		updateSideFrames()
	end

	local mt = { __index = funcs }
	static.new = function()
		local obj = setmetatable({
			Minimized = false,
			Dragging = false,
			Resizing = false,
			Aligned = false,
			Draggable = true,
			Resizable = true,
			ResizableInternal = true,
			Alignable = true,
			Closed = true,
			SizeX = 300,
			SizeY = 300,
			MinX = 200,
			MinY = 200,
			PosX = 0,
			PosY = 0,
			GuiElems = {},
			Tweens = {},
			Elements = {},
			OnActivate = Lib.Signal.new(),
			OnDeactivate = Lib.Signal.new(),
			OnMinimize = Lib.Signal.new(),
			OnRestore = Lib.Signal.new(),
		}, mt)
		obj.Gui = createGui(obj)
		return obj
	end

	return static
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
