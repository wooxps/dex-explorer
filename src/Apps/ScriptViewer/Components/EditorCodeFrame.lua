--!strict

local Main, Lib, Apps, Settings, service, env, plr, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	Apps = deps.Apps
	Settings = deps.Settings
	service = deps.service
	env = deps.env
	plr = deps.plr
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local funcs = {}

	local typeMap = {
		[1] = "String",
		[2] = "String",
		[3] = "String",
		[4] = "Comment",
		[5] = "Operator",
		[6] = "Number",
		[7] = "Keyword",
		[8] = "BuiltIn",
		[9] = "LocalMethod",
		[10] = "LocalProperty",
		[11] = "Nil",
		[12] = "Bool",
		[13] = "Function",
		[14] = "Local",
		[15] = "Self",
		[18] = "String",
		[16] = "FunctionName",
		[17] = "Bracket",
	}

	local specialKeywordsTypes = {
		["nil"] = 11,
		["true"] = 12,
		["false"] = 12,
		["function"] = 13,
		["local"] = 14,
		["self"] = 15,
	}

	local keywords = {
		["and"] = true,
		["break"] = true,
		["continue"] = true,
		["do"] = true,
		["else"] = true,
		["elseif"] = true,
		["end"] = true,
		["false"] = true,
		["for"] = true,
		["function"] = true,
		["if"] = true,
		["in"] = true,
		["local"] = true,
		["nil"] = true,
		["not"] = true,
		["or"] = true,
		["repeat"] = true,
		["return"] = true,
		["then"] = true,
		["true"] = true,
		["until"] = true,
		["while"] = true,
		["plugin"] = true,
		["const"] = true,
		["export"] = true,
	}

	local builtIns = {
		["delay"] = true,
		["elapsedTime"] = true,
		["require"] = true,
		["spawn"] = true,
		["tick"] = true,
		["time"] = true,
		["typeof"] = true,
		["UserSettings"] = true,
		["wait"] = true,
		["warn"] = true,
		["game"] = true,
		["shared"] = true,
		["script"] = true,
		["workspace"] = true,
		["assert"] = true,
		["collectgarbage"] = true,
		["error"] = true,
		["getfenv"] = true,
		["getmetatable"] = true,
		["ipairs"] = true,
		["loadstring"] = true,
		["newproxy"] = true,
		["next"] = true,
		["pairs"] = true,
		["pcall"] = true,
		["print"] = true,
		["rawequal"] = true,
		["rawget"] = true,
		["rawset"] = true,
		["select"] = true,
		["setfenv"] = true,
		["setmetatable"] = true,
		["tonumber"] = true,
		["tostring"] = true,
		["type"] = true,
		["unpack"] = true,
		["xpcall"] = true,
		["_G"] = true,
		["_VERSION"] = true,
		["coroutine"] = true,
		["debug"] = true,
		["math"] = true,
		["os"] = true,
		["string"] = true,
		["table"] = true,
		["bit32"] = true,
		["utf8"] = true,
		["Axes"] = true,
		["BrickColor"] = true,
		["CFrame"] = true,
		["Color3"] = true,
		["ColorSequence"] = true,
		["ColorSequenceKeypoint"] = true,
		["DockWidgetPluginGuiInfo"] = true,
		["Enum"] = true,
		["Faces"] = true,
		["Instance"] = true,
		["NumberRange"] = true,
		["NumberSequence"] = true,
		["NumberSequenceKeypoint"] = true,
		["PathWaypoint"] = true,
		["PhysicalProperties"] = true,
		["Random"] = true,
		["Ray"] = true,
		["Rect"] = true,
		["Region3"] = true,
		["Region3int16"] = true,
		["TweenInfo"] = true,
		["UDim"] = true,
		["UDim2"] = true,
		["Vector2"] = true,
		["Vector2int16"] = true,
		["Vector3"] = true,
		["Vector3int16"] = true,

		["getgenv"] = true,
		["getrenv"] = true,
		["getsenv"] = true,
		["getgc"] = true,
		["getreg"] = true,
		["filtergc"] = true,
		["saveinstave"] = true,
		["decompile"] = true,
		["syn"] = true,
		["getupvalue"] = true,
		["getupvalues"] = true,
		["setupvalue"] = true,
		["getstack"] = true,
		["setstack"] = true,
		["getconstants"] = true,
		["getconstant"] = true,
		["setconstant"] = true,
		["getproto"] = true,
		["getprotos"] = true,
		["checkcaller"] = true,
		["clonefunction"] = true,
		["cloneref"] = true,
		["getfunctionhash"] = true,
		["gethwid"] = true,
		["hookfunction"] = true,
		["hookmetamethod"] = true,
		["iscclosure"] = true,
		["islclosure"] = true,
		["newcclosure"] = true,
		["isexecutorclosure"] = true,
		["restorefunction"] = true,
		["crypt"] = true,
		["Drawing"] = true,
		["gcinfo"] = true,
		["rawlen"] = true,
		["DebuggerManager"] = true,
		["plugin"] = true,
		["PluginManager"] = true,
		["printidentity"] = true,
		["settings"] = true,
		["stats"] = true,
		["version"] = true,
		["ypcall"] = true,
		["buffer"] = true,
		["task"] = true,
		["vector"] = true,
		["CatalogSearchParams"] = true,
		["Content"] = true,
		["DateTime"] = true,
		["FloatCurveKey"] = true,
		["Font"] = true,
		["InstanceHandle"] = true,
		["OverlapParams"] = true,
		["Path2DControlPoint"] = true,
		["RaycastParams"] = true,
		["RotationCurveKey"] = true,
		["SecurityCapabilities"] = true,
		["SharedTable"] = true,
		["User"] = true,
		["ValueCurveKey"] = true,
	}

	local identifierColors = {
		["getcustomasset"] = 8,
		["setthreadidentity"] = 8,
		["isfile"] = 8,
		["isfolder"] = 8,
		["getcallingscript"] = 8,
		["listfiles"] = 8,
		["getloadedmodules"] = 8,
		["getrunningscripts"] = 8,
		["makefolder"] = 8,
		["getscriptbytecode"] = 8,
		["getscriptclosure"] = 8,
		["writefile"] = 8,
		["getscriptfromthread"] = 8,
		["getscripthash"] = 8,
		["getscripts"] = 8,
		["compareinstances"] = 8,
		["fireclickdetector"] = 8,
		["fireproximityprompt"] = 8,
		["firetouchinterest"] = 8,
		["firesignal"] = 8,
		["getcallbackvalue"] = 8,
		["getconnections"] = 8,
		["gethui"] = 8,
		["replicatesignal"] = 8,
		["getinstances"] = 8,
		["getnilinstances"] = 8,
		["getnamecallmethod"] = 8,
		["getrawmetatable"] = 8,
		["isreadonly"] = 8,
		["setrawmetatable"] = 8,
		["lz4decompress"] = 8,
		["setreadonly"] = 8,
		["cleardrawcache"] = 8,
		["identifyexecutor"] = 8,
		["getrenderproperty"] = 8,
		["isrenderobj"] = 8,
		["base64decode"] = 8,
		["lz4compress"] = 8,
		["request"] = 8,
		["base64encode"] = 8,
		["readfile"] = 8,
		["getthreadidentity"] = 8,
		["appendfile"] = 8,
		["isscriptable"] = 8,
		["gethiddenproperty"] = 8,
		["setrenderproperty"] = 8,
		["delfile"] = 8,
		["sethiddenproperty"] = 8,
		["loadfile"] = 8,
		["delfolder"] = 8,
		["setscriptable"] = 8,
		["WebSocket"] = 8,
		["setclipboard"] = 8,
		["oth"] = 8,
		["setstackhidden"] = 8,
		["cache"] = 8,
		["raknet"] = 8,
		["getbspval"] = 8,
		["getpcd"] = 8,
		["saveinstance"] = 8,
		["setfpscap"] = 8,
		["zstdcompress"] = 8,
		["zstddecompress"] = 8,
		["create_comm_channel"] = 8,
		["get_comm_channel"] = 8,
		["getactors"] = 8,
		["getactorthreads"] = 8,
		["getdeletedactors"] = 8,
		["is_parallel"] = 8,
		["run_on_actor"] = 8,
		["run_on_thread"] = 8,
	}

	local builtInInited = false

	local richReplace = {
		["'"] = "&apos;",
		['"'] = "&quot;",
		["<"] = "&lt;",
		[">"] = "&gt;",
		["&"] = "&amp;",
	}

	local tweenService = service.TweenService

	local function initBuiltIn()
		local env = getfenv()
		local type = type
		local tostring = tostring
		for name, _ in next, builtIns do
			local envVal = env[name]
			if type(envVal) == "table" then
				local items = {}
				for i, v in next, envVal do
					items[i] = true
				end
				builtIns[name] = items
			end
		end

		local enumEntries = {}
		local enums = Enum:GetEnums()
		for i = 1, #enums do
			enumEntries[tostring(enums[i])] = true
		end
		builtIns["Enum"] = enumEntries

		builtInInited = true
	end

	local function setupEditBox(obj)
		local editBox = obj.GuiElems.EditBox

		editBox.Focused:Connect(function()
			obj:ConnectEditBoxEvent()
			obj.Editing = true
			obj:CursorAnim(obj.GuiElems.Cursor.Visible)
		end)

		editBox.FocusLost:Connect(function()
			obj:DisconnectEditBoxEvent()
			obj.Editing = false
			obj:CursorAnim(false)
		end)

		editBox:GetPropertyChangedSignal("Text"):Connect(function()
			local text = editBox.Text
			if obj.EditBoxCopying or text == obj.NativeInputBuffer then
				return
			end
			if obj.HandleNativeTextChange and obj:HandleNativeTextChange(text) then
				return
			end
			if #text == 0 then
				return
			end
			obj.EditBoxCopying = true
			obj.NativeInputBuffer = ""
			editBox.Text = ""
			obj.EditBoxCopying = false
			obj:AppendText(text)
		end)
	end

	local function setupMouseSelection(obj)
		local mouse = plr:GetMouse()
		local codeFrame = obj.GuiElems.LinesFrame
		local lines = obj.Lines
		local stopDrag

		local function BeginSelection(input: InputObject, tap: boolean): ()
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				if stopDrag then
					stopDrag()
				end
				local touch = if input.UserInputType == Enum.UserInputType.Touch then input else nil
				local pointer = if touch then touch.Position else mouse
				local fontSizeX, fontSizeY = math.ceil(obj.FontSize / 2), obj.FontSize

				local relX = pointer.X - codeFrame.AbsolutePosition.X
				local relY = pointer.Y - codeFrame.AbsolutePosition.Y
				local selX = math.round(relX / fontSizeX) + obj.ViewX
				local selY = obj:DisplayToSource(math.floor(relY / fontSizeY) + obj.ViewY)
				local releaseEvent, mouseEvent, scrollEvent, focusEvent
				local scrollPowerV, scrollPowerH = 0, 0
				selY = math.min(#lines - 1, selY)
				local relativeLine = lines[selY + 1] or ""
				if obj.ScreenToEditorPoint then
					selX, selY = obj:ScreenToEditorPoint(pointer.X, pointer.Y)
				else
					selX = math.min(#relativeLine, selX)
				end

				local handled, span, trackMove, onClick
				if obj.HandleEditorPointer then
					handled, span, trackMove, onClick = obj:HandleEditorPointer(input, selX, selY)
				end
				if handled then
					return
				end
				obj:SetEditing(true, input)
				if not span then
					if obj.ViewX > 0 and Apps.CodeViewport and obj.ScrollH then
						local view = Apps.CodeViewport
						local pixel = view.GetColumnPixelX(obj, selX, selY)
						if math.round(pixel) < view.ScrollPixelX(obj) then
							obj.ScrollH:ScrollTo(math.floor(pixel / view.ColumnWidth(obj)), true)
							obj.ViewX = obj.ScrollH.Index
						end
					end
					obj.SelectionRange = { { -1, -1 }, { -1, -1 } }
					obj:MoveCursor(selX, selY)
					obj.FloatCursorX = selX
				end

				if tap then
					if span then span(selX, selY, pointer.X, pointer.Y) end
					obj:SetCopyableSelection()
					obj:Refresh()
					if onClick then onClick() end
					return
				end

				local function updateSelection()
					local relX = pointer.X - codeFrame.AbsolutePosition.X
					local relY = pointer.Y - codeFrame.AbsolutePosition.Y
					local sel2X = math.max(0, math.round(relX / fontSizeX) + obj.ViewX)
					local sel2Y = obj:DisplayToSource(math.max(0, math.floor(relY / fontSizeY) + obj.ViewY))

					sel2Y = math.min(#lines - 1, sel2Y)
					local relativeLine = lines[sel2Y + 1] or ""
					if obj.ScreenToEditorPoint then
						sel2X, sel2Y = obj:ScreenToEditorPoint(pointer.X, pointer.Y)
					else
						sel2X = math.min(#relativeLine, sel2X)
					end

					if span then
						span(sel2X, sel2Y, pointer.X, pointer.Y)
						return
					end
					if trackMove then
						trackMove(pointer.X, pointer.Y)
					end
					if sel2Y < selY or (sel2Y == selY and sel2X < selX) then
						obj.SelectionRange = { { sel2X, sel2Y }, { selX, selY } }
					else
						obj.SelectionRange = { { selX, selY }, { sel2X, sel2Y } }
					end

					obj:MoveCursor(sel2X, sel2Y)
					obj.FloatCursorX = sel2X
					obj:Refresh()
				end

				stopDrag = function()
					releaseEvent:Disconnect()
					mouseEvent:Disconnect()
					scrollEvent:Disconnect()
					if focusEvent then
						focusEvent:Disconnect()
					end
					stopDrag = nil
				end
				releaseEvent = Main.TrackSignal(service.UserInputService.InputEnded, function(input)
					if
						not touch and input.UserInputType == Enum.UserInputType.MouseButton1 or input == touch
					then
						stopDrag()
						obj:SetCopyableSelection()
						if onClick then
							onClick()
						end
					end
				end)

				mouseEvent = Main.TrackSignal(service.UserInputService.InputChanged, function(input)
					if
						not touch and input.UserInputType == Enum.UserInputType.MouseMovement or input == touch
					then
						if touch then pointer = input.Position end
						local upDelta = pointer.Y - codeFrame.AbsolutePosition.Y
						local downDelta = pointer.Y - codeFrame.AbsolutePosition.Y - codeFrame.AbsoluteSize.Y
						local leftDelta = pointer.X - codeFrame.AbsolutePosition.X
						local rightDelta = pointer.X - codeFrame.AbsolutePosition.X - codeFrame.AbsoluteSize.X
						scrollPowerV = 0
						scrollPowerH = 0
						if downDelta > 0 then
							scrollPowerV = math.floor(downDelta * 0.05) + 1
						elseif upDelta < 0 then
							scrollPowerV = math.ceil(upDelta * 0.05) - 1
						end
						if rightDelta > 0 then
							scrollPowerH = math.floor(rightDelta * 0.05) + 1
						elseif leftDelta < 0 then
							scrollPowerH = math.ceil(leftDelta * 0.05) - 1
						end
						updateSelection()
					end
				end)

				scrollEvent = Main.TrackSignal(service.RunService.RenderStepped, function()
					if scrollPowerV ~= 0 or scrollPowerH ~= 0 then
						obj:ScrollDelta(scrollPowerH, scrollPowerV)
						updateSelection()
					end
				end)
				if service.UserInputService.WindowFocusReleased then
					focusEvent = Main.TrackSignal(service.UserInputService.WindowFocusReleased, stopDrag)
				end

				if span then
					span(selX, selY, mouse.X, mouse.Y)
				else
					obj:Refresh()
				end
			end
		end

		local function BeginTouch(touch: InputObject): ()
			if obj.CancelTouchSelection then
				obj.CancelTouchSelection()
				return
			end
			local inputService = service.UserInputService
			local origin = touch.Position
			if obj.CanStartTouch and not obj.CanStartTouch(origin.X, origin.Y) then return end
			local axis, scroll, unit, index, last
			local moved, ended, another, focus
			local function Stop(): ()
				obj.CancelTouchSelection = nil
				obj.TouchScrolling = false
				moved:Disconnect()
				ended:Disconnect()
				another:Disconnect()
				if focus then focus:Disconnect() end
			end
			local function Update(position: Vector3): ()
				if not axis then
					local dx, dy = position.X - origin.X, position.Y - origin.Y
					if dx ^ 2 + dy ^ 2 <= 49 then return end
					axis = if math.abs(dy) >= math.abs(dx) then "Y" else "X"
					scroll = if axis == "Y" then obj.ScrollV else obj.ScrollH
					local view = Apps.CodeViewport
					unit = if axis == "Y" then obj.FontSize else view.ColumnWidth(obj)
					last, index = origin[axis], scroll.Index
					obj.TouchScrolling = true
					obj.TouchScrollRevision = (obj.TouchScrollRevision or 0) + 1
				end
				local current = position[axis]
				index = math.clamp(index + (last - current) / unit, 0, math.max(0, scroll.TotalSpace - scroll.VisibleSpace))
				last = current
				local target = math.round(index)
				if target ~= scroll.Index then scroll:ScrollTo(target) end
			end
			obj.CancelTouchSelection = Stop
			moved = Main.TrackSignal(inputService.InputChanged, function(input)
				if input == touch then Update(input.Position) end
			end)
			ended = Main.TrackSignal(inputService.InputEnded, function(input)
				if input ~= touch then return end
				if input.UserInputState == Enum.UserInputState.Cancel then
					Stop()
					return
				end
				local point = input.Position
				Update(point)
				Stop()
				if not axis and Apps.EditorHitTest.Contains(codeFrame, point.X, point.Y) then
					BeginSelection(input, true)
				end
			end)
			another = Main.TrackSignal(inputService.InputBegan, function(input)
				if input.UserInputType == Enum.UserInputType.Touch and input ~= touch then Stop() end
			end)
			if inputService.WindowFocusReleased then
				focus = Main.TrackSignal(inputService.WindowFocusReleased, Stop)
			end
		end

		codeFrame.InputBegan:Connect(function(input)
			if obj.TouchScrollEnabled and input.UserInputType == Enum.UserInputType.Touch then
				BeginTouch(input)
			else
				BeginSelection(input, false)
			end
		end)
	end

	local function makeFrame(obj)
		local frame = Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(40, 40, 40),
			BorderSizePixel = 0,
			Position = UDim2.new(0.5, -300, 0.5, -200),
			Size = UDim2.fromOffset(600, 400),
		})

		if Settings.Window.Transparency and Settings.Window.Transparency > 0 then
			frame.BackgroundTransparency = 0.5
		end

		local elems = {}

		local linesFrame = Instance.new("Frame")
		linesFrame.Name = "Lines"
		linesFrame.BackgroundTransparency = 1
		linesFrame.Size = UDim2.new(1, 0, 1, 0)
		linesFrame.ClipsDescendants = true
		linesFrame.Parent = frame

		local lineNumbersLabel = Instance.new("TextLabel")
		lineNumbersLabel.Name = "LineNumbers"
		lineNumbersLabel.BackgroundTransparency = 1
		lineNumbersLabel.Font = Enum.Font.Code
		lineNumbersLabel.TextXAlignment = Enum.TextXAlignment.Right
		lineNumbersLabel.TextYAlignment = Enum.TextYAlignment.Top
		lineNumbersLabel.ClipsDescendants = true
		lineNumbersLabel.RichText = true
		lineNumbersLabel.Parent = frame

		local cursor = Instance.new("Frame")
		cursor.Name = "Cursor"
		cursor.BackgroundColor3 = Color3.fromRGB(220, 220, 220)
		cursor.BorderSizePixel = 0
		cursor.ZIndex = 4
		cursor.Parent = frame

		local editBox = Instance.new("TextBox")
		editBox.Name = "EditBox"
		editBox.MultiLine = true
		editBox.Visible = true
		editBox.ClearTextOnFocus = false
		editBox.TextEditable = true
		editBox.BackgroundTransparency = 1
		editBox.TextTransparency = 1
		editBox.BorderSizePixel = 0
		editBox.Size = UDim2.fromOffset(1, 1)
		editBox.Active = false
		editBox.Text = ""
		editBox.Parent = frame

		elems.LinesFrame = linesFrame
		elems.LineNumbersLabel = lineNumbersLabel
		elems.Cursor = cursor
		elems.EditBox = editBox
		elems.ScrollCorner = Create("Frame", {
			Name = "ScrollCorner",
			BackgroundColor3 = Color3.fromRGB(40, 40, 40),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -16, 1, -16),
			Size = UDim2.fromOffset(16, 16),
			Visible = false,
		})

		elems.ScrollCorner.Parent = frame
		obj.Frame = frame
		obj.Gui = frame
		obj.GuiElems = elems
		setupEditBox(obj)
		setupMouseSelection(obj)

		return frame
	end

	funcs.GetSelectionText = function(self: any): string
		if not self:IsValidRange() then
			return ""
		end

		local selectionRange = self.SelectionRange
		local selX, selY = selectionRange[1][1], selectionRange[1][2]
		local sel2X, sel2Y = selectionRange[2][1], selectionRange[2][2]
		if sel2Y < selY or sel2Y == selY and sel2X < selX then
			selX, selY, sel2X, sel2Y = sel2X, sel2Y, selX, selY
		end
		local deltaLines = sel2Y - selY
		local lines = self.Lines

		if not lines[selY + 1] or not lines[sel2Y + 1] then
			return ""
		end

		if deltaLines == 0 then
			return string.sub(lines[selY + 1], selX + 1, sel2X)
		end

		local selected = table.create(deltaLines + 1)
		selected[1] = string.sub(lines[selY + 1], selX + 1)
		table.move(lines, selY + 2, sel2Y, 2, selected)
		selected[deltaLines + 1] = string.sub(lines[sel2Y + 1], 1, sel2X)
		return table.concat(selected, "\n")
	end

	funcs.SetCopyableSelection = function(self)
		local text = self:GetSelectionText()
		local editBox = self.GuiElems.EditBox

		self.EditBoxCopying = true
		self.NativeInputBuffer = text
		editBox.Text = text
		editBox.SelectionStart = 1
		editBox.CursorPosition = #editBox.Text + 1
		self.EditBoxCopying = false
	end

	funcs.ConnectEditBoxEvent = function(self)
		if self.EditBoxEvent then
			self.EditBoxEvent:Disconnect()
		end

		self.EditBoxEvent = Main.TrackSignal(service.UserInputService.InputBegan, function(input)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			if service.UserInputService:GetFocusedTextBox() ~= self.GuiElems.EditBox then
				return
			end
			if self.TouchTextInput and not Lib.IsCtrlDown() and (input.KeyCode == Enum.KeyCode.Backspace
				or input.KeyCode == Enum.KeyCode.Delete or input.KeyCode == Enum.KeyCode.Return) then
				return
			end
			if self.HandleEditorInput and self:HandleEditorInput(input) then
				return
			end

			local keycodes = Enum.KeyCode
			local keycode = input.KeyCode

			local function setupMove(key, func)
				local endCon, finished
				endCon = Main.TrackSignal(service.UserInputService.InputEnded, function(input)
					if input.KeyCode ~= key then
						return
					end
					endCon:Disconnect()
					finished = true
				end)
				func()
				Lib.FastWait(0.5)
				while not finished do
					func()
					Lib.FastWait(0.03)
				end
			end

			if keycode == keycodes.Down then
				setupMove(keycodes.Down, function()
					self.CursorX = self.FloatCursorX
					self.CursorY = self.CursorY + 1
					self:UpdateCursor()
					self:JumpToCursor()
				end)
			elseif keycode == keycodes.Up then
				setupMove(keycodes.Up, function()
					self.CursorX = self.FloatCursorX
					self.CursorY = self.CursorY - 1
					self:UpdateCursor()
					self:JumpToCursor()
				end)
			elseif keycode == keycodes.Left then
				setupMove(keycodes.Left, function()
					self.CursorX -= 1
					if self.CursorX < 0 then
						self.CursorY = self.CursorY - 1
						local line2 = self.Lines[self.CursorY + 1] or ""
						self.CursorX = #line2
					end
					self.FloatCursorX = self.CursorX
					self:UpdateCursor()
					self:JumpToCursor()
				end)
			elseif keycode == keycodes.Right then
				setupMove(keycodes.Right, function()
					local line = self.Lines[self.CursorY + 1] or ""
					self.CursorX += 1
					if self.CursorX > #line then
						self.CursorY = self.CursorY + 1
						self.CursorX = 0
					end
					self.FloatCursorX = self.CursorX
					self:UpdateCursor()
					self:JumpToCursor()
				end)
			elseif keycode == keycodes.Backspace then
				setupMove(keycodes.Backspace, function()
					local startRange, endRange
					if self:IsValidRange() then
						startRange = self.SelectionRange[1]
						endRange = self.SelectionRange[2]
					else
						endRange = { self.CursorX, self.CursorY }
					end

					if not startRange then
						self.CursorX -= 1
						if self.CursorX < 0 then
							self.CursorY = self.CursorY - 1
							local line2 = self.Lines[self.CursorY + 1] or ""
							self.CursorX = #line2
						end
						self.FloatCursorX = self.CursorX
						self:UpdateCursor()

						startRange = startRange or { self.CursorX, self.CursorY }
					end

					self:DeleteRange({ startRange, endRange }, false, true)
					self:ResetSelection(true)
					self:JumpToCursor()
				end)
			elseif keycode == keycodes.Delete then
				setupMove(keycodes.Delete, function()
					local startRange, endRange
					if self:IsValidRange() then
						startRange = self.SelectionRange[1]
						endRange = self.SelectionRange[2]
					else
						startRange = { self.CursorX, self.CursorY }
					end

					if not endRange then
						local line = self.Lines[self.CursorY + 1] or ""
						local endCursorX = self.CursorX + 1
						local endCursorY = self.CursorY
						if endCursorX > #line then
							endCursorY = endCursorY + 1
							endCursorX = 0
						end
						self:UpdateCursor()

						endRange = endRange or { endCursorX, endCursorY }
					end

					self:DeleteRange({ startRange, endRange }, false, true)
					self:ResetSelection(true)
					self:JumpToCursor()
				end)
			elseif Lib.IsCtrlDown() then
				if keycode == keycodes.A then
					self.SelectionRange = { { 0, 0 }, { #self.Lines[#self.Lines], #self.Lines - 1 } }
					self:SetCopyableSelection()
					self:Refresh()
				end
			end
		end)
	end

	funcs.DisconnectEditBoxEvent = function(self)
		if self.EditBoxEvent then
			self.EditBoxEvent:Disconnect()
		end
	end

	funcs.ResetSelection = function(self, norefresh)
		self.SelectionRange = { { -1, -1 }, { -1, -1 } }
		if not norefresh then
			self:Refresh()
		end
	end

	funcs.IsValidRange = function(self, range)
		local selectionRange = range or self.SelectionRange
		local selX, selY = selectionRange[1][1], selectionRange[1][2]
		local sel2X, sel2Y = selectionRange[2][1], selectionRange[2][2]

		if selX < 0 or sel2X < 0 or (selX == sel2X and selY == sel2Y) then
			return false
		end

		return true
	end

	funcs.DeleteRange = function(self, range, noprocess, updatemouse)
		range = range or self.SelectionRange
		if not self:IsValidRange(range) then
			return
		end

		local lines = self.Lines
		local selX, selY = range[1][1], range[1][2]
		local sel2X, sel2Y = range[2][1], range[2][2]
		if sel2Y < selY or sel2Y == selY and sel2X < selX then
			selX, selY, sel2X, sel2Y = sel2X, sel2Y, selX, selY
		end
		local deltaLines = sel2Y - selY

		if not lines[selY + 1] or not lines[sel2Y + 1] then
			return
		end

		local leftSub = lines[selY + 1]:sub(1, selX)
		local rightSub = lines[sel2Y + 1]:sub(sel2X + 1)
		lines[selY + 1] = leftSub .. rightSub

		if deltaLines > 0 then
			local count = #lines
			table.move(lines, sel2Y + 2, count, selY + 2)
			for i = count - deltaLines + 1, count do
				lines[i] = nil
			end
		end

		if range == self.SelectionRange then
			self.SelectionRange = { { -1, -1 }, { -1, -1 } }
		end
		if updatemouse then
			self.CursorX = selX
			self.CursorY = selY
			self:UpdateCursor()
		end

		if not noprocess then
			self:ProcessTextChange()
		end
	end

	funcs.AppendText = function(self, text)
		local originalRow = self.CursorY + 1
		local originalLine = self.Lines[originalRow]
		local originalCount = #self.Lines
		local range = self.SelectionRange
		local singleRow = not range or range[1][1] < 0
			or range[1][2] == originalRow - 1 and range[2][2] == originalRow - 1
		self:DeleteRange(nil, true, true)
		local lines, cursorX, cursorY = self.Lines, self.CursorX, self.CursorY
		local line = lines[cursorY + 1]
		local before = line:sub(1, cursorX)
		local after = line:sub(cursorX + 1)

		if text == "\n" then
			local indent = before:match("^%s*") or ""
			if
				before:match("then%s*$")
				or before:match("do%s*$")
				or before:match("function.*%)%s*$")
				or before:match("{%s*$")
			then
				indent ..= "    "
			end
			text = "\n" .. indent
		end
		text = string.gsub(text, "\r\n?", "\n")

		local textLines = text:split("\n")
		if #textLines > 1 then
			table.move(lines, cursorY + 2, #lines, cursorY + #textLines + 1)
		end

		for i = 1, #textLines do
			local linePos = cursorY + i

			local textLine = textLines[i]
			local newBefore = (i == 1 and before or "")
			local newAfter = (i == #textLines and after or "")

			lines[linePos] = newBefore .. textLine .. newAfter
		end

		if #textLines > 1 then
			cursorX = 0
		end

		self.CursorX = cursorX + #textLines[#textLines]
		self.CursorY = cursorY + #textLines - 1
		self:ProcessTextChange(
			singleRow and originalRow == cursorY + 1 and originalCount == #lines and originalRow or nil,
			originalLine,
			nil,
			true
		)
	end

	funcs.ScrollDelta = function(self, x, y)
		self.ScrollV:ScrollTo(self.ScrollV.Index + y)
		self.ScrollH:ScrollTo(self.ScrollH.Index + x)
	end

	funcs.SetEditing = function(self, on, input)
		self:UpdateCursor(input)

		if on then
			if self.Editable then
				if self.TouchTextInput then
					self:SetCopyableSelection()
				else
					self.EditBoxCopying = true
					self.NativeInputBuffer = ""
					self.GuiElems.EditBox.Text = ""
					self.EditBoxCopying = false
				end
				self.GuiElems.EditBox:CaptureFocus()
			end
		else
			self.GuiElems.EditBox:ReleaseFocus()
		end
	end

	funcs.CursorAnim = function(self: any, on: boolean): ()
		local cursor = self.GuiElems.Cursor
		if self.CursorBlinkTask then
			task.cancel(self.CursorBlinkTask)
			self.CursorBlinkTask = nil
		end
		local tweens = self.CursorTweens
		if tweens then
			tweens.FadeOut:Cancel()
			tweens.FadeIn:Cancel()
		end
		cursor.BackgroundTransparency = 0
		if not on or not self.Editing or not self.Editable then
			return
		end
		if not tweens then
			tweens = {
				FadeOut = tweenService:Create(
					cursor,
					TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 1 }
				),
				FadeIn = tweenService:Create(
					cursor,
					TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 0 }
				),
			}
			self.CursorTweens = tweens
		end

		local function Active(): boolean
			return Main.Alive and self.Editing and self.Editable and cursor.Parent ~= nil and cursor.Visible
		end
		self.CursorBlinkTask = task.delay(0.5, function()
			while Active() do
				tweens.FadeOut:Play()
				task.wait(0.4)
				if not Active() then
					break
				end
				tweens.FadeIn:Play()
				task.wait(0.7)
			end
			self.CursorBlinkTask = nil
		end)
	end

	funcs.MoveCursor = function(self: any, x: number, y: number, _reveal: boolean?): ()
		self.CursorX = x
		self.CursorY = y
		self:UpdateCursor()
		self:JumpToCursor(_reveal)
	end

	funcs.JumpToCursor = function(self: any, _reveal: boolean?): ()
		if _reveal then
			Apps.CodeViewport.RevealCaret(self)
		end
		self:Refresh()
	end

	funcs.UpdateCursor = function(self, input)
		if Apps.CodeViewport and Apps.CodeViewport.UpdateCursor then
			return Apps.CodeViewport.UpdateCursor(self, input)
		end
		local linesFrame = self.GuiElems.LinesFrame
		local cursor = self.GuiElems.Cursor
		local hSize = math.max(0, linesFrame.AbsoluteSize.X)
		local vSize = math.max(0, linesFrame.AbsoluteSize.Y)
		local maxLines = math.ceil(vSize / self.FontSize)
		local maxCols = math.ceil(hSize / math.ceil(self.FontSize / 2))
		local viewX, viewY = self.ViewX, self.ViewY
		local totalLinesStr = tostring(#self.Lines)
		local fontWidth = math.ceil(self.FontSize / 2)
		local linesOffset = self.GutterWidth or (#totalLinesStr * fontWidth + 3 * fontWidth)

		if input then
			local linesFrame = self.GuiElems.LinesFrame
			local frameX, frameY = linesFrame.AbsolutePosition.X, linesFrame.AbsolutePosition.Y
			local mouseX, mouseY = input.Position.X, input.Position.Y
			local fontSizeX, fontSizeY = math.ceil(self.FontSize / 2), self.FontSize

			self.CursorX = self.ViewX + math.round((mouseX - frameX) / fontSizeX)
			self.CursorY = self:DisplayToSource(self.ViewY + math.floor((mouseY - frameY) / fontSizeY))
		end

		local cursorX, cursorY = self.CursorX, self.CursorY

		local line = self.Lines[cursorY + 1] or ""
		if cursorX > #line then
			cursorX = #line
		elseif cursorX < 0 then
			cursorX = 0
		end

		if cursorY >= #self.Lines then
			cursorY = math.max(0, #self.Lines - 1)
		elseif cursorY < 0 then
			cursorY = 0
		end

		self.CursorX = cursorX
		self.CursorY = cursorY

		self:RevealSourceLine(cursorY)
		local displayY = self:SourceToDisplay(cursorY)
		local cursorVisible = displayY ~= nil
			and (cursorX >= viewX)
			and (displayY >= viewY)
			and (cursorX <= viewX + maxCols)
			and (displayY < viewY + maxLines)
		if cursorVisible then
			local offX = (cursorX - viewX)
			local offY = (displayY - viewY)
			cursor.Position =
				UDim2.new(0, linesOffset + offX * math.ceil(self.FontSize / 2) - 1, 0, offY * self.FontSize)
			cursor.Size = UDim2.new(0, 1, 0, self.FontSize + 2)
			cursor.Visible = true
			self:CursorAnim(true)
		else
			cursor.Visible = false
		end
	end

	local function lexLine(...)
		return Lib.LexLine(...)
	end

	funcs.PreHighlight = function(self, changedRow)
		local lines = self.Lines
		local activeTypes = self.HighlightTypes
		local activeClosers = self.HighlightClosers
		local highlights = self.PreHighlights
		local incremental = changedRow ~= nil and activeTypes ~= nil
		if not incremental then
			changedRow = 1
			activeTypes, activeClosers, highlights = {}, {}, {}
			self.HighlightTypes, self.HighlightClosers = activeTypes, activeClosers
			self.PreHighlights = highlights
			self.ColoredLines = {}
		end

		local kind, closer = activeTypes[changedRow - 1], activeClosers[changedRow - 1]
		for row = changedRow, #lines do
			self.ColoredLines[row] = nil
			highlights[row], kind, closer = lexLine(lines[row], row < #lines, kind, closer)
			if incremental and activeTypes[row] == kind and activeClosers[row] == closer then
				break
			end
			activeTypes[row], activeClosers[row] = kind, closer
		end
	end

	funcs.HighlightLine = function(self, line)
		local cached = self.ColoredLines[line]
		if cached then
			return cached
		end

		local sub = string.sub
		local find = string.find
		local match = string.match
		local highlights = {}
		local preHighlights = self.PreHighlights[line] or {}
		local lineText = self.Lines[line] or ""
		local lineLen = #lineText
		local lastEnding = 0
		local currentType = 0
		local lastWord = nil
		local wordBeginsDotted = false
		local funcStatus = 0
	local continuation = preHighlights[0]
		if continuation then
			currentType = continuation[1]
			lastEnding = continuation[2]
		end

		for col = 1, #lineText do
			if col <= lastEnding then
				highlights[col] = currentType
				continue
			end

			local pre = preHighlights[col]
			if pre then
				currentType = pre[1]
				lastEnding = pre[2]
				highlights[col] = currentType
				wordBeginsDotted = false
				lastWord = nil
				funcStatus = 0
			else
				local char = sub(lineText, col, col)
				if find(char, "[%a_]") then
					local word = match(lineText, "[%a%d_]+", col)
					local wordType = (keywords[word] and 7) or (builtIns[word] and 8) or identifierColors[word]

					lastEnding = col + #word - 1

					if wordType ~= 7 then
						if wordBeginsDotted then
							local prevBuiltIn = lastWord and builtIns[lastWord]
							wordType = (prevBuiltIn and type(prevBuiltIn) == "table" and prevBuiltIn[word] and 8)
								or 10
						end

						if wordType ~= 8 then
							local x, y, br = find(lineText, "^%s*([%({\"'])", lastEnding + 1)
							if x then
								wordType = (funcStatus > 0 and br == "(" and 16) or 9
								funcStatus = 0
							end
						end
					else
						wordType = specialKeywordsTypes[word] or wordType
						funcStatus = (word == "function" and 1 or 0)
					end

					lastWord = word
					wordBeginsDotted = false
					if funcStatus > 0 then
						funcStatus = 1
					end

					if wordType then
						currentType = wordType
						highlights[col] = currentType
					else
						currentType = nil
					end
				elseif find(char, "%d") or (char == "." and find(sub(lineText,col+1,col+1), "%d")) then
					currentType = 6
					lastEnding = Lib.NumberEnd(lineText,col)
					highlights[col] = 6
					wordBeginsDotted, lastWord, funcStatus = false, nil, 0
				elseif find(char, "%p") then
					local isDot = (char == ".")
					highlights[col] = 5
					local dotStr = isDot and match(lineText, "%.%.?%.?", col)
					if dotStr and #dotStr > 1 then
						currentType = 5
						lastEnding = col + #dotStr - 1
						wordBeginsDotted = false
						lastWord = nil
						funcStatus = 0
					else
						if isDot then
							if wordBeginsDotted then
								lastWord = nil
							else
								wordBeginsDotted = true
							end
						else
							wordBeginsDotted = false
							lastWord = nil
						end

						funcStatus = ((isDot or char == ":") and funcStatus == 1 and 2) or 0
					end
				else
					highlights[col] = currentType
					local _, endPos = find(lineText, "%s+", col)
					if endPos then
						lastEnding = endPos
					end
				end
			end
		end

		self.ColoredLines[line] = highlights
		return highlights
	end

	funcs.GetColumnPixelX = function(self, col, row)
		return Apps.CodeViewport.GetColumnPixelX(self, col, row)
	end
	funcs.GetPixelColumn = function(self, pixel, row, display)
		return Apps.CodeViewport.GetPixelColumn(self, pixel, row, display)
	end
	funcs.ScreenToEditorPoint = function(self, x, y, glyph)
		return Apps.CodeViewport.ScreenToEditorPoint(self, x, y, glyph)
	end
	funcs.DisplayToSource = function(self, row)
		return Apps.CodeViewport.DisplayToSource(self, row)
	end
	funcs.SourceToDisplay = function(self, row, column)
		return Apps.CodeViewport.SourceToDisplay(self, row, column)
	end
	funcs.RevealSourceLine = function(self, row)
		return Apps.CodeViewport.RevealSourceLine(self, row)
	end
	funcs.ToggleFold = function(self, row)
		return Apps.CodeViewport.ToggleFold(self, row)
	end
	funcs.ResetFolds = function(self)
		return Apps.CodeViewport.ResetFolds(self)
	end
	local viewportSyntax = { typeMap = typeMap, richReplace = richReplace }
	funcs.Refresh = function(self)
		return Apps.CodeViewport.Refresh(self, viewportSyntax)
	end
	funcs.UpdateView = function(self)
		return Apps.CodeViewport.UpdateView(self)
	end

	funcs.ProcessTextChange = function(
		self: any,
		_changedRow: number?,
		_previousLine: string?,
		_newSource: string?,
		_reveal: boolean?
	): ()
		local changedRow, previousLine = _changedRow, _previousLine
		local source = _newSource or table.concat(self.Lines, "\n")
		if self.ProcessedText == source then
			if _reveal then
				self:JumpToCursor(true)
			end
			return
		end
		local maxCols = self.MaxTextCols
		local lines = self.Lines
		local textColumns = Apps.CodeViewport.TextColumns
		local changedWidth = changedRow and textColumns(lines[changedRow])
		if self.ProcessedText and changedWidth and previousLine
			and (changedWidth >= maxCols or textColumns(previousLine) < maxCols) then
			maxCols = math.max(maxCols, changedWidth)
		else
			maxCols = 0
			for i = 1, #lines do
				local width = textColumns(lines[i])
				if width > maxCols then
					maxCols = width
				end
			end
		end

		self.ProcessedText = source
		self.MaxTextCols = maxCols
		if not changedRow or not Apps.CodeViewport.KeepFoldsForLine(self, changedRow, previousLine) then
			Apps.CodeViewport.UpdateFolds(self, source)
		end
		self:UpdateView()
		self.PreviousText, self.ChangedTextRow = changedRow and self.Text, changedRow
		self.Text = source
		self:PreHighlight(changedRow)
		if _reveal then
			Apps.CodeViewport.RevealCaret(self)
		end
		self:Refresh()
	end

	funcs.GetText = function(self: any): string
		return self.Text
	end

	funcs.SetText = function(self, txt)
		local began = os.clock()
		txt = string.gsub(txt, "\r\n?", "\n")
		local lines = self.Lines
		local first = 1
		local offset = 1
		while first <= #lines do
			local line = lines[first]
			local ending = offset + #line
			if txt:sub(offset, ending - 1) ~= line or (first < #lines and txt:sub(ending, ending) ~= "\n") then
				break
			end
			if first == #lines then
				if ending == #txt + 1 then
					return
				end
				break
			end
			offset = ending + 1
			first += 1
		end
		local previousLine = lines[first]
		if previousLine then
			local newBreak = txt:find("\n", offset, true)
			local oldBreak = offset + #previousLine
			local sameSuffix = if first < #lines
				then newBreak and txt:sub(newBreak + 1) == self.Text:sub(oldBreak + 1)
				else not newBreak
			if sameSuffix then
				lines[first] = txt:sub(offset, (newBreak or #txt + 1) - 1)
				self:ProcessTextChange(first, previousLine, txt)
				if Main.Performance then
					Main.Performance.Record("editor/set-text", os.clock() - began)
				end
				return
			end
		end
		local replacement = txt:sub(offset):split("\n")
		for i = #lines, first, -1 do
			lines[i] = nil
		end
		for i, line in ipairs(replacement) do
			lines[first + i - 1] = line
		end

		self:ProcessTextChange(nil, nil, txt)
		if Main.Performance then
			Main.Performance.Record("editor/set-text", os.clock() - began)
		end
	end

	funcs.MakeRichTemplates = function(self)
		local floor = math.floor
		local templates = {}

		for name, color in self.Colors do
			templates[name] = ('<font color="rgb(%s,%s,%s)">'):format(
				floor(color.r * 255),
				floor(color.g * 255),
				floor(color.b * 255)
			)
		end

		self.RichTemplates = templates
	end

	funcs.ApplyTheme = function(self)
		local colors = Settings.Theme.Syntax
		self.Colors = colors
		self.Frame.LineNumbers.TextColor3 = Settings.Theme.PlaceholderText
		self.Frame.BackgroundColor3 = colors.Background
	end

	local mt = { __index = funcs }

	local function new()
		if not builtInInited then
			initBuiltIn()
		end

		local scrollV = Lib.ScrollBar.new()
		local scrollH = Lib.ScrollBar.new(true)
		scrollH.Gui.Position = UDim2.new(0, 0, 1, -16)
		local obj = setmetatable({
			FontSize = 16,
			ViewX = 0,
			ViewY = 0,
			Colors = Settings.Theme.Syntax,
			ColoredLines = {},
			Lines = { "" },
			LineFrames = {},
			Editable = true,
			Editing = false,
			CursorX = 0,
			CursorY = 0,
			FloatCursorX = 0,
			Text = "",
			PreHighlights = {},
			SelectionRange = { { -1, -1 }, { -1, -1 } },
			FrameOffsets = Vector2.new(0, 0),
			MaxTextCols = 0,
			ScrollV = scrollV,
			ScrollH = scrollH,
		}, mt)

		scrollV.WheelIncrement = 3
		scrollH.Increment = 2
		scrollH.WheelIncrement = 7

		scrollV.Scrolled:Connect(function()
			obj.ViewY = scrollV.Index
			obj:Refresh()
		end)

		scrollH.Scrolled:Connect(function()
			obj.ViewX = scrollH.Index
			obj:Refresh()
		end)

		makeFrame(obj)
		obj:MakeRichTemplates()
		obj:ApplyTheme()
		scrollV:SetScrollFrame(obj.Frame.Lines)
		scrollV.Gui.Parent = obj.Frame
		scrollH.Gui.Parent = obj.Frame

		obj:UpdateView()
		obj.Frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			obj:UpdateView()
			obj:Refresh()
		end)

		return obj
	end

	return table.freeze({ new = new })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
