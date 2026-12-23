--!strict

local function CreateModule(apps: any): any
	local rows = {}
	local function Item(item: any, depth: number, tab: any): any
		local row: any = {
			item.Name, item.Kind, item.Value, Key = item.Id, Item = item, Icon = item.Icon or item.Kind, Depth = depth, Tree = true,
		}
		if #item.Children > 0 then row.Expanded = tab.Expanded[item.Id] == true end
		return row
	end
	local function Children(parent: any, tab: any, output: any, append: (any) -> (), checkpoint: () -> boolean): boolean
		for _, child in parent.Children do
			append(child)
			if #output % 256 == 0 and not checkpoint() then return false end
			if tab.Expanded[child.Id] and not Children(child, tab, output, append, checkpoint) then return false end
		end
		return true
	end
	local function Depth(item: any, parent: any): number
		local depth, current = 0, item.Parent
		while current and current ~= parent do
			depth += 1
			current = current.Parent
		end
		return depth
	end
	local function Collapsed(root: any, tab: any, browse: boolean): boolean
		local collapsed = tab.Collapsed[root.Id]
		if collapsed ~= nil then return collapsed end
		return browse and root.Game == true and #root.Children > 64 and not tab.Scope
	end
	function rows.SourceSearch(tab: any): boolean
		return tab.Mode == "Search" and (tab.Filter == "Constants" or tab.Filter == "Upvalues" or tab.Signature ~= nil)
	end
	function rows.Search(index: any, tab: any, checkpoint: () -> boolean): any
		local output = {}
		local result: any = { Items = output, Count = 0, Groups = 0 }
		local query = tab.Query:lower()
		local threads = tab.Mode == "Threads"
		local browse = not threads and query == "" and tab.Filter == "All" and not tab.Signature
		local function Append(item: any): ()
			table.insert(output, item)
			if item.Id == tab.Selected then result.Selected = item end
			if not result.Completion and query ~= "" and #item.Name > #query
				and item.Name:sub(1, #query):lower() == query then result.Completion = item.Name end
		end
		function result.Format(item: any): any
			if threads then
				return {
					item.Name, item.Root.Name, item.State, State = item.State,
					Key = item.Id, Item = item, Icon = "Thread",
				}
			end
			if item == item.Root then
				local group = Item(item, 0, tab)
				group.Expanded = not Collapsed(item, tab, browse)
				return group
			end
			if browse then return Item(item, Depth(item, nil), tab) end
			local row = Item(item, 1, tab)
			row.Expanded = nil
			if item.Parent ~= item.Root then row[1] = item.Path:sub(#item.Root.Name + 2) end
			return row
		end
		if browse then
			for i, root in index.Roots do
				if (i % 256 == 0 or #output % 256 == 255) and not checkpoint() then return nil end
				if tab.Scope and tab.Scope ~= root.Id then continue end
				Append(root)
				if not Collapsed(root, tab, true) and not Children(root, tab, output, Append, checkpoint) then return nil end
				result.Count += 1
			end
			result.Groups = result.Count
			return result
		end
		local groups = {}
		local candidates = if threads then index.Threads elseif rows.SourceSearch(tab) then index.Functions else index.All
		for i, item in candidates do
			if (threads and query ~= "" or i % 256 == 0) and not checkpoint() then return nil end
			if threads and query ~= "" then apps.InspectorGame.ResolveThreadOwner(item) end
			local root = item.Root
			if tab.Scope and tab.Scope ~= root.Id then continue end
			local match, hitLine = apps.InspectorData.Match(item, query, tab.Filter, tab.Signature)
			if not match then continue end
			if hitLine then item.Line = hitLine end
			result.Count += 1
			if threads then
				Append(item)
				continue
			end
			if not groups[root] then
				Append(root)
				groups[root] = true
				result.Groups += 1
			end
			if item ~= root and not tab.Collapsed[root.Id] then Append(item) end
		end
		return result
	end
	function rows.Table(entry: any, tab: any, checkpoint: () -> boolean): (any, any)
		local function Format(item: any): any
			return Item(item, Depth(item, entry), tab)
		end
		if not next(tab.Expanded) then return entry.Children, Format end
		local output = {}
		local function Append(child: any): ()
			table.insert(output, child)
		end
		if not Children(entry, tab, output, Append, checkpoint) then return nil, nil end
		return output, Format
	end
	function rows.Instance(entry: any, tab: any): (any, any)
		local output = {}
		local children = entry.Root.Children
		for i = entry.First, #children do
			local item = children[i]
			if item.Object ~= entry.Object then break end
			table.insert(output, item)
		end
		local function Format(item: any): any
			local row = Item(item, 0, tab)
			row[1] = if item.Attribute == "Value" then "Value (attribute)" else item.Attribute or "Value"
			return row
		end
		return output, Format
	end
	function rows.References(entry: any): any
		local output = {}
		for i, ref in entry.References do
			table.insert(output, {
				ref.Name, ref.Location, Item = ref.Owner, Icon = ref.Owner.Kind, Key = i, Reference = ref,
			})
		end
		return output
	end
	function rows.Source(entry: any): any
		local line = if entry.DecompiledSource then 1 else entry.Line or 1
		local source = entry.DecompiledSource or entry.Root.Source
		local start = 1
		for _ = 2, line do
			local pos = source:find("\n", start, true)
			if not pos then return {} end
			start = pos + 1
		end
		local parts = {}
		local total = 0
		for _ = line, math.min(if entry.DecompiledSource then 400 else entry.Last or line, line + 399) do
			if start > #source then break end
			local pos = source:find("\n", start, true) or (#source + 1)
			local text = source:sub(start, pos - 1):gsub("\t", "    ")
			total += #text
			if total > 32768 then break end
			table.insert(parts, text)
			start = pos + 1
		end
		local rich = apps.Terminal and apps.Terminal.HighlightSource
		if rich then parts = string.split(rich(table.concat(parts, "\n")), "\n") end
		local output = {}
		for i, text in parts do
			output[i] = { tostring(line + i - 1), text, Item = entry, Code = true,
				Rich = rich ~= nil, Line = line + i - 1, Current = i == 1 }
		end
		return output
	end
	local function DetailRow(name: string, value: any, target: any?, line: number?): any
		local check = if target and target.Kind == "Boolean" then value == "true" else nil
		return { name, tostring(value), Field = true, Item = target, Line = line, Checked = check }
	end
	local function FormatDetail(row: any): any
		if row.Field or row.Section then return row end
		return DetailRow(row.Name, if row.Value == "" then row.Kind else row.Value, row)
	end
	function rows.Details(item: any, tab: any): (any, any)
		local output = {}
		if not item then return output, nil end
		local function Section(name: string, count: number?, closed: boolean?): boolean
			local key = item.Id .. ":" .. name
			local expanded = tab.Sections[key]
			if expanded == nil then expanded = not closed end
			local title = if count then name .. " (" .. count .. ")" else name
			table.insert(output, { title, Section = true, Key = key, Expanded = expanded })
			return expanded
		end
		local function Field(name: string, value: any, target: any?, line: number?): ()
			table.insert(output, DetailRow(name, value, target, line))
		end
		if Section("General") then
			Field("Name", item.Name)
			Field("Type", item.Kind)
			if item.Root.Runtime then Field("Data", "Runtime") end
			if item.Runtime then Field("Status", item.Runtime) end
			if item.Root.Runtime and item.Root.Location then Field("Path", item.Root.Location) end
			if item.ScriptPath then Field("Path", item.ScriptPath) end
			if item.FunctionEnvironment then
				Field("Environment", item.FunctionEnvironment.Path, item.FunctionEnvironment)
			elseif item.Function then
				for _, child in item.Root.Children do
					if child.Name == "Environment" then Field("Script environment", child.Path, child) break end
				end
			end
			if item.ThreadEnvironment then
				Field("Thread environment", item.ThreadEnvironment.Path, item.ThreadEnvironment)
			end
			if item.State then Field("State", item.State) end
			if item.DecompiledSource then Field("Code", "Decompiled preview") end
			if item.Suffix then
				Field("Instance", item.Location)
				Field(if item.Attribute then "Attribute" else "Property", item.Attribute or "Value")
			elseif item.Root.Source then
				Field("Script", item.Root.Name, item.Root)
				Field("Data", "Source")
				if item.Root.Location then Field("Path", item.Root.Location) end
			else
				Field("Source", item.Root.Name, item.Root)
			end
			if item.File then Field("File", item.File) end
			if item.Line then Field("Line", item.Line, item, item.Line) end
			if item.Parent and item.Parent ~= item.Root then Field("Parent", item.Parent.Name, item.Parent) end
			if item.Target then Field("Reference", item.Target.Path, item.Target)
			elseif item.Kind == "Table" then Field("Entries", #item.Children)
			elseif item.Value ~= nil and item.Value ~= "" and not item.State then
				Field(if item.Root.Source then "Initial value" else "Value", item.Value)
			elseif item.Game and item == item.Root then
				Field("Entries", #item.Children)
			end
			if item.Warning then Field("Syntax error", item.Warning) end
		end
		if #item.Children > 0 and not item.Game and Section("Fields", #item.Children, item.Kind ~= "Table" or #item.Children > 64) then
			table.move(item.Children, 1, #item.Children, #output + 1, output)
		end
		if item.Frames and Section("Call Stack", #item.Frames) then
			for _, frame in item.Frames do Field(frame.Name, frame.Location) end
		end
		if item.Upvalues and Section("Upvalues", #item.Upvalues) then
			for _, upvalue in item.Upvalues do
				Field(upvalue.Name, if upvalue.Value == "" then upvalue.Kind else upvalue.Value,
					if upvalue.Id then upvalue else upvalue.Target)
			end
		end
		if item.Constants and Section("Constants", #item.Constants, tab.Mode == "Search" and tab.Filter ~= "Constants") then
			for i, constant in item.Constants do Field(tostring(i), constant) end
		end
		if item.Environment and Section("Environment", #item.Environment, true) then
			for i, name in item.Environment do Field(tostring(i), name) end
		end
		if item.Metatable then Field("Metatable", item.Metatable) end
		if not item.Game and Section("References", #item.References, true) then
			for _, ref in item.References do Field(ref.Name, ref.Location, ref.Owner, ref.Line) end
		end
		return output, FormatDetail
	end

	return table.freeze(rows)
end

return table.freeze({ Main = CreateModule })
