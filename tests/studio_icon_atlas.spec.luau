--!strict

local key = "explorer/expanded"
local function Provider(status: Enum.AssetFetchStatus): any
	return {
		PreloadAsync = function(_, sources, callback)
			assert(#sources == 1 and sources[1]:IsA("ImageLabel") and sources[1].Image == sheet.Image)
			callback(sheet.Image, status)
		end,
	}
end
assert(LoadIcons({})(key) == "local://" .. key, "unavailable content service")
assert(LoadIcons(Provider(Enum.AssetFetchStatus.Failure))(key) == "local://" .. key, "denied sheet")
local getIcon = LoadIcons(Provider(Enum.AssetFetchStatus.Success))
assert(getIcon("other") == "local://other")
local sprite = getIcon(key)
assert(sprite == getIcon(key) and sprite.Image == sheet.Image)
assert(getIcon("class/Light/Folder").Image == sprite.Image)
for name, rect in sheet.Rects do
	local icon = getIcon(name)
	assert(icon.Image == sheet.Image and icon.ImageRectOffset.X == rect[1] and icon.ImageRectOffset.Y == rect[2], name)
	assert(icon.ImageRectSize.X == rect[3] and icon.ImageRectSize.Y == rect[4], name)
	assert(rect[1] >= 0 and rect[2] >= 0 and rect[3] > 0 and rect[4] > 0, name)
	assert(rect[1] + rect[3] <= 1024 and rect[2] + rect[4] <= 1024, name)
end
local row = Create("ImageLabel", { Image = sprite })
local clone = Create("ImageButton", { Image = sprite, Parent = row })
assert(clone.Parent == row)
assert(row.Image == sheet.Image and clone.Image == sheet.Image)
assert(row.ImageRectSize == sprite.ImageRectSize and clone.ImageRectOffset == sprite.ImageRectOffset)
local controls = getIcon("export/dialog-controls-v1")
local glyph = IconProps({ Image = controls, ImageRectOffset = Vector2.new(4, 2), ImageRectSize = Vector2.new(12, 12) })
assert(glyph.ImageRectOffset == controls.ImageRectOffset + Vector2.new(4, 2))
assert(glyph.ImageRectSize == Vector2.new(12, 12))
SetIcon(row, getIcon("explorer/collapsed"))
assert(row.ImageRectOffset ~= sprite.ImageRectOffset)
SetIcon(row, "thumbnail")
assert(row.Image == "thumbnail" and row.ImageRectSize == Vector2.zero and row.ImageRectOffset == Vector2.zero)
print("PASS: icon sheet resolution, caching, image labels and buttons, thumbnail reuse and failed preload fallback")
