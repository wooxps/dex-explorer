--!strict

------------------------------ Constants ------------------------------

local MaxItems = 12000
local MaxDocument = 524288
local MaxSource = 2097152
local LiteralTypes = {
	ExprConstantString = "String", ExprConstantNumber = "Number", ExprConstantInteger = "Number",
	ExprConstantBool = "Boolean", ExprConstantNil = "Nil", ExprTable = "Table", ExprFunction = "Function",
}

------------------------------ Helpers ------------------------------

local function Text(value: any): string
	local kind = typeof(value)
	if kind == "Instance" then return value.Name end
	if kind == "number" or kind == "boolean" or kind == "nil" then return tostring(value) end
	if kind == "Vector3" or kind == "Vector2" or kind == "CFrame" or kind == "Color3" or kind == "EnumItem"
		or kind == "UDim" or kind == "UDim2" then return tostring(value) end
	if kind ~= "string" then return kind end
	local text = value:sub(1, 256):gsub("[%c]", " ")
	if not utf8.len(text) then return "<binary>" end
	return if #value > 256 then text .. "…" else text
end

local function Path(parent: any, name: string): string
	if name:match("^[%a_][%w_]*$") then return parent.Path .. "." .. name end
	if name:match("^%d+$") then return parent.Path .. "[" .. name .. "]" end
	return parent.Path .. "[" .. string.format("%q", name) .. "]"
end

local function Add(index: any, parent: any, name: string, kind: string, value: string, line: number?): any
	local path = Path(parent, name)
	local id = parent.Root.Id .. "/" .. path
	local count = (index.Counts[id] or 0) + 1
	index.Counts[id] = count
	if count > 1 then id ..= "#" .. count end
	local entry = {
		Id = id, Root = parent.Root, Parent = parent, Path = path, Name = name, Kind = kind,
		Value = value, Line = line, Children = {}, References = {},
	}
	index.ById[id] = entry
	table.insert(parent.Children, entry)
	table.insert(index.All, entry)
	return entry
end

local function Root(index: any, input: any): any
	local root: any = {
		Name = input.Name, Kind = input.Kind or "Script", Id = input.Id, Path = input.Name,
		Source = input.Source, Document = input.Document, Object = input.Object, Children = {}, References = {},
	}
	root.Root = root
	index.ById[root.Id] = root
	table.insert(index.Roots, root)
	return root
end

local function Reference(item: any, owner: any, line: number?, label: string?): ()
	if not item then return end
	table.insert(item.References, {
		Owner = owner, Line = line, Name = label or owner.Name,
		Location = if line then owner.Root.Name .. ":" .. line else owner.Path,
	})
end

local function DescribeTable(item: any): ()
	local count = #item.Children
	item.Value = if count == 1 then "1 entry" else tostring(count) .. " entries"
end

local function AddUnique(items: any, seen: any, key: any, item: any): ()
	if not seen[key] then
		seen[key] = true
		table.insert(items, item)
	end
end

------------------------------ Documents ------------------------------

local function Document(index: any, parser: any, input: any, checkpoint: () -> boolean): boolean
	local record = parser.Parse(input.Source, checkpoint)
	if not record then return false end
	local root = Root(index, input)
	if not record.Diagnostics.Passed then root.Warning = record.Diagnostics.Message end
	local owners, expressions, locals, globals, fields = {}, {}, {}, {}, {}
	local references, aliases, functions, tablesByNode = {}, {}, {}, {}
	local source = input.Source
	local function Slice(node: any): string
		local loc = node.location
		local start = record.Starts[loc.begin.x + 1] + loc.begin.y
		local last = record.Starts[loc.end_.x + 1] + loc.end_.y - 1
		return Text(source:sub(start, math.min(last, start + 256)))
	end
	local function Declare(parent: any, name: string, expr: any, line: number): any
		if #index.All >= index.Limit then index.Limited = true return nil end
		local kind = if expr then LiteralTypes[expr.kind] or "Expression" else "Nil"
		local value = if not expr then "nil" elseif kind == "Table" or kind == "Function" then ""
			elseif kind == "String" then Text(expr.value) else Slice(expr)
		local entry = Add(index, parent, name, kind, value, line)
		if expr then
			if kind == "String" then entry.Copy = expr.value end
			expressions[expr] = entry
			if expr.kind == "ExprLocal" then aliases[entry] = expr["local"] end
			if kind == "Table" then tablesByNode[expr] = entry end
		end
		return entry
	end
	local function DescribeFunction(node: any, entry: any): ()
		entry.Last = node.location.end_.x + 1
		entry.Constants, entry.Upvalues, entry.Environment = {}, {}, {}
		functions[entry] = { Constants = {}, Upvalues = {}, Environment = {} }
	end
	for i, node, parent in parser.Nodes(record, checkpoint) do
		if i % 128 == 0 and not checkpoint() then return false end
		if #index.All >= index.Limit or i > 100000 then index.Limited = true break end
		local kind = node.kind
		local owner = owners[parent] or root
		local line = node.location and node.location.begin.x + 1
		if kind == "StatLocal" then
			for j, variable in node.vars do
				locals[variable] = Declare(owner, variable.name, node.values[j], variable.location.begin.x + 1)
			end
		elseif kind == "StatLocalFunction" and node.name then
			locals[node.name] = Declare(owner, node.name.name, node.func, line)
		elseif kind == "StatFunction" then
			local base = node.name.kind == "ExprIndexName" and node.name.expr
			local receiver = base and base.kind == "ExprLocal" and locals[base["local"]]
			if receiver and fields[receiver] then
				fields[receiver][node.name.index] = Declare(receiver, node.name.index, node.func, line)
				if node.func.self then locals[node.func.self] = receiver end
			else
				local entry = Declare(owner, Slice(node.name), node.func, line)
				if node.name.kind == "ExprGlobal" then globals[node.name.name] = entry end
			end
		elseif kind == "ExprFunction" then
			owner = expressions[node] or Declare(owner, node.debugname or ("Function at line " .. line), node, line)
			if not owner then break end
			DescribeFunction(node, owner)
			for _, arg in node.args do
				locals[arg] = { Name = arg.name, Kind = "Parameter", Value = "Parameter", Line = line, References = {} }
			end
		elseif kind == "ExprTable" then
			local entry = expressions[node] or Declare(owner, "Table at line " .. line, node, line)
			if not entry then break end
			fields[entry] = {}
			local n = 0
			for j, field in node.items do
				if j % 128 == 0 and not checkpoint() then return false end
				if not field.key then n += 1 end
				local key = if not field.key then tostring(n) elseif field.key.kind == "ExprConstantString"
					then Text(field.key.value) else Slice(field.key)
				local child = Declare(entry, key, field.value, field.value.location.begin.x + 1)
				if not child then break end
				fields[entry][key] = child
			end
		elseif kind == "ExprLocal" or kind == "ExprGlobal" or kind == "ExprIndexName" or kind == "ExprIndexExpr" then
			table.insert(references, { Node = node, Owner = owner, Line = line, Parent = parent })
		end
		owners[node] = owner
		local seen = functions[owner]
		if seen and (kind:sub(1, 12) == "ExprConstant" or kind == "ExprIndexName") then
			local value = if kind == "ExprIndexName" then node.index elseif kind == "ExprConstantString" then Text(node.value)
				else Slice(node)
			AddUnique(owner.Constants, seen.Constants, value, value)
		end
	end
	for entry, variable in aliases do
		local target = locals[variable]
		for _ = 1, 24 do
			if not target or not aliases[target] then break end
			target = locals[aliases[target]]
		end
		if target and target.Id then entry.Target = target end
	end
	local function Resolve(node: any, depth: number): any
		if not node or depth > 24 then return nil end
		if node.kind == "ExprLocal" then return locals[node["local"]] end
		if node.kind == "ExprGlobal" then return globals[node.name] end
		if node.kind == "ExprIndexName" or node.kind == "ExprIndexExpr" then
			local target = Resolve(node.expr, depth + 1)
			local members = target and fields[target.Target or target]
			local key = if node.kind == "ExprIndexName" then node.index else node.index.value
			return members and key ~= nil and members[tostring(key)] or nil
		end
		return nil
	end
	for i, ref in references do
		if i % 128 == 0 and not checkpoint() then return false end
		local node, owner = ref.Node, ref.Owner
		local target = Resolve(node, 0)
		if not (ref.Parent and ref.Parent.kind == "StatFunction" and ref.Parent.name == node) then
			Reference(target, owner, ref.Line)
		end
		local seen = functions[owner]
		if seen and node.kind == "ExprLocal" and node.upvalue then
			AddUnique(owner.Upvalues, seen.Upvalues, node["local"], target or {
				Name = node["local"].name, Kind = "Local", Value = "Local",
			})
		elseif seen and node.kind == "ExprGlobal" then
			AddUnique(owner.Environment, seen.Environment, node.name, node.name)
		end
	end
	for _, entry in tablesByNode do DescribeTable(entry) end
	return checkpoint()
end

------------------------------ Runtime values ------------------------------

local function InspectThread(entry: any, thread: thread): ()
	local state = coroutine.status(thread)
	entry.State = state:sub(1, 1):upper() .. state:sub(2)
	entry.Value = entry.State
	entry.Frames = {}
	if state == "dead" or not debug or not debug.info then return end
	for level = 1, 64 do
		local ok, file, line, name = pcall(debug.info, thread, level, "sln")
		if not ok or not file then break end
		table.insert(entry.Frames, {
			Name = if name and name ~= "" then name else "Anonymous",
			Location = if line > 0 then file .. ":" .. line else file,
			Line = line, File = file,
		})
	end
end

local function Runtime(index: any, input: any, seen: any, checkpoint: () -> boolean): boolean
	local root = Root(index, input)
	local scanned = 0
	local function Visit(parent: any, name: string, value: any, depth: number): any
		local kind = typeof(value)
		local label = kind:sub(1, 1):upper() .. kind:sub(2)
		local direct = input.Include and depth == 0
		local entry = if direct then root else Add(index, parent, name, label, Text(value), nil)
		if kind == "string" then entry.Copy = value end
		local reference = kind == "table" or kind == "thread" or kind == "function" or type(value) == "userdata"
		if reference then
			entry.Target = seen[value]
			if entry.Target then
				entry.Value = entry.Target.Path
				Reference(entry.Target, parent, nil, entry.Name)
				return entry
			end
			seen[value] = entry
			if not direct then Reference(entry, parent, nil, entry.Name) end
		end
		if kind == "thread" then
			InspectThread(entry, value)
			table.insert(index.Threads, entry)
		elseif kind == "function" and debug and debug.info then
			local ok, file, line = pcall(debug.info, value, "sl")
			if ok then entry.File, entry.Line = file, line end
		elseif kind == "Instance" then
			entry.Object = value
			entry.Kind = value.ClassName
		elseif kind == "table" then
			if depth >= 24 then
				entry.Value = "Depth limit"
				index.Limited = true
				return entry
			end
			local key
			while true do
				if #index.All >= index.Limit then index.Limited = true break end
				scanned += 1
				if scanned % 64 == 0 and not checkpoint() then return nil end
				local ok, nextKey, child = pcall(next, value, key)
				if not ok then index.Changed = true break end
				if nextKey == nil then break end
				key = nextKey
				if input.Include and not input.Include(key, child) then continue end
				local item = Visit(entry, Text(key), child, depth + 1)
				if not item then return nil end
			end
			table.sort(entry.Children, function(a: any, b: any): boolean return a.Name < b.Name end)
			DescribeTable(entry)
			entry.Metatable = if getmetatable(value) then "Present" else "None"
		end
		return entry
	end
	return Visit(root, input.Label or input.Name, input.Value, 0) ~= nil
end

------------------------------ Module ------------------------------

local function CreateModule(apps: any): any
	local function Build(documents: any, inputs: any, checkpoint: () -> boolean, gameData: any?): any
		local index: any = { Roots = {}, All = {}, ById = {}, Counts = {}, Threads = {}, Skipped = 0, Limit = MaxItems }
		local seen = {}
		local sharedInput = apps.InspectorGame and apps.InspectorGame.SharedInput()
		if sharedInput then
			if not Runtime(index, sharedInput, seen, checkpoint) then return nil end
			index.SharedLimited, index.Limited = index.Limited, nil
			index.Limit += #index.All
			if #index.All == 0 then
				table.remove(index.Roots)
				index.ById[sharedInput.Id] = nil
			end
		end
		local bytes = 0
		for _, input in documents do
			if not checkpoint() then return nil end
			if #index.All >= index.Limit then index.Limited = true break end
			if #input.Source > MaxDocument or bytes + #input.Source > MaxSource then
				index.Skipped += 1
				continue
			end
			bytes += #input.Source
			if not Document(index, apps.EditorParser, input, checkpoint) then return nil end
		end
		for _, input in inputs do
			if not checkpoint() then return nil end
			if #index.All >= index.Limit then index.Limited = true break end
			if not Runtime(index, input, seen, checkpoint) then return nil end
		end
		for i, item in index.All do
			if i % 128 == 0 and not checkpoint() then return nil end
			local values = { item.Name, item.Kind, item.Value, item.Root.Name }
			if item.Constants then
				for _, value in item.Constants do table.insert(values, value) end
				for _, upvalue in item.Upvalues do
					table.insert(values, upvalue.Name)
					table.insert(values, upvalue.Value)
				end
			end
			item.Search = table.concat(values, "\n"):lower()
		end
		if gameData then
			index.GameLimited = gameData.Limited
			for _, root in gameData.Roots do
				index.ById[root.Id] = root
				table.insert(index.Roots, root)
				for i, item in root.Children do
					if i % 128 == 0 and not checkpoint() then return nil end
					index.ById[item.Id] = item
					table.insert(index.All, item)
				end
			end
		end
		index.Counts = nil
		return index
	end
	local function Match(entry: any, query: string, filter: string, signature: any?): boolean
		if signature then
			if not entry.Constants then return false end
			for _, value in signature do
				if not table.find(entry.Constants, value) then return false end
			end
		end
		if filter == "Game" then
			if not entry.Game then return false end
		elseif filter == "Constants" then
			for _, value in entry.Constants or {} do
				if value:lower():find(query, 1, true) then return true end
			end
			return false
		elseif filter == "Upvalues" then
			for _, value in entry.Upvalues or {} do
				if value.Name:lower():find(query, 1, true) or value.Value:lower():find(query, 1, true) then return true end
			end
			return false
		elseif filter ~= "All" and filter ~= entry.Kind and filter ~= entry.State then
			return false
		end
		return entry.Search:find(query, 1, true) ~= nil
	end
	return table.freeze({ Build = Build, Match = Match, Text = Text })
end

return table.freeze({ Main = CreateModule })
