--!strict

local Main, Game, Apps, service

local function InitDeps(deps: any): ()
	Main, Game, Apps, service = deps.Main, deps.Game or game, deps.Apps, deps.service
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
	table.sort(scripts, function(a, b)
		return if a.Location == b.Location then a.Id < b.Id else a.Location < b.Location
	end)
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
			return key ~= "DexPlus" and not rawequal(value, Main) and not rawequal(value, Apps)
				and not rawequal(value, _G)
		end,
	}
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

local function CreateModule(): any
	return table.freeze({
		Scan = Scan, SharedInput = SharedInput, Watch = Watch, Sync = Sync, CopyPath = CopyPath,
		Scripts = Scripts, SourceReader = SourceReader,
	})
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
