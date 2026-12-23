--!strict

------------------------------ Types ------------------------------

type Controls = { Clear: () -> (), ClearHistory: () -> () }
type Command = {
	Name: string,
	Arguments: string?,
	Description: string,
	Run: (string, Controls) -> string?,
	Active: boolean?,
}
type Choice = { Text: string, Detail: string, Insert: string }

------------------------------ Helpers ------------------------------

local ListLimit = 50

local function Usage(command: Command): string
	return "/" .. command.Name .. (if command.Arguments then " " .. command.Arguments else "")
end

local function Resolve(path: string): Instance
	local separator = if string.sub(path, 1, 1) == "/" then "/" else "."
	local parts = string.split(if separator == "/" then string.sub(path, 2) else path, separator)
	local current: Instance = game
	for i, part in parts do
		if i == 1 and separator == "." then
			if part == "game" then continue end
			if part == "workspace" then
				current = workspace
				continue
			end
		end
		if part == "" then error("Expected an instance name in the path.", 0) end
		local child = current:FindFirstChild(part)
		if not child then error(`Couldn't find "{part}" in {current:GetFullName()}.`, 0) end
		current = child
	end
	return current
end

local function List(header: string, count: number, describe: (number) -> string): string
	local lines = { header }
	for i = 1, math.min(count, ListLimit) do
		table.insert(lines, "  " .. describe(i))
	end
	if count > ListLimit then table.insert(lines, `  … and {count - ListLimit} more`) end
	return table.concat(lines, "\n")
end

------------------------------ Module ------------------------------

local function CreateModule(apps: any): any
	local commands: { Command } = {}
	local byName: { [string]: Command } = {}

	local function Register(command: Command): ()
		assert(not byName[command.Name], `/{command.Name} is already registered.`)
		byName[command.Name] = command
		table.insert(commands, command)
	end

	local function RegisterPlugin(command: Command): () -> ()
		Register(command)
		return function(): ()
			if byName[command.Name] ~= command then return end
			byName[command.Name] = nil
			table.remove(commands, assert(table.find(commands, command)))
		end
	end

	local function Find(name: string): Command?
		local command = byName[name]
		return if command and command.Active ~= false then command else nil
	end

	do
		local explorer = apps.Explorer

		local function Selected(): Instance
			local selection = explorer.Selection.List
			if #selection ~= 1 then error("Select one instance in Explorer first.", 0) end
			return selection[1].Obj
		end

		local function Select(object: Instance): string
			if object == game then error("Choose an instance below game.", 0) end
			local node = explorer.GetNodes()[object]
			if explorer.Query and explorer.Query ~= "" then
				local visible = node and (if explorer.SearchView then explorer.SearchView:Contains(node)
					else explorer.SearchExpanded[node] ~= nil)
				if not visible then explorer.ClearSearch() end
			end
			if not explorer.SelectObject(object) then error("That instance is unavailable in Explorer.", 0) end
			explorer.Window:Show()
			return `Selected {object:GetFullName()}`
		end

		Register({
			Name = "help", Arguments = "[command]", Description = "List commands or explain one",
			Run = function(argument: string): string
				if argument ~= "" then
					local command = Find((string.gsub(string.lower(argument), "^/", "")))
					if not command then error(`Unknown command "{argument}". Try /help.`, 0) end
					return Usage(command) .. "  " .. command.Description
				end
				local lines = { "Terminal commands" }
				for _, command in commands do
					if command.Active ~= false then table.insert(lines, Usage(command) .. "  " .. command.Description) end
				end
				return table.concat(lines, "\n")
			end,
		})
		Register({
			Name = "children", Arguments = "[path]", Description = "List children of a path or selection",
			Run = function(path: string): string
				local object = if path == "" then Selected() else Resolve(path)
				local children = object:GetChildren()
				local noun = if #children == 1 then "child" else "children"
				return List(`{#children} {noun} of {object:GetFullName()}`, #children, function(i: number): string
					local child = children[i]
					return `{child.Name}  ({child.ClassName})`
				end)
			end,
		})
		Register({
			Name = "clear", Description = "Clear terminal output",
			Run = function(_: string, controls: Controls): string?
				controls.Clear()
				return nil
			end,
		})
		Register({
			Name = "clearhistory", Description = "Forget this session's command history",
			Run = function(_: string, controls: Controls): string
				controls.ClearHistory()
				return "Command history cleared."
			end,
		})
		Register({
			Name = "open", Arguments = "[panel]", Description = "List panels or open one by name",
			Run = function(name: string): string
				local target = string.lower(name)
				local panels = apps.Launcher.GetPanels()
				for title, open in panels do
					if string.lower(title) == target then
						open()
						return `Opened {title}`
					end
				end
				if name ~= "" then error(`Unknown panel "{name}". Try /open to list panels.`, 0) end
				local names = {}
				for title in panels do table.insert(names, title) end
				table.sort(names)
				return "Dex panels\n  " .. table.concat(names, "\n  ")
			end,
		})
		Register({
			Name = "parent", Description = "Select the parent in Explorer",
			Run = function(): string
				local parent = Selected().Parent
				if not parent or parent == game then error("No parent to select.", 0) end
				return Select(parent)
			end,
		})
		Register({
			Name = "search", Arguments = "<query>", Description = "Search in Explorer",
			Run = function(query: string): string
				explorer.Window:Show()
				if query == "" then
					explorer.ClearSearch()
					return "Explorer search cleared."
				end
				explorer.GuiElems.SearchBar.Text = query
				explorer.SearchRevision += 1
				if not explorer.DoSearch(query) then return "Search interrupted." end
				if explorer.SearchError then error(explorer.SearchError, 0) end
				return `Searching Explorer for {query}`
			end,
		})
		Register({
			Name = "select", Arguments = "<path>", Description = "Select an instance in Explorer",
			Run = function(path: string): string
				if path == "" then error("Specify a path, for example /select Workspace.Map", 0) end
				return Select(Resolve(path))
			end,
		})
		Register({
			Name = "selection", Description = "List the current selection",
			Run = function(): string
				local selection = explorer.Selection.List
				if #selection == 0 then return "Nothing selected." end
				return List(`{#selection} selected`, #selection, function(i: number): string
					local object = selection[i].Obj
					return `{object:GetFullName()}  ({object.ClassName})`
				end)
			end,
		})
	end

	local function New(clearOutput: () -> (), clearHistory: () -> ()): any
		local controls = { Clear = clearOutput, ClearHistory = clearHistory }
		local function Suggest(text: string): { Choice }
			local choices = {}
			local prefix, space, argument = string.match(string.lower(text), "^%s*/([%w_%-]*)(%s*)(.*)$")
			if not prefix then return choices end
			if space ~= "" and prefix == "open" then
				for title in apps.Launcher.GetPanels() do
					if string.find(string.lower(title), argument, 1, true) == 1 then
						table.insert(choices, { Text = title, Detail = "Open panel", Insert = "/open " .. title })
					end
				end
				table.sort(choices, function(a: Choice, b: Choice): boolean return a.Text < b.Text end)
				return choices
			end
			local help = space ~= "" and prefix == "help"
			if not help and (space ~= "" or argument ~= "") then return choices end
			local start = if help then string.gsub(argument, "^/", "") else prefix
			for _, command in commands do
				if command.Active == false or string.find(command.Name, start, 1, true) ~= 1 then continue end
				table.insert(choices, {
					Text = Usage(command), Detail = command.Description,
					Insert = if help then "/help " .. command.Name
						else "/" .. command.Name .. (if command.Arguments then " " else ""),
				})
			end
			return choices
		end

		local function Run(text: string): string?
			local name, argument = string.match(text, "^%s*/(%S*)%s*(.-)%s*$")
			local command = Find(if name == "" then "help" else string.lower(name))
			if not command then error(`Unknown command "/{name}". Try /help.`, 0) end
			if not command.Arguments and argument ~= "" then error(`Usage: /{name}`, 0) end
			return command.Run(argument, controls)
		end

		return table.freeze({ Run = Run, Suggest = Suggest })
	end

	return table.freeze({ new = New, RegisterPlugin = RegisterPlugin })
end

return table.freeze({ Main = CreateModule })
