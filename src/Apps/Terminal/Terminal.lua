--!strict

local Main, Lib, Apps, Settings, Create

local function InitDeps(data)
	Main, Lib, Apps, Settings, Create = data.Main, data.Lib, data.Apps, data.Settings, data.createSimple
end

local function escapeRichText(text)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function ContextText(value: any): string
	if type(value) == "string" then
		local cut = if #value > 256 then utf8.offset(value, 0, 257) else nil
		return if cut then string.sub(value, 1, cut - 1) .. "…" else value
	end
	if type(value) == "table" then return "{…}" end
	return tostring(value)
end

local function ReadContext(context: any): (string?, string?)
	if type(context) ~= "table" or not next(context) then return nil, nil end
	local source = context.Source or context.source
	local line = context.Line or context.line
	local location
	if type(source) == "string" or typeof(source) == "Instance" then
		location = ContextText(source)
		if type(line) == "number" and line > 0 and line % 1 == 0 then location ..= ":" .. tostring(line) end
	end
	local lines, visited = {}, {}
	local function Append(data: any, depth: number): ()
		visited[data] = true
		local indent = string.rep("  ", depth)
		for key, value in data do
			if #lines >= 48 then
				if #lines == 48 then table.insert(lines, indent .. "…") end
				break
			end
			local field = indent .. ContextText(key) .. " = "
			if depth < 3 and type(value) == "table" and not visited[value] and next(value) then
				table.insert(lines, field .. "{")
				Append(value, depth + 1)
				table.insert(lines, indent .. "}")
			else
				table.insert(lines, field .. ContextText(value))
			end
		end
	end
	Append(context, 1)
	return table.concat(lines, "\n"), location
end

local function createHighlighter()
	local highlighter = {}
	local keywords = {
		lua = {
			"and",
			"break",
			"continue",
			"not",
			"or",
			"else",
			"elseif",
			"if",
			"then",
			"until",
			"repeat",
			"while",
			"do",
			"for",
			"in",
			"end",
			"local",
			"return",
			"function",
			"export",
			"const",
		},
		rbx = {
			"game",
			"workspace",
			"script",
			"math",
			"string",
			"table",
			"task",
			"wait",
			"select",
			"next",
			"Enum",
			"error",
			"warn",
			"tick",
			"assert",
			"shared",
			"loadstring",
			"tonumber",
			"tostring",
			"type",
			"typeof",
			"unpack",
			"print",
			"Instance",
			"CFrame",
			"Vector3",
			"Vector2",
			"Color3",
			"UDim",
			"UDim2",
			"Ray",
			"BrickColor",
			"OverlapParams",
			"RaycastParams",
			"Axes",
			"Random",
			"Region3",
			"Rect",
			"TweenInfo",
			"collectgarbage",
			"utf8",
			"pcall",
			"xpcall",
			"_G",
			"setmetatable",
			"getmetatable",
			"os",
			"pairs",
			"ipairs",
			"_VERSION",
			"gcinfo",
			"getfenv",
			"newproxy",
			"rawequal",
			"rawget",
			"rawlen",
			"rawset",
			"require",
			"setfenv",
			"DebuggerManager",
			"delay",
			"elapsedTime",
			"plugin",
			"PluginManager",
			"printidentity",
			"settings",
			"spawn",
			"stats",
			"time",
			"UserSettings",
			"version",
			"ypcall",
			"bit32",
			"buffer",
			"coroutine",
			"debug",
			"vector",
			"CatalogSearchParams",
			"ColorSequence",
			"ColorSequenceKeypoint",
			"Content",
			"DateTime",
			"DockWidgetPluginGuiInfo",
			"Faces",
			"FloatCurveKey",
			"Font",
			"InstanceHandle",
			"NumberRange",
			"NumberSequence",
			"NumberSequenceKeypoint",
			"Path2DControlPoint",
			"PathWaypoint",
			"PhysicalProperties",
			"Region3int16",
			"RotationCurveKey",
			"SecurityCapabilities",
			"SharedTable",
			"User",
			"ValueCurveKey",
			"Vector2int16",
			"Vector3int16",
		},
		exploit = {
			"hookmetamethod",
			"hookfunction",
			"getgc",
			"filtergc",
			"Drawing",
			"getgenv",
			"getsenv",
			"getrenv",
			"getfenv",
			"setfenv",
			"decompile",
			"saveinstance",
			"getrawmetatable",
			"setrawmetatable",
			"checkcaller",
			"cloneref",
			"clonefunction",
			"iscclosure",
			"islclosure",
			"isexecutorclosure",
			"newcclosure",
			"getfunctionhash",
			"crypt",
			"writefile",
			"appendfile",
			"loadfile",
			"readfile",
			"listfiles",
			"makefolder",
			"isfolder",
			"isfile",
			"delfile",
			"delfolder",
			"getcustomasset",
			"fireclickdetector",
			"firetouchinterest",
			"fireproximityprompt",
			"setthreadidentity",
			"getcallingscript",
			"getloadedmodules",
			"getrunningscripts",
			"getscriptbytecode",
			"getscriptclosure",
			"getscriptfromthread",
			"getscripthash",
			"getscripts",
			"compareinstances",
			"loadstring",
			"firesignal",
			"getcallbackvalue",
			"getconnections",
			"gethui",
			"replicatesignal",
			"getinstances",
			"getnilinstances",
			"getnamecallmethod",
			"isreadonly",
			"lz4decompress",
			"setreadonly",
			"cleardrawcache",
			"identifyexecutor",
			"getrenderproperty",
			"restorefunction",
			"isrenderobj",
			"base64decode",
			"lz4compress",
			"request",
			"base64encode",
			"getthreadidentity",
			"isscriptable",
			"gethiddenproperty",
			"setrenderproperty",
			"sethiddenproperty",
			"getreg",
			"setscriptable",
			"WebSocket",
			"setclipboard",
			"oth",
			"setstackhidden",
			"cache",
			"raknet",
			"getbspval",
			"getpcd",
			"gethwid",
			"setfpscap",
			"zstdcompress",
			"zstddecompress",
			"create_comm_channel",
			"get_comm_channel",
			"getactors",
			"getactorthreads",
			"getdeletedactors",
			"is_parallel",
			"run_on_actor",
			"run_on_thread",
		},
		operators = {
			"#",
			"+",
			"-",
			"*",
			"%",
			"/",
			"^",
			"=",
			"~",
			"=",
			"<",
			">",
			",",
			".",
			"(",
			")",
			"{",
			"}",
			"[",
			"]",
			";",
			":",
		},
	}

	local colors = {
		numbers = Color3.fromRGB(255, 198, 0),
		boolean = Color3.fromRGB(255, 198, 0),
		operator = Color3.fromRGB(204, 204, 204),
		lua = Color3.fromRGB(132, 214, 247),
		exploit = Color3.fromRGB(171, 84, 247),
		rbx = Color3.fromRGB(248, 109, 124),
		str = Color3.fromRGB(173, 241, 132),
		comment = Color3.fromRGB(102, 102, 102),
		null = Color3.fromRGB(255, 198, 0),
		call = Color3.fromRGB(253, 251, 172),
		self_call = Color3.fromRGB(253, 251, 172),
		local_color = Color3.fromRGB(248, 109, 115),
		function_color = Color3.fromRGB(248, 109, 115),
		self_color = Color3.fromRGB(248, 109, 115),
		local_property = Color3.fromRGB(97, 161, 241),
	}

	local function createKeywordSet(keywords)
		local keywordSet = {}
		for _, keyword in ipairs(keywords) do
			keywordSet[keyword] = true
		end
		return keywordSet
	end

	local luaSet = createKeywordSet(keywords.lua)
	local exploitSet = createKeywordSet(keywords.exploit)
	local rbxSet = createKeywordSet(keywords.rbx)
	local operatorsSet = createKeywordSet(keywords.operators)

	local function getHighlight(tokens, index)
		local token = tokens[index]
		if token == "" then
			return nil
		end

		if colors[token .. "_color"] then
			return colors[token .. "_color"]
		end

		if tonumber(token) then
			return colors.numbers
		elseif token == "nil" then
			return colors.null
		elseif token:sub(1, 2) == "--" then
			return colors.comment
		elseif operatorsSet[token] then
			return colors.operator
		elseif luaSet[token] then
			return colors.rbx
		elseif rbxSet[token] then
			return colors.lua
		elseif exploitSet[token] then
			return colors.exploit
		elseif token:sub(1, 1) == '"' or token:sub(1, 1) == "'" then
			return colors.str
		elseif token == "true" or token == "false" then
			return colors.boolean
		end

		if tokens[index + 1] == "(" then
			if tokens[index - 1] == ":" then
				return colors.self_call
			end

			return colors.call
		end

		if tokens[index - 1] == "." then
			if tokens[index - 2] == "Enum" then
				return colors.rbx
			end

			return colors.local_property
		end
	end

	function highlighter.run(source)
		local tokens = {}
		local styles = {}
		local stack, closer
		local lines = source:split("\n")
		for row, line in ipairs(lines) do
			local spans
			spans, stack, closer = Lib.LexLine(line, row < #lines, stack, closer)
			local i = 1
			while i <= #line do
				local span = spans and spans[i]
				local char = line:sub(i,i)
				local last, style = i, nil
				if span then
					last = span[2]
					style = if span[1] == 4 then colors.comment elseif span[1] == 5 then colors.operator else colors.str
				elseif char:match("%d") or (char == "." and line:sub(i+1,i+1):match("%d")) then
					last = Lib.NumberEnd(line,i)
					style = colors.numbers
				elseif char:match("[%a_]") then
					local _, wordEnd = line:find("^[%w_]+", i)
					last = wordEnd
				elseif line:sub(i,i+1) == ".." then
					last = if line:sub(i,i+2) == "..." then i+2 else i+1
					style = colors.operator
				end
				table.insert(tokens,line:sub(i,last))
				styles[#tokens] = style
				i = last + 1
			end
			if row < #lines then table.insert(tokens,"\n") end
		end

		local highlighted = {}

		for i, token in ipairs(tokens) do
			local highlight = styles[i] or getHighlight(tokens, i)

			if highlight then
				local syntax = string.format('<font color = "#%s">%s</font>', highlight:ToHex(), escapeRichText(token))

				table.insert(highlighted, syntax)
			else
				table.insert(highlighted, escapeRichText(token))
			end
		end

		return table.concat(highlighted)
	end

	return highlighter
end

local function CreateModule()
	local terminal = {}
	local theme = Settings.Theme
	local logLimit = 500
	local messageTypes = {
		{ Enum.MessageType.MessageOutput, "Output", theme.Text },
		{ Enum.MessageType.MessageInfo, "Information", Color3.fromRGB(128, 215, 255) },
		{ Enum.MessageType.MessageWarning, "Warning", Color3.fromRGB(255, 192, 93) },
		{ Enum.MessageType.MessageError, "Error", Color3.fromRGB(255, 101, 103) },
	}
	local messageColors = {}
	for _, messageType in ipairs(messageTypes) do
		messageColors[messageType[1]] = messageType[3]
	end

	local window = Lib.Window.new()
	window:SetTitle("Terminal")
	window.MinX = 284
	window.MinY = 165
	window:Resize(530, 335)
	window:SetResizeHandleStyle("Dock")
	terminal.Window = window

	local function node(class, props)
		props.BorderSizePixel = 0
		return Create(class, props)
	end
	local function label(class, props, size)
		local object = node(class, props)
		Lib.StudioText(object)
		object.TextSize = size or 12
		return object
	end
	local hoverInfo = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tweenService = game:GetService("TweenService")
	local function button(parent: GuiObject, name: string, text: string, position: UDim2, size: UDim2,
		_icon: string?, _tooltip: string?): TextButton
		local control = label("TextButton", {
			Parent = parent,
			Name = name,
			Text = text,
			Position = position,
			Size = size,
			BackgroundColor3 = theme.TextBox,
			AutoButtonColor = false,
		})
		if _icon then Lib.SetNativeIcon(control, _icon) end
		local hover = tweenService:Create(control, hoverInfo, { BackgroundColor3 = theme.ButtonHover })
		local rest = tweenService:Create(control, hoverInfo, { BackgroundColor3 = theme.TextBox })
		control.MouseEnter:Connect(function()
			rest:Cancel()
			hover:Play()
		end)
		control.MouseLeave:Connect(function()
			hover:Cancel()
			rest:Play()
		end)
		if _tooltip then Lib.StudioTooltip(control, _tooltip) end
		return control
	end
	local function styleField(field: GuiObject, box: TextBox): ()
		field.BorderSizePixel = 1
		field.BorderMode = Enum.BorderMode.Inset
		local hovered = false
		local function paint(): ()
			field.BorderColor3 = if box:IsFocused() then theme.Focus
				elseif hovered then Lib.Palette.Pressed else Lib.Palette.Outline
		end
		field.MouseEnter:Connect(function()
			hovered = true
			paint()
		end)
		field.MouseLeave:Connect(function()
			hovered = false
			paint()
		end)
		box.Focused:Connect(paint)
		box.FocusLost:Connect(paint)
		paint()
	end

	local content = window.GuiElems.Content
	content.BackgroundColor3 = Lib.Palette.Surface
	local toolbar = node("Frame", {
		Parent = content,
		Name = "Toolbar",
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Lib.Palette.Header,
	})
	local function dropdown(name: string, text: string, x: number): TextButton
		local control = button(toolbar, name, text, UDim2.fromOffset(x, 5), UDim2.fromOffset(100, 22))
		control.TextXAlignment = Enum.TextXAlignment.Left
		Create("UIPadding", { Parent = control, PaddingLeft = UDim.new(0, 7) })
		node("ImageLabel", {
			Parent = control,
			Position = UDim2.new(1, -20, 0, 3),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			Image = Lib.PanelAsset("dropdown") or "",
		})
		return control
	end
	local severity = dropdown("MessageType", "All Messages", 5)
	local context = dropdown("MessageContext", "All Contexts", 110)

	local filter = label("TextBox", {
		Parent = toolbar,
		Name = "Filter",
		BackgroundColor3 = Lib.Palette.Surface,
		Text = "",
		PlaceholderText = "Filter...",
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
	})
	filter.PlaceholderColor3 = theme.PlaceholderText
	Create("UIPadding", { Parent = filter, PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 6) })
	styleField(filter, filter)
	local clear = button(toolbar, "Clear", "Clear", UDim2.new(1, -76, 0, 5), UDim2.fromOffset(44, 22), nil,
		Lib.ShortcutText("Clear Output (Ctrl+K)"))
	local options = button(
		toolbar,
		"Options",
		"…",
		UDim2.new(1, -27, 0, 5),
		UDim2.fromOffset(22, 22),
		"explorer/options",
		"Output Options"
	)
	node("Frame", {
		Parent = toolbar,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Lib.Palette.Outline,
	})

	local output = node("ScrollingFrame", {
		Parent = content,
		Name = "Output",
		Position = UDim2.fromOffset(0, 32),
		Size = UDim2.new(1, 0, 1, -64),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		VerticalScrollBarInset = Enum.ScrollBarInset.Always,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = theme.PlaceholderText,
		Active = true,
	})
	local layout = Create("UIListLayout", {
		Parent = output, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2),
	})
	Create("UIPadding", {
		Parent = output,
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
	})

	local commandBar = node("Frame", {
		Parent = content,
		Name = "CommandBar",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Lib.Palette.Header,
	})
	node("Frame", { Parent = commandBar, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Lib.Palette.Outline })
	local commandField = node("Frame", {
		Name = "CommandField",
		Parent = commandBar,
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.new(1, -59, 0, 22),
		BackgroundColor3 = Lib.Palette.Surface,
		ClipsDescendants = true,
	})
	local prompt = label("TextLabel", {
		Parent = commandField,
		Name = "Prompt",
		Position = UDim2.fromOffset(2, 0),
		Size = UDim2.new(0, 16, 1, 0),
		BackgroundTransparency = 1,
		Text = ">",
	}, 14)
	prompt.Font = Enum.Font.Code
	prompt.TextColor3 = theme.Focus
	local command = label("TextBox", {
		Parent = commandField,
		Name = "Command",
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -46, 1, 0),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		PlaceholderText = "Luau or / for commands",
		ClearTextOnFocus = false,
	}, 14)
	command.Font = Enum.Font.Code
	command.PlaceholderColor3 = theme.PlaceholderText
	styleField(commandField, command)
	local commandSyntax = label("TextLabel", {
		Parent = commandField,
		Name = "CommandSyntax",
		Position = command.Position,
		Size = command.Size,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		RichText = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 2,
		Visible = false,
		Interactable = false,
	}, 14)
	commandSyntax.Font = Enum.Font.Code
	local history = label("TextButton", {
		Parent = commandField, Name = "History", Text = "↶",
		Position = UDim2.new(1, -24, 0, 0), Size = UDim2.new(0, 24, 1, 0),
		AutoButtonColor = false, BackgroundTransparency = 1,
	})
	Lib.SetNativeIcon(history, "explorer/history")
	Lib.StudioTooltip(history, "Command history")
	local run = button(commandBar, "Run", "Run", UDim2.new(1, -49, 0, 5), UDim2.fromOffset(44, 22))
	local compile = loadstring
	if type(compile) ~= "function" then
		command.PlaceholderText = "Type / for commands"
	end

	local initialized = false
	terminal.Init = function()
		if initialized then
			return
		end
		initialized = true

		local logService = game:GetService("LogService")
		local inputService = game:GetService("UserInputService")
		local highlighter = createHighlighter()
		terminal.HighlightSource = highlighter.run
		local entries = {}
		local rows = {}
		local firstId, lastId, paintedId = 1, 0, 0
		local runService = game:GetService("RunService")
		local host = if runService:IsClient() then "Client" elseif runService:IsServer() then "Server" else "Other"
		local activeType, activeContext
		local filterText = ""
		local showTimestamp = true
		local showContext, showSource = false, false
		local autoScroll = false
		local scrollToCommand
		local ctrlZoom = false
		local fontSize = 14
		local pending = false
		local needsReset, reformat = false, false
		local menu

		local function getRowText(entry)
			local timestamp = if showTimestamp
				then os.date("%H:%M:%S", math.floor(entry.Timestamp / 1000)) .. (".%03d   "):format(
					entry.Timestamp % 1000
				)
				else ""
			local suffix = if showContext then "  -  " .. entry.Context else ""
			if showSource and entry.Source then suffix ..= "  -  " .. entry.Source end
			if entry.Expanded then suffix ..= "\n" .. entry.Details end
			local color = messageColors[entry.Type] or theme.Text
			local prefix = if entry.Prompt then '<font color="#' .. theme.Focus:ToHex() .. '">&gt; </font>' else ""
			local message = escapeRichText(entry.Message)
			if entry.Context == "Terminal" and showTimestamp then
				message = string.gsub(message, "\n", "\n" .. string.rep(" ", #timestamp))
			end
			return timestamp .. (if entry.Prompt then "> " else "") .. entry.Message .. suffix,
				('<font color="#%s">%s</font>%s<font color="#%s">%s</font><font color="#%s">%s</font>'):format(
					theme.PlaceholderText:ToHex(),
					timestamp,
					prefix,
					color:ToHex(),
					message,
					theme.PlaceholderText:ToHex(),
					escapeRichText(suffix)
				)
		end
		local function addRow(entry, id)
			local plain, formatted = getRowText(entry)
			local row = node("TextBox", {
				Name = "Message",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ClearTextOnFocus = false,
				MultiLine = true,
				TextEditable = false,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Font = Enum.Font.Code,
				TextSize = fontSize,
				TextColor3 = messageColors[entry.Type] or theme.Text,
				Text = formatted,
				RichText = true,
				LayoutOrder = id,
			})
			Create("UIPadding", {
				Parent = row,
				PaddingLeft = UDim.new(0, if entry.Details then 26 else 8),
				PaddingRight = UDim.new(0, 4),
			})
			if entry.Details then
				local toggle = node("TextButton", {
					Parent = row,
					Name = "ExpandContext",
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(-25, 0),
					Size = UDim2.fromOffset(24, 18),
					TextColor3 = theme.Text,
					Text = if entry.Expanded then "▼" else "▶",
					TextSize = 12,
					ZIndex = 2,
				})
				toggle.Activated:Connect(function()
					entry.Expanded = not entry.Expanded
					toggle.Text = if entry.Expanded then "▼" else "▶"
					plain, formatted = getRowText(entry)
					row.Text = if row:IsFocused() then plain else formatted
				end)
			end
			row.Focused:Connect(function()
				row.RichText = false
				row.Text = plain
			end)
			row.FocusLost:Connect(function()
				row.RichText = true
				row.Text = formatted
			end)
			rows[id] = row
			row.Parent = output
		end
		local function clearRows()
			for _, row in pairs(rows) do
				row:Destroy()
			end
			table.clear(rows)
		end
		local function scrollToLatest()
			output.CanvasPosition =
				Vector2.new(0, math.max(0, layout.AbsoluteContentSize.Y + 8 - output.AbsoluteWindowSize.Y))
		end
		local function matches(entry: any): boolean
			if not entry or (activeContext and entry.Context ~= activeContext) or (activeType and entry.Type ~= activeType) then
				return false
			end
			if filterText == "" then
				return true
			end
			local text = entry.Search
			if not text then
				text = string.lower(if entry.Details then entry.Message .. "\n" .. entry.Details else entry.Message)
				if #text <= 4096 then
					entry.Search = text
				end
			end
			return string.find(text, filterText, 1, true) ~= nil
		end
		local function scheduleRender()
			if pending or not window:IsContentVisible() then
				return
			end
			pending = true
			task.defer(function()
				while Main.Alive and window:IsContentVisible() and (needsReset or paintedId < lastId) do
					if needsReset then
						needsReset = false
						if reformat then
							reformat = false
							clearRows()
						else
							for id, row in rows do
								if not matches(entries[id]) then
									row:Destroy()
									rows[id] = nil
								end
							end
						end
						paintedId = firstId - 1
					end
					local created = 0
					for id = math.max(firstId, paintedId + 1), lastId do
						local entry = entries[id]
						if not rows[id] and matches(entry) then
							if created == 32 then break end
							addRow(entry, id)
							created += 1
						end
						paintedId = id
					end
					if paintedId < lastId then
						task.wait()
					end
				end
				pending = false
				if scrollToCommand and paintedId >= scrollToCommand then
					local row = rows[scrollToCommand]
					scrollToCommand = nil
					if row then
						task.defer(function()
							if not Main.Alive or not row.Parent then return end
							if row.AbsoluteSize.Y > output.AbsoluteWindowSize.Y then
								local y = row.AbsolutePosition.Y - output.AbsolutePosition.Y + output.CanvasPosition.Y
								output.CanvasPosition = Vector2.new(0, math.max(0, y - fontSize - 4))
							else
								scrollToLatest()
							end
						end)
					end
				end
			end)
		end
		local function refreshFilters(): ()
			needsReset = true
			output.CanvasPosition = Vector2.new(0, 0)
			scheduleRender()
		end
		local function refreshFormat(): ()
			needsReset, reformat = true, true
			scheduleRender()
		end
		local function setFontSize(value)
			fontSize = math.clamp(value, 8, 40)
			for _, row in pairs(rows) do
				row.TextSize = fontSize
			end
		end

		local typeCaption = "All Messages"
		local function updateCaptions(): ()
			context.Text = activeContext or "All Contexts"
			severity.Text = if context.Visible or not activeContext then typeCaption
				elseif activeType then "2 Filters" else activeContext
		end
		local function arrangeFilters(): ()
			context.Visible = content.AbsoluteSize.X >= 368
			local left = if context.Visible then 215 else 110
			filter.Position = UDim2.fromOffset(left, 5)
			filter.Size = UDim2.new(1, -left - 81, 0, 22)
			updateCaptions()
			if menu and menu.Shown then menu:Hide() end
		end
		arrangeFilters()
		content:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrangeFilters)

		local function openMenu(anchor: TextButton, populate: (any) -> ()): ()
			menu = menu or Apps.ContextMenu.CreateCompact()
			if menu.Shown and menu.TriggerButton == anchor then
				menu:Hide()
				return
			end
			menu:Clear()
			menu.PreferredWidth = if anchor == options then 162 else 128
			populate(menu)
			menu:ShowAtButton(anchor, anchor == options)
		end
		local function addToggle(menu: any, text: string, enabled: boolean, callback: () -> ()): ()
			menu:Add({ Text = text, Checked = enabled, OnClick = callback })
		end
		local function addContexts(menu: any): ()
			local function addContext(_name: string?): ()
				addToggle(menu, _name or "All Contexts", activeContext == _name, function()
					activeContext = _name
					updateCaptions()
					refreshFilters()
				end)
			end
			addContext(nil)
			addContext(host)
			addContext("Terminal")
			if Apps.PluginRuntime then addContext("User Plugin") end
		end
		context.Activated:Connect(function() openMenu(context, addContexts) end)
		severity.Activated:Connect(function()
			openMenu(severity, function(menu)
				local function addType(messageType: Enum.MessageType?, caption: string): ()
					addToggle(menu, caption, activeType == messageType, function()
						activeType = messageType
						typeCaption = caption
						updateCaptions()
						refreshFilters()
					end)
				end
				addType(nil, "All Messages")
				for _, messageType in messageTypes do
					addType(messageType[1], messageType[2])
				end
				if not context.Visible then
					menu:AddDivider()
					addContexts(menu)
				end
			end)
		end)
		options.Activated:Connect(function()
			openMenu(options, function(menu)
				addToggle(menu, "Show Timestamp", showTimestamp, function()
					showTimestamp = not showTimestamp
					refreshFormat()
				end)
				addToggle(menu, "Show Context", showContext, function()
					showContext = not showContext
					refreshFormat()
				end)
				addToggle(menu, "Show Source", showSource, function()
					showSource = not showSource
					refreshFormat()
				end)
				addToggle(menu, "Auto Scroll", autoScroll, function()
					autoScroll = not autoScroll
					if autoScroll then
						scrollToLatest()
					end
				end)
				menu:AddDivider()
				menu:Add({
					Text = "Increase Text Size",
					OnClick = function()
						setFontSize(fontSize + 1)
					end,
				})
				menu:Add({
					Text = "Decrease Text Size",
					OnClick = function()
						setFontSize(fontSize - 1)
					end,
				})
				menu:Add({
					Text = "Reset Text Size",
					OnClick = function()
						setFontSize(14)
					end,
				})
				addToggle(menu, Lib.ShortcutText("Ctrl + Scroll to Zoom"), ctrlZoom, function()
					ctrlZoom = not ctrlZoom
					output.ScrollingEnabled = true
				end)
			end)
		end)

		local function clearOutput()
			table.clear(entries)
			scrollToCommand = nil
			firstId = lastId + 1
			paintedId = lastId
			needsReset, reformat = false, false
			clearRows()
			output.CanvasPosition = Vector2.new(0, 0)
		end
		clear.Activated:Connect(clearOutput)
		filter:GetPropertyChangedSignal("Text"):Connect(function()
			filterText = string.lower(filter.Text)
			refreshFilters()
		end)
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			if autoScroll then
				scrollToLatest()
			end
		end)

		local insideOutput = false
		local function isControlDown()
			return Lib.IsCtrlDown()
		end
		local function updateScroll()
			output.ScrollingEnabled = not (ctrlZoom and insideOutput and isControlDown())
		end
		output.MouseEnter:Connect(function()
			insideOutput = true
			updateScroll()
		end)
		output.MouseLeave:Connect(function()
			insideOutput = false
			updateScroll()
		end)
		Main.TrackSignal(inputService.InputBegan, function(input)
			if window:IsContentVisible() then
				if input.KeyCode == Enum.KeyCode.K and isControlDown() then
					local focused = inputService:GetFocusedTextBox()
					if focused == command or focused == filter or (focused and focused.Parent == output)
						or (not focused and (Main.ActiveFocusOwner == window or Lib.CheckMouseInGui(content))) then
						clearOutput()
					end
				end
				updateScroll()
			end
		end)
		Main.TrackSignal(inputService.InputEnded, updateScroll)
		Main.TrackSignal(inputService.InputChanged, function(input)
			if
				ctrlZoom
				and insideOutput
				and window:IsContentVisible()
				and isControlDown()
				and input.UserInputType == Enum.UserInputType.MouseWheel
			then
				setFontSize(fontSize + input.Position.Z)
			end
		end)

		local function Append(entry: any): ()
			lastId += 1
			entries[lastId] = entry
			if lastId - firstId >= logLimit then
				local row = rows[firstId]
				if row then
					row:Destroy()
					rows[firstId] = nil
				end
				entries[firstId] = nil
				firstId += 1
			end
			scheduleRender()
		end
		Main.TrackSignal(logService.MessageOut, function(message, messageType, context)
			local details, source = ReadContext(context)
			Append({
				Details = details, Source = source, Context = host,
				Message = message, Type = messageType, Timestamp = DateTime.now().UnixTimestampMillis,
			})
		end)
		if Apps.PluginRuntime then
			Main.TrackSignal(Apps.PluginRuntime.OutputChanged, function(id, record, name)
				if not record then
					for index, entry in entries do
						if entry.Plugin == id then
							entries[index] = nil
							if rows[index] then rows[index]:Destroy() end
							rows[index] = nil
						end
					end
					return
				end
				local kind = if record.Level == "Error" then Enum.MessageType.MessageError
					elseif record.Level == "Warning" then Enum.MessageType.MessageWarning else Enum.MessageType.MessageInfo
				Append({
					Context = "User Plugin", Plugin = id, Message = record.Message, Type = kind,
					Source = (name or id) .. (if record.Line then ":" .. record.Line else ""),
					Timestamp = record.Timestamp * 1000,
				})
			end)
		end
		Main.TrackSignal(window.OnActivate, scheduleRender)
		Main.TrackSignal(window.OnRestore, scheduleRender)
		Main.TrackSignal(window.OnDeactivate, function()
			if menu then
				menu:Hide()
			end
			insideOutput = false
			output.ScrollingEnabled = true
		end)
		Main.AddCleanup(function()
			if menu then
				menu:Destroy()
			end
			table.clear(entries)
			clearRows()
		end)

		local function Write(text: string, isPrompt: boolean, failed: boolean): ()
			scrollToCommand = lastId + 1
			Append({
				Context = "Terminal", Message = text, Prompt = isPrompt,
				Type = if failed then Enum.MessageType.MessageError else Enum.MessageType.MessageOutput,
				Timestamp = DateTime.now().UnixTimestampMillis,
			})
		end
		local function RunLuau(text: string): ()
			if type(compile) ~= "function" then
				Write("Luau execution unavailable. Type /help for terminal commands.", false, true)
				return
			end
			print("> " .. text)
			local chunk, compileError = compile(text)
			if not chunk then
				error(compileError, 0)
			end
			chunk()
		end
		local highlightedText = ""
		local function renderCommand(): ()
			local native = inputService.TouchEnabled and inputService:GetFocusedTextBox() == command
			local highlight = command.Text ~= "" and not native and command.SelectionStart < 1
				and command.TextBounds.X <= commandSyntax.AbsoluteSize.X
				and not string.find(command.Text, "^%s*/")
			commandSyntax.Visible = highlight
			command.TextTransparency = if highlight then 1 else 0
			local text = if highlight then command.Text else ""
			if highlightedText ~= text then
				highlightedText = text
				commandSyntax.Text = if highlight then highlighter.run(text) else ""
			end
		end
		command:GetPropertyChangedSignal("Text"):Connect(function()
			local text = command.Text:gsub("\n", "    ")
			if text ~= command.Text then
				command.Text = text
				return
			end
			renderCommand()
		end)
		command:GetPropertyChangedSignal("SelectionStart"):Connect(renderCommand)
		command:GetPropertyChangedSignal("TextBounds"):Connect(renderCommand)
		commandSyntax:GetPropertyChangedSignal("AbsoluteSize"):Connect(renderCommand)
		command.Focused:Connect(renderCommand)
		command.FocusLost:Connect(renderCommand)
		Apps.TerminalInput.Bind({
			Window = window, Field = commandField, Command = command, Run = run, History = history,
			Clear = clearOutput, Write = Write, RunLuau = RunLuau,
		})
	end

	return terminal
end

return { InitDeps = InitDeps, Main = CreateModule }
