--!strict

local Apps, Lib, Settings, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Apps = deps.Apps
	Lib = deps.Lib
	Settings = deps.Settings
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Chrome = {}

	function Chrome.Create(content: GuiObject): any
		local theme = Settings.Theme
		local skin = Apps.StudioEditorSkin
		local toolbarCommands = {}

		local function frame(name: string, y: number, height: number): Frame
			return Create("Frame", {
				Name = name,
				Parent = content,
				BorderSizePixel = 0,
				BackgroundColor3 = theme.Main2,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, 0, 0, height),
			})
		end

		local tabs = frame("Documents", 0, skin.TabHeight)
		tabs.BackgroundColor3 = skin.Chrome
		local toolbarHost = frame("EditorCommands", 0, 0)
		toolbarHost.Visible = false
		local toolbar = Create("ScrollingFrame", {
			Name = "EditorToolbar",
			Parent = toolbarHost,
			Active = true,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.fromOffset(740, 0),
			ScrollBarThickness = 2,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ClipsDescendants = true,
		})

		local findBar = frame("FindReplace", skin.TabHeight, skin.FindHeight)
		findBar.Visible = false
		findBar.BackgroundColor3 = skin.Inactive
		findBar.BorderSizePixel = 1
		findBar.BorderColor3 = skin.Border
		findBar.ZIndex = 20
		local footer = frame("EditorFooter", 0, skin.FooterHeight)
		footer.Position = UDim2.new(0, 0, 1, -skin.FooterHeight)
		footer.BackgroundColor3 = skin.Chrome

		local function button(parent: GuiObject, text: string, x: number, width: number, callback: () -> (), enabled: boolean?): TextButton
			local control = Create("TextButton", {
				Parent = parent,
				Text = text,
				Position = UDim2.fromOffset(x, 2),
				Size = UDim2.new(0, width, 1, -4),
				BorderSizePixel = 0,
				BackgroundColor3 = theme.ButtonHover,
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Interactable = enabled ~= false,
			})
			Lib.StudioText(control)
			control.TextColor3 = enabled == false and theme.PlaceholderText or theme.Text
			control.MouseEnter:Connect(function()
				if control.Interactable then
					control.BackgroundTransparency = 0
				end
			end)
			control.MouseLeave:Connect(function()
				control.BackgroundTransparency = 1
			end)
			control.MouseButton1Click:Connect(callback)
			if parent == toolbar then
				toolbarCommands[#toolbarCommands + 1] = { Label = text, Button = control, Callback = callback }
			end
			if parent == findBar then
				control.ZIndex = 21
			end
			return control
		end

		local function box(parent: GuiObject, name: string, placeholder: string, x: number, y: number, size: UDim2): TextBox
			local control = Create("TextBox", {
				Name = name,
				Parent = parent,
				Text = "",
				PlaceholderText = placeholder,
				ClearTextOnFocus = false,
				Position = UDim2.new(0, x, 0, y),
				Size = size,
				BackgroundColor3 = theme.TextBox,
				BorderColor3 = theme.Outline2,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Lib.StudioText(control)
			if parent == findBar then
				control.ZIndex = 21
				control.BackgroundColor3 = skin.Inactive
				control.BorderColor3 = skin.Border
			end
			Create("UIPadding", { Parent = control, PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) })
			return control
		end

		local status = Create("TextLabel", {
			Name = "Status",
			Parent = footer,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -145, 1, 0),
			Text = "Ready",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Lib.StudioText(status)
		local location = Create("TextLabel", {
			Parent = footer,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -135, 0, 0),
			Size = UDim2.new(0, 127, 1, 0),
			Text = "Ln 1, Col 1  |  Luau",
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		Lib.StudioText(location)

		local function message(text: any, isError: boolean?): ()
			status.Text = tostring(text)
			status.TextColor3 = isError and Color3.fromRGB(255, 125, 125) or theme.PlaceholderText
		end

		return table.freeze({
			Tabs = tabs,
			Toolbar = toolbar,
			Commands = toolbarCommands,
			FindBar = findBar,
			Footer = footer,
			Location = location,
			Frame = frame,
			Button = button,
			Box = box,
			Message = message,
		})
	end

	return table.freeze(Chrome)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
