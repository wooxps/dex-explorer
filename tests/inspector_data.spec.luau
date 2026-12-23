--!strict

local apps = {}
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
assert(#live.Threads == 1 and live.Threads[1].State == "Suspended" and #live.Threads[1].Frames > 0)
assert(coroutine.resume(worker))
assert(data.Build({}, inputs, current).Threads[1].State == "Dead")
local checkpoints = 0
local large = { Name = "Many", Id = "3", Value = table.create(15000, 1) }
assert(data.Build({}, { large }, function() checkpoints += 1 return checkpoints < 3 end) == nil)
assert(data.Build({}, { large }, current).Limited)
assert(data.Build({ { Id = "4", Name = "Huge", Source = string.rep("x", 524289) } }, {}, current).Skipped == 1)
local public = { Items = table.create(12000, 1) }
apps.InspectorGame = { SharedInput = function()
	return { Name = "shared", Id = "shared", Kind = "Table", Value = public, Include = function() return true end }
end }
local combined = assert(data.Build({ doc }, inputs, current))
assert(combined.SharedLimited and not combined.Limited)
assert(combined.ById[doc.Id] and combined.ById["2"] and combined.Threads[1].State == "Dead")
assert(child(combined.ById.shared, "Items").Path == "shared.Items")
print("PASS: large shared tables keep document and plugin inspection available")
print("PASS: Data Inspector parses scoped references, fields, constants and upvalues, respects cycles, raw tables, thread state, cancellation and limits")
