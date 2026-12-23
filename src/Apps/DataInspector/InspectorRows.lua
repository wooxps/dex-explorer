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
	local function Children(output: any, parent: any, depth: number, tab: any): ()
		for _, child in parent.Children do
			local row = Item(child, depth, tab)
			table.insert(output, row)
			if row.Expanded then Children(output, child, depth + 1, tab) end
		end
	end
	function rows.SourceSearch(tab: any): boolean
		return tab.Mode == "Search" and (tab.Filter == "Constants" or tab.Filter == "Upvalues" or tab.Signature ~= nil)
	end
	function rows.Search(index: any, tab: any): (any, number, number)
		local output, groups, count = {}, {}, 0
		local query = tab.Query:lower()
		if tab.Mode == "Threads" then
			for _, item in index.Threads do
				if apps.InspectorData.Match(item, query, tab.Filter) then
					table.insert(output, {
						item.Name, item.Root.Name, item.State, State = item.State,
						Key = item.Id, Item = item, Icon = "Thread",
					})
				end
			end
			return output, #output, 0
		end
		if query == "" and tab.Filter == "All" and not tab.Signature then
			for _, root in index.Roots do
				if tab.Scope and tab.Scope ~= root.Id then continue end
				local row = Item(root, 0, tab)
				local collapsed = tab.Collapsed[root.Id]
				if collapsed == nil then collapsed = root.Game and #root.Children > 64 and not tab.Scope end
				row[2], row.Expanded = root.Kind, not collapsed
				table.insert(output, row)
				if row.Expanded then Children(output, root, 1, tab) end
				count += 1
			end
			return output, count, count
		end
		local groupCount = 0
		local candidates = if rows.SourceSearch(tab) then index.Functions else index.All
		for _, item in candidates do
			local root = item.Root
			if tab.Scope and tab.Scope ~= root.Id then continue end
			local match, hitLine = apps.InspectorData.Match(item, query, tab.Filter, tab.Signature)
			if not match then continue end
			if hitLine then item.Line = hitLine end
			count += 1
			if not groups[root] then
				local group = Item(root, 0, tab)
				group.Expanded = not tab.Collapsed[root.Id]
				table.insert(output, group)
				groups[root] = group
				groupCount += 1
			end
			if groups[root].Expanded then
				local row = Item(item, 1, tab)
				row.Expanded = nil
				if item.Parent ~= root then row[1] = item.Path:sub(#root.Name + 2) end
				table.insert(output, row)
			end
		end
		return output, count, groupCount
	end
	function rows.Table(entry: any, tab: any): any
		local output = {}
		Children(output, entry, 0, tab)
		return output
	end
	function rows.Instance(entry: any, tab: any): any
		local output = {}
		for _, item in entry.Root.Children do
			if item.Object ~= entry.Object then continue end
			local row = Item(item, 0, tab)
			row[1] = if item.Attribute == "Value" then "Value (attribute)" else item.Attribute or "Value"
			table.insert(output, row)
		end
		return output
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
		local line = entry.Line or 1
		local source = entry.Root.Source
		local start = 1
		for _ = 2, line do
			local pos = source:find("\n", start, true)
			if not pos then return {} end
			start = pos + 1
		end
		local parts = {}
		local total = 0
		for _ = line, math.min(entry.Last or line, line + 399) do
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
	function rows.Details(item: any, tab: any): any
		local output = {}
		if not item then return output end
		local function Section(name: string, count: number?, closed: boolean?): boolean
			local key = item.Id .. ":" .. name
			local expanded = tab.Sections[key]
			if expanded == nil then expanded = not closed end
			local title = if count then name .. " (" .. count .. ")" else name
			table.insert(output, { title, Section = true, Key = key, Expanded = expanded })
			return expanded
		end
		local function Field(name: string, value: any, target: any?, line: number?): ()
			local check = if target and target.Kind == "Boolean" then value == "true" else nil
			table.insert(output, { name, tostring(value), Field = true, Item = target, Line = line, Checked = check })
		end
		if Section("General") then
			Field("Name", item.Name)
			Field("Type", item.Kind)
			if item.State then Field("State", item.State) end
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
			for _, child in item.Children do
				Field(child.Name, if child.Value == "" then child.Kind else child.Value, child)
			end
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
		return output
	end

	return table.freeze(rows)
end

return table.freeze({ Main = CreateModule })
