--!strict

local Main, Game, Apps, service, env

local function InitDeps(deps: any): ()
	Main, Game, Apps, service, env = deps.Main, deps.Game or game, deps.Apps, deps.service, deps.env
end

local Excluded = { CorePackages = true, CoreGui = true, RobloxReplicatedStorage = true, RobloxPluginGuiService = true }
local Empty = table.freeze({})

------------------------------ Project scripts ------------------------------

local function ProjectPath(object: Instance, node: any): string?
	while node and node.Obj ~= Game do
		if node.Del or node.Inferred or not node.Obj or Excluded[node.Obj.ClassName]
			or (Main.InternalGuis and Main.InternalGuis[node.Obj]) then return nil end
		node = node.Parent
	end
	if not node or not object:IsDescendantOf(Game) then return nil end
	return object:GetFullName()
end

local function ByLocation(a: any, b: any): boolean
	return if a.Location == b.Location then a.Id < b.Id else a.Location < b.Location
end

local function Scripts(known: any, checkpoint: () -> boolean, identity: (any) -> string): any
	local scripts = {}
	local nodes = table.clone(Apps.Explorer.GetScriptCandidates())
	local visited = 0
	for object, node in nodes do
		visited += 1
		if visited % 64 == 0 and not checkpoint() then return nil end
		if known[object] then continue end
		local ok, path = pcall(ProjectPath, object, node)
		if ok and path then
			table.insert(scripts, {
				Name = object.Name, Id = identity(object), Kind = object.ClassName, Object = object, Location = path,
			})
		end
	end
	if not Apps.InspectorData.SortItems(scripts, checkpoint, ByLocation) then return nil end
	return scripts
end

local function SourceReader(): (Instance) -> string?
	local editor
	if service.RunService:IsStudio() then
		local ok, result = pcall(function() return Game:GetService("ScriptEditorService") end)
		if ok then editor = result end
	end
	local function ReadSource(object: any): string
		return object.Source
	end
	local function ReadEditor(object: Instance): string
		return editor:GetEditorSource(object)
	end
	return function(object: Instance): string?
		if editor then
			local ok, source = pcall(ReadEditor, object)
			if ok and type(source) == "string" then return source end
		end
		local ok, source = pcall(ReadSource, object)
		return if ok and type(source) == "string" then source else nil
	end
end

------------------------------ Live values ------------------------------

local function Read(item: any): (any, string)
	local object = item.Object
	if not object:IsDescendantOf(Game) then return nil, "Removed" end
	if item.Attribute then
		local value = object:GetAttribute(item.Attribute)
		if value == nil then return nil, "Removed" end
		return value, ""
	end
	return object.Value, ""
end

local function Update(item: any, value: any, status: string): boolean
	local kind = typeof(value)
	local label = if status ~= "" then status else kind:sub(1, 1):upper() .. kind:sub(2)
	local text = if status ~= "" then "" elseif kind == "Instance" then value.Name else tostring(value)
	if item.Kind == label and item.Copy == text then return false end
	item.Kind, item.Copy = label, text
	item.Value = if kind == "string" and value == "" then '""' else Apps.InspectorData.Text(text)
	item.Search = table.concat({ item.Name, label, item.Value, item.Path, item.Object.ClassName }, "\n"):lower()
	return true
end

local function Sync(item: any): boolean
	local ok, value, status = pcall(Read, item)
	if not ok then return Update(item, nil, "Unavailable") end
	return Update(item, value, status)
end

local function ReadObject(object: any): (any, boolean, any, string?)
	local isValue = object:IsA("ValueBase")
	local value
	if isValue then value = object.Value end
	local attributes = object:GetAttributes()
	local path = if isValue or next(attributes) ~= nil then object:GetFullName() else nil
	return attributes, isValue, value, path
end

local function Scan(checkpoint: () -> boolean, identity: (any) -> string): any
	local result: any = { Roots = {}, Count = 0 }
	local root = Apps.Explorer.GetNodes()[Game]
	if not root then return result end
	local byService, seen = {}, {}
	local function Group(service: Instance): any
		local group = byService[service]
		if not group then
			group = {
				Name = service.Name, Kind = "Game", Icon = service.ClassName, Id = "service/" .. identity(service),
				Object = service, Path = service.Name, Children = {}, References = {}, Game = true,
			}
			group.Root = group
			byService[service] = group
			table.insert(result.Roots, group)
		end
		return group
	end
	local function Add(group: any, object: Instance, location: string, first: number, attribute: string?, value: any): ()
		local id = "game/" .. identity(object) .. (if attribute then "/attribute/" .. attribute else "/value")
		local suffix = if attribute then ":GetAttribute(" .. string.format("%q", attribute) .. ")" else ".Value"
		local item = {
			Id = id, Name = if attribute then object.Name .. "." .. attribute else object.Name,
			Root = group, Parent = group, Object = object, Attribute = attribute, Location = location,
			Path = location .. suffix, Suffix = suffix, Children = Empty, References = Empty, Game = true, First = first,
		}
		Update(item, value, "")
		table.insert(group.Children, item)
		result.Count += 1
	end
	local stack = { { Node = root, Next = 1 } }
	local visited = 0
	while #stack > 0 do
		local frame = stack[#stack]
		local child = frame.Node[frame.Next]
		if not child then
			table.remove(stack)
			continue
		end
		frame.Next += 1
		visited += 1
		if visited % 96 == 0 and not checkpoint() then return nil end
		local object = child.Obj
		if not object or child.Del or child.Inferred or child.Parent ~= frame.Node
			or (Main.InternalGuis and Main.InternalGuis[object])
			or (Main.SelectionGeometryRoots and Main.SelectionGeometryRoots[object])
			or (frame.Node == root and Excluded[object.ClassName]) then continue end
		local service = frame.Service or object
		if #child > 0 then table.insert(stack, { Node = child, Service = service, Next = 1 }) end
		local ok, attributes, isValue, value, location = pcall(ReadObject, object)
		if not ok or not location or seen[object] then continue end
		seen[object] = true
		local group = Group(service)
		local first = #group.Children + 1
		if isValue then Add(group, object, location, first, nil, value) end
		for name, field in attributes do
			if result.Count % 128 == 0 and not checkpoint() then return nil end
			Add(group, object, location, first, name, field)
		end
	end
	table.sort(result.Roots, function(a, b) return a.Name < b.Name end)
	return result
end

local function SharedInput(): any
	if type(shared) ~= "table" or rawequal(shared, _G) or next(shared) == nil then return nil end
	return {
		Name = "shared", Kind = "Table", Id = "shared", Value = shared,
		Include = function(key: any, value: any): boolean
			return key ~= "DexExplorer" and not rawequal(value, Main) and not rawequal(value, Apps)
				and not rawequal(value, _G)
		end,
	}
end

local function RuntimeInputs(checkpoint: () -> boolean, identity: (any) -> string, includeThreads: boolean,
	includeModules: boolean): any
	local inputs, seenScripts, seenThreads = {}, {}, {}
	local function AddScripts(read: any, state: string): boolean
		if type(read) ~= "function" then return true end
		if not checkpoint() then return false end
		local ok, scripts = pcall(read)
		if not ok or type(scripts) ~= "table" then return true end
		for _, object in scripts do
			if not checkpoint() then return false end
			if typeof(object) ~= "Instance" or seenScripts[object] then continue end
			seenScripts[object] = true
			local fields = { Status = state }
			if type(env.getsenv) == "function" then
				local success, value = pcall(env.getsenv, object)
				if success and type(value) == "table" then fields.Environment = value end
				if not checkpoint() then return false end
			end
			if type(env.getscriptclosure) == "function" then
				local success, value = pcall(env.getscriptclosure, object)
				if success and type(value) == "function" then fields.Closure = value end
				if not checkpoint() then return false end
			end
			if type(env.getscriptthread) == "function" then
				local success, value = pcall(env.getscriptthread, object)
				if success and type(value) == "thread" then
					fields.Thread = value
					seenThreads[value] = true
				end
				if not checkpoint() then return false end
			end
			local success, location = pcall(object.GetFullName, object)
			table.insert(inputs, {
				Name = object.Name, Kind = object.ClassName, Id = "runtime/" .. identity(object),
				Object = object, Location = if success then location else object.Name,
				Runtime = state, Value = fields,
			})
		end
		return true
	end
	if not AddScripts(env.getrunningscripts, "Running") then return nil end
	if includeModules and not AddScripts(env.getloadedmodules, "Loaded module") then return nil end
	if includeThreads and type(env.getallthreads) == "function" then
		if not checkpoint() then return nil end
		local ok, threads = pcall(env.getallthreads)
		if ok and type(threads) == "table" then
			for _, thread in threads do
				if not checkpoint() then return nil end
				if type(thread) ~= "thread" or seenThreads[thread] then continue end
				table.insert(inputs, {
					Name = "Thread " .. identity(thread), Kind = "Thread", Id = "thread/" .. identity(thread),
					Runtime = "Thread", Value = thread,
				})
			end
		end
	end
	return inputs
end

local function ResolveThreadOwner(item: any): boolean
	if item.OwnerChecked or item.Root ~= item or item.Runtime ~= "Thread" then return false end
	item.OwnerChecked = true
	if type(env.getscriptfromthread) ~= "function" then return false end
	local ok, object = pcall(env.getscriptfromthread, item.Raw)
	if not ok or typeof(object) ~= "Instance" then return false end
	local success, path = pcall(object.GetFullName, object)
	item.Object, item.Name = object, object.Name
	item.Location = if success then path else object.Name
	item.Path = item.Location
	item.Search = string.lower(table.concat({ item.Name, item.Kind, item.Value, item.Location }, "\n"))
	return true
end

local function Watch(item: any, changed: () -> ()): () -> ()
	local object = item.Object
	local signal = if item.Attribute then object:GetAttributeChangedSignal(item.Attribute)
		else object:GetPropertyChangedSignal("Value")
	local value = signal:Connect(changed)
	local ancestry = object.AncestryChanged:Connect(changed)
	return function()
		value:Disconnect()
		ancestry:Disconnect()
	end
end

local function CopyPath(item: any): string
	return Apps.Explorer.GetInstancePath(item.Object, true) .. (item.Suffix or "")
end

local function GetConstants(value: (...any) -> ...any): any
	if type(env.getconstants) ~= "function" then return nil end
	return env.getconstants(value)
end

local function GetUpvalues(value: (...any) -> ...any): any
	if type(env.getupvalues) ~= "function" then return nil end
	return env.getupvalues(value)
end

local function ActiveClosures(value: (...any) -> ...any, checkpoint: () -> boolean): any
	if type(env.getprotos) ~= "function" or type(env.getproto) ~= "function" then return nil end
	local protos = env.getprotos(value)
	local active = {}
	for i in protos do
		if i % 32 == 0 and not checkpoint() then return nil end
		local ok, functions = pcall(env.getproto, value, i, true)
		if not ok or type(functions) ~= "table" then continue end
		for _, closure in functions do
			if type(closure) == "function" then table.insert(active, closure) end
		end
	end
	return active
end

local function Decompile(value: any): string?
	if type(env.decompile) ~= "function" then return nil end
	local source = env.decompile(value)
	return if type(source) == "string" then source else nil
end

local function GetGC(): any
	if type(env.getgc) ~= "function" then return nil end
	return env.getgc(true)
end

local function FunctionCandidates(): any
	if type(env.filtergc) ~= "function" then return nil end
	return env.filtergc("function", { IgnoreExecutor = true }, false)
end

local function CanScanFunctions(): boolean
	return type(env.filtergc) == "function"
end

local function ReferenceCandidates(value: any): any
	local candidates, warning
	if type(env.filtergc) == "function" then
		local okTables, tables = pcall(env.filtergc, "table", { Values = { value } }, false)
		local okKeys, keys = pcall(env.filtergc, "table", { Keys = { value } }, false)
		local okFunctions, functions = pcall(env.filtergc, "function", { Upvalues = { value } }, false)
		local validTables = okTables and type(tables) == "table"
		local validKeys = okKeys and type(keys) == "table"
		local validFunctions = okFunctions and type(functions) == "table"
		if validTables or validKeys or validFunctions then
			candidates = {}
			if validTables then
				for _, candidate in tables do candidates[#candidates + 1] = candidate end
			end
			if validKeys then
				for _, candidate in keys do candidates[#candidates + 1] = candidate end
			end
			if validFunctions then
				for _, candidate in functions do candidates[#candidates + 1] = candidate end
			end
			if not validTables or not validKeys or not validFunctions then
				warning = "Some GC filters unavailable"
			end
		end
		if type(value) == "table" then
			local okMetatables, metatables
			if type(env.getrawmetatable) == "function" then
				okMetatables, metatables = pcall(env.filtergc, "table", { Metatable = value }, false)
			end
			if okMetatables and type(metatables) == "table" then
				if not candidates then candidates = {} end
				for _, candidate in metatables do candidates[#candidates + 1] = candidate end
			else
				warning = if warning then warning .. "; metatable search unavailable"
					else "Metatable search unavailable"
			end
		end
	end
	if not candidates then
		candidates = GetGC()
		if not candidates then
			candidates = {}
			warning = "GC search unavailable"
		end
	end
	if type(candidates) == "table" and type(env.getreg) == "function" then
		local ok, registry = pcall(env.getreg)
		if ok and type(registry) == "table" then candidates[#candidates + 1] = registry end
	end
	return candidates, warning
end

local function GetThreadEnvironment(value: thread): any
	if type(env.gettenv) ~= "function" then return nil end
	return env.gettenv(value)
end

local function GetMetatable(value: any): any
	if type(env.getrawmetatable) ~= "function" then return nil end
	return env.getrawmetatable(value)
end

local function ScriptFromEnvironment(environment: any): (Instance?, string?)
	local object = rawget(environment, "script")
	if typeof(object) ~= "Instance" then
		local ok, metatable = pcall(GetMetatable, environment)
		local inherited = ok and type(metatable) == "table" and rawget(metatable, "__index")
		if type(inherited) == "table" then object = rawget(inherited, "script") end
	end
	if typeof(object) ~= "Instance" or not object:IsA("LuaSourceContainer") then return nil, nil end
	local ok, path = pcall(function() return object:GetFullName() end)
	return object, if ok then path else object.Name
end

local function CallbackOwners(target: (...any) -> ...any, checkpoint: () -> boolean): any
	local found, scanned = {}, 0
	local warnings = {}
	if type(env.getcallbackvalue) == "function" then
		for object, node in Apps.Explorer.GetNodes() do
			scanned += 1
			if scanned % 128 == 0 and not checkpoint() then return nil end
			if node.Del or node.Inferred or not node.Obj or node.Obj ~= object then continue end
			local property = if object.ClassName == "BindableFunction" then "OnInvoke"
				elseif object.ClassName == "RemoteFunction" then "OnClientInvoke" else nil
			if not property then continue end
			local ok, callback = pcall(env.getcallbackvalue, object, property)
			if ok and callback == target then found[#found + 1] = { Object = object, Property = property } end
		end
	else
		warnings[#warnings + 1] = "Callback property search unavailable"
	end
	if type(env.getrendersteppedlist) == "function" then
		local ok, callbacks = pcall(env.getrendersteppedlist)
		if ok and type(callbacks) == "table" then
			local serviceAvailable, runService = pcall(Game.GetService, Game, "RunService")
			if serviceAvailable then
				for i, callback in callbacks do
					if i % 64 == 0 and not checkpoint() then return nil end
					local readable, callbackFunction, callbackName = pcall(function()
						return callback.Function, callback.Name
					end)
					if readable and callbackFunction == target then
						found[#found + 1] = { Object = runService,
							Property = "BindToRenderStep: " .. tostring(callbackName) }
					end
				end
			else
				warnings[#warnings + 1] = "Render step search unavailable"
			end
		else
			warnings[#warnings + 1] = "Render step search unavailable"
		end
	else
		warnings[#warnings + 1] = "Render step search unavailable"
	end
	return found, if #warnings > 0 then table.concat(warnings, "; ") else nil
end

local function CreateModule(): any
	return table.freeze({
		Scan = Scan, SharedInput = SharedInput, Watch = Watch, Sync = Sync, CopyPath = CopyPath,
		Scripts = Scripts, SourceReader = SourceReader, RuntimeInputs = RuntimeInputs,
		ResolveThreadOwner = ResolveThreadOwner,
		GetConstants = GetConstants, GetUpvalues = GetUpvalues,
		ActiveClosures = ActiveClosures, Decompile = Decompile, GetGC = GetGC,
		FunctionCandidates = FunctionCandidates, CanScanFunctions = CanScanFunctions,
		ReferenceCandidates = ReferenceCandidates,
		GetThreadEnvironment = GetThreadEnvironment,
		GetMetatable = GetMetatable, ScriptFromEnvironment = ScriptFromEnvironment,
		CallbackOwners = CallbackOwners,
	})
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
