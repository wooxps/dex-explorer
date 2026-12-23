--!strict

local Main, Apps, service, env, Create, OldGame

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Apps = deps.Apps
	service = deps.service
	env = deps.env
	Create = deps.createSimple
	OldGame = deps.OldGame
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local function register(): ()
		local Explorer = Apps.Explorer
		local Properties = Apps.Properties
		local ScriptViewer = Apps.ScriptViewer
		local Terminal = Apps.Terminal
		local SaveInstance = Apps.SaveInstance
		local ModelViewer = Apps.ModelViewer
		Main.CreateApp({
			Name = "Explorer",
			Icon = Main.GetStudioIcon("menu/tool/explorer"),
			Open = true,
			Window = Explorer.Window,
		})

		Main.CreateApp({
			Name = "Properties",
			Icon = Main.GetStudioIcon("menu/tool/properties"),
			Open = true,
			Window = Properties.Window,
		})

		local cptsOnMouseClick, uiSelectInput, uiPickerEscapeInput = nil, nil, nil
		local uiCaptureGui, uiCaptureButton = nil, nil
		local partPickerControl, uiPickerControl

		local selectExplorerObject = Explorer.SelectObject

		local function isUiCaptureObject(object)
			local current = object
			while current do
				if current == uiCaptureGui or current == uiCaptureButton then
					return true
				end
				current = current.Parent
			end
			return false
		end

		local function isDexGuiObject(object)
			local current = object
			while current do
				if Main.InternalGuis[current] then
					return true
				end
				current = current.Parent
			end
			return false
		end

		local function queryGuiRoot(root, x, y)
			if not root then
				return nil
			end
			local ok, objects = pcall(function()
				return root:GetGuiObjectsAtPosition(x, y)
			end)
			if ok and type(objects) == "table" then
				return objects
			end
			return nil
		end

		local function isPassiveUiContainer(object)
			local ok, passive = pcall(function()
				if object:IsA("Frame") then
					return object.BackgroundTransparency >= 0.995 and object.BorderSizePixel <= 0 and not object.Active
				elseif object:IsA("CanvasGroup") then
					return object.GroupTransparency >= 0.995
						and object.BackgroundTransparency >= 0.995
						and not object.Active
				end
				return false
			end)
			return ok and passive
		end

		local function getGuiObjectsAtPosition(x, y)
			local playerGui
			pcall(function()
				playerGui = service.Players.LocalPlayer:FindFirstChild("PlayerGui")
			end)
			if not playerGui then
				return {}
			end

			local objects = queryGuiRoot(playerGui, x, y)
			if not objects then
				return {}
			end

			local primary, passive = {}, {}
			for _, object in ipairs(objects) do
				if not isUiCaptureObject(object) and not isDexGuiObject(object) then
					if isPassiveUiContainer(object) then
						passive[#passive + 1] = object
					else
						primary[#primary + 1] = object
					end
				end
			end

			for _, object in ipairs(passive) do
				primary[#primary + 1] = object
			end
			return primary
		end

		local uiLastPickPosition, uiLastPickStack, uiLastPickIndex = nil, nil, 0
		local function sameGuiHitStack(a, b)
			if not a or not b or #a ~= #b then
				return false
			end
			for i = 1, #a do
				if a[i] ~= b[i] then
					return false
				end
			end
			return true
		end

		local function selectGuiAtPosition(x, y)
			local objects = getGuiObjectsAtPosition(x, y)
			if #objects == 0 then
				uiLastPickPosition, uiLastPickStack, uiLastPickIndex = nil, nil, 0
				return false
			end

			local samePoint = uiLastPickPosition
				and math.abs(uiLastPickPosition.X - x) <= 2
				and math.abs(uiLastPickPosition.Y - y) <= 2
			local startIndex = 1
			if samePoint and sameGuiHitStack(objects, uiLastPickStack) then
				startIndex = (uiLastPickIndex % #objects) + 1
			end

			for offset = 0, #objects - 1 do
				local index = ((startIndex + offset - 1) % #objects) + 1
				if selectExplorerObject(objects[index]) then
					uiLastPickPosition = Vector2.new(x, y)
					uiLastPickStack = objects
					uiLastPickIndex = index
					return true
				end
			end

			uiLastPickPosition, uiLastPickStack, uiLastPickIndex = nil, nil, 0
			return false
		end

		partPickerControl = Main.CreateApp({
			Name = "Click part to select",
			Description = "Pick a part in the 3D world to reveal it in Explorer",
			Icon = Main.GetStudioIcon("native/transform/ribbon/select"),
			OnClick = function(callback)
				if Apps.TransformTools and Apps.TransformTools.SetWorldSelection then
					Apps.TransformTools.SetWorldSelection(callback)
				end
				if callback then
					if uiPickerControl then
						uiPickerControl.Disable()
					end
					local mouse = Main.Mouse
					cptsOnMouseClick = Main.TrackSignal(mouse.Button1Down, function()
						if Apps.TransformTools and Apps.TransformTools.CapturesPointer(mouse.X, mouse.Y) then
							return
						end
						pcall(Explorer.PickWorld)
					end)
				else
					if cptsOnMouseClick ~= nil then
						cptsOnMouseClick:Disconnect()
						cptsOnMouseClick = nil
					end
				end
			end,
		})

		local function destroyUiCapture()
			uiLastPickPosition, uiLastPickStack, uiLastPickIndex = nil, nil, 0
			if uiSelectInput then
				uiSelectInput:Disconnect()
				uiSelectInput = nil
			end
			if uiPickerEscapeInput then
				uiPickerEscapeInput:Disconnect()
				uiPickerEscapeInput = nil
			end
			if uiCaptureGui then
				pcall(function()
					uiCaptureGui:Destroy()
				end)
			end
			uiCaptureGui, uiCaptureButton = nil, nil
		end

		local function createUiCapture()
			destroyUiCapture()

			local captureGui = Create("ScreenGui", {
				Name = "DeXUiPickerCapture",
				IgnoreGuiInset = true,
				ResetOnSpawn = false,
				DisplayOrder = Main.DisplayOrders.Menu - 1,
				ZIndexBehavior = Enum.ZIndexBehavior.Global,
			})
			local captureButton = Create("TextButton", {
				Name = "Capture",
				Parent = captureGui,
				Active = true,
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Modal = true,
				Text = "",
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.fromScale(0, 0),
				ZIndex = 10,
			})

			uiCaptureGui, uiCaptureButton = captureGui, captureButton
			Main.SecureGui(captureGui)

			uiSelectInput = captureButton.InputBegan:Connect(function(input)
				local kind = input.UserInputType
				if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
					return
				end
				local pos = input.Position
				pcall(function()
					selectGuiAtPosition(pos.X, pos.Y)
				end)
			end)

			uiPickerEscapeInput = Main.TrackSignal(service.UserInputService.InputBegan, function(input, processed)
				if input.KeyCode == Enum.KeyCode.Escape and uiPickerControl then
					uiPickerControl.Disable()
				end
			end)
		end

		uiPickerControl = Main.CreateApp({
			Name = "Click UI to select",
			Description = "Pick PlayerGui UI only and reveal it in Explorer (Esc to stop)",
			Icon = Main.GetStudioIcon("menu/tool/ui_select"),
			OnClick = function(callback)
				if callback then
					if partPickerControl then
						partPickerControl.Disable()
					end
					createUiCapture()
					if Main.MainGuiOpen then
						Main.SetMainGuiOpen(false)
					end
				else
					destroyUiCapture()
				end
			end,
		})

		Main.AddCleanup(function()
			if cptsOnMouseClick then
				pcall(function()
					cptsOnMouseClick:Disconnect()
				end)
				cptsOnMouseClick = nil
			end
			destroyUiCapture()
		end)

		Main.CreateApp({
			Name = "Script Editor",
			Icon = Main.GetStudioIcon("menu/tool/script"),
			Window = ScriptViewer.Window,
		})

		Main.CreateApp({ Name = "Terminal", Icon = Main.GetStudioIcon("menu/tool/terminal"), Window = Terminal.Window })
		local spyControl, spyLoading
		spyControl = Main.CreateApp({
			Name = "Spy",
			Description = "Launch Cobalt Spy",
			Icon = Main.GetStudioIcon("external/cobalt/logo"),
			OnClick = function(open)
				spyControl.Disable(true)
				if not open or spyLoading then
					return
				end
				spyLoading = true
				task.spawn(function()
					if not Main.Alive then
						spyLoading = false
						return
					end
					local ok, problem = pcall(function()
						assert(type(env.loadstring) == "function", "Cobalt requires executor loadstring support")
						local source = OldGame:HttpGet(
							"https://gitlab.com/upio/cobalt/-/releases/permalink/latest/downloads/Cobalt.luau"
						)
						if not Main.Alive then
							return
						end
						assert(type(source) == "string" and #source > 0, "Cobalt returned empty source")
						local run, compileProblem = env.loadstring(source, "@Cobalt/OfficialRelease")
						assert(run, compileProblem)
						run()
					end)
					spyLoading = false
					if not ok then
						warn("[Dex Explorer] Could not launch Cobalt Spy: " .. tostring(problem))
					end
				end)
			end,
		})

		Main.CreateApp({
			Name = "Save Instance",
			Icon = Main.GetStudioIcon("menu/tool/save"),
			Window = SaveInstance.Window,
		})

		local findInPlaceControl, findInPlaceWindow
		findInPlaceControl = Main.CreateApp({
			Name = "Find in Place",
			Icon = Main.GetStudioIcon("menu/tool/find_in_place_modern"),
			OnClick = function(open)
				if open then
					Apps.ScriptViewer.OpenFindAll(false)
					if not findInPlaceWindow then
						findInPlaceWindow = Apps.ScriptViewer.FindInPlaceWindow
						findInPlaceWindow.OnDeactivate:Connect(function()
							findInPlaceControl.Disable(true)
						end)
					end
				else
					Apps.ScriptViewer.CloseFindAll()
				end
			end,
		})
		local assetManagerControl
		assetManagerControl = Main.CreateApp({
			Name = "Asset Manager",
			Description = "Browse and preview assets used by game objects",
			Icon = Main.GetStudioIcon("native/asset-manager/icon"),
			OnClick = function(open)
				if open then
					local first = Apps.AssetManager.Window == nil
					Apps.AssetManager.Open()
					if first then
						Apps.AssetManager.Window.OnDeactivate:Connect(function()
							assetManagerControl.Disable(true)
						end)
					end
				else
					Apps.AssetManager.Hide()
				end
			end,
		})
		Main.CreateApp({
			Name = "3D Viewer",
			Icon = Main.GetStudioIcon("menu/tool/viewer"),
			Window = ModelViewer.Window,
		})
		Main.CreateApp({
			Name = "Transform Tools",
			Description = "Move, rotate and resize selected objects",
			Icon = Main.GetStudioIcon("native/transform/ribbon/move"),
			Open = true,
			OnClick = function(open)
				Apps.TransformTools.SetEnabled(open)
			end,
		})
		local ReconstructorControl
		ReconstructorControl = Main.CreateApp({
			Name = "Reconstructor",
			Description = "Browse reconstructed server paths and their sources",
			Icon = Main.GetStudioIcon("menu/tool/reconstructor"),
			OnClick = function(open)
				if open then
					local first = Apps.Reconstructor.Window == nil
					Apps.Reconstructor.Open()
					if first then
						Apps.Reconstructor.Window.OnDeactivate:Connect(function()
							ReconstructorControl.Disable(true)
						end)
					end
				else
					Apps.Reconstructor.Hide()
				end
			end,
		})

		local aiBridgeControl
		aiBridgeControl = Main.CreateApp({
			Name = "Dex MCP",
			Description = "Connect a desktop AI client to Dex",
			Icon = Main.GetStudioIcon("native/editor/analysis"),
			OnClick = function(open)
				if open then
					local first = Apps.AIBridge.Window == nil
					Apps.AIBridge.Open()
					if first then
						Apps.AIBridge.Window.OnDeactivate:Connect(function()
							aiBridgeControl.Disable(true)
						end)
					end
				else
					Apps.AIBridge.Hide()
				end
			end,
		})

		local macroControl
		macroControl = Main.CreateApp({
			Name = "Input Macros",
			Icon = Main.GetStudioIcon("macro/play"),
			Description = "Record and replay keyboard and mouse input",
			OnClick = function(open)
				if open then
					Main.SetMainGuiOpen(false)
					local first = Apps.InputMacros.Window == nil
					Apps.InputMacros.Open()
					if first then
						Apps.InputMacros.Window.OnActivate:Connect(function()
							macroControl.Enable(true)
						end)
						Apps.InputMacros.Window.OnDeactivate:Connect(function()
							macroControl.Disable(true)
						end)
					end
				else
					Apps.InputMacros.Hide()
				end
			end,
		})
	end

	return table.freeze({ Register = register })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
