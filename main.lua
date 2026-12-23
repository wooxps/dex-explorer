--!strict

local oldgame = oldgame or game
local game = workspace.Parent

cloneref = cloneref
	or function(ref)
		if not getreg then
			return ref
		end

		local InstanceList

		local a = Instance.new("Part")
		for _, c in pairs(getreg()) do
			if type(c) == "table" and #c then
				if rawget(c, "__mode") == "kvs" then
					for d, e in pairs(c) do
						if e == a then
							InstanceList = c
							break
						end
					end
				end
			end
		end
		local f = {}
		function f.invalidate(g)
			if not InstanceList then
				return
			end
			for b, c in pairs(InstanceList) do
				if c == g then
					InstanceList[b] = nil
					return g
				end
			end
		end
		return f.invalidate
	end

local Main,
	Explorer,
	Properties,
	ScriptViewer,
	Terminal,
	SaveInstance,
	ModelViewer,
	Notebook
local Lib = {}
local ggv = getgenv or nil
local API, RMD

local Settings = {}
local Apps = {}
local env = {}

local service = setmetatable({}, {
	__index = function(self, name)
		local serv = cloneref(game:GetService(name))
		self[name] = serv
		return serv
	end,
})
local plr = service.Players.LocalPlayer or service.Players.PlayerAdded:Wait()

local function IconProps(props: any): any
	local icon = props.Image
	if type(icon) == "table" and icon.ImageRectSize then
		props.Image = icon.Image
		props.ImageRectOffset = if props.ImageRectOffset then icon.ImageRectOffset + props.ImageRectOffset
			else icon.ImageRectOffset
		props.ImageRectSize = props.ImageRectSize or icon.ImageRectSize
	end
	return props
end

local function SetIcon(target: ImageLabel | ImageButton, icon: { Image: string, ImageRectOffset: Vector2, ImageRectSize: Vector2 } | string): ()
	if type(icon) == "table" then
		target.ImageRectOffset = icon.ImageRectOffset
		target.ImageRectSize = icon.ImageRectSize
		target.Image = icon.Image
	else
		target.ImageRectOffset = Vector2.zero
		target.ImageRectSize = Vector2.zero
		target.Image = icon
	end
end

local function Create(className: string, props: { [string]: any }): any
	local instance = Instance.new(className)
	for key, value in IconProps(props) do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	if props.Parent then instance.Parent = props.Parent end
	return instance
end

Main = (function()
	local Main = {}
	Main.IconProps = IconProps
	Main.SetIcon = SetIcon

	Main.ModuleList = {
		"PerformanceRuntime",
		"EditorBuffer",
		"React",
		"Signal",
		"PropertyChanges",
		"LoadingSplash",
		"AntiAFK",
		"History",
		"SelectionService",
		"LocalizationCsv",
		"GltfGeometry",
		"GltfTerrain",
		"GltfFacs",
		"GltfTextures",
		"GltfExporter",
		"ObjExporter",
		"StudioPopup",
		"ExplorerFileActions",
		"SolidModeling",
		"ReflectionService",
		"TransformSession",
		"TransformGizmo",
		"GuiTransformSession",
		"GuiAlignment",
		"GuiTransformView",
		"GuiTransformTools",
		"TransformTools",
		"EditingService",
		"InsertionService",
		"SearchNameIndex",
		"SearchQuery",
		"ExplorerPolicy",
		"ExplorerProjection",
		"ExplorerSiblingSort",
		"SearchBits",
		"SearchPostings",
		"SearchSnapshot",
		"SearchResults",
		"SearchTreeResults",
		"ExplorerSearch",
		"IconAppearance",
		"RowStatus",
		"GradualEdgeScroll",
		"ServiceVisibility",
		"ServiceVisibilityDialog",
		"InsertObjectOverlay",
		"IndentGuides",
		"NodeDetailsPlaceholder",
		"UnderlaysRow",
		"RenameBox",
		"BoxSelectIndicator",
		"DragDropIndicator",
		"ExplorerNodeRow",
		"SearchBar",
		"Dropdown",
		"SearchBrowserButton",
		"TooltipActions",
		"SearchBox",
		"ContextMenu",
		"ScrollingView",
		"SessionView",
		"InstancePath",
		"InsertObjectMenu",
		"SelectionGeometryMask",
		"SelectionRenderer",
		"WindowLayout",
		"PanelTemplates",
		"HighlightLabel",
		"ExplorerQuickActions",
		"ModuleReconstruction",
		"ReconstructorEvidence",
		"ServerReferenceAnalysis",
		"BytecodeStrings",
		"BytecodePaths",
		"RetainedFunctionEvidence",
		"ScriptEvidenceReader",
		"ReconstructorSession",
		"ExplorerInferenceOverlay",
		"Reconstructor",
		"StudioPropertiesView",
		"PropertyColumnSplitter",
		"PropertyValueCodec",
		"PropertyContextMenu",
		"PropertySchema",
		"PropertyVisibility",
		"PropertyReader",
		"PropertyFontFace",
		"PropertyDropdown",
		"PropertyValueEditors",
		"PropertyValueCell",
		"PropertySoundPreview",
		"PropertyTemplates",
		"PropertyRow",
		"EditorNewScript",
		"PreviewCamera",
		"PreviewScene",
		"ReferenceSource",
		"ReferenceScan",
		"ReferenceFinder",
		"ActivitySession",
		"ActivityViewer",
		"InspectorGrid",
		"InspectorView",
		"InspectorRows",
		"InspectorData",
		"InspectorFunctionEnvironment",
		"InspectorGame",
		"DataInspector",
		"EditorHitTest",
		"EditorTabs",
		"EditorKeyboardLayout",
		"StudioMenuDefinition",
		"EditorContextMenu",
		"EditorFolding",
		"StudioEditorSkin",
		"EditorChrome",
		"CodeViewport",
		"EditorUndoStack",
		"EditorDocument",
		"EditorSelectionSet",
		"EditorRegex",
		"EditorFindModel",
		"EditorFindWidget",
		"EditorGlobalSearch",
		"EditorGlobalSearchWidget",
		"EditorParserCore",
		"EditorParser",
		"EditorSymbols",
		"EditorHoverTypes",
		"EditorModuleTypes",
		"EditorBuiltinSignatures",
		"EditorApiDocumentation",
		"EditorDocumentationText",
		"EditorHover",
		"EditorCompletion",
		"EditorSignature",
		"EditorLanguage",
		"EditorDefinitions",
		"EditorFormatter",
		"EditorNavigation",
		"EditorController",
		"BridgeRegistry",
		"BridgeValueCodec",
		"BridgeExtraCommands",
		"BridgeRemoteCommands",
		"BridgeCaptureCommands",
		"BridgeLogCommands",
		"BridgeQueryCommands",
		"BridgeSpatialCommands",
		"BridgeInspectionCommands",
		"BridgeComparisonCommands",
		"BridgeUIDiagnostics",
		"BridgeRuntimeDiagnostics",
		"BridgeConditions",
		"BridgeTestCommands",
		"BridgeCommandRouter",
		"BridgeClient",
		"BridgeUI",
		"BridgeConnectionView",
		"BridgeSetupView",
		"BridgeActivityView",
		"BridgeCommandCatalog",
		"BridgeCommandsView",
		"AIBridge",
		"AssetCatalog",
		"AssetQuery",
		"AssetDownload",
		"AssetRig",
		"AssetPlayback",
		"AssetPreview",
		"AssetRows",
		"AssetManager",
		"MacroEngine",
		"MacroStore",
		"InputMacros",
		"PluginRuntime",
		"PluginActions",
		"PluginManager",
		"PluginOutput",
		"PluginToolbar",
		"Explorer",
		"Properties",
		"ScriptViewer",
		"TerminalCommands",
		"TerminalInput",
		"Terminal",
		"SaveInstance",
		"ModelViewer",
	}
	Main.Elevated = false
	Main.AllowDraggableOnMobile = true
	Main.MissingEnv = {}
	Main.Version = "2.2 · Studio UI"
	Main.Mouse = plr:GetMouse()
	Main.AppControls = {}
	Main.Apps = Apps
	Main.MenuApps = {}
	Main.InternalGuis = setmetatable({}, { __mode = "k" })
	Main.GitRepoName = "AZYsGithub/DexPlusPlus"

	Main.Alive = true
	Main.GlobalConnections = {}
	Main.CleanupCallbacks = {}

	Main.TrackSignal = function(signal, callback)
		if not Main.Alive then
			return { Disconnect = function() end }
		end
		local connections = Main.GlobalConnections
		if #connections >= (Main.ConnectionSweepAt or 256) then
			local write = 1
			for read = 1, #connections do
				local item = connections[read]
				local ok, connected = pcall(function()
					return item.Connected
				end)
				if not ok or connected ~= false then
					connections[write] = item
					write += 1
				end
			end
			for i = #connections, write, -1 do
				connections[i] = nil
			end
			Main.ConnectionSweepAt = math.max(256, #connections * 2)
		end
		local con = signal:Connect(callback)
		Main.GlobalConnections[#Main.GlobalConnections + 1] = con
		return con
	end

	Main.AddCleanup = function(callback)
		if type(callback) == "function" then
			Main.CleanupCallbacks[#Main.CleanupCallbacks + 1] = callback
		end
	end

	Main.Shutdown = function()
		if not Main.Alive then
			return
		end
		Main.Alive = false

		for i = #Main.CleanupCallbacks, 1, -1 do
			pcall(Main.CleanupCallbacks[i])
		end
		table.clear(Main.CleanupCallbacks)

		if Main.MainGuiMouseEvent then
			pcall(function()
				Main.MainGuiMouseEvent:Disconnect()
			end)
			Main.MainGuiMouseEvent = nil
		end

		for i = #Main.GlobalConnections, 1, -1 do
			local con = Main.GlobalConnections[i]
			pcall(function()
				con:Disconnect()
			end)
		end
		table.clear(Main.GlobalConnections)

		local guis = {}
		for gui in pairs(Main.InternalGuis) do
			guis[#guis + 1] = gui
		end
		for _, gui in ipairs(guis) do
			pcall(function()
				gui:Destroy()
			end)
			Main.InternalGuis[gui] = nil
		end

		Main.MainGui = nil
		Main.MainGuiOpen = false
		Main.ActiveFocusOwner = nil
		table.clear(Main.FocusIndicators)
		table.clear(Main.GuiFocusOwners)
	end

	Main.DisplayOrders = {
		SideWindow = 8,
		Window = 10,
		Menu = 100000,
		Core = 101000,
	}


	Main.GetRandomString = function()
		local output = ""
		for i = 2, 25 do
			output = output .. string.char(math.random(1, 250))
		end

		return output
	end

	Main.SecureGui = function(gui)
		if not Main.Alive then
			pcall(function()
				gui:Destroy()
			end)
			return
		end
		Main.InternalGuis[gui] = true
		gui.Name = Main.GetRandomString()
		if gethui then
			gui.Parent = gethui()
		elseif syn and syn.protect_gui then
			syn.protect_gui(gui)
			gui.Parent = service.CoreGui
		elseif protect_gui then
			protect_gui(gui)
			gui.Parent = service.CoreGui
		elseif protectgui then
			protectgui(gui)
			gui.Parent = service.CoreGui
		else
			if Main.Elevated then
				gui.Parent = service.CoreGui
			else
				gui.Parent = service.Players.LocalPlayer:WaitForChild("PlayerGui")
			end
		end
	end

	Main.GetInitDeps = function(): any
		return {
			Main = Main,
			Game = game,
			OldGame = oldgame,
			RootScript = script,
			StudioAssetData = StudioAssetData,
			Task = task,
			Lib = Lib,
			Apps = Apps,
			Settings = Settings,

			API = API,
			RMD = RMD,
			env = env,
			service = service,
			plr = plr,
			createSimple = Create,
		}
	end

	Main.Error = function(str)
		if rconsoleprint then
			rconsoleprint("DEX ERROR: " .. tostring(str) .. "\n")
			wait(9e9)
		else
			error(str)
		end
	end

	Main.LoadModule = function(name: string)
		local began = os.clock()
		if Main.StartupStatus then
			local path = DexRuntime and DexRuntime.ModulePaths[name]
			Main.StartupStatus("Loading " .. (path or name))
		end
		local control
		if EmbeddedModules or Main.Elevated then
			if EmbeddedModules then
				control = EmbeddedModules[name]()

				if control == nil and gethsfuncs then
					control = _G.moduleData
				end

				if not control then
					Main.Error("Missing Embedded Module: " .. name)
				end
			elseif _G.DebugLoadModel then
				local model = Main.DebugModel
				if not model then
					model = oldgame:GetObjects(getsynasset("AfterModules.rbxm"))[1]
				end

				control = loadstring(model.Modules[name].Source)()
				print("Locally Loaded Module", name, control)
			else
				local hashs = Main.ModuleHashData
				if not hashs then
					local s, hashDataStr = pcall(
						oldgame.HttpGet,
						game,
						"https://api.github.com/repos/" .. Main.GitRepoName .. "/ModuleHashs.dat"
					)
					if not s then
						Main.Error("Failed to get module hashs")
					end

					local s, hashData = pcall(service.HttpService.JSONDecode, service.HttpService, hashDataStr)
					if not s then
						Main.Error("Failed to decode module hash JSON")
					end

					hashs = hashData
					Main.ModuleHashData = hashs
				end

				local hashfunc = (syn and syn.crypt.hash) or function()
					return ""
				end
				local filePath = "dex-explorer/ModuleCache/" .. name .. ".lua"
				local s, moduleStr = pcall(env.readfile, filePath)

				if s and hashfunc(moduleStr) == hashs[name] then
					control = loadstring(moduleStr)()
				else
					local s, moduleStr = pcall(
						oldgame.HttpGet,
						game,
						"https://api.github.com/repos/" .. Main.GitRepoName .. "/Modules/" .. name .. ".lua"
					)
					if not s then
						Main.Error("Failed to get external module data of " .. name)
					end

					env.writefile(filePath, moduleStr)
					control = loadstring(moduleStr)()
				end
			end
		else
			local module = script:WaitForChild("Modules"):WaitForChild(name, 2)
			if not module then
				Main.Error("CANNOT FIND MODULE " .. name)
			end

			control = require(module)
		end

		Main.AppControls[name] = control
		if control.InitDeps then control.InitDeps(Main.GetInitDeps()) end
		local moduleData = control.Main(Apps)
		assert(type(moduleData) == "table", `Module {name} must return its API table`)
		Apps[name] = moduleData
		if Main.Performance then
			Main.Performance.Record("module/" .. name, os.clock() - began)
		end
		return moduleData
	end

	local moduleAppTable
	Main.DeferModule = function(name)
		local loaded, loading, failure
		local function resolve()
			if loaded then
				return loaded
			end
			if failure then
				error(failure, 0)
			end
			assert(not loading, "Circular deferred module: " .. name)
			loading = true
			local ok, value = pcall(function()
				local api = Main.LoadModule(name)
				if moduleAppTable and Main.AppControls[name].InitAfterMain then
					Main.AppControls[name].InitAfterMain(moduleAppTable)
				end
				return api
			end)
			loading = false
			if not ok then
				failure = tostring(value)
				error(failure, 0)
			end
			loaded = value
			return loaded
		end
		return setmetatable({}, {
			__index = function(_, key)
				return resolve()[key]
			end,
			__newindex = function(_, key, value)
				resolve()[key] = value
			end,
		})
	end
	Main.LoadModules = function()
		for i, v in pairs(Main.ModuleList) do
			local optional = v:sub(1, 6) == "Bridge"
				or v:sub(1, 5) == "Asset"
				or v:sub(1, 6) == "Editor"
				or v == "CodeViewport"
				or v == "StudioEditorSkin"
				or v == "StudioMenuDefinition"
				or v == "HighlightLabel"
				or v == "PreviewCamera"
				or v == "PreviewScene"
				or v == "ReferenceScan"
				or v == "ActivitySession"
				or v == "TerminalCommands"
				or v == "PropertyContextMenu"
				or v == "AIBridge"
				or v == "MacroEngine"
				or v == "MacroStore"
				or v == "InputMacros"
				or v == "PluginManager"
				or v == "PluginOutput"
				or v == "ActivityViewer"
				or v:sub(1, 9) == "Inspector"
				or v == "DataInspector"
				or v == "ReferenceFinder"
			local s, e = true, nil
			if optional then
				Apps[v] = Main.DeferModule(v)
			else
				s, e = pcall(Main.LoadModule, v)
			end
			if not s then
				Main.Error("FAILED LOADING " .. v .. " CAUSE " .. e)
			end
		end

		Explorer = Apps.Explorer
		Properties = Apps.Properties
		ScriptViewer = Apps.ScriptViewer
		Terminal = Apps.Terminal
		SaveInstance = Apps.SaveInstance
		ModelViewer = Apps.ModelViewer
		Notebook = Apps.Notebook

		local appTable = {
			Explorer = Explorer,
			Properties = Properties,
			ScriptViewer = ScriptViewer,
			Terminal = Terminal,
			SaveInstance = SaveInstance,
			ModelViewer = ModelViewer,
			Notebook = Notebook,

		}

		moduleAppTable = appTable
		if Main.AppControls.Lib.InitAfterMain then Main.AppControls.Lib.InitAfterMain(appTable) end
		for i, v in pairs(Main.ModuleList) do
			local control = Main.AppControls[v]
			if control and control.InitAfterMain then
				control.InitAfterMain(appTable)
			end
		end
	end

	Main.InitEnv = function()
		setmetatable(env, {
			__newindex = function(self, name, func)
				if not func then
					Main.MissingEnv[#Main.MissingEnv + 1] = name
					return
				end
				rawset(self, name, func)
			end,
		})

		env.MacroInput = {
			keypress = keypress,
			keyrelease = keyrelease,
			mouse1press = mouse1press,
			mouse1release = mouse1release,
			mouse2press = mouse2press,
			mouse2release = mouse2release,
			mouse3press = mouse3press,
			mouse3release = mouse3release,
			mousemoveabs = mousemoveabs,
			mousemoverel = mousemoverel,
			mousescroll = mousescroll,
		}

		env.isonmobile = game:GetService("UserInputService").TouchEnabled

		env.loadstring = (pcall(loadstring, "local a = 1") and loadstring)
			or (
				game:GetService("RunService"):IsStudio()
				and script.Modules:FindFirstChild("Loadstring")
				and require(script.Modules:FindFirstChild("Loadstring"))
			)

		env.isfile = isfile
		env.isfolder = isfolder
		env.readfile = readfile
		env.writefile = writefile
		env.appendfile = appendfile
		env.makefolder = makefolder
		env.delfile = delfile
	env.delfolder = delfolder
	env.listfiles = listfiles
		env.loadfile = loadfile
		env.getcustomasset = getcustomasset or getsynasset or (syn and (syn.getcustomasset or syn.getsynasset))
		env.executorSaveInstance = saveinstance
		env.saveinstance = function(object, filePath, options)
			assert(Apps.SaveInstance, "Save Instance is not ready")
			return Apps.SaveInstance.Export(object, filePath, options)
		end

		env.parsefile = function(name)
			return tostring(name):gsub("[*\\?:<>|]+", ""):sub(1, 175)
		end

		env.getupvalues = debug.getupvalues or getupvalues or getupvals
		env.getconstants = debug.getconstants or getconstants or getconsts
		env.getprotos = debug.getprotos or getprotos
		env.getproto = debug.getproto or getproto
		env.islclosure = islclosure or is_l_closure
		env.checkcaller = checkcaller
		env.getreg = getreg
		env.getrawmetatable = getrawmetatable or debug.getmetatable
		env.getcallbackvalue = getcallbackvalue or getcallbackmember
		env.getrendersteppedlist = getrendersteppedlist
		env.getgc = getgc
		if type(filtergc) == "function" then
			env.filtergc = filtergc
		end
		if type(getscripthash) == "function" then
			env.getscripthash = getscripthash
		end

		env.hookfunction = hookfunction
		env.hookmetamethod = hookmetamethod

		env.getscriptbytecode = getscriptbytecode
		env.gethiddenproperty = gethiddenproperty or gethiddenprop
		env.setfflag = setfflag
		env.protectgui = protect_gui or (syn and syn.protect_gui)
		env.gethui = gethui
		env.firesignal = firesignal
		env.fireclickdetector = fireclickdetector
		env.fireproximityprompt = fireproximityprompt
		env.Drawing = Drawing
		env.crypt = crypt
		env.getfpscap = getfpscap
		env.setfpscap = setfpscap
		env.setclipboard = setclipboard
		env.getclipboard = getclipboard or get_clipboard
		env.getnilinstances = getnilinstances or get_nil_instances
		env.getloadedmodules = getloadedmodules
		env.getrunningscripts = getrunningscripts
		env.getscriptclosure = getscriptclosure
		env.getscriptthread = getscriptthread
		env.getscriptfromthread = getscriptfromthread
		env.getallthreads = getallthreads
		env.getsenv = getsenv
		env.gettenv = gettenv

		env.isViableDecompileScript = function(obj)
			if obj:IsA("ModuleScript") then
				return true
			elseif
				obj:IsA("LocalScript")
				and (obj.RunContext == Enum.RunContext.Client or obj.RunContext == Enum.RunContext.Legacy)
			then
				return true
			elseif obj:IsA("Script") and obj.RunContext == Enum.RunContext.Client then
				return true
			end
			return false
		end
		env.request = (syn and syn.request)
			or (http and http.request)
			or http_request
			or (fluxus and fluxus.request)
			or request

		env.decompile = decompile
			or (function()

				if not env.getscriptbytecode then
					return
				end

				local API = "http://api.plusgiant5.com"

				local last_call = 0

				local request = env.request

				local function call(konstantType, scriptPath)
					local success, bytecode = pcall(env.getscriptbytecode, scriptPath)

					if not success then
						return `-- Failed to get script bytecode, error:\n\n--[[\n{bytecode}\n--]]`
					end

					local time_elapsed = os.clock() - last_call
					if time_elapsed <= 0.5 then
						task.wait(0.5 - time_elapsed)
					end

					local httpResult = request({
						Url = API .. konstantType,
						Body = bytecode,
						Method = "POST",
						Headers = {
							["Content-Type"] = "text/plain",
						},
					})

					last_call = os.clock()

					if httpResult.StatusCode ~= 200 then
						return `-- Error occurred while requesting Konstant API, error:\n\n--[[\n{httpResult.Body}\n--]]`
					else
						return httpResult.Body
					end
				end

				local function decompile(scriptPath)
					return call("/konstant/decompile", scriptPath)
				end

				getgenv().decompile = decompile

				env.decompile = decompile
				return decompile
			end)()

		if identifyexecutor then
			Main.Executor = identifyexecutor()
		end

		Main.GuiHolder = Main.Elevated and service.CoreGui or plr:FindFirstChildOfClass("PlayerGui")

		setmetatable(env, nil)
	end

	Main.ShowGui = Main.SecureGui

	Main.CreateIntro = function(initStatus: string): any
		return Main.LoadModule("LoadingSplash").Create(initStatus)
	end

	Main.SetupFilesystem = function(): ()
		if not env.writefile or not env.makefolder then
			return
		end

		for _, path in ipairs({
			"dex-explorer",
			"dex-explorer/assets",
			"dex-explorer/saved",
			"dex-explorer/plugins",
			"dex-explorer/ModuleCache",
		}) do
			pcall(env.makefolder, path)
		end
	end

	Main.LocalDepsUpToDate = function(): boolean
		local versions = Main.DepsVersionData
		return versions ~= nil and Main.ClientVersion == versions[1]
			and type(versions[2]) == "string" and versions[2]:match("^version%-%w+$") ~= nil
	end

	local function bindService(name: string): ()
		for key, member in Main.LoadModule(name) do
			assert(Main[key] == nil, "Duplicate runtime method " .. key)
			Main[key] = member
		end
	end

	Main.Init = function(): ()
		Main.StartupBegan = os.clock()
		Main.StartupTimings = {}
		local phase = os.clock()
		local function finishPhase(name: string): ()
			local now = os.clock()
			Main.StartupTimings[name] = now - phase
			phase = now
		end
		Main.Elevated = pcall(function()
			local a = game:GetService("CoreGui"):GetFullName()
		end)

		Main.InitEnv()
		Main.SetupFilesystem()
		bindService("SettingsStore")
		Main.LoadSettings()
		bindService("InputFocus")
		bindService("StudioIcons")
		Main.SetupStudioAssets()
		Main.StartIconAtlas()
		if Settings.Theme.IconTheme == "Light" and StudioAssetData then
			local ok, icons = pcall(Main.LoadModule, "LightClassIcons")
			if ok then
				for key, data in icons do StudioAssetData.files[key] = data end
			else
				warn("[Dex Explorer] Light icons unavailable. " .. tostring(icons))
			end
		end
		finishPhase("environment")

		local intro = Main.CreateIntro("Loading src/Shared/Lib.lua")
		local function reportStartup(message, progress)
			intro.SetProgress(message, progress)
		end
		Main.StartupStatus = reportStartup
		Main.AddCleanup(function()
			if Main.StartupStatus == reportStartup then
				Main.StartupStatus = nil
			end
		end)
		if DexRuntime then
			DexRuntime.OnModuleLoading = function(path)
				if path ~= "main.lua" then
					intro.SetProgress("Loading " .. path)
				end
			end
			Main.AddCleanup(function()
				DexRuntime.OnModuleLoading = nil
			end)
		end
		Lib = Main.LoadModule("Lib")
		bindService("StudioMetadata")
		Lib.FastWait()

		finishPhase("base-runtime")

		Main.MiscIcons = Lib.IconMap.new("rbxassetid://6511490623", 256, 256, 16, 16)
		Main.MiscIcons:SetDict({
			Reference = 0,
			Cut = 1,
			Cut_Disabled = 2,
			Copy = 3,
			Copy_Disabled = 4,
			Paste = 5,
			Paste_Disabled = 6,
			Delete = 7,
			Delete_Disabled = 8,
			Group = 9,
			Group_Disabled = 10,
			Ungroup = 11,
			Ungroup_Disabled = 12,
			TeleportTo = 13,
			Rename = 14,
			JumpToParent = 15,
			ExploreData = 16,
			Save = 17,
			CallFunction = 18,
			CallRemote = 19,
			Undo = 20,
			Undo_Disabled = 21,
			Redo = 22,
			Redo_Disabled = 23,
			Expand_Over = 24,
			Expand = 25,
			Collapse_Over = 26,
			Collapse = 27,
			SelectChildren = 28,
			SelectChildren_Disabled = 29,
			InsertObject = 30,
			ViewScript = 31,
			AddStar = 32,
			RemoveStar = 33,
			Script_Disabled = 34,
			LocalScript_Disabled = 35,
			Play = 36,
			Pause = 37,
			Rename_Disabled = 38,
			Empty = 1000,
		})
		Main.LargeIcons = Lib.IconMap.new("rbxassetid://6579106223", 256, 256, 32, 32)
		Main.LargeIcons:SetDict({
			Explorer = 0,
			Properties = 1,
			Script_Viewer = 2,
			Watcher = 3,
			Output = 4,
		})


		intro.SetProgress(nil, 0.3)
		if Main.Elevated then
			intro.SetProgress("Reading dex-explorer/deps_version.dat")
			local fileVer = Lib.ReadFile("dex-explorer/deps_version.dat")
			Main.ClientVersion = Version()
			if fileVer then
				Main.DepsVersionData = string.split(fileVer:gsub("\r", ""), "\n")
				if Main.LocalDepsUpToDate() then
					Main.RobloxVersion = Main.DepsVersionData[2]
				end
			end

			if not Main.RobloxVersion then
				intro.SetProgress("Reading Roblox version: WindowsStudio64/LIVE")
				Main.RobloxVersion = oldgame
					:HttpGet("https://clientsettings.roblox.com/v2/client-version/WindowsStudio64/channel/LIVE")
					:match("(version%-[%w]+)")
			end
		end

		intro.SetProgress("Loading API-Dump.json", 0.35)
		local completed, failures = 0, {}
		local pending = { "Loading API-Dump.json", "Loading ReflectionMetadata.xml" }
		local function reportPending(index)
			local message = pending[index] or pending[1] or pending[2]
			intro.SetProgress(message, 0.35 + 0.2 * completed)
		end
		local function fetch(index, label, fn)
			task.spawn(function()
				local ok, result = pcall(fn, function(message)
					pending[index] = message
					reportPending(index)
				end)
				if not ok then
					failures[#failures + 1] = label .. ": " .. tostring(result)
				end
				pending[index] = nil
				completed += 1
				reportPending(index)
			end)
		end
		fetch(1, "API-Dump.json", function(onProgress)
			API = Main.FetchAPI(nil, nil, nil, onProgress)
		end)
		fetch(2, "ReflectionMetadata.xml", function(onProgress)
			RMD = Main.FetchRMD(onProgress)
		end)
		while completed < 2 do
			task.wait()
		end
		if #failures > 0 then
			error("[Dex Explorer] " .. table.concat(failures, "; "))
		end
		finishPhase("metadata")

		if Main.Elevated and env.writefile and not Main.LocalDepsUpToDate() then
			local ok, problem = pcall(function()
				intro.SetProgress("Writing dex-explorer/rbx_api.dat")
				env.writefile("dex-explorer/rbx_api.dat", Main.RawAPI)
				intro.SetProgress("Writing dex-explorer/rbx_rmd.dat")
				env.writefile("dex-explorer/rbx_rmd.dat", Main.RawRMD)
				intro.SetProgress("Writing dex-explorer/deps_version.dat")
				env.writefile("dex-explorer/deps_version.dat", Main.ClientVersion .. "\n" .. Main.RobloxVersion)
			end)
			if not ok then warn("[Dex Explorer] Could not cache metadata: " .. tostring(problem)) end
		end

		while Main.IsIconAtlasPending() and os.clock() - Main.StartupBegan < 2 do
			task.wait()
		end
		intro.SetProgress("Initializing src/Shared/Lib.lua", 0.75)
		Main.AppControls.Lib.InitDeps(Main.GetInitDeps())
		Main.LoadModules()
		Main.LoadModule("LauncherTools")
		bindService("Launcher")
		Lib.FastWait()
		finishPhase("modules")

		local function initPanel(name, progress, ...)
			local path = DexRuntime and DexRuntime.ModulePaths[name]
			intro.SetProgress("Initializing " .. (path or name), progress)
			Apps[name].Init(...)
		end
		initPanel("Explorer", 0.9)
		finishPhase("explorer")
		initPanel("Properties", 0.91)
		initPanel("ScriptViewer", 0.92, true)
		initPanel("Terminal", 0.93)
		initPanel("SaveInstance", 0.94)
		initPanel("ModelViewer", 0.95)
		finishPhase("panels")


		Lib.FastWait()

		intro.SetProgress("Initializing Lib.Window", 0.96)
		Lib.Window.Init()
		Apps.AntiAFK.SetEnabled(Settings.Interface.AntiAFK == true)
		intro.SetProgress("Creating Dex menu", 0.97)
		Main.CreateMainGui()
		Apps.GuiTransformTools.Init()
		Apps.TransformTools.Init()
		task.delay(1, function()
			if Main.Alive then
				Apps.Reconstructor.StartAutomatic()
			end
		end)
		Explorer.Window:Show({ Align = "right", Pos = 1, Size = 0.6, Silent = true })
		Properties.Window:Show({ Align = "right", Pos = 2, Size = 0.4, Silent = true })
		Main.InitGameInputFocus()
		Apps.PluginActions.Init()
		task.defer(function()
			if Main.Alive then
				Apps.PluginRuntime.Start()
				if type(env.isfile) == "function" then
					local ok, exists = pcall(env.isfile, "dex-explorer/input-macros.json")
					if ok and exists then
						Apps.InputMacros.Init()
					end
				end
			end
		end)

		local panels = {}
		for _, name in ipairs({ "Explorer", "Properties", "ScriptViewer", "Terminal", "SaveInstance", "ModelViewer" }) do
			if Apps[name].Window then
				panels[name] = Apps[name].Window
			end
		end
		intro.SetProgress("Restoring window layout", 0.99)
		Main.WindowLayout = Lib.Window.ConfigureLayoutPersistence(panels)
		finishPhase("windows-and-tools")
		Lib.DeferFunc(function()
			if not Main.WindowLayout:Restore() then
				Lib.Window.ToggleSide("right")
			end
		end)
		if DexRuntime then
			DexRuntime.OnModuleLoading = nil
		end
		Main.StartupStatus = nil
		intro.SetProgress("Ready", 1)
		if Main.Performance then
			Main.Performance.Record("startup/ready", os.clock() - (Main.StartupBegan or Main.Performance.Started))
		end
		intro.Close()
	end

	return Main
end)()

Main.Init()
if ggv then
	ggv().DexExplorer = { Main = Main, Apps = Apps, Settings = Settings }
end
