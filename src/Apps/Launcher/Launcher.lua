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
	local Launcher = {}
	local menuTools = table.freeze({
		["Explorer"] = { Order = 1, LegacyIcon = "Explorer" },
		["Properties"] = { Order = 2, LegacyIcon = "Properties" },
		["Click part to select"] = { Order = 3, Label = "Part" },
		["Click UI to select"] = { Order = 4, Label = "UI" },
		["Transform Tools"] = { Order = 5, Label = "Move" },
		["Script Editor"] = { Order = 6, LegacyIcon = "Script_Viewer" },
		["Find in Place"] = { Order = 7, Label = "Find" },
		["Terminal"] = { Order = 8, LegacyIcon = "Output" },
		["Asset Manager"] = { Order = 9, Label = "Assets" },
		["3D Viewer"] = { Order = 10, Label = "3D" },
		["Reconstructor"] = { Order = 11, Label = "Build" },
		["Spy"] = { Order = 12 },
		["Save Instance"] = { Order = 13, Label = "Save" },
		["Dex MCP"] = { Order = 14, Label = "MCP" },
		["Input Macros"] = { Order = 15, Label = "Input" },
		["Data Inspector"] = { Order = 16, Label = "Data" },
	})

	Launcher.CreateApp = function(data: any): any
		if Main.MenuApps[data.Name] then
			return
		end
		local control = {}
		local window = data.Window
		local isPanel = window ~= nil or data.OpenWindow ~= nil

		local app = Main.AppTemplate:Clone()
		app.Name = data.Name
		local menuTool = menuTools[data.Name]

		local iconIndex = data.Icon
		if data.IconMap and iconIndex then
			if type(iconIndex) == "number" then
				data.IconMap:Display(app.Main.Icon, iconIndex)
			elseif type(iconIndex) == "string" then
				data.IconMap:DisplayByKey(app.Main.Icon, iconIndex)
			end
		elseif type(iconIndex) == "string" or type(iconIndex) == "table" then
			Main.SetIcon(app.Main.Icon, iconIndex)
			app.Main.Icon.ScaleType = Enum.ScaleType.Fit
		elseif menuTool and menuTool.LegacyIcon then
			Main.LargeIcons:DisplayByKey(app.Main.Icon, menuTool.LegacyIcon)
		else
			app.Main.Icon.Image = ""
			if menuTool then
				Lib.StudioText(app.Main)
				app.Main.TextSize = 12
				app.Main.Text = menuTool.Label or data.Name
			end
		end

		local function updateState()
			app.Main.BackgroundTransparency = data.Open and 0 or (Lib.CheckMouseInGui(app.Main) and 0 or 1)
			app.Main.Highlight.Visible = data.Open
			app.Main.State.Text = data.Open and (isPanel and "Open" or "On") or (isPanel and "Show" or "Off")
			app.Main.State.TextColor3 = data.Open and Settings.Theme.Focus or Settings.Theme.PlaceholderText
		end

		local function setOpen(open: boolean): ()
			if data.Open == open then return end
			data.Open = open
			updateState()
		end

		local function bindWindow(panel: any): ()
			window = panel
			panel.OnActivate:Connect(function() setOpen(true) end)
			panel.OnDeactivate:Connect(function() setOpen(false) end)
		end

		local function enable(_silent: boolean?): ()
			if data.Open then return end
			if not _silent and data.OpenWindow then
				local panel = data.OpenWindow()
				if panel ~= window then bindWindow(panel) end
			end
			setOpen(true)
			if _silent then return end
			if data.Window then data.Window:Show() end
			if data.OnClick then data.OnClick(true) end
		end

		local function disable(_silent: boolean?): ()
			if not data.Open then return end
			setOpen(false)
			if _silent then return end
			if data.CloseWindow then
				data.CloseWindow()
			elseif window then
				window:Hide()
			end
			if data.OnClick then data.OnClick(false) end
		end

		updateState()

		app.Main.Size = UDim2.fromScale(1, 1)
		Lib.StudioTooltip(app.Main, data.Name .. (data.Description and "\n" .. data.Description or ""))

		app.Main.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				app.Main.BackgroundTransparency = 0
				app.Main.BackgroundColor3 = Settings.Theme.ButtonHover
			end
		end)

		app.Main.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			then
				app.Main.BackgroundTransparency = data.Open and 0 or 1
				app.Main.BackgroundColor3 = Settings.Theme.Button
			end
		end)

		app.Main.MouseButton1Click:Connect(function()
			if data.Open then
				disable()
			else
				enable()
			end
		end)

		if window then bindWindow(window) end
		if isPanel then
			control.OpenPanel = function(): ()
				if data.Open then
					window:Show()
				else
					enable()
				end
				window:Focus()
			end
		end

		app.Visible = true
		app.LayoutOrder = menuTool and menuTool.Order or 100
		app.Parent = Main.AppsContainer

		control.Enable = enable
		control.Disable = disable
		Main.MenuApps[data.Name] = control
		return control
	end

	function Launcher.GetPanels(): { [string]: () -> () }
		local panels = {}
		for name, control in Main.MenuApps do
			if control.OpenPanel then panels[name] = control.OpenPanel end
		end
		return panels
	end

	local contributors = {
		{ "Wooxps", "Dex Explorer" },
		{ "Toon", "IY DeX and contributions" },
		{ "Moon", "DeX" },
		{ "Cazan", "3D Viewer" },
	}
	local creditsCanvasHeight = 90 + #contributors * 42
	local function resizeMainMenu(animate)
		local viewport = Main.MainGui.AbsoluteSize
		local width = math.clamp(viewport.X - 16, 1, 268)
		Main.AppsFrame.Size = UDim2.new(0, math.max(0, width - 12), 1, -52)
		local contentHeight = Main.AppsFrame.CanvasSize.Y.Offset + 52
		local height = Main.MainMenuPage == "credits" and creditsCanvasHeight + 56
			or Main.MainMenuCredits and 292
			or math.clamp(contentHeight, 220, 380)
		local size = UDim2.fromOffset(width, math.max(1, math.min(height, viewport.Y - 56)))
		if not animate and size == Main.MenuSize then
			return
		end
		Main.MenuSize = size
		local panel = Main.MainGui.OpenButton.MainFrame
		local tween = service.TweenService:Create(
			panel,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = Main.MainGuiOpen and size or UDim2.fromOffset(0, 0) }
		)
		local previous = Main.MainGuiTween
		Main.MainGuiTween = tween
		if previous then
			previous:Cancel()
		end
		tween.Completed:Once(function(state)
			if Main.MainGuiTween ~= tween then return end
			Main.MainGuiTween = nil
			if state == Enum.PlaybackState.Completed and not Main.MainGuiOpen then
				panel.Visible = false
			end
		end)
		tween:Play()
	end

	Launcher.SetMainGuiOpen = function(val: boolean): ()
		Main.MainGuiOpen = val

		if Main.RefreshMenuHistory then
			Main.RefreshMenuHistory()
		end
		if val then
			Main.MainGui.OpenButton.MainFrame.Visible = true
		end
		resizeMainMenu(true)
		if Main.UpdateLauncherStyle then
			Main.UpdateLauncherStyle()
		end

		if Main.MainGuiMouseEvent then
			Main.MainGuiMouseEvent:Disconnect()
		end

		if not val then
			Apps.PluginToolbar.HideMenu()
		else
			Main.MainGuiMouseEvent = Main.TrackSignal(service.UserInputService.InputBegan, function(input)
				if input.KeyCode == Enum.KeyCode.Escape then
					if Apps.PluginToolbar.IsMenuOpen() then
						Apps.PluginToolbar.HideMenu()
						return
					end
					if Main.ClosePrompt and Main.ClosePrompt.Visible then
						Main.ClosePrompt.Visible = false
						return
					end
					Main.SetMainGuiOpen(false)
					return
				end
				if Main.ClosePrompt and Main.ClosePrompt.Visible then
					return
				end
				local touch = input.UserInputType == Enum.UserInputType.Touch and input.Position or nil
				if
					(
						input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.MouseButton2
						or input.UserInputType == Enum.UserInputType.Touch
					)
					and not Lib.CheckMouseInGui(Main.MainGui.OpenButton, touch)
					and not Lib.CheckMouseInGui(Main.MainGui.OpenButton.MainFrame, touch)
					and not Apps.PluginToolbar.MenuContainsPointer(touch)
				then
					Main.SetMainGuiOpen(false)
				end
			end)
		end
		if Main.UpdateFocusIndicator then
			Main.UpdateFocusIndicator()
		end
	end

	Launcher.CreateMainGui = function(): ()
		local function buildLauncher(): ScreenGui
			local mainMenu = Create("ScreenGui", {
				Name = "MainMenu",
				IgnoreGuiInset = true,
			})
			local openButton = Create("TextButton", {
				Name = "OpenButton",
				Parent = mainMenu,
				AnchorPoint = Vector2.new(0.5, 0),
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSansBold,
				Position = UDim2.new(0.5, 0, 0, 2),
				Size = UDim2.fromOffset(55, 32),
				Text = "DeX",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 16,
				TextTransparency = 0.20000000298023,
			})
			Create("UICorner", {
				Parent = openButton,
				CornerRadius = UDim.new(0, 4),
			})
			local mainFrame = Create("Frame", {
				Name = "MainFrame",
				Parent = openButton,
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Color3.fromRGB(45, 45, 45),
				ClipsDescendants = true,
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.fromOffset(224, 200),
			})
			Create("UICorner", {
				Parent = mainFrame,
				CornerRadius = UDim.new(0, 4),
			})
			local bottomFrame = Create("Frame", {
				Name = "BottomFrame",
				Parent = mainFrame,
				BackgroundColor3 = Color3.fromRGB(52, 52, 52),
				Position = UDim2.new(0, 0, 1, -24),
				Size = UDim2.new(1, 0, 0, 24),
			})
			Create("UICorner", {
				Parent = bottomFrame,
				CornerRadius = UDim.new(0, 4),
			})
			local coverFrame = Create("Frame", {
				Name = "CoverFrame",
				Parent = bottomFrame,
				BackgroundColor3 = Color3.fromRGB(52, 52, 52),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 4),
			})
			Create("Frame", {
				Name = "Line",
				Parent = coverFrame,
				BackgroundColor3 = Color3.fromRGB(33, 33, 33),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, -1),
				Size = UDim2.new(1, 0, 0, 1),
			})
			local settingsButton = Create("TextButton", {
				Name = "Settings",
				Parent = bottomFrame,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -48, 0, 0),
				Size = UDim2.new(0, 24, 1, 0),
				Text = "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
			})
			Create("ImageLabel", {
				Name = "Icon",
				Parent = settingsButton,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Image = "rbxassetid://6578871732",
				ImageTransparency = 0.20000000298023,
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.fromOffset(16, 16),
			})
			local information = Create("TextButton", {
				Name = "Information",
				Parent = bottomFrame,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSans,
				Position = UDim2.new(1, -24, 0, 0),
				Size = UDim2.new(0, 24, 1, 0),
				Text = "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 14,
			})
			Create("ImageLabel", {
				Name = "Icon",
				Parent = information,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Image = "rbxassetid://6578933307",
				ImageTransparency = 0.20000000298023,
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.fromOffset(16, 16),
			})
			local appsFrame = Create("ScrollingFrame", {
				Name = "AppsFrame",
				Parent = mainFrame,
				Active = true,
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				BorderColor3 = Color3.fromRGB(33, 33, 33),
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0.5, 0),
				ScrollBarImageColor3 = Color3.fromRGB(0, 0, 0),
				ScrollBarThickness = 4,
				Size = UDim2.new(0, 222, 1, -25),
			})
			local container = Create("Frame", {
				Name = "Container",
				Parent = appsFrame,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(7, 8),
				Size = UDim2.new(1, -14, 0, 2),
			})
			Create("UIGridLayout", {
				Parent = container,
				CellSize = UDim2.fromOffset(66, 74),
				SortOrder = Enum.SortOrder.LayoutOrder,
			})
			local app = Create("Frame", {
				Name = "App",
				Parent = mainMenu,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(100, 100),
				Visible = false,
			})
			local main = Create("TextButton", {
				Name = "Main",
				Parent = app,
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(60, 60, 60),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSans,
				Size = UDim2.new(1, 0, 0, 60),
				Text = "",
				TextColor3 = Color3.fromRGB(0, 0, 0),
				TextSize = 14,
			})
			Create("ImageLabel", {
				Name = "Icon",
				Parent = main,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Image = "rbxassetid://6579106223",
				ImageRectSize = Vector2.new(32, 32),
				Position = UDim2.new(0.5, -16, 0, 4),
				ScaleType = Enum.ScaleType.Crop,
				Size = UDim2.fromOffset(32, 32),
			})
			Create("Frame", {
				Name = "Highlight",
				Parent = main,
				BackgroundColor3 = Color3.fromRGB(0, 170, 255),
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 1, -2),
				Size = UDim2.new(1, 0, 0, 2),
			})
			return mainMenu
		end
		local gui = buildLauncher()
		Main.MainGui = gui
		gui.DisplayOrder = Main.DisplayOrders.Menu
		Main.AppsFrame = gui.OpenButton.MainFrame.AppsFrame
		Main.AppsContainer = Main.AppsFrame.Container
		Main.AppsContainerGrid = Main.AppsContainer.UIGridLayout
		Main.AppTemplate = gui.App
		Main.MainGuiOpen = false

		local panel = gui.OpenButton.MainFrame
		panel.Position = UDim2.new(0.5, 0, 1, 6)
		panel.BorderSizePixel = 0
		panel.BackgroundColor3 = Settings.Theme.Menu
		Lib.StudioCorner(panel, 6)
		local panelStroke = Create(
			"UIStroke",
			{ Name = "PanelOutline", Parent = panel, Color = Settings.Theme.Outline2, Thickness = 1 }
		)
		Main.AppsFrame.Position = UDim2.new(0.5, 0, 0, 8)
		Main.AppsFrame.Size = UDim2.new(0, 256, 1, -52)
		Main.AppsFrame.ScrollBarThickness = 3
		Main.AppsFrame.ScrollBarImageColor3 = Settings.Theme.PlaceholderText
		Main.AppsContainer.Position = UDim2.fromOffset(4, 2)
		Main.AppsContainer.Size = UDim2.new(1, -12, 0, 0)
		Main.AppsContainerGrid.CellSize = UDim2.fromOffset(44, 42)
		Main.AppsContainerGrid.CellPadding = UDim2.fromOffset(5, 8)
		Main.AppsContainerGrid.FillDirectionMaxCells = 5
		Main.AppsContainerGrid.SortOrder = Enum.SortOrder.LayoutOrder
		local plugins = Apps.PluginToolbar.Create(Main.AppsFrame)
		local function fitTools()
			local toolsHeight = Main.AppsContainerGrid.AbsoluteContentSize.Y
			Main.AppsContainer.Size = UDim2.new(1, -12, 0, toolsHeight)
			plugins.Position = UDim2.fromOffset(4, toolsHeight + 10)
			Main.AppsFrame.CanvasSize = UDim2.fromOffset(0, toolsHeight + 14 + plugins.Size.Y.Offset)
			if Main.MainGuiOpen and not Main.MainMenuCredits then
				resizeMainMenu(false)
			end
		end
		Main.AppsContainerGrid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitTools)
		plugins:GetPropertyChangedSignal("Size"):Connect(fitTools)
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if Main.MainGuiOpen then
				resizeMainMenu(false)
			end
		end)
		fitTools()
		local row = Main.AppTemplate.Main
		row.BackgroundColor3 = Settings.Theme.Button
		Lib.StudioCorner(row, 4)
		row.Icon.AnchorPoint = Vector2.new(0.5, 0.5)
		row.Icon.Position = UDim2.new(0.5, 0, 0.5, -2)
		row.Icon.Size = UDim2.fromOffset(32, 32)
		row.Icon.ImageTransparency = 0
		row.Highlight.Position = UDim2.new(0.5, -8, 1, -3)
		row.Highlight.Size = UDim2.fromOffset(16, 2)
		row.Highlight.BackgroundColor3 = Settings.Theme.Focus
		local state = Create("TextLabel", {
			Name = "State",
			Parent = row,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -50, 0, 0),
			Size = UDim2.new(0, 42, 1, 0),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		Lib.StudioText(state)
		state.TextSize = 11
		state.Visible = false
		local bottom = panel.BottomFrame
		bottom.Size = UDim2.new(1, 0, 0, 36)
		bottom.Position = UDim2.new(0, 0, 1, -36)
		bottom.BackgroundColor3 = Settings.Theme.Main2
		bottom.BorderSizePixel = 0
		bottom.CoverFrame.BackgroundColor3 = Settings.Theme.Main2
		bottom.CoverFrame.Line.BackgroundColor3 = Settings.Theme.Outline2
		local about = bottom.Information
		about.Icon.Visible = false
		about.Text = "Credits"
		about.Position = UDim2.new(1, -78, 0, 4)
		about.Size = UDim2.fromOffset(70, 28)
		Lib.StudioText(about)
		about.AutoButtonColor = false
		about.BackgroundColor3 = Settings.Theme.ButtonHover
		Lib.StudioCorner(about, 4)
		about.MouseEnter:Connect(function()
			about.BackgroundTransparency = 0
		end)
		about.MouseLeave:Connect(function()
			about.BackgroundTransparency = 1
		end)
		local function historyButton(text, x, callback)
			local b = Create("TextButton", {
				Name = text,
				Parent = bottom,
				Text = "",
				Position = UDim2.fromOffset(x, 4),
				Size = UDim2.fromOffset(32, 28),
				AutoButtonColor = false,
				BorderSizePixel = 0,
				BackgroundColor3 = Settings.Theme.ButtonHover,
				BackgroundTransparency = 1,
			})
			Lib.StudioText(b)
			Lib.StudioCorner(b, 4)
			local asset = Main.GetStudioIcon("menu/" .. text:lower())
			Create("ImageLabel", {
				Name = "Icon",
				Parent = b,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 16),
				Image = asset or "",
				ScaleType = Enum.ScaleType.Fit,
			})
			if not asset then
				Main.MiscIcons:DisplayByKey(b.Icon, text)
			end
			b.MouseEnter:Connect(function()
				if b.Interactable then
					b.BackgroundTransparency = 0
				end
			end)
			b.MouseLeave:Connect(function()
				b.BackgroundTransparency = 1
			end)
			b.MouseButton1Click:Connect(function()
				callback()
				Main.RefreshMenuHistory()
			end)
			return b
		end
		local undo = historyButton("Undo", 8, function()
			Apps.History.Undo()
		end)
		local redo = historyButton("Redo", 44, function()
			Apps.History.Redo()
		end)
		Lib.StudioTooltip(undo, "Undo model edit (Ctrl+Z)")
		Lib.StudioTooltip(redo, "Redo model edit (Ctrl+Y)")
		Main.RefreshMenuHistory = function()
			undo.Interactable = Apps.History.CanUndo()
			redo.Interactable = Apps.History.CanRedo()
			for _, b in ipairs({ undo, redo }) do
				b.TextColor3 = b.Interactable and Settings.Theme.Text or Settings.Theme.PlaceholderText
				b.Icon.ImageTransparency = b.Interactable and 0 or 0.65
				if not b.Interactable then
					b.BackgroundTransparency = 1
				end
			end
		end
		Main.RefreshMenuHistory()

		local openButton = gui.OpenButton
		Lib.StudioText(openButton)
		openButton.Size = UDim2.fromOffset(32, 32)
		openButton.Position = UDim2.new(0.5, 0, 0, 8)
		local launcherIcon = Main.GetStudioIcon("branding/dex/toolbar-white-v1")
		openButton.Text = launcherIcon and "" or "Dex"
		Create("ImageLabel", {
			Name = "DexIcon",
			Parent = openButton,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(26, 26),
			Image = launcherIcon or "",
			ScaleType = Enum.ScaleType.Fit,
		})
		openButton.TextSize = 13
		openButton.TextTransparency = 0
		openButton.BackgroundColor3 = Settings.Theme.Main2
		Lib.StudioCorner(openButton, 4)
		openButton.BackgroundTransparency = 0
		local launcherStroke = Create("UIStroke", {
			Name = "LauncherOutline",
			Parent = openButton,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Settings.Theme.Outline2,
			Thickness = 1,
		})
		Main.MainGuiHovered = false
		Main.UpdateLauncherStyle = function()
			openButton.BackgroundTransparency = 0
			openButton.BackgroundColor3 = (Main.MainGuiOpen or Main.MainGuiHovered) and Settings.Theme.ButtonHover
				or Settings.Theme.Main2
			launcherStroke.Color = Settings.Theme.Outline2
		end
		Lib.StudioTooltip(openButton, "Open or close the Dex Explorer tools menu")
		openButton.MainFrame.Size = UDim2.new(0, 0, 0, 0)
		openButton.MainFrame.Visible = false
		if Main.RegisterGuiFocusOwner then
			Main.RegisterGuiFocusOwner(gui, openButton)
		end
		if Main.RegisterFocusIndicator then
			Main.RegisterFocusIndicator(openButton, function(visible)
				if panelStroke.Parent then
					panelStroke.Color = visible and Settings.Theme.Focus or Settings.Theme.Outline2
					panelStroke.Thickness = visible and 2 or 1
				end
			end)
		end
		if Main.UpdateFocusIndicator then
			Main.UpdateFocusIndicator()
		end
		openButton.MouseButton1Click:Connect(function()
			Main.SetMainGuiOpen(not Main.MainGuiOpen)
		end)

		openButton.MouseEnter:Connect(function()
			Main.MainGuiHovered = true
			Main.UpdateLauncherStyle()
		end)
		openButton.MouseLeave:Connect(function()
			Main.MainGuiHovered = false
			Main.UpdateLauncherStyle()
		end)

		local settingsButton = openButton.MainFrame.BottomFrame.Settings
		settingsButton.Visible = true
		settingsButton.AutoButtonColor = false
		settingsButton.Position = UDim2.new(1, -146, 0, 4)
		settingsButton.Size = UDim2.fromOffset(28, 28)
		settingsButton.BackgroundColor3 = Settings.Theme.ButtonHover
		settingsButton.BackgroundTransparency = 1
		settingsButton.BorderSizePixel = 0
		Lib.StudioCorner(settingsButton, 4)
		settingsButton.Icon.AnchorPoint = Vector2.new(0.5, 0.5)
		settingsButton.Icon.Position = UDim2.fromScale(0.5, 0.5)
		settingsButton.Icon.Size = UDim2.fromOffset(16, 16)
		local settingsIcon = Main.GetStudioIcon("menu/settings")
		if settingsIcon then Main.SetIcon(settingsButton.Icon, settingsIcon) end
		settingsButton.Icon.ImageTransparency = 0
		Lib.StudioTooltip(settingsButton, "Settings")
		settingsButton.MouseEnter:Connect(function()
			settingsButton.BackgroundTransparency = 0
		end)
		settingsButton.MouseLeave:Connect(function()
			if Main.MainMenuPage ~= "settings" then
				settingsButton.BackgroundTransparency = 1
			end
		end)

		local shutdownAsset = Lib.PanelAsset("close-launcher")
		local shutdownButton = Create("TextButton", {
			Name = "Shutdown",
			Parent = bottom,
			Text = shutdownAsset and "" or "×",
			Position = UDim2.new(1, -112, 0, 4),
			Size = UDim2.fromOffset(28, 28),
			AutoButtonColor = false,
			BorderSizePixel = 0,
			BackgroundColor3 = Settings.Theme.ButtonHover,
			BackgroundTransparency = 1,
		})
		Lib.StudioText(shutdownButton)
		shutdownButton.TextSize = 18
		Lib.StudioCorner(shutdownButton, 4)
		Create("ImageLabel", {
			Name = "Icon",
			Parent = shutdownButton,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(26, 26),
			Image = shutdownAsset or "",
			Visible = shutdownAsset ~= nil,
			ScaleType = Enum.ScaleType.Fit,
		})
		Lib.StudioTooltip(shutdownButton, "Close DeX")
		shutdownButton.MouseEnter:Connect(function()
			shutdownButton.BackgroundTransparency = 0
		end)
		shutdownButton.MouseLeave:Connect(function()
			shutdownButton.BackgroundTransparency = 1
		end)
		local closePrompt = Create("TextButton", {
			Name = "ClosePrompt",
			Parent = gui,
			Visible = false,
			Active = true,
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.38,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0, 0),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 200,
		})
		Main.ClosePrompt = closePrompt
		local promptCard = Create("Frame", {
			Name = "Card",
			Parent = closePrompt,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(330, 142),
			BackgroundColor3 = Settings.Theme.Menu,
			BorderSizePixel = 0,
			ZIndex = 201,
		})
		Lib.StudioCorner(promptCard, 6)
		Create("UIStroke", { Parent = promptCard, Color = Settings.Theme.Outline2, Thickness = 1 })
		local promptTitle = Create("TextLabel", {
			Name = "Title",
			Parent = promptCard,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(18, 16),
			Size = UDim2.new(1, -36, 0, 24),
			Text = "Close DeX",
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 202,
		})
		Lib.StudioText(promptTitle)
		promptTitle.TextSize = 16
		local promptText = Create("TextLabel", {
			Name = "Message",
			Parent = promptCard,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(18, 47),
			Size = UDim2.new(1, -36, 0, 34),
			Text = "Are you sure you want to close DeX?",
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 202,
		})
		Lib.StudioText(promptText)
		promptText.TextSize = 14
		promptText.TextColor3 = Settings.Theme.PlaceholderText
		local cancelClose = Create("TextButton", {
			Name = "Cancel",
			Parent = promptCard,
			AutoButtonColor = false,
			BackgroundColor3 = Settings.Theme.Button,
			BorderSizePixel = 0,
			Position = UDim2.new(1, -184, 1, -46),
			Size = UDim2.fromOffset(78, 30),
			Text = "Cancel",
			ZIndex = 202,
		})
		Lib.StudioText(cancelClose)
		Lib.StudioCorner(cancelClose, 4)
		local confirmClose = Create("TextButton", {
			Name = "Confirm",
			Parent = promptCard,
			AutoButtonColor = false,
			BackgroundColor3 = Settings.Theme.ButtonHover,
			BorderSizePixel = 0,
			Position = UDim2.new(1, -98, 1, -46),
			Size = UDim2.fromOffset(82, 30),
			Text = "Confirm",
			ZIndex = 202,
		})
		Lib.StudioText(confirmClose)
		Lib.StudioCorner(confirmClose, 4)
		cancelClose.MouseEnter:Connect(function()
			cancelClose.BackgroundColor3 = Settings.Theme.ButtonHover
		end)
		cancelClose.MouseLeave:Connect(function()
			cancelClose.BackgroundColor3 = Settings.Theme.Button
		end)
		confirmClose.MouseEnter:Connect(function()
			confirmClose.BackgroundColor3 = Settings.Theme.Outline2
		end)
		confirmClose.MouseLeave:Connect(function()
			confirmClose.BackgroundColor3 = Settings.Theme.ButtonHover
		end)
		cancelClose.MouseButton1Click:Connect(function()
			closePrompt.Visible = false
		end)
		confirmClose.MouseButton1Click:Connect(function()
			Main.Shutdown()
		end)
		closePrompt.MouseButton1Click:Connect(function()
			if not Lib.CheckMouseInGui(promptCard) then
				closePrompt.Visible = false
			end
		end)
		shutdownButton.MouseButton1Click:Connect(function()
			closePrompt.Visible = true
		end)

		local credits = Create("ScrollingFrame", {
			Name = "Credits",
			Parent = panel,
			Visible = false,
			Active = true,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(12, 10),
			Size = UDim2.new(1, -24, 1, -54),
			CanvasSize = UDim2.fromOffset(0, creditsCanvasHeight),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Settings.Theme.PlaceholderText,
		})
		local function creditText(parent, name, text, x, y, height, fontSize, bold, muted)
			local label = Create("TextLabel", {
				Name = name,
				Parent = parent,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.new(1, -x - 8, 0, height),
				Text = text,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Lib.StudioText(label)
			label.TextSize = fontSize
			if bold then
				label.Font = Lib.StudioBold
			end
			if muted then
				label.TextColor3 = Settings.Theme.PlaceholderText
			end
			return label
		end

		local logo = Main.GetStudioIcon("branding/dex/toolbar-white-v1")
		if logo then
			Create("ImageLabel", {
				Name = "Logo",
				Parent = credits,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(5, 13),
				Size = UDim2.fromOffset(28, 28),
				Image = logo,
				ImageColor3 = Settings.Theme.Text,
				ScaleType = Enum.ScaleType.Fit,
			})
		end
		local titleX = logo and 46 or 8
		creditText(credits, "ProductName", "Dex Explorer", titleX, 6, 24, 18, true)
		local version = string.split(Main.Version or "", " · ")[1]
		creditText(credits, "Version", version, titleX, 30, 17, 12, false, true)

		local contributionList = Create("Frame", {
			Name = "Contributors",
			Parent = credits,
			Position = UDim2.fromOffset(1, 63),
			Size = UDim2.new(1, -7, 0, 24 + #contributors * 42),
			BackgroundColor3 = Settings.Theme.Menu,
			BorderSizePixel = 0,
		})
		Create("UIStroke", {
			Parent = contributionList,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Settings.Theme.Outline2,
			Thickness = 1,
		})
		local section = Create("Frame", {
			Name = "SectionHeader",
			Parent = contributionList,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = Settings.Theme.Main2,
			BorderSizePixel = 0,
		})
		creditText(section, "Heading", "Contributors", 10, 0, 24, 12, true)
		for i, person in contributors do
			local row = Create("Frame", {
				Name = person[1],
				Parent = contributionList,
				Position = UDim2.fromOffset(0, 24 + (i - 1) * 42),
				Size = UDim2.new(1, 0, 0, 42),
				BackgroundTransparency = 1,
			})
			Create("Frame", {
				Name = "Divider",
				Parent = row,
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Settings.Theme.Outline2,
				BorderSizePixel = 0,
			})
			creditText(row, "ContributorName", person[1], 10, 3, 19, 13, true)
			creditText(row, "Contribution", person[2], 10, 22, 16, 12, false, true)
		end

		local settingsPage = Create("ScrollingFrame", {
			Name = "SettingsPage",
			Parent = panel,
			Visible = false,
			Active = true,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(12, 10),
			Size = UDim2.new(1, -24, 1, -54),
			CanvasSize = UDim2.fromOffset(0, 502),
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Settings.Theme.PlaceholderText,
		})
		local settingsTitle = Create("TextLabel", {
			Parent = settingsPage,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(2, 0),
			Size = UDim2.new(1, -4, 0, 26),
			Text = "Settings",
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Lib.StudioText(settingsTitle)
		settingsTitle.TextSize = 16
		local function settingsSection(text, y)
			local label = Create("TextLabel", {
				Parent = settingsPage,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(2, y),
				Size = UDim2.new(1, -4, 0, 16),
				Text = text,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Lib.StudioText(label)
			label.TextSize = 10
			label.TextColor3 = Settings.Theme.PlaceholderText
		end

		Settings.Interface = Settings.Interface or {}
		Settings.Explorer = Settings.Explorer or {}
		local function makeToggleRow(titleText, detailText, y, getValue, onChange)
			local row = Create("Frame", {
				Parent = settingsPage,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, -6, 0, detailText and 48 or 30),
			})
			local titleLabel = Create("TextLabel", {
				Parent = row,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(2, detailText and 1 or 5),
				Size = UDim2.new(1, -42, 0, 20),
				Text = titleText,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Lib.StudioText(titleLabel)
			titleLabel.TextSize = 13
			if detailText then
				local detail = Create("TextLabel", {
					Parent = row,
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(2, 21),
					Size = UDim2.new(1, -42, 0, 24),
					Text = detailText,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
				})
				Lib.StudioText(detail)
				detail.TextSize = 10
				detail.TextColor3 = Settings.Theme.PlaceholderText
			end

			local toggle = Create("TextButton", {
				Name = "Toggle",
				Parent = row,
				AutoButtonColor = false,
				Text = "",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -2, 0.5, 0),
				Size = UDim2.fromOffset(30, 16),
				BorderSizePixel = 0,
			})
			Lib.StudioCorner(toggle, 8)
			local knob = Create("Frame", {
				Name = "Knob",
				Parent = toggle,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12),
				BorderSizePixel = 0,
			})
			Lib.StudioCorner(knob, 6)
			local value = getValue() ~= false
			local function paint()
				toggle.BackgroundColor3 = value and Settings.Theme.Focus or Settings.Theme.Outline2
				knob.BackgroundColor3 = value and Settings.Theme.Text or Settings.Theme.PlaceholderText
				knob.Position = value and UDim2.new(1, -8, 0.5, 0) or UDim2.new(0, 8, 0.5, 0)
			end
			paint()
			toggle.MouseButton1Click:Connect(function()
				value = not value
				local accepted = onChange(value)
				if accepted == false then
					value = false
				end
				paint()
				Main.SaveSettings()
			end)
			return {
				Refresh = function()
					value = getValue() ~= false
					paint()
				end,
			}
		end

		settingsSection("INPUT", 30)
		local settingsRows = {}
		settingsRows[#settingsRows + 1] = makeToggleRow(
			"Block game input",
			"Block game controls while using Dex.",
			46,
			function()
				return Settings.Interface.FocusGameInput ~= false
			end,
			function(value)
				Settings.Interface.FocusGameInput = value
				Main.SetGameInputLocked(value)
				return true
			end
		)
		settingsRows[#settingsRows + 1] = makeToggleRow(
			"Show focus border",
			"Outline the Dex window you are using.",
			96,
			function()
				return Settings.Interface.FocusIndicator ~= false
			end,
			function(value)
				Settings.Interface.FocusIndicator = value
				if Main.UpdateFocusIndicator then
					Main.UpdateFocusIndicator()
				end
				return true
			end
		)
		settingsRows[#settingsRows + 1] = makeToggleRow("Anti AFK", "Stay connected while idle.", 146, function()
			return Settings.Interface.AntiAFK == true
		end, function(value)
			return Apps.AntiAFK.SetEnabled(value)
		end)
		settingsSection("EXPLORER", 202)
		settingsRows[#settingsRows + 1] = makeToggleRow(
			"Show nil instances",
			"Show objects with no parent.",
			218,
			function()
				return Settings.Explorer.ShowNilInstances ~= false
			end,
			function(value)
				Settings.Explorer.ShowNilInstances = value
				if value then
					if not Apps.Explorer.RefreshNilInstances() then
						Settings.Explorer.ShowNilInstances = false
						return false
					end
				else
					Apps.Explorer.HideNilInstances()
				end
				return true
			end
		)
		settingsRows[#settingsRows + 1] = makeToggleRow(
			"Auto-reveal selection",
			"Expand folders to show selected objects.",
			268,
			function()
				return Settings.Explorer.ExpandHierarchy ~= false
			end,
			function(value)
				Settings.Explorer.ExpandHierarchy = value
				return true
			end
		)

		settingsSection("HIGHLIGHT LABELS", 324)
		local fields = Settings.Explorer.HighlightFields
		for index, field in { "Name", "Class", "Position", "Size", "Material" } do
			settingsRows[#settingsRows + 1] = makeToggleRow(field, nil, 340 + (index - 1) * 30, function()
				return fields[field] == true
			end, function(value)
				fields[field] = value
				Apps.ExplorerQuickActions.RefreshHighlightLabels()
				return true
			end)
		end

		Main.RefreshSettings = function()
			for _, entry in ipairs(settingsRows) do
				entry.Refresh()
			end
		end
		local function showMainPage(pageName)
			Apps.PluginToolbar.HideMenu()
			Main.MainMenuPage = pageName
			local showingSettings = pageName == "settings"
			local showingCredits = pageName == "credits"
			settingsPage.Visible = showingSettings
			credits.Visible = showingCredits
			if showingCredits then
				credits.CanvasPosition = Vector2.new(0, 0)
			end
			Main.AppsFrame.Visible = not showingSettings and not showingCredits
			settingsButton.BackgroundTransparency = showingSettings and 0 or 1
			about.Text = (showingSettings or showingCredits) and "Back" or "Credits"
			Main.MainMenuCredits = showingSettings or showingCredits
			if showingSettings then
				Main.RefreshSettings()
			end
			Main.SetMainGuiOpen(true)
		end
		settingsButton.MouseButton1Click:Connect(function()
			if Main.MainMenuPage == "settings" then
				showMainPage(nil)
			else
				showMainPage("settings")
			end
		end)
		about.MouseButton1Click:Connect(function()
			if Main.MainMenuPage ~= nil then
				showMainPage(nil)
			else
				showMainPage("credits")
			end
		end)

		Apps.LauncherTools.Register()
		Lib.ShowGui(gui)
	end

	return table.freeze(Launcher)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
