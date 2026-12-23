--!strict

local function signal()
	local s = { listeners = {} }
	function s:Connect(fn)
		local connection = { connected = true }
		function connection:Disconnect()
			self.connected = false
		end
		table.insert(s.listeners, { connection, fn })
		return connection
	end
	function s:Fire(...)
		for _, item in ipairs(self.listeners) do
			if item[1].connected then
				item[2](...)
			end
		end
	end
	return s
end

local tasks = {}
task = {
	defer = function(fn)
		table.insert(tasks, coroutine.create(fn))
	end,
	wait = coroutine.yield,
}
local function flushFrame()
	local frame = tasks
	tasks = {}
	for _, thread in ipairs(frame) do
		local ok, err = coroutine.resume(thread)
		assert(ok, err)
		if coroutine.status(thread) ~= "dead" then
			table.insert(tasks, thread)
		end
	end
end
local function drain()
	for _ = 1, 100 do
		if #tasks == 0 then
			return
		end
		flushFrame()
	end
	error("output did not settle")
end

Enum = setmetatable({}, {
	__index = function(enums, key)
		local items = setmetatable({}, {
			__index = function(_, name)
				return name
			end,
		})
		enums[key] = items
		return items
	end,
})
UDim = {
	new = function()
		return 0
	end,
}
local function vector(x, y)
	return { X = x, Y = y }
end
Vector2 = { new = vector }
UDim2 = {
	new = function(_, x, _, y)
		return vector(x, y)
	end,
	fromOffset = vector,
	fromScale = vector,
}
local color = {
	ToHex = function()
		return "FFFFFF"
	end,
}
Color3 = {
	fromRGB = function()
		return color
	end,
}
DateTime = {
	now = function()
		return { UnixTimestampMillis = 120 }
	end,
}

local instances = {}
local focused
TweenInfo = { new = function() return {} end }
local function create(class, props)
	props = props or {}
	props.ClassName = class
	props.AbsolutePosition = vector(0, 0)
	props.AbsoluteSize = vector(100, 22)
	props.AbsoluteWindowSize = vector(300, 100)
	props.AbsoluteContentSize = vector(300, 300)
	props.TextBounds = vector(90, 14)
	props.SelectionStart = -1
	props.Activated = signal()
	props.Focused = signal()
	props.FocusLost = signal()
	props.MouseEnter = signal()
	props.MouseLeave = signal()
	local signals = {}
	function props:GetPropertyChangedSignal(name)
		signals[name] = signals[name] or signal()
		return signals[name]
	end
	function props:Destroy()
		self.Destroyed = true
		self.Parent = nil
	end
	function props:IsFocused()
		return focused == self
	end
	function props:CaptureFocus()
		focused = self
		self.Focused:Fire()
	end
	table.insert(instances, props)
	return props
end
local function named(name)
	for _, instance in ipairs(instances) do
		if instance.Name == name and not instance.Destroyed then
			return instance
		end
	end
	error("missing " .. name)
end
local function rows()
	local entries = {}
	for _, instance in ipairs(instances) do
		if instance.Name == "Message" and not instance.Destroyed then
			table.insert(entries, instance)
		end
	end
	table.sort(entries, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return entries
end

local LogService = { MessageOut = signal() }
local input = { InputBegan = signal(), InputEnded = signal(), InputChanged = signal() }
input.KeyboardEnabled = true
function input:Create(control, _, target)
	return {
		Cancel = function() end,
		Play = function() control.BackgroundColor3 = target.BackgroundColor3 end,
	}
end
function input:IsClient() return true end
function input:GetFocusedTextBox() return focused end
local tabDown = false
function input:IsKeyDown(key)
	return tabDown and key == Enum.KeyCode.Tab
end
game = {
	GetService = function(_, name)
		return name == "LogService" and LogService or input
	end,
}
local main = { Alive = true, connections = {}, cleanups = {} }
function main.TrackSignal(s, fn)
	table.insert(main.connections, s:Connect(fn))
end
function main.AddCleanup(fn)
	table.insert(main.cleanups, fn)
end
function main.GetStudioIcon(key)
	if key == "explorer/options" then return nil end
	return "asset"
end
local visible = false
local window = {
	GuiElems = { Content = create("Frame") },
	OnActivate = signal(),
	OnRestore = signal(),
	OnMinimize = signal(),
	OnDeactivate = signal(),
	IsContentVisible = function()
		return visible
	end,
	SetTitle = function(self, title)
		self.Title = title
	end,
	SetResizeHandleStyle = function() end,
	Resize = function() end,
}
window.GuiElems.Content.AbsoluteSize = vector(530, 310)
local controlDown = true
local lib = {
	ShortcutText = function(value) return value end,
	IsCtrlDown = function() return controlDown end,
	IsShiftDown = function() return false end,
	StudioCorner = function() error("terminal controls use square corners") end,
	PanelAsset = function() return "asset" end,
	SetNativeIcon = function(button, key)
		if main.GetStudioIcon(key) then button.Text = "" end
	end,
	Palette = { Header = color, Surface = color, Text = color, MenuText = color, Outline = color, Pressed = color },
	CheckMouseInGui = function() return false end,
	Window = {
		new = function()
			return window
		end,
	},
	StudioText = function() end,
	StudioTooltip = function() end,
}
local menu = {}
function menu:Clear()
	self.items = {}
end
function menu:Add(item)
	self.items[item.Text] = item
end
function menu:AddDivider() end
function menu:ShowAtButton(button, alignRight)
	self.TriggerButton, self.AlignRight = button, alignRight
	self.Shown = true
end
function menu:Hide()
	self.Shown = false
end
function menu:Destroy()
	self.destroyed = true
end
local apps = { PluginRuntime = { OutputChanged = signal(), ExtensionsChanged = signal() }, ContextMenu = {
	CreateCompact = function()
		return menu
	end,
} }
local theme = setmetatable({ TextBox = Color3.fromRGB(), ButtonHover = { Hover = true } }, {
	__index = function()
		return color
	end,
})

local function newPanel()
	local panel = { OnActivate = signal(), OnDeactivate = signal() }
	function panel:Show() self.Shown = true self.OnActivate:Fire() end
	function panel:Hide() self.Shown = false self.OnDeactivate:Fire() end
	function panel:Focus() self.Focused = true end
	return panel
end
local panel = newPanel()
for _, name in { "Properties", "ModelViewer", "ScriptViewer", "SaveInstance", "Terminal" } do
	apps[name] = { Window = newPanel() }
end
local explorer = { Selection = { List = {} }, Window = panel, GuiElems = { SearchBar = {} }, Query = "", SearchRevision = 0 }
apps.Explorer = explorer
local nodes = {}
function explorer.GetNodes() return nodes end
function explorer.SelectObject(object)
	if not nodes[object] then return false end
	explorer.Selection.List = { nodes[object] }
	return true
end
function explorer.DoSearch(query)
	assert(explorer.GuiElems.SearchBar.Text == query)
	explorer.Query = query
	explorer.SearchExpanded = {}
	return true
end
function explorer.ClearSearch()
	explorer.Query = ""
	explorer.GuiElems.SearchBar.Text = ""
end
local function instance(parent, name, class)
	local object = { Name = name, ClassName = class, Parent = parent, Children = {} }
	function object:GetChildren() return self.Children end
	function object:GetFullName()
		return if self.Parent == game then name else self.Parent:GetFullName() .. "." .. name
	end
	nodes[object] = { Obj = object }
	table.insert(parent.Children, object)
	return object
end
game.Children = {}
function game:FindFirstChild(name)
	for _, child in self.Children do
		if child.Name == name then return child end
	end
end
function game:GetFullName() return "game" end
workspace = instance(game, "Workspace", "Workspace")
workspace.FindFirstChild = game.FindFirstChild
local map = instance(workspace, "Test Map", "Model")
map.FindFirstChild = game.FindFirstChild
local spawn = instance(map, "Spawn.1", "SpawnLocation")
do
	local launcher = (function()
		-- Launcher
	end)()
	local tools = (function()
		-- LauncherTools
	end)()
	local deps = { Main = main, Lib = lib, Apps = apps, Settings = { Theme = theme } }
	launcher.InitDeps(deps)
	tools.InitDeps(deps)
	apps.Launcher = launcher.Main()
	main.CreateApp = apps.Launcher.CreateApp
	main.MenuApps = {}
	main.SetIcon = function() end
	main.SetMainGuiOpen = function(open) main.MainGuiOpen = open end
	main.AppTemplate = { Clone = function()
		return { Main = { Icon = {}, Highlight = {}, State = {}, InputBegan = signal(),
			InputEnded = signal(), MouseButton1Click = signal() } }
	end }
	tools.Main().Register()
end
local commands = (function()
	-- TerminalCommands
end)()
apps.TerminalCommands = commands.Main(apps)
local terminalInput = (function()
	-- TerminalInput
end)()
terminalInput.InitDeps({ Main = main, Lib = lib, Settings = { Theme = theme }, service = { UserInputService = input }, createSimple = create })
apps.TerminalInput = terminalInput.Main(apps)
local module = (function()
	-- PRODUCTION
end)()
module.InitDeps({ Main = main, Lib = lib, Apps = apps, Settings = { Theme = theme }, createSimple = create })
local terminal = module.Main()
terminal.Init()
terminal.Init()
assert(window.Title == "Terminal" and #LogService.MessageOut.listeners == 1)

if not loadstring then
	visible = true
	local command = named("Command")
	assert(command.TextEditable ~= false)
	command.Text = "/help"
	command.FocusLost:Fire(true)
	drain()
	assert(rows()[2].Text:find("Terminal commands", 1, true))
	command.Text = "print(1)"
	named("Run").Activated:Fire()
	drain()
	assert(rows()[3].Text:find("Luau execution unavailable", 1, true))
	print("PASS: Built-in commands work without Luau execution")
	return
end

assert(named("Options").Text == utf8.char(0x2026), "the terminal fallback is one ellipsis")
local output = named("Output")
local filter = named("Filter")
for i = 1, 5000 do
	LogService.MessageOut:Fire("message" .. i, Enum.MessageType.MessageOutput)
end
assert(#tasks == 0 and #rows() == 0, "hidden Terminal defers all row creation")
visible = true
window.OnActivate:Fire()
flushFrame()
assert(#rows() == 32, "opening a backlog creates a bounded batch")
drain()
local recent = rows()
assert(#recent == 500 and recent[1].Text:find("message4501", 1, true), "keeps the newest 500 messages")

for i = 1, 3000 do
	LogService.MessageOut:Fire("visible" .. i, Enum.MessageType.MessageWarning)
end
LogService.MessageOut:Fire("warning [marker] <value>&", Enum.MessageType.MessageWarning)
LogService.MessageOut:Fire("error [marker]", Enum.MessageType.MessageError)
drain()
assert(#rows() == 500 and #LogService.MessageOut.listeners == 1, "a burst keeps rows and subscriptions bounded")
local existing = rows()
local previousCount = #instances
filter.Text = "visible"
filter:GetPropertyChangedSignal("Text"):Fire()
flushFrame()
assert(#rows() == 498 and #instances == previousCount and rows()[1] == existing[1], "narrowing keeps matching rows without rebuilding")
filter.Text = ""
filter:GetPropertyChangedSignal("Text"):Fire()
drain()
assert(#rows() == 500 and #instances == previousCount + 4, "widening only creates the two missing rows and padding")
filter.Text = "[MARKER]"
filter:GetPropertyChangedSignal("Text"):Fire()
flushFrame()
assert(#rows() == 2 and #tasks == 0, "a sparse filter reaches the end of a full history without waiting on misses")
drain()
assert(#rows() == 2 and rows()[1].Text:find("&lt;value&gt;&amp;", 1, true), "filter is case insensitive and literal")
named("MessageType").Activated:Fire()
assert(not menu.items["All Contexts"] and menu.items["All Messages"].Checked)
assert(menu.items.Warning.Checked == false and menu.items["All Messages"].Icon == nil)
menu.items.Warning.OnClick()
menu:Hide()
drain()
assert(#rows() == 1 and rows()[1].Text:find("warning", 1, true), "type and text filters intersect")
rows()[1].Focused:Fire()
assert(rows()[1].Text:find("<value>&", 1, true), "copyable text preserves special characters")
rows()[1].FocusLost:Fire()

named("Options").Activated:Fire()
assert(menu.AlignRight and menu.items["Show Timestamp"].Checked and menu.items["Show Timestamp"].Icon == nil)
assert(menu.items["Show Context"].Checked == false)
named("Options").Activated:Fire()
assert(not menu.Shown, "pressing the menu button again closes it")
named("Options").Activated:Fire()
menu.items["Show Timestamp"].OnClick()
menu.items["Show Context"].OnClick()
menu.items["Increase Text Size"].OnClick()
drain()
assert(
	rows()[1].TextSize == 15 and rows()[1].Text:find("Client", 1, true) and not rows()[1].Text:find(".120", 1, true),
	"view options update rows"
)

filter.Text = ""
filter:GetPropertyChangedSignal("Text"):Fire()
flushFrame()
assert(#rows() == 33, "a broad filter adds at most 32 rows to its existing match per batch")
filter.Text = "visible29"
filter:GetPropertyChangedSignal("Text"):Fire()
drain()
assert(#rows() == 100 and rows()[1].Text:find("visible2900", 1, true), "changing a filter midway discards obsolete work")
filter.Text = "[marker]"
filter:GetPropertyChangedSignal("Text"):Fire()
drain()
local command = named("Command")
local syntax = named("CommandSyntax")
command.Focused:Fire()
command.Text = "local value = 42"
command:GetPropertyChangedSignal("Text"):Fire()
assert(syntax.Visible and syntax.Text:find("<font", 1, true), "command highlights while focused")
command.Text = ""
command:GetPropertyChangedSignal("Text"):Fire()
assert(not syntax.Visible, "empty command shows its placeholder")

command.Text = "assert(true)"
command.FocusLost:Fire(true)
command.Text = "error('command reached')"
local executed, problem = pcall(named("Run").Activated.Fire, named("Run").Activated)
assert(not executed and tostring(problem):find("command reached", 1, true), "Run executes the entered command")
LogService.MessageOut:Fire("pending [marker]", Enum.MessageType.MessageWarning)
named("Clear").Activated:Fire()
drain()
assert(#rows() == 0 and output.CanvasPosition.Y == 0, "clear discards pending output too")
menu.items["Show Source"].OnClick()
local details = { Source = "Panel<Core>", Line = 12, Values = { Color = "<red>" } }
details.Self = details
LogService.MessageOut:Fire("data [marker]", Enum.MessageType.MessageWarning, details)
LogService.MessageOut:Fire("text [marker]", Enum.MessageType.MessageWarning)
drain()
assert(#rows() == 2 and rows()[1].Text:find("Panel&lt;Core&gt;:12", 1, true))
named("ExpandContext").Activated:Fire()
assert(rows()[1].Text:find("&lt;red&gt;", 1, true))
apps.PluginRuntime.OutputChanged:Fire("id", { Message = "plugin [marker]", Timestamp = 1, Level = "Warning", Line = 24 }, "Tool")
menu:Hide()
named("MessageContext").Activated:Fire()
assert(not menu.AlignRight and menu.items["All Contexts"].Checked and not menu.items.Warning)
menu.items["User Plugin"].OnClick()
drain()
assert(#rows() == 1 and rows()[1].Text:find("Tool:24", 1, true) and rows()[1].Text:find("User Plugin", 1, true))
apps.PluginRuntime.OutputChanged:Fire("id")
assert(#rows() == 0)
menu.items.Client.OnClick()
drain()
assert(#rows() == 2)
main.ActiveFocusOwner = window
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.K })
assert(#rows() == 0, "focused Output can clear with the pointer elsewhere")
window.GuiElems.Content.AbsoluteSize = vector(284, 140)
window.GuiElems.Content:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(not menu.Shown and not named("MessageContext").Visible)
named("MessageType").Activated:Fire()
assert(menu.items.Warning.Checked and menu.items.Client.Checked, "both filters survive the move to a narrow dock")
menu.items["All Messages"].OnClick()
assert(named("MessageType").Text == "Client")
menu.items["All Contexts"].OnClick()
window.GuiElems.Content.AbsoluteSize = vector(530, 310)
window.GuiElems.Content:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(named("MessageContext").Visible and named("MessageContext").Text == "All Contexts")
filter.Text = ""
filter:GetPropertyChangedSignal("Text"):Fire()
controlDown = false
drain()
for _, name in { "MessageType", "MessageContext", "Clear", "Options", "Run" } do
	local button = named(name)
	assert(button.BackgroundColor3 == theme.TextBox and button.BackgroundTransparency ~= 1)
	button.MouseEnter:Fire()
	assert(button.BackgroundColor3 == theme.ButtonHover)
	button.MouseLeave:Fire()
	assert(button.BackgroundColor3 == theme.TextBox, name .. " restores its filled background")
end
named("History").MouseEnter:Fire()
assert(named("History").BackgroundTransparency == 1, "history is an unboxed icon inside the command field")
named("History").MouseLeave:Fire()
assert(named("History").BackgroundTransparency == 1)
local function typeText(text)
	if focused ~= command then command:CaptureFocus() end
	command.Text = text
	command:GetPropertyChangedSignal("Text"):Fire()
end
local function press(key)
	input.InputBegan:Fire({ KeyCode = key, UserInputType = Enum.UserInputType.Keyboard })
end
local function enter()
	focused = nil
	command.FocusLost:Fire(true)
	drain()
end
local function submit(text)
	typeText(text)
	enter()
	local log = rows()
	return if #log > 0 then log[#log].Text else ""
end
local popup = named("CommandSuggestions")
local field = named("CommandField")
field.AbsoluteSize = vector(471, 22)
typeText("/s")
local choice = named("CommandChoice")
assert(popup.Visible and choice.Text == "/search <query>" and choice.BackgroundTransparency == 0)
assert(popup.Position == field.Position and popup.Size.X == 400 and popup.Size.Y == 68, "three rows and a pixel border, no hint strip")
assert(named("Description").Visible and not named("EmptyHistory").Visible)
assert(not syntax.Visible and command.TextTransparency == 0)
press(Enum.KeyCode.Down)
assert(choice.BackgroundTransparency == 1, "only one row can be highlighted")
local function completeTab(expected: string, payload: string, nativeFirst: boolean): ()
	tabDown = true
	if nativeFirst then typeText(command.Text .. payload) end
	press(Enum.KeyCode.Tab)
	tabDown = false
	input.InputEnded:Fire({ KeyCode = Enum.KeyCode.Tab, UserInputType = Enum.UserInputType.Keyboard })
	assert(command.Text == expected, "Tab accepts the highlighted suggestion")
	drain()
	typeText(command.Text .. payload)
	assert(command.Text == expected, "native Tab must not indent the completed command")
	assert(command.CursorPosition == #expected + 1 and command.SelectionStart == -1)
end
completeTab("/select ", "\t", false)
assert(not popup.Visible and #rows() == 0)
typeText("/s")
press(Enum.KeyCode.Down)
completeTab("/select ", "    ", true)
typeText("/op")
completeTab("/open ", "\t", true)
assert(popup.Visible, "Tab preserves the next set of suggestions")
completeTab("/open " .. choice.Text, "    ", false)
assert(not popup.Visible and #rows() == 0)
typeText("/selection")
completeTab("/selection", "\t", false)
press(Enum.KeyCode.Tab)
typeText("/selection\t")
assert(command.Text == "/selection\t", "a second Tab with no suggestion is a new edit")
typeText("local x = 1")
press(Enum.KeyCode.Tab)
typeText("local x = 1\t")
assert(command.Text == "local x = 1\t", "normal Tab input is preserved without suggestions")
assert(submit("/select workspace.Test Map"):find("Selected Workspace.Test Map", 1, true))
assert(explorer.Selection.List[1].Obj == map and panel.Shown)
assert(submit("/children"):find("Spawn.1  (SpawnLocation)", 1, true))
assert(submit("/selection"):find("Workspace.Test Map  (Model)", 1, true))
assert(submit("/search is:BasePart Name Here"):find("Searching Explorer", 1, true))
assert(explorer.Query == "is:BasePart Name Here", "search preserves argument case and spaces")
assert(submit("/select /Workspace/Test Map/Spawn.1"):find("Selected", 1, true))
assert(explorer.Query == "" and explorer.Selection.List[1].Obj == spawn)
assert(submit("/parent"):find("Selected Workspace.Test Map", 1, true))
assert(submit("/select game.Workspace.Missing"):find("Couldn't find", 1, true))
assert(explorer.Selection.List[1].Obj == map, "an invalid path leaves selection intact")
assert(submit("/notreal"):find("Unknown command", 1, true))
assert(submit("/HELP select"):find("/select &lt;path&gt;", 1, true))
typeText("/open sc")
choice.Activated:Fire()
assert(command.Text == "/open Script Editor" and not apps.ScriptViewer.Window.Focused, "a click only completes text")
enter()
assert(apps.ScriptViewer.Window.Focused)
typeText("draft")
press(Enum.KeyCode.Up)
assert(command.Text == "/open Script Editor" and not popup.Visible)
press(Enum.KeyCode.Down)
assert(command.Text == "draft", "the unfinished line survives history navigation")
named("History").Activated:Fire()
assert(choice.Text == "/open Script Editor" and not named("Description").Visible)
press(Enum.KeyCode.Down)
local before = #rows()
enter()
assert(#rows() == before and command.Text == "/HELP select" and not popup.Visible, "recall does not run a command")
named("History").Activated:Fire()
completeTab("/open Script Editor", "    ", true)
assert(#rows() == before and not popup.Visible, "Tab recalls history without running it")
do
	local available = { "3D Viewer", "Asset Manager", "Data Inspector", "Dex MCP", "Explorer", "Find in Place", "Input Macros",
		"Properties", "Reconstructor", "Save Instance", "Script Editor", "Terminal" }
	local api = apps.TerminalCommands.new(function() end, function() end)
	local suggestions = api.Suggest("/open ")
	assert(#suggestions == #available and api.Run("/open") == "Dex panels\n  " .. table.concat(available, "\n  "))
	for i, title in available do
		assert(suggestions[i].Insert == "/open " .. title)
	end
	assert(not pcall(api.Run, "/open Spy") and not pcall(api.Run, "/open Transform Tools"))
	for _, name in { "AssetManager", "AIBridge", "DataInspector", "Reconstructor", "InputMacros" } do
		local app = {}
		function app.Open()
			app.Window = app.Window or newPanel()
			app.Window:Show()
		end
		function app.Hide() app.Window:Hide() end
		apps[name] = app
	end
	function apps.ScriptViewer.OpenFindAll()
		apps.ScriptViewer.FindInPlaceWindow = newPanel()
		apps.ScriptViewer.FindInPlaceWindow:Show()
	end
	for _, title in available do
		assert(api.Run("/open " .. string.lower(title)) == "Opened " .. title)
	end
	assert(apps.ScriptViewer.FindInPlaceWindow.Focused and apps.InputMacros.Window.Focused)
	assert(apps.DataInspector.Window.Focused)
	assert(apps.AssetManager.Window.Focused and apps.AIBridge.Window.Focused and apps.Reconstructor.Window.Focused)
	local opens = 0
	local extra = newPanel()
	main.CreateApp({ Name = "New Panel", OpenWindow = function()
		opens += 1
		extra:Show()
		return extra
	end })
	typeText("/open nE")
	assert(popup.Visible and choice.Text == "New Panel" and opens == 0)
	completeTab("/open New Panel", "\t", false)
	assert(opens == 0)
	enter()
	assert(opens == 1 and extra.Focused)
	extra.Focused = false
	api.Run("/open new panel")
	assert(opens == 1 and extra.Focused and extra.Shown, "reopening a panel only restores and focuses it")
	main.MenuApps["New Panel"].Disable()
	assert(not extra.Shown)
	api.Run("/open new panel")
	assert(opens == 2 and #extra.OnDeactivate.listeners == 1)
	main.MenuApps["New Panel"] = nil
	assert(#api.Suggest("/open new") == 0 and not pcall(api.Run, "/open new panel"))
	print("PASS: Terminal discovers launcher panels on demand and shares their open, focus and close behavior")
end
do
	typeText("/example-")
	assert(not popup.Visible)
	local remove = apps.TerminalCommands.RegisterPlugin({
		Name = "example-cmd", Description = "Echo the argument", Arguments = "<message>", Active = true,
		Run = function(argument) return "Echo " .. argument end,
	})
	apps.PluginRuntime.ExtensionsChanged:Fire("Command", "example-cmd")
	assert(popup.Visible and choice.Text == "/example-cmd <message>" and not named("Description").Visible)
	completeTab("/example-cmd ", "\t", false)
	assert(submit("/example-cmd Moon Base"):find("Echo Moon Base", 1, true))
	typeText("/help example-")
	assert(popup.Visible and choice.Text == "/example-cmd <message>")
	remove()
	apps.PluginRuntime.ExtensionsChanged:Fire("Command", "example-cmd")
	assert(not popup.Visible and submit("/example-cmd"):find("Unknown command", 1, true))
	print("PASS: plugin commands refresh live Terminal suggestions, complete with Tab and disappear from help")
end
typeText("/")
window.GuiElems.Content.AbsoluteSize = vector(284, 140)
field.AbsoluteSize = vector(225, 22)
window.GuiElems.Content:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(popup.Visible and popup.Size.Y <= 74 and popup.Size.X == 225 and not named("Description").Visible,
	"suggestions fit short docks")
press(Enum.KeyCode.Escape)
assert(not popup.Visible)
typeText("/ch")
window.OnMinimize:Fire()
assert(not popup.Visible)
input.TouchEnabled = true
typeText("local x = 1")
assert(not syntax.Visible and command.TextTransparency == 0, "native touch editing stays visible")
input.TouchEnabled = false
typeText("/clearhistory")
named("Run").Activated:Fire()
drain()
named("History").Activated:Fire()
assert(named("EmptyHistory").Visible and popup.Size.Y == 24)
assert(submit("/clear") == "" and #rows() == 0)
for i = 1, 60 do instance(map, "item" .. i, "Part") end
assert(submit("/children game.Workspace.Test Map"):find("and 11 more", 1, true), "long listings are bounded")
for i = 1, 55 do submit("/invalid" .. i) end
typeText("draft")
for _ = 1, 60 do press(Enum.KeyCode.Up) end
assert(command.Text == "/invalid6", "only the 50 most recent commands survive")
named("Clear").Activated:Fire()
print("PASS: Terminal commands, history, input, hover, search, selection and dock resizing")
visible = false
LogService.MessageOut:Fire("pending at close", Enum.MessageType.MessageWarning)
main.Alive = false
for _, connection in ipairs(main.connections) do
	connection:Disconnect()
end
for _, cleanup in ipairs(main.cleanups) do
	cleanup()
end
drain()
LogService.MessageOut:Fire("after shutdown", Enum.MessageType.MessageWarning)
assert(#rows() == 0 and #tasks == 0 and menu.destroyed and not LogService.MessageOut.listeners[1][1].connected)
print("PASS: Terminal backlog, batching, literal filters, options, command execution, clear and teardown")
