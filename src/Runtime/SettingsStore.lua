--!strict

local Main, Settings, service, env

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Settings = deps.Settings
	service = deps.service
	env = deps.env
end

------------------------------ Module ------------------------------

local DefaultSettings = (function()
	local rgb = Color3.fromRGB

	return {
		StudioThemeVersion = 4,
		Explorer = {
			_Recurse = true,
			Sorting = true,
			TeleportToOffset = Vector3.new(0, 0, 0),
			ClickToRename = false,
			RowHeight = 20,
			IndentGuides = true,
			AutoUpdateSearch = true,
			IncrementNames = false,
			ExpandHierarchy = true,
			AutoUpdateMode = 0,
			HighlightFields = { _Recurse = true, Name = true, Class = true, Position = false, Size = false, Material = false },
			PartSelectionBox = true,
			GuiSelectionBox = true,
			CopyPathUseGetChildren = true,
			ShowNilInstances = false,
			ShowHiddenInsertClasses = false,
			ShowDeprecatedInsertClasses = false,
		},
		ScriptEditor = {
			_Recurse = true,
			TabWidth = 4,
			InsertSpaces = true,
			FormatOnPaste = true,
			TextWrapping = false,
			MaxResults = 20000,
		},
		Properties = {
			_Recurse = true,
			MaxConflictCheck = 50,
			ShowDeprecated = false,
			ShowHidden = false,
			ClearOnFocus = false,
			LoadstringInput = true,
			NumberRounding = 3,
			ShowAttributes = true,
			MaxAttributes = 50,
			ScaleType = 1,
		},
		Theme = {
			_Recurse = true,
			Main1 = rgb(31, 32, 36),
			Main2 = rgb(31, 32, 36),
			Outline1 = rgb(33, 33, 33),
			Outline2 = rgb(55, 55, 55),
			Outline3 = rgb(30, 30, 30),
			TextBox = rgb(50, 51, 57),
			Menu = rgb(25, 27, 31),
			ListSelection = rgb(0, 39, 184),
			SelectionContext = rgb(20, 29, 62),
			Focus = rgb(51, 95, 255),
			Brand = rgb(60, 100, 250),
			SurfaceOutline = rgb(255, 255, 255),
			SurfaceOutlineTransparency = 0.88,
			TintDisabledIcons = false,
			IconTheme = "Dark",
			SelectionProfile = "Reference",
			StudioSelection = rgb(0, 92, 181),
			Guide = rgb(61, 63, 69),
			Button = rgb(60, 60, 60),
			ButtonHover = rgb(68, 68, 68),
			ExplorerHover = rgb(43, 45, 50),
			ButtonPress = rgb(40, 40, 40),
			Highlight = rgb(75, 75, 75),
			Text = rgb(213, 215, 221),
			SelectedText = rgb(238, 239, 241),
			DisabledText = rgb(105, 106, 109),
			PlaceholderText = rgb(187, 188, 190),
			Important = rgb(255, 0, 0),
			ExplorerIconMap = "",
			MiscIconMap = "",
			Syntax = {
				Text = rgb(204, 204, 204),
				Background = rgb(36, 36, 36),
				Selection = rgb(255, 255, 255),
				SelectionBack = rgb(11, 90, 175),
				Operator = rgb(204, 204, 204),
				Number = rgb(255, 198, 0),
				String = rgb(173, 241, 149),
				Comment = rgb(102, 102, 102),
				Keyword = rgb(248, 109, 124),
				Error = rgb(255, 0, 0),
				FindBackground = rgb(141, 118, 0),
				MatchingWord = rgb(85, 85, 85),
				BuiltIn = rgb(132, 214, 247),
				CurrentLine = rgb(45, 50, 65),
				LocalMethod = rgb(253, 251, 172),
				LocalProperty = rgb(97, 161, 241),
				Nil = rgb(255, 198, 0),
				Bool = rgb(255, 198, 0),
				Function = rgb(248, 109, 124),
				Local = rgb(248, 109, 124),
				Self = rgb(248, 109, 124),
				FunctionName = rgb(253, 251, 172),
				Bracket = rgb(204, 204, 204),
			},
		},
		Window = {
			TitleOnMiddle = true,
			Transparency = 0,
		},
		Interface = {
			_Recurse = true,
			FocusGameInput = false,
			FocusIndicator = false,
			AntiAFK = true,
		},
		RemoteBlockWriteAttribute = false,
		ClassIcon = "NewDark",
	}
end)()

local function CopySettings(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, child in value do
		result[key] = CopySettings(child)
	end
	return result
end

local function CreateModule(): any
	local Service = {}
	for key, value in DefaultSettings do
		Settings[key] = CopySettings(value)
	end

	local function serialize(val: any): any
		if typeof(val) == "Color3" then
			local serializedColor = {}
			serializedColor.R = val.R
			serializedColor.G = val.G
			serializedColor.B = val.B
			return serializedColor
		else
			return val
		end
	end

	local function deserialize(val: any): any
		if typeof(val) == "table" then
			if val.R and val.G and val.B then
				return Color3.new(val.R, val.G, val.B)
			else
				return val
			end
		else
			return val
		end
	end

	Service.ExportSettings = function(): string?
		local rawData = Settings

		local function recur(tbl: { [any]: any }): { [any]: any }
			local newTbl = {}
			for i, v in tbl do
				if typeof(v) == "table" then
					newTbl[i] = recur(v)
				else
					newTbl[i] = serialize(v)
				end
			end
			return newTbl
		end

		local serializedData = recur(rawData)

		local s, json = pcall(service.HttpService.JSONEncode, service.HttpService, serializedData)
		if s and json then
			return json
		end
		return nil
	end

	local settingsPath = "dex-explorer/settings.json"

	Service.SaveSettings = function(): (boolean, ...any)
		if not env.writefile then
			return false
		end
		local json = Main.ExportSettings()
		if not json then
			return false
		end
		return pcall(env.writefile, settingsPath, json)
	end

	Service.LoadSettings = function(): ()
		local s, data = pcall(env.readfile or error, settingsPath)
		if s and type(data) == "string" and data ~= "" then
			local s, decoded = pcall(service.HttpService.JSONDecode, service.HttpService, data)
			if s and type(decoded) == "table" then
				local function recur(tbl: { [any]: any }): { [any]: any }
					local newTbl = {}
					for i, v in tbl do
						if typeof(v) == "table" then
							newTbl[i] = deserialize(recur(v))
						else
							newTbl[i] = deserialize(v)
						end
					end
					return newTbl
				end

				local deserializedData = recur(decoded)
				local function merge(target: any, source: any): ()
					for k, v in source do
						if type(target[k]) == "table" then
							if type(v) == "table" then
								merge(target[k], v)
							end
						elseif target[k] == nil or typeof(v) == typeof(target[k]) then
							target[k] = v
						end
					end
				end
				local explorer = deserializedData.Explorer
				if type(explorer) == "table" then
					if explorer.HighlightFields == nil and (explorer.HighlightLabels ~= nil or explorer.HighlightDetails ~= nil) then
						local show = explorer.HighlightLabels ~= false
						local details = show and explorer.HighlightDetails == true
						explorer.HighlightFields = { Name = show, Class = show, Position = details, Size = details, Material = details }
					end
					explorer.HighlightLabels, explorer.HighlightDetails = nil, nil
				end
				merge(Settings, deserializedData)
				if deserializedData.StudioThemeVersion ~= 3 and deserializedData.StudioThemeVersion ~= 4 then
					Settings.Theme = CopySettings(DefaultSettings.Theme)
					if deserializedData.StudioThemeVersion ~= 2 then
						Settings.Window = CopySettings(DefaultSettings.Window)
					end
				end
				if deserializedData.StudioThemeVersion ~= 4 then
					Settings.Theme.ListSelection = DefaultSettings.Theme.ListSelection
					Settings.Theme.SelectionContext = DefaultSettings.Theme.SelectionContext
					Settings.StudioThemeVersion = 4
				end
			else
				warn("failed to decode settings json")
			end
		else
			Main.ResetSettings()
		end
	end

	Service.ResetSettings = function(): ()
		local function recur(t: any, res: any): any
			for set, val in t do
				if type(val) == "table" and val._Recurse then
					if type(res[set]) ~= "table" then
						res[set] = {}
					end
					recur(val, res[set])
				else
					res[set] = val
				end
			end
			return res
		end
		recur(DefaultSettings, Settings)
	end

	return table.freeze(Service)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
