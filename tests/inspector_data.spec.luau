--!strict

local apps = {}
local function Example() end
local functionEnvironment = require("../src/Apps/DataInspector/InspectorFunctionEnvironment").Main().Read(Example)
assert(type(functionEnvironment) == "table")
apps.EditorParserCore = require("../src/Packages/LuauParser/EditorParserCore").Main()
apps.EditorParser = require("../src/Apps/ScriptViewer/Services/EditorParser").Main(apps)
local data = require("../src/Apps/DataInspector/InspectorData").Main(apps)
local function current() return true end
local doc = { Id = "1", Name = "Inventory", Source = [[
local inventory = { Coins = 25, Nested = { "a", true, "x" } }
local function UpdateCoins(amount)
	print(inventory.Coins + amount)
	return "Blue Box"
end
local function Reset()
	local inventory = { Coins = 3 }
	return UpdateCoins(inventory.Coins)
end
local alias = inventory
function inventory:GetCoins() return self.Coins end
alias:GetCoins()
return { UpdateCoins = UpdateCoins }
]] }
local index = assert(data.Build({ doc }, {}, current))
local root = index.Roots[1]
local function child(parent, name)
	for _, item in parent.Children do
		if item.Name == name then return item end
	end
	error("Missing " .. name)
end
local update = child(root, "UpdateCoins")
local module = data.Build({ {
	Id = "body", Name = "Open", Source = [[
local Inventory = {}
print("Started")
function Inventory:Read()
	return function() return self.count, "Captured" end
end
]] } }, {}, current)
assert(#module.Functions == 3 and module.Functions[1].TopLevel)
assert(data.Match(module.Functions[1], "started", "Constants"))
assert(not data.Match(module.Functions[1], "captured", "Constants"))
assert(data.Match(module.Functions[3], "captured", "Constants"))
assert(module.Functions[3].Upvalues[1].Name == "self" and data.Match(module.Functions[3], "self", "Upvalues"))
assert(not data.Match(module.Functions[2], "self", "Upvalues"))
local long = data.Build({ { Id = "long", Name = "Long",
	Source = 'print("Other")' .. string.rep("\n", 500) .. 'print("LateLiteral")' } }, {}, current)
local hit, line = data.Match(long.Functions[1], "lateliteral", "Constants")
assert(hit and line == 501)
local longer = data.Build({ { Id = "longer", Name = "Longer",
	Source = 'return function() return "' .. string.rep("a", 280) .. 'UniqueTail" end' } }, {}, current)
assert(data.Match(longer.Functions[1], "uniquetail", "Constants"))
assert(update.Kind == "Function" and update.Line == 2 and update.Last == 5)
assert(#update.Upvalues == 1 and update.Upvalues[1] == child(root, "inventory"))
assert(#update.References == 2)
assert(table.find(update.Environment, "print") and table.find(update.Constants, "Coins"))
assert(data.Match(update, "blue box", "Constants") and data.Match(update, "invent", "Upvalues"))
assert(data.Match(update, "", "Function", {"Blue Box", "Coins"}) and not data.Match(update, "", "All", {"not here"}))
local outer, inner = child(root, "inventory"), child(child(root, "Reset"), "inventory")
assert(child(outer, "Coins").References[1].Line == 3 and child(inner, "Coins").References[1].Line == 8)
assert(child(root, "alias").Target == outer and child(child(outer, "Nested"), "2").Value == "true")
assert(child(outer, "GetCoins").References[1].Line == 12 and #child(outer, "Coins").References == 2)
local shared = { Count = 4 }
local graph = setmetatable({ Left = shared, Right = shared }, {
	__iter = function() error("unexpected iteration") end,
	__index = function() error("unexpected lookup") end,
	__tostring = function() error("unexpected conversion") end,
})
graph.Self = graph
local worker = coroutine.create(function() coroutine.yield() end)
assert(coroutine.resume(worker))
graph.Worker = worker
local inputs = { { Id = "2", Name = "Fixture", Value = graph } }
local live = data.Build({}, inputs, current)
local tableEntry = live.Roots[1].Children[1]
assert(child(tableEntry, "Self").Target == tableEntry)
local left, right = child(tableEntry, "Left"), child(tableEntry, "Right")
assert(left.Target == right or right.Target == left)
assert(#(left.Target or left).References == 2)
assert(#live.Threads == 1 and live.Threads[1].State == "Suspended" and live.Threads[1].Frames == nil)
assert(#data.ReadThreadFrames(worker, current) > 0)
assert(data.ReadThreadFrames(worker, function() return false end) == nil)
local directThread = assert(data.Build({}, { { Id = "thread", Name = "Thread 1", Runtime = "Thread", Value = worker } }, current))
assert(data.Match(directThread.Threads[1], "thread 1", "All"))
assert(coroutine.resume(worker))
assert(#data.ReadThreadFrames(worker, current) == 0)
assert(data.Build({}, inputs, current).Threads[1].State == "Dead")
local checkpoints = 0
local large = { Name = "Many", Id = "3", Value = table.create(15001, 1) }
large.Value[15001] = "Last entry"
assert(data.Build({}, { large }, function() checkpoints += 1 return checkpoints < 3 end) == nil)
local full = assert(data.Build({}, { large }, current))
local all = full.Roots[1].Children[1].Children
assert(not full.Limited and #all == 15001 and child(full.Roots[1].Children[1], "15001").Value == "Last entry")
for i = 2, #all do assert(all[i-1].Name < all[i].Name) end
local rows = require("../src/Apps/DataInspector/InspectorRows").Main({ InspectorData = data })
local tab = { Mode = "Search", Filter = "Number", Query = "", Expanded = {}, Collapsed = {}, Selected = all[14000].Id }
assert(rows.Search(full, tab, function() return false end) == nil)
local broad = rows.Search(full, tab, current)
assert(broad.Count == 15000 and broad.Groups == 1 and broad.Selected == all[14000])
local finalNumber = broad.Items[15001]
assert(finalNumber.Kind == "Number" and full.ById[finalNumber.Id] == finalNumber)
assert(broad.Format(finalNumber).Item == finalNumber)
tab.Query, tab.Filter = "last entry", "All"
local last = rows.Search(full, tab, current)
assert(last.Count == 1 and last.Items[2].Name == "15001")
do
	local parent = full.Roots[1].Children[1]
	local details, format = rows.Details(parent, { Sections = { [parent.Id .. ":Fields"] = true } })
	local offset = assert(table.find(details, all[15001]))
	assert(format(details[offset]).Item == all[15001])
	local nested = {}
	for i = 1, 50 do nested[i] = table.create(100, 1) end
	local tree = data.Build({}, { { Name = "Nested", Id = "N", Value = nested } }, current)
	local top = tree.Roots[1].Children[1]
	tab.Query, tab.Expanded = "", { [top.Id] = true }
	for _, branch in top.Children do tab.Expanded[branch.Id] = true end
	assert(rows.Search(tree, tab, function() return false end) == nil)
	assert(rows.Table(top, tab, function() return false end) == nil)
	assert(#rows.Search(tree, tab, current).Items == 5052)
end
print("PASS: all 15,001 table entries are ordered and searchable, with cancellable searches and on-demand rows")
assert(data.Build({ { Id = "4", Name = "Huge", Source = string.rep("x", 524289) } }, {}, current).Skipped == 1)
local public = { Items = table.create(12500, 1) }
apps.InspectorGame = { SharedInput = function()
	return { Name = "shared", Id = "shared", Kind = "Table", Value = public, Include = function() return true end }
end }
local combined = assert(data.Build({ doc }, inputs, current))
assert(not combined.SharedLimited and not combined.Limited)
assert(#child(combined.ById.shared, "Items").Children == 12500)
assert(combined.ById[doc.Id] and combined.ById["2"] and combined.Threads[1].State == "Dead")
assert(child(combined.ById.shared, "Items").Path == "shared.Items")
local existing, denied, largeSource = {}, {}, {}
apps.InspectorGame.Scripts = function()
	return { { Object = existing, Id = "42", Name = "Shop" }, { Object = denied, Id = "43", Name = "Private" },
		{ Object = largeSource, Id = "44", Name = "Large" } }
end
apps.InspectorGame.SourceReader = function()
	return function(object)
		if object == denied then return nil end
		if object == largeSource then return string.rep("a", 524289) end
		return "local coins = 12\r\nlocal function Sell() return coins, 'Sold' end"
	end
end
local function id(object) return tostring(object) end
assert(not data.Project({}, function() return false end, id))
local project = assert(data.Project({}, current, id))
assert(project.Skipped == 1 and project.Unavailable == 1 and #project.Roots == 1)
assert(not project.Roots[1].Source:find("\r", 1, true))
local sell = child(project.Roots[1], "Sell")
assert(data.Match(sell, "sold", "Constants") and data.Match(sell, "coins", "Upvalues"))
assert(not data.Match(sell, "12", "Upvalues"), "an initializer is not a captured name")
local before = #combined.Functions
assert(data.Attach(combined, project, { [existing] = true }, current))
assert(#combined.Functions == before and not combined.ById[sell.Id])
assert(data.Attach(combined, project, {}, current))
assert(combined.ById[sell.Id] == sell and combined.ById["2"] and combined.ById[doc.Id])
local previousGame = apps.InspectorGame
local function liveClosure() end
apps.InspectorGame = {
	SharedInput = function() return nil end,
	GetConstants = function(value)
		assert(value == liveClosure)
		return { "LiveToken", 8 }
	end,
	GetUpvalues = function(value)
		assert(value == liveClosure)
		return { [1] = 93, [2] = { Item = "LiveItem" } }
	end,
}
local runtime = assert(data.Build({}, { {
	Id = "runtime", Name = "RunningScript", Kind = "LocalScript", Runtime = "Running",
	Value = { Closure = liveClosure, Environment = { Score = 11 }, Thread = worker },
} }, current))
local runningRoot = runtime.Roots[1]
local closure = child(runningRoot, "Closure")
assert(runningRoot.Runtime == "Running" and closure.Upvalues[1].Value == "93")
assert(child(closure.Upvalues[2], "Item").Value == "LiveItem")
assert(data.Match(closure, "livetoken", "Constants") and data.Match(closure, "93", "Upvalues"))
assert(#runtime.Threads == 1 and runtime.Threads[1].State == "Dead")
local owner = { Function = liveClosure, [liveClosure] = "key" }
local function holder() end
apps.InspectorGame.GetGC = function() return { owner, holder } end
apps.InspectorGame.GetUpvalues = function(value)
	return if value == holder then { liveClosure } else { 93, { Item = "LiveItem" } }
end
local beforeReferences = #closure.References
assert(data.FindRuntimeReferences(runtime, closure, current, id))
assert(#closure.References == beforeReferences + 3)
assert(data.FindRuntimeReferences(runtime, closure, current, id))
assert(#closure.References == beforeReferences + 3)
apps.InspectorGame.CallbackOwners = function() return {}, "Callback search unavailable" end
local complete, status = data.FindRuntimeReferences(runtime, closure, current, id)
assert(complete and status and status:find("Callback search unavailable", 1, true))
local environment = child(runningRoot, "Environment")
local metaOwner = setmetatable({}, environment.Raw)
apps.InspectorGame.GetMetatable = getmetatable
apps.InspectorGame.GetGC = function() return { owner, holder, metaOwner } end
assert(data.FindRuntimeReferences(runtime, environment, current, id))
local hasMetatableReference = false
for _, reference in environment.References do
	if reference.Name == "Metatable" and reference.Owner.Raw == metaOwner then hasMetatableReference = true end
end
assert(hasMetatableReference)
local gcOwner = runtime.ByValue[owner]
assert(gcOwner and gcOwner.GCShallow and #gcOwner.Children == 0)
assert(not data.ExpandRuntime(runtime, gcOwner, function() return false end))
assert(gcOwner.GCShallow and #gcOwner.Children == 0)
assert(data.ExpandRuntime(runtime, gcOwner, current))
assert(not gcOwner.GCShallow and child(gcOwner, "Function").Target == closure)
closure.DecompiledSource = "local result = 1\nreturn result"
assert(#rows.Source(closure) == 2)
local function gcClosure() end
apps.InspectorGame.GetConstants = function(value)
	return if value == gcClosure then { "GCUnique" } else { "LiveToken" }
end
apps.InspectorGame.GetUpvalues = function(value)
	return if value == gcClosure then { "GCValue" } else { 93 }
end
local gcIndex = assert(data.Build({}, {}, current))
assert(data.AddGCFunction(gcIndex, gcClosure, id, current))
assert(not data.AddGCFunction(gcIndex, gcClosure, id, current))
local gcEntry = gcIndex.ByValue[gcClosure]
assert(gcEntry.GCShallow and data.Match(gcEntry, "gcunique", "Constants"))
assert(data.Match(gcEntry, "gcvalue", "Upvalues"))
local gcRows = rows.Search(gcIndex, { Mode = "Search", Filter = "Constants", Query = "gcunique",
	Collapsed = {}, Expanded = {} }, current)
assert(gcRows.Count == 1 and #gcRows.Items == 1)
assert(data.ExpandRuntime(gcIndex, gcEntry, current) and #gcIndex.Functions == 1)
local function incompleteClosure() end
apps.InspectorGame.GetConstants = function(value)
	return if value == incompleteClosure then nil else { "GCUnique" }
end
apps.InspectorGame.GetUpvalues = function(value)
	return if value == incompleteClosure then nil else { "GCValue" }
end
local incompleteIndex = assert(data.Build({}, { { Name = "Incomplete", Id = "incomplete",
	Runtime = "Running", Value = { Closure = incompleteClosure } } }, current))
local incompleteEntry = child(incompleteIndex.Roots[1], "Closure")
assert(not incompleteEntry.Constants and #incompleteIndex.Functions == 0)
apps.InspectorGame.GetConstants = function() return { "RecoveredConstant" } end
apps.InspectorGame.GetUpvalues = function() return { "RecoveredValue" } end
assert(data.AddGCFunction(incompleteIndex, incompleteClosure, id, current))
assert(incompleteEntry.Constants[1] == "RecoveredConstant" and #incompleteIndex.Functions == 1)
apps.InspectorGame = previousGame
print("PASS: closed script source, top-level literals, nested captures, access failures, independent limits and cancellation")
print("PASS: large shared tables keep document and plugin inspection available")
print("PASS: Data Inspector parses scoped references, fields, constants and upvalues, respects cycles, raw tables, thread state, cancellation and limits")
