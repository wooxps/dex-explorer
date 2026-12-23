--!strict

------------------------------ Constants ------------------------------

local MaxDocument = 524288
local MaxSource = 2097152
local MaxScripts = 2048
local Empty = table.freeze({})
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
		Source = input.Source, Document = input.Document, Object = input.Object, Location = input.Location,
		Runtime = input.Runtime,
		Children = {}, References = {},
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
	local body, bodyConstants = nil, {}
	local source = input.Source
	local function Slice(node: any): string
		local loc = node.location
		local start = record.Starts[loc.begin.x + 1] + loc.begin.y
		local last = record.Starts[loc.end_.x + 1] + loc.end_.y - 1
		return Text(source:sub(start, math.min(last, start + 256)))
	end
	local function Declare(parent: any, name: string, expr: any, line: number): any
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
		table.insert(index.Functions, entry)
	end
	for i, node, parent in parser.Nodes(record, checkpoint) do
		if i % 128 == 0 and not checkpoint() then return false end
		if i > 100000 then index.Limited = true break end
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
		if kind:sub(1, 12) == "ExprConstant" or kind == "ExprIndexName" then
			local value = if kind == "ExprIndexName" then node.index elseif kind == "ExprConstantString" then Text(node.value)
				else Slice(node)
			if seen then
				AddUnique(owner.Constants, seen.Constants, value, value)
			elseif owner == root then
				if not body then
					body = {
						Id = root.Id .. ":body", Name = "Top level", Kind = root.Kind, Path = root.Path,
						Root = root, Parent = root, Line = line, Last = #record.Starts, Constants = {}, ConstantLines = {},
						Children = {}, References = {}, TopLevel = true,
					}
					index.ById[body.Id] = body
					table.insert(index.Functions, body)
				end
				if not bodyConstants[value] then body.ConstantLines[value] = line end
				AddUnique(body.Constants, bodyConstants, value, value)
			end
			if kind == "ExprConstantString" and #node.value > 256 then
				local entry = if seen then owner else body
				if entry then
					entry.LongLiterals = entry.LongLiterals or {}
					table.insert(entry.LongLiterals, { Text = node.value:lower(), Line = line })
				end
			end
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
			local variable = node["local"]
			local capture = if target and target.Name == variable.name then target else {
				Name = variable.name, Kind = "Local", Value = if target then target.Name else "Local", Target = target,
			}
			AddUnique(owner.Upvalues, seen.Upvalues, variable, capture)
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
	entry.Frames = if state == "dead" then {} else nil
end

local function ReadThreadFrames(thread: thread, checkpoint: () -> boolean): any
	local frames = {}
	if coroutine.status(thread) == "dead" or not debug or not debug.info then return frames end
	for level = 1, 64 do
		if not checkpoint() then return nil end
		local ok, file, line, name = pcall(debug.info, thread, level, "sln")
		if not ok or not file then break end
		table.insert(frames, {
			Name = if name and name ~= "" then name else "Anonymous",
			Location = if line > 0 then file .. ":" .. line else file,
			Line = line, File = file,
		})
	end
	return frames
end

local function ByName(a: any, b: any): boolean
	return a.Name < b.Name
end

local function SortItems(items: any, checkpoint: () -> boolean, less: (any, any) -> boolean): boolean
	local count, width = #items, 1024
	if count <= width then
		table.sort(items, less)
		return true
	end
	local run = table.create(width)
	for first = 1, count, width do
		if not checkpoint() then return false end
		table.clear(run)
		table.move(items, first, math.min(first + width - 1, count), 1, run)
		table.sort(run, less)
		table.move(run, 1, #run, first, items)
	end
	local source, target = items, table.create(count)
	while width < count do
		for first = 1, count, width * 2 do
			local middle = math.min(first + width, count + 1)
			local last = math.min(first + width * 2 - 1, count)
			local left, right = first, middle
			for i = first, last do
				if i % 512 == 0 and not checkpoint() then return false end
				if right > last or (left < middle and not less(source[right], source[left])) then
					target[i] = source[left]
					left += 1
				else
					target[i] = source[right]
					right += 1
				end
			end
		end
		source, target = target, source
		width *= 2
	end
	if source ~= items then table.move(source, 1, count, 1, items) end
	return true
end

local function Runtime(index: any, input: any, seen: any, checkpoint: () -> boolean, reader: any): boolean
	local root = input.Root or Root(index, input)
	local scanned = 0
	local function Visit(parent: any, name: string, value: any, depth: number): any
		local kind = typeof(value)
		local label = kind:sub(1, 1):upper() .. kind:sub(2)
		local direct = (input.Include or input.Runtime) and depth == 0
		local entry = if direct then root else Add(index, parent, name, label, Text(value), nil)
		if kind == "string" then entry.Copy = value end
		local reference = kind == "table" or kind == "thread" or kind == "function"
			or kind == "Instance" or type(value) == "userdata"
		if reference then
			entry.Raw = value
			entry.Target = seen[value]
			if entry.Target then
				entry.Value = entry.Target.Path
				Reference(entry.Target, parent, nil, entry.Name)
				return entry
			end
			seen[value] = entry
			index.ByValue[value] = entry
			if not direct then Reference(entry, parent, nil, entry.Name) end
		end
		if kind == "thread" then
			if input.Runtime and entry.Name == "Thread" then entry.Name = input.Name end
			InspectThread(entry, value)
			entry.Search = string.lower(table.concat({ entry.Name, entry.Kind, entry.Value, entry.Root.Name }, "\n"))
			table.insert(index.Threads, entry)
		elseif kind == "function" then
			if input.Runtime then entry.Function = value end
			if debug and debug.info then
				local ok, file, line = pcall(debug.info, value, "sl")
				if ok then entry.File, entry.Line = file, line end
			end
			local getConstants = input.Runtime and reader and reader.GetConstants
			local getUpvalues = input.Runtime and reader and reader.GetUpvalues
			if getConstants then
				local ok, values = pcall(getConstants, value)
				if ok and type(values) == "table" then
					entry.Constants = {}
					for _, constant in values do table.insert(entry.Constants, Text(constant)) end
				end
			end
			if getUpvalues then
				local ok, values = pcall(getUpvalues, value)
				if ok and type(values) == "table" then
					entry.Upvalues = {}
					for key, upvalue in values do
						local child = Visit(entry, "Upvalue " .. tostring(key), upvalue, depth + 1)
						if not child then return nil end
						table.insert(entry.Upvalues, child)
					end
				end
			end
			if entry.Constants or entry.Upvalues then table.insert(index.Functions, entry) end
			if input.Runtime and entry.Name:sub(1, 7) == "Closure" and reader and reader.ActiveClosures then
				local ok, closures = pcall(reader.ActiveClosures, value, checkpoint)
				if ok and type(closures) == "table" then
					for i, closure in closures do
						if i % 32 == 0 and not checkpoint() then return nil end
						if depth >= 24 then index.Limited = true break end
						if not Visit(entry, "Closure " .. i, closure, depth + 1) then return nil end
					end
				end
			end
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
			if not SortItems(entry.Children, checkpoint, ByName) then return nil end
			DescribeTable(entry)
			entry.Metatable = if getmetatable(value) then "Present" else "None"
		end
		return entry
	end
	return Visit(root, input.Label or input.Name, input.Value, 0) ~= nil
end

------------------------------ Module ------------------------------

local function CreateModule(apps: any): any
	local function NewIndex(): any
		return {
			Roots = {}, All = {}, ById = {}, ByValue = {}, Counts = {}, Threads = {}, Functions = {},
			Skipped = 0, Bytes = 0, Unavailable = 0,
		}
	end
	local function AddDocument(index: any, input: any, checkpoint: () -> boolean): boolean
		local size = #input.Source
		if size > MaxDocument or index.Bytes + size > MaxSource then
			index.Skipped += 1
			return true
		end
		index.Bytes += size
		return Document(index, apps.EditorParser, input, checkpoint)
	end
	local function Project(known: any, checkpoint: () -> boolean, identity: (any) -> string): any
		local scripts = apps.InspectorGame.Scripts(known, checkpoint, identity)
		if not scripts then return nil end
		local read = apps.InspectorGame.SourceReader()
		local project = NewIndex()
		for _, input in scripts do
			if not checkpoint() then return nil end
			if #project.Roots >= MaxScripts then project.Limited = true break end
			local source = read(input.Object)
			if not source then
				project.Unavailable += 1
				continue
			end
			if source == "" then continue end
			input.Source = if #source <= MaxDocument and source:find("\r", 1, true) then source:gsub("\r\n?", "\n") else source
			if not AddDocument(project, input, checkpoint) then return nil end
			input.Source = nil
		end
		project.Counts = nil
		return project
	end
	local function Attach(index: any, project: any, known: any, checkpoint: () -> boolean): boolean
		local attached = {}
		for _, root in project.Roots do
			if known[root.Object] or index.ById[root.Id] then continue end
			attached[root] = true
		end
		local n = 0
		for id, item in project.ById do
			n += 1
			if n % 128 == 0 and not checkpoint() then return false end
			if attached[item.Root] then index.ById[id] = item end
		end
		for i, item in project.Functions do
			if i % 128 == 0 and not checkpoint() then return false end
			if attached[item.Root] then table.insert(index.Functions, item) end
		end
		index.Project = project
		return true
	end
	local function Build(documents: any, inputs: any, checkpoint: () -> boolean, gameData: any?): any
		local index = NewIndex()
		local seen = {}
		local sharedInput = apps.InspectorGame and apps.InspectorGame.SharedInput()
		if sharedInput then
			if not Runtime(index, sharedInput, seen, checkpoint, apps.InspectorGame) then return nil end
			index.SharedLimited, index.Limited = index.Limited, nil
			if #index.All == 0 then
				table.remove(index.Roots)
				index.ById[sharedInput.Id] = nil
			end
		end
		for _, input in documents do
			if not checkpoint() then return nil end
			if not AddDocument(index, input, checkpoint) then return nil end
		end
		for _, input in inputs do
			if not checkpoint() then return nil end
			if not Runtime(index, input, seen, checkpoint, apps.InspectorGame) then return nil end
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
	local function Match(entry: any, query: string, filter: string, signature: any?): (boolean, number?)
		if signature then
			if not entry.Constants or entry.TopLevel then return false, nil end
			for _, value in signature do
				if not table.find(entry.Constants, value) then return false, nil end
			end
		end
		if filter == "Game" then
			if not entry.Game then return false, nil end
		elseif filter == "Constants" then
			for _, value in entry.Constants or {} do
				if value:lower():find(query, 1, true) then
					return true, if entry.TopLevel then entry.ConstantLines[value] else nil
				end
			end
			if entry.LongLiterals then
				for _, literal in entry.LongLiterals do
					if literal.Text:find(query, 1, true) then
						return true, if entry.TopLevel then literal.Line else nil
					end
				end
			end
			return false, nil
		elseif filter == "Upvalues" then
			for _, value in entry.Upvalues or {} do
				if value.Name:lower():find(query, 1, true)
					or (entry.Root.Runtime and value.Value:lower():find(query, 1, true)) then return true, nil end
			end
			return false, nil
		elseif filter ~= "All" and filter ~= entry.Kind and filter ~= entry.State then
			return false, nil
		end
		return query == "" or entry.Search:find(query, 1, true) ~= nil, nil
	end
	local function AddGCFunction(index: any, value: any, identity: (any) -> string,
		checkpoint: () -> boolean): boolean
		if type(value) ~= "function" then return false end
		local existing = index.ByValue[value]
		if existing and (not existing.Function or existing.Constants and existing.Upvalues) then return false end
		local reader = apps.InspectorGame
		local validConstants, constants = pcall(reader.GetConstants, value)
		if not checkpoint() then return false end
		local validUpvalues, upvalues = pcall(reader.GetUpvalues, value)
		if not checkpoint() then return false end
		if not validConstants or type(constants) ~= "table" then constants = nil end
		if not validUpvalues or type(upvalues) ~= "table" then upvalues = nil end
		if not constants and not upvalues then return false end
		if (not constants or #constants == 0) and (not upvalues or next(upvalues) == nil) then return false end
		local root = existing
		if not root then
			local id = identity(value)
			root = Root(index, { Id = "gc/" .. id, Name = "Function " .. id,
				Kind = "Function", Runtime = "GC" })
			root.Raw, root.Function, root.GCShallow = value, value, true
			index.ByValue[value] = root
			index.Functions[#index.Functions + 1] = root
		end
		if not existing or not root.Constants or #root.Constants == 0 then
			local values = if constants and #constants > 0 then table.create(#constants) else Empty
			for _, constant in constants or {} do values[#values + 1] = Text(constant) end
			root.Constants = values
		end
		if not existing or not root.Upvalues or #root.Upvalues == 0 then
			local values = if upvalues and next(upvalues) then {} else Empty
			for key, upvalue in upvalues or {} do
				values[#values + 1] = {
					Name = "Upvalue " .. tostring(key), Kind = typeof(upvalue), Value = Text(upvalue),
				}
			end
			root.Upvalues = values
		end
		root.Search = string.lower(table.concat({ root.Name, "Function", table.concat(root.Constants, "\n") }, "\n"))
		if existing and not table.find(index.Functions, root) then index.Functions[#index.Functions + 1] = root end
		return true
	end
	local function FindRuntimeReferences(index: any, item: any, checkpoint: () -> boolean,
		identity: (any) -> string): (boolean, string?)
		local target = item.Raw
		if not target or not apps.InspectorGame.ReferenceCandidates and not apps.InspectorGame.GetGC then
			return true, "Runtime reference search unavailable"
		end
		local ok, candidates, warning = pcall(apps.InspectorGame.ReferenceCandidates or apps.InspectorGame.GetGC, target)
		if not ok or type(candidates) ~= "table" then return true, "Runtime reference search unavailable" end
		if not checkpoint() then return false, nil end
		local found, keys = {}, {}
		local function AddReference(owner: any, label: string): ()
			local labels = keys[owner]
			if not labels then
				labels = {}
				keys[owner] = labels
				found[#found + 1] = owner
			end
			labels[label] = true
		end
		for i, candidate in candidates do
			if i % 64 == 0 and not checkpoint() then return false, nil end
			if candidate == target then continue end
			if type(target) == "table" and apps.InspectorGame.GetMetatable then
				local kind = typeof(candidate)
				if kind == "table" or kind == "userdata" or kind == "Instance" then
					local visible, metatable = pcall(getmetatable, candidate)
					if not visible or metatable ~= nil then
						local valid, metatable = pcall(apps.InspectorGame.GetMetatable, candidate)
						if valid and metatable == target then AddReference(candidate, "Metatable") end
					end
				end
			end
			if type(candidate) == "table" then
				local key, n
				n = 0
				while true do
					n += 1
					if n % 64 == 0 and not checkpoint() then return false, nil end
					local valid, nextKey, value = pcall(next, candidate, key)
					if not valid or nextKey == nil then break end
					key = nextKey
					if value == target then AddReference(candidate, Text(key)) end
					if key == target then AddReference(candidate, "Key: " .. Text(value)) end
				end
			elseif type(candidate) == "function" and apps.InspectorGame.GetUpvalues then
				local valid, values = pcall(apps.InspectorGame.GetUpvalues, candidate)
				if not valid or type(values) ~= "table" then continue end
				local n = 0
				for key, value in values do
					n += 1
					if n % 64 == 0 and not checkpoint() then return false, nil end
					if value == target then AddReference(candidate, "Upvalue " .. tostring(key)) end
				end
			end
		end
		if type(target) == "function" and apps.InspectorGame.CallbackOwners then
			local valid, callbacks, callbackWarning = pcall(apps.InspectorGame.CallbackOwners, target, checkpoint)
			if not valid or not callbacks then return false, nil end
			for _, callback in callbacks do AddReference(callback.Object, callback.Property) end
			if callbackWarning then warning = if warning then warning .. "; " .. callbackWarning else callbackWarning end
		end
		if not checkpoint() then return false, nil end
		local existing = {}
		for _, reference in item.References do
			local owner = reference.Owner.Raw
			if owner then
				if not existing[owner] then existing[owner] = {} end
				existing[owner][reference.Name] = true
			end
		end
		for _, owner in found do
			local entry = index.ByValue[owner]
			if not entry then
				local kind = typeof(owner)
				local id = identity(owner)
				local name = string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2) .. " " .. id
				local location
				if kind == "Instance" then
					name = owner.Name
					local valid, path = pcall(function() return owner:GetFullName() end)
					if valid then location = path end
				end
				entry = Root(index, { Id = "gc/" .. id, Name = name,
					Kind = if kind == "Instance" then owner.ClassName else string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2),
					Object = if kind == "Instance" then owner else nil, Location = location, Runtime = "GC" })
				if location then entry.Path = location end
				entry.Raw, entry.Value, entry.GCShallow = owner, Text(owner), true
				index.ByValue[owner] = entry
			end
			for label in keys[owner] do
				if not existing[owner] or not existing[owner][label] then Reference(item, entry, nil, label) end
			end
		end
		return true, if warning then tostring(#item.References) .. " observed references (" .. warning .. ")" else nil
	end
	local function ExpandRuntime(index: any, item: any, checkpoint: () -> boolean): boolean
		if not item.GCShallow then return true end
		local staged = NewIndex()
		local input = { Id = item.Id, Name = item.Name, Kind = item.Kind, Runtime = "GC", Value = item.Raw }
		if not Runtime(staged, input, {}, checkpoint, apps.InspectorGame) then return false end
		if not checkpoint() then return false end
		local root = staged.Roots[1]
		for _, entry in staged.All do
			entry.Root = item
			if entry.Parent == root then entry.Parent = item end
			if entry.Target == root then entry.Target = item end
			if entry.Raw and index.ByValue[entry.Raw] and entry.Raw ~= item.Raw then
				entry.Target = index.ByValue[entry.Raw]
			end
			for _, reference in entry.References do
				if reference.Owner == root then reference.Owner = item end
			end
			entry.Search = table.concat({ entry.Name, entry.Kind, entry.Value, item.Name }, "\n"):lower()
			index.ById[entry.Id] = entry
			index.All[#index.All + 1] = entry
		end
		for _, reference in root.References do
			if reference.Owner == root then reference.Owner = item end
			item.References[#item.References + 1] = reference
		end
		for value, entry in staged.ByValue do
			if not index.ByValue[value] then
				index.ByValue[value] = if entry == root then item else entry
			end
		end
		for _, entry in staged.Functions do
			local functionEntry = if entry == root then item else entry
			if functionEntry ~= item or not table.find(index.Functions, item) then
				index.Functions[#index.Functions + 1] = functionEntry
			end
		end
		for _, entry in staged.Threads do
			index.Threads[#index.Threads + 1] = if entry == root then item else entry
		end
		item.Children = root.Children
		item.Function, item.Constants, item.Upvalues = root.Function, root.Constants, root.Upvalues
		item.File, item.Line, item.Frames = root.File, root.Line, root.Frames
		item.State, item.Metatable, item.Value = root.State, root.Metatable, root.Value
		item.GCShallow = nil
		return true
	end
	local function AttachRuntime(index: any, value: any, identity: (any) -> string): any
		local entry = index.ByValue[value]
		if entry then return entry end
		local kind = typeof(value)
		local id = identity(value)
		entry = Root(index, { Id = "gc/" .. id, Name = kind:sub(1, 1):upper() .. kind:sub(2) .. " " .. id,
			Kind = kind:sub(1, 1):upper() .. kind:sub(2), Runtime = "GC" })
		entry.Raw, entry.Value, entry.GCShallow = value, Text(value), true
		index.ByValue[value] = entry
		return entry
	end
	return table.freeze({ Build = Build, Project = Project, Attach = Attach, Match = Match, Text = Text,
		FindRuntimeReferences = FindRuntimeReferences, ExpandRuntime = ExpandRuntime, AttachRuntime = AttachRuntime,
		AddGCFunction = AddGCFunction, ReadThreadFrames = ReadThreadFrames, SortItems = SortItems })
end

return table.freeze({ Main = CreateModule })
