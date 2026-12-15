--!strict

local Main, Lib, Apps, Settings, service, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	Apps = deps.Apps
	Settings = deps.Settings
	service = deps.service
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Widgets = {}
	local PH = newproxy()
	local SIGNAL = newproxy()

	local function newWidget(props, mt)
		local type = type
		local function copy(t)
			local res = {}
			for i, v in t do
				if v == SIGNAL then
					res[i] = Lib.Signal.new()
				elseif type(v) == "table" then
					res[i] = copy(v)
				else
					res[i] = v
				end
			end
			return res
		end

		local newObj = copy(props)
		return setmetatable(newObj, mt)
	end

	local function widgetMetatable(props, funcs)
		return {
			__index = function(self, ind)
				if not props[ind] then
					return funcs[ind] or self.Gui[ind]
				end
			end,
			__newindex = function(self, ind, val)
				if not props[ind] then
					self.Gui[ind] = val
				else
					rawset(self, ind, val)
				end
			end,
		}
	end


	Widgets.ViewportTextBox = (function()
		local textService = service.TextService

		local props = {
			OffsetX = 0,
			TextBox = PH,
			CursorPos = -1,
			Gui = PH,
			View = PH,
		}
		local funcs = {}
		funcs.Update = function(self)
			local cursorPos = self.CursorPos or -1
			local text = self.TextBox.Text
			if text == "" then
				self.TextBox.Position = UDim2.new(0, 0, 0, 0)
				return
			end
			if cursorPos == -1 then
				return
			end

			local cursorText = text:sub(1, cursorPos - 1)
			local pos = nil
			local leftEnd = -self.TextBox.Position.X.Offset
			local rightEnd = leftEnd + self.View.AbsoluteSize.X

			local totalTextSize =
				textService:GetTextSize(text, self.TextBox.TextSize, self.TextBox.Font, Vector2.new(999999999, 100)).X
			local cursorTextSize = textService:GetTextSize(
				cursorText,
				self.TextBox.TextSize,
				self.TextBox.Font,
				Vector2.new(999999999, 100)
			).X

			if cursorTextSize > rightEnd then
				pos = math.max(-1, cursorTextSize - self.View.AbsoluteSize.X + 2)
			elseif cursorTextSize < leftEnd then
				pos = math.max(-1, cursorTextSize - 2)
			elseif totalTextSize < rightEnd then
				pos = math.max(-1, totalTextSize - self.View.AbsoluteSize.X + 2)
			end

			if pos then
				self.TextBox.Position = UDim2.new(0, -pos, 0, 0)
				self.TextBox.Size = UDim2.new(1, pos, 1, 0)
			end
		end

		funcs.GetText = function(self)
			return self.TextBox.Text
		end

		funcs.SetText = function(self, text)
			self.TextBox.Text = text
		end

		local mt = widgetMetatable(props, funcs)

		local function convert(textbox)
			local obj = newWidget(props, mt)

			local view = Instance.new("Frame")
			view.BackgroundTransparency = textbox.BackgroundTransparency
			view.BackgroundColor3 = textbox.BackgroundColor3
			view.BorderSizePixel = textbox.BorderSizePixel
			view.BorderColor3 = textbox.BorderColor3
			view.Position = textbox.Position
			view.Size = textbox.Size
			view.ClipsDescendants = true
			view.Name = textbox.Name
			textbox.BackgroundTransparency = 1
			textbox.Position = UDim2.new(0, 0, 0, 0)
			textbox.Size = UDim2.new(1, 0, 1, 0)
			textbox.TextXAlignment = Enum.TextXAlignment.Left
			textbox.Name = "Input"

			obj.TextBox = textbox
			obj.View = view
			obj.Gui = view

			textbox.Changed:Connect(function(prop)
				if prop == "Text" or prop == "CursorPosition" or prop == "AbsoluteSize" then
					local cursorPos = obj.TextBox.CursorPosition
					if cursorPos ~= -1 then
						obj.CursorPos = cursorPos
					end
					obj:Update()
				end
			end)

			obj:Update()

			view.Parent = textbox.Parent
			textbox.Parent = view

			return obj
		end

		local function new()
			local textBox = Instance.new("TextBox")
			textBox.Active = true
			textBox.Size = UDim2.new(0, 100, 0, 20)
			textBox.BackgroundColor3 = Settings.Theme.TextBox
			textBox.BorderColor3 = Settings.Theme.Outline3
			textBox.ClearTextOnFocus = false
			textBox.TextColor3 = Settings.Theme.Text
			textBox.Font = Enum.Font.BuilderSans
			textBox.TextSize = 14
			textBox.Text = ""
			return convert(textBox)
		end

		return { new = new, convert = convert }
	end)()

	Widgets.Label = (function()
		local props, funcs = {}, {}

		local mt = widgetMetatable(props, funcs)

		local function new()
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextColor3 = Settings.Theme.Text
			label.TextTransparency = 0.1
			label.Size = UDim2.new(0, 100, 0, 20)
			label.Font = Enum.Font.BuilderSans
			label.TextSize = 14

			local obj = setmetatable({
				Gui = label,
			}, mt)
			return obj
		end

		return { new = new }
	end)()

	Widgets.Frame = (function()
		local props, funcs = {}, {}

		local mt = widgetMetatable(props, funcs)

		local function new()
			local fr = Instance.new("Frame")
			fr.BackgroundColor3 = Settings.Theme.Main1
			fr.BorderColor3 = Settings.Theme.Outline1
			fr.Size = UDim2.new(0, 50, 0, 50)

			local obj = setmetatable({
				Gui = fr,
			}, mt)
			return obj
		end

		return { new = new }
	end)()

	Widgets.Button = (function()
		local props = {
			Gui = PH,
			Anim = PH,
			Disabled = false,
			OnClick = SIGNAL,
			OnDown = SIGNAL,
			OnUp = SIGNAL,
			AllowedButtons = { 1 },
		}
		local funcs = {}
		local tableFind = table.find

		funcs.Trigger = function(self, event, button)
			if not self.Disabled and tableFind(self.AllowedButtons, button) then
				self["On" .. event]:Fire(button)
			end
		end

		funcs.SetDisabled = function(self, dis)
			self.Disabled = dis

			if dis then
				self.Anim:Disable()
				self.Gui.TextTransparency = 0.5
			else
				self.Anim.Enable()
				self.Gui.TextTransparency = 0
			end
		end

		local mt = widgetMetatable(props, funcs)

		local function new()
			local b = Instance.new("TextButton")
			b.AutoButtonColor = false
			b.TextColor3 = Settings.Theme.Text
			b.TextTransparency = 0.1
			b.Size = UDim2.new(0, 100, 0, 20)
			b.Font = Enum.Font.BuilderSans
			b.TextSize = 14
			b.BackgroundColor3 = Settings.Theme.Button
			b.BorderColor3 = Settings.Theme.Outline2

			local obj = newWidget(props, mt)
			obj.Gui = b
			obj.Anim = Lib.ButtonAnim(b, {
				Mode = 2,
				StartColor = Settings.Theme.Button,
				HoverColor = Settings.Theme.ButtonHover,
				PressColor = Settings.Theme.ButtonPress,
				OutlineColor = Settings.Theme.Outline2,
			})

			b.MouseButton1Click:Connect(function()
				obj:Trigger("Click", 1)
			end)
			b.MouseButton1Down:Connect(function()
				obj:Trigger("Down", 1)
			end)
			b.MouseButton1Up:Connect(function()
				obj:Trigger("Up", 1)
			end)

			b.MouseButton2Click:Connect(function()
				obj:Trigger("Click", 2)
			end)
			b.MouseButton2Down:Connect(function()
				obj:Trigger("Down", 2)
			end)
			b.MouseButton2Up:Connect(function()
				obj:Trigger("Up", 2)
			end)

			return obj
		end

		return { new = new }
	end)()

	Widgets.DropDown = (function()
		local props = {
			Gui = PH,
			Anim = PH,
			Context = PH,
			Selected = PH,
			Disabled = false,
			CanBeEmpty = true,
			Options = {},
			GuiElems = {},
			OnSelect = SIGNAL,
		}
		local funcs = {}

		funcs.Update = function(self)
			local options = self.Options

			if #options > 0 then
				if not self.Selected then
					if not self.CanBeEmpty then
						self.Selected = options[1]
						self.GuiElems.Label.Text = options[1]
					else
						self.GuiElems.Label.Text = "- Select -"
					end
				else
					self.GuiElems.Label.Text = self.Selected
				end
			else
				self.GuiElems.Label.Text = "- Select -"
			end
		end

		funcs.ShowOptions = function(self)
			local context = self.Context

			context.Width = self.Gui.AbsoluteSize.X
			context.ReverseYOffset = self.Gui.AbsoluteSize.Y
			context:Show(self.Gui.AbsolutePosition.X, self.Gui.AbsolutePosition.Y + context.ReverseYOffset)
		end

		funcs.SetOptions = function(self, opts)
			self.Options = opts

			local context = self.Context
			local options = self.Options
			context:Clear()

			local onClick = function(option)
				self.Selected = option
				self.OnSelect:Fire(option)
				self:Update()
			end

			if self.CanBeEmpty then
				context:Add({
					Name = "- Select -",
					function()
						self.Selected = nil
						self.OnSelect:Fire(nil)
						self:Update()
					end,
				})
			end

			for i = 1, #options do
				context:Add({ Name = options[i], OnClick = onClick })
			end

			self:Update()
		end

		funcs.SetSelected = function(self, opt)
			self.Selected = type(opt) == "number" and self.Options[opt] or opt
			self:Update()
		end

		local mt = widgetMetatable(props, funcs)

		local function new()
			local f = Instance.new("TextButton")
			f.AutoButtonColor = false
			f.Text = ""
			f.Size = UDim2.new(0, 100, 0, 20)
			f.BackgroundColor3 = Settings.Theme.TextBox
			f.BorderColor3 = Settings.Theme.Outline3

			local label = Lib.Label.new()
			label.Position = UDim2.new(0, 2, 0, 0)
			label.Size = UDim2.new(1, -22, 1, 0)
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.Parent = f
			local function buildDropArrow(): Frame
				local enumArrow = Create("Frame", {
					Name = "EnumArrow",
					BackgroundTransparency = 1,
					Position = UDim2.new(1, -16, 0, 2),
					Size = UDim2.fromOffset(16, 16),
				})
				Create("Frame", {
					Parent = enumArrow,
					BackgroundColor3 = Color3.fromRGB(220, 220, 220),
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(8, 9),
					Size = UDim2.fromOffset(1, 1),
				})
				Create("Frame", {
					Parent = enumArrow,
					BackgroundColor3 = Color3.fromRGB(220, 220, 220),
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(7, 8),
					Size = UDim2.fromOffset(3, 1),
				})
				Create("Frame", {
					Parent = enumArrow,
					BackgroundColor3 = Color3.fromRGB(220, 220, 220),
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(6, 7),
					Size = UDim2.fromOffset(5, 1),
				})
				return enumArrow
			end
			local arrow = buildDropArrow()
			arrow.Parent = f

			local obj = newWidget(props, mt)
			obj.Gui = f
			obj.Anim = Lib.ButtonAnim(
				f,
				{ Mode = 2, StartColor = Settings.Theme.TextBox, LerpTo = Settings.Theme.Button, LerpDelta = 0.15 }
			)
			obj.Context = Lib.ContextMenu.new()
			obj.Context.Iconless = true
			obj.Context.MaxHeight = 200
			obj.Selected = nil
			obj.GuiElems = { Label = label }
			f.MouseButton1Down:Connect(function()
				obj:ShowOptions()
			end)
			obj:Update()
			return obj
		end

		return { new = new }
	end)()

	Widgets.ClickSystem = (function()
		local props = {
			LastItem = PH,
			OnDown = SIGNAL,
			OnRelease = SIGNAL,
			AllowedButtons = { 1 },
			Combo = 0,
			MaxCombo = 2,
			ComboTime = 0.5,
			Items = {},
			ItemCons = {},
			ClickId = -1,
			LastButton = "",
			ActivePresses = {},
		}
		local funcs = {}
		local tostring = tostring

		local disconnect = function(con)
			local pos = table.find(con.Signal.Connections, con)
			if pos then
				table.remove(con.Signal.Connections, pos)
			end
		end

		funcs.Trigger = function(self, item, button, X, Y)
			if table.find(self.AllowedButtons, button) then
				if self.ActivePresses[button] then
					return
				end
				if self.ResolveItem then
					item = self.ResolveItem(item, X, Y)
					if not item then
						return
					end
				end
				if
					self.LastButton ~= button
					or self.LastItem ~= item
					or self.Combo == self.MaxCombo
					or tick() - self.ClickId > self.ComboTime
				then
					self.Combo = 0
					self.LastButton = button
					self.LastItem = item
				end

				self.Combo = self.Combo + 1
				self.ClickId = tick()

				local press = { Combo = self.Combo }
				self.ActivePresses[button] = press
				if button == 1 then
					task.delay(0.4, function()
						if
							Main.Alive
							and self.ActivePresses[button] == press
							and item.Parent
							and not Apps.Explorer.Dragging
							and Lib.CheckMouseInGui(item)
						then
							press.Held = true
							self.OnRelease:Fire(item, press.Combo, 2, Vector2.new(Main.Mouse.X, Main.Mouse.Y))
						end
					end)
				end

				local release
				release = Main.TrackSignal(service.UserInputService.InputEnded, function(input)
					if input.UserInputType == Enum.UserInputType["MouseButton" .. button] then
						release:Disconnect()
						self.ActivePresses[button] = nil
						if not press.Held and item.Parent and Lib.CheckMouseInGui(item) then
							self.OnRelease:Fire(item, press.Combo, button)
						end
					end
				end)

				self.OnDown:Fire(item, press.Combo, button)
			end
		end

		funcs.Add = function(self, item)
			if table.find(self.Items, item) then
				return
			end

			local cons = {}
			cons[1] = item.MouseButton1Down:Connect(function(X, Y)
				if self.IgnoreTouch and service.UserInputService.TouchEnabled
					and service.UserInputService:GetLastInputType() == Enum.UserInputType.Touch then return end
				self:Trigger(item, 1, X, Y)
			end)
			cons[2] = item.MouseButton2Down:Connect(function(X, Y)
				self:Trigger(item, 2, X, Y)
			end)

			self.ItemCons[item] = cons
			self.Items[#self.Items + 1] = item
		end

		funcs.Remove = function(self, item)
			local ind = table.find(self.Items, item)
			if not ind then
				return
			end

			for i, v in pairs(self.ItemCons[item]) do
				v:Disconnect()
			end
			self.ItemCons[item] = nil
			table.remove(self.Items, ind)
		end

		local mt = { __index = funcs }

		local function new()
			local obj = newWidget(props, mt)

			return obj
		end

		return { new = new }
	end)()

	return table.freeze(Widgets)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
