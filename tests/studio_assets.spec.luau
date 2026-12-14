--!strict

local files = { ["class/Part"] = "part" }
local controls = {
	"explorer/options", "explorer/history", "explorer/collapsed", "explorer/expanded",
	"native/panel-v2/close-dark", "native/panel-v2/dropdown-light", "prop/checkbox_on", "prop/checkbox_mix",
}
for _, key in controls do
	files[key] = "icon:" .. key
end
local data = { version = "fixture", files = files }
local warnings = {}
local function RecordWarning(message: string): ()
	table.insert(warnings, message)
end

local unsupported = CreateAssetLoader({}, data, RecordWarning)
assert(not unsupported("class/Missing") and #warnings == 0, "optional keys are not load failures")
for _, key in controls do
	assert(unsupported(key):match("^rbxasset://textures/"), key)
end
assert(#warnings == 1 and not unsupported("class/Part"), "warn once and preserve the class sprite fallback")

local path = "dex-explorer/assets/studio/fixture_explorer_options.png"
local disk = { [path] = "truncated" }
local writes, registrations = 0, 0
local env = {
	isfile = function() error("unavailable") end,
	readfile = function(name) return disk[name] end,
	writefile = function(name, bytes)
		disk[name] = bytes
		writes += 1
	end,
	getcustomasset = function(name)
		registrations += 1
		if registrations == 1 then error("transient failure") end
		return "local://" .. name
	end,
}
local get = CreateAssetLoader(env, data, RecordWarning)
for _ = 1, 1000 do
	assert(get("explorer/options") == "local://" .. path)
end
assert(disk[path] == files["explorer/options"] and writes == 1 and registrations == 2)
local warm = CreateAssetLoader(env, data, RecordWarning)
assert(warm("explorer/options") == "local://" .. path and writes == 1 and #warnings == 1)
local readOnly = CreateAssetLoader({ readfile = env.readfile, getcustomasset = env.getcustomasset }, data, RecordWarning)
assert(readOnly("explorer/options") == "local://" .. path, "a valid cached icon needs no writer")
disk[path] = "truncated"
local noReader = CreateAssetLoader({
	isfile = function(name) return disk[name] ~= nil end,
	writefile = function(name, bytes) disk[name] = bytes end,
	getcustomasset = function(name) return if disk[name] == files["explorer/options"] then "local://" .. name else "" end,
}, data, RecordWarning)
assert(noReader("explorer/options") == "local://" .. path and #warnings == 1)
env.readfile = nil
assert(warm("explorer/expanded"):match("^local://") and writes == 2, "a broken file probe cannot prevent writing")
env.getcustomasset = function()
	registrations += 1
	return ""
end
local before = registrations
for _ = 1, 1000 do
	assert(warm("explorer/history"):match("^rbxasset://textures/"))
end
assert(registrations == before + 2 and #warnings == 2, "failed registrations must not retry every frame")
env.writefile = function() error("read only") end
assert(warm("explorer/collapsed"):match("^rbxasset://textures/") and #warnings == 2)
print("PASS: local icon repair, bounded retries, cached Player textures and one warning per session")
