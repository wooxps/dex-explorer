--!strict

local Main, service, env, StudioAssetData

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	service = deps.service
	env = deps.env
	StudioAssetData = deps.StudioAssetData
end

------------------------------ Module ------------------------------

type StudioIcon = {
	Image: string,
	ImageRectOffset: Vector2,
	ImageRectSize: Vector2,
}

local function CreateModule(): any
	local Icons = {}
	Main.StudioAssets = {}
	local PlayerTextures = table.freeze({
		["explorer/collapsed"] = "collapsibleArrowRight",
		["explorer/expanded"] = "collapsibleArrowDown",
		["explorer/history"] = "StudioSharedUI/Undo",
		["explorer/options"] = "StudioSharedUI/MeatballMenu",
		["explorer/clear"] = "StudioSharedUI/close",
		["explorer/previous"] = "ui/MenuBar/arrow_up",
		["explorer/next"] = "ui/MenuBar/arrow_down",
		["explorer/selectall"] = "StudioSharedUI/list",
		["explorer/refresh"] = "ui/LoadingScreen/LoadingSpinner",
		["explorer/loadingSpinner"] = "ui/LoadingScreen/LoadingSpinner",
		["native/explorer/checked"] = "FaceControlsEditor/checkbox_checked",
		["native/explorer/unchecked"] = "FaceControlsEditor/checkbox_unchecked",
		["native/scroll/up"] = "ui/MenuBar/arrow_up",
		["native/scroll/down"] = "ui/MenuBar/arrow_down",
		["native/panel-v2/close-dark"] = "StudioSharedUI/close",
		["native/panel-v2/close-light"] = "StudioSharedUI/close",
		["native/panel-v2/dropdown-dark"] = "DevConsole/ArrowDown",
		["native/panel-v2/dropdown-light"] = "DevConsole/ArrowDown",
		["native/editor/submenu"] = "collapsibleArrowRight",
		["nav/settings"] = "ui/Settings/MenuBarIcons/GameSettingsTab",
		["prop/checkbox_on"] = "FaceControlsEditor/checkbox_checked",
		["prop/checkbox_off"] = "FaceControlsEditor/checkbox_unchecked",
		["prop/checkbox_mix"] = "DevConsole/Minimize",
	})
	local warnedAboutIcons = false

	local function CachedIconMatches(path: string, data: string): boolean
		if env.readfile then
			local ok, contents = pcall(env.readfile, path)
			return ok and contents == data
		end
		if env.isfile then
			local ok, exists = pcall(env.isfile, path)
			return ok and exists == true
		end
		return false
	end

	local function LoadStudioIcon(path: string, data: string): (string?, string?)
		if not env.getcustomasset then
			return nil, "getcustomasset unavailable"
		end
		local cached = CachedIconMatches(path, data)
		if not cached then
			if not env.writefile then
				return nil, "writefile unavailable"
			end
			local ok, written = pcall(env.writefile, path, data)
			if not ok or written == false then
				return nil, "could not write icon cache"
			end
		end
		for attempt = 1, 2 do

			if attempt == 2 and cached and not env.readfile and env.writefile then
				pcall(env.writefile, path, data)
			end
			local ok, asset = pcall(env.getcustomasset, path)
			if ok and type(asset) == "string" and asset ~= "" then
				return asset, nil
			end
		end
		return nil, "getcustomasset failed"
	end

	Icons.SetupStudioAssets = function(): ()
		if not StudioAssetData or not StudioAssetData.files or not env.writefile or not env.getcustomasset then
			return
		end
		if env.makefolder then
			for _, path in ipairs({ "dex-explorer", "dex-explorer/assets", "dex-explorer/assets/studio" }) do
				pcall(env.makefolder, path)
			end
		end
	end
	Icons.GetStudioAsset = function(key: string): string?
		local cached = Main.StudioAssets[key]
		if cached ~= nil then
			return cached or nil
		end
		local data = StudioAssetData and StudioAssetData.files and StudioAssetData.files[key]
		if not data then
			return nil
		end
		local version = if key == "class/UIFlexItem" or key == "class/AnimationConstraint"
			or key == "native/explorer/indent_guide" or key == "native/explorer/unchecked" or key == "explorer/loadingSpinner"
			then "studio-750" else StudioAssetData.version
		local filename = (version .. "_" .. key):gsub("[^%w%._%-]", "_") .. ".png"
		local path = "dex-explorer/assets/studio/" .. filename
		local asset, reason = LoadStudioIcon(path, data)
		if not asset then
			if not warnedAboutIcons then
				warnedAboutIcons = true
				warn("[Dex Explorer] " .. tostring(reason) .. " (" .. key .. "). Using fallback icons where available.")
			end
			local texture = PlayerTextures[key]
			asset = texture and "rbxasset://textures/" .. texture .. ".png"
		end
		Main.StudioAssets[key] = asset or false
		return asset
	end

	local iconAtlas
	local sprites: { [string]: StudioIcon } = {}
	local loadingAtlas = false

	Icons.StartIconAtlas = function(): ()
		local ok, atlas = pcall(Main.LoadModule, "StudioIconAtlas")
		if not ok then return end
		loadingAtlas = true
		task.spawn(function()
			-- Preloading the bare ID reports failure in Studio even when the texture loads.
			local probe = Instance.new("ImageLabel")
			probe.Image = atlas.Image
			local loaded = false
			local success = pcall(function()
				service.ContentProvider:PreloadAsync({ probe }, function(_, status)
					loaded = status == Enum.AssetFetchStatus.Success
				end)
			end)
			probe:Destroy()
			if success and loaded then iconAtlas = atlas end
			loadingAtlas = false
		end)
	end

	Icons.GetStudioIcon = function(key: string): (StudioIcon | string)?
		local cached = sprites[key]
		if cached then return cached end
		local rect = iconAtlas and iconAtlas.Rects[key]
		if not rect then return Main.GetStudioAsset(key) end
		local icon = table.freeze({
			Image = iconAtlas.Image,
			ImageRectOffset = Vector2.new(rect[1], rect[2]),
			ImageRectSize = Vector2.new(rect[3], rect[4]),
		})
		sprites[key] = icon
		return icon
	end

	Icons.IsIconAtlasPending = function(): boolean
		return loadingAtlas
	end

	return table.freeze(Icons)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
