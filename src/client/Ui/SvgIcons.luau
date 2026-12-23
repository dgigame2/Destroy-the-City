--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared.Config.EmojiArtConfig)

local SvgIcons = {}

-- Give hidden popup/menu art a chance to load; never block initialization or remove the fallback.
task.defer(function()
	local assets = {}
	for _, id in Art do
		if id ~= "" then
			table.insert(assets, id)
		end
	end
	if #assets > 0 then
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(assets)
		end)
	end
end)

function SvgIcons.id(key: string): string
	return Art[key] or ""
end

function SvgIcons.image(parent: Instance, name: string, size: UDim2, z: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.Size = size
	image.BackgroundTransparency = 1
	image.BorderSizePixel = 0
	image.Active = false
	image.Interactable = false
	image.ScaleType = Enum.ScaleType.Fit
	image.ZIndex = z
	image.Parent = parent
	return image
end

-- Keep the glyph while an image is missing, queued, blocked or still downloading.
function SvgIcons.loaded(image: ImageLabel, callback: (boolean) -> ())
	local function sync()
		callback(image.Image ~= "" and image.IsLoaded)
	end
	image:GetPropertyChangedSignal("Image"):Connect(sync)
	image:GetPropertyChangedSignal("IsLoaded"):Connect(sync)
	sync()
end

-- Keep orientation and movement in a common parent; the fallback can use its old art and rotation.
-- art = outra arte do EmojiArtConfig, em cinza: sai na cor do glifo (setas de guia do tutorial).
function SvgIcons.arrow(
	parent: Instance,
	fallback: TextLabel,
	offset: number,
	glyphRotation: number?,
	art: string?
): Frame
	local root = Instance.new("Frame")
	root.Name = fallback.Name
	root.AnchorPoint = fallback.AnchorPoint
	root.Position = fallback.Position
	root.Size = fallback.Size
	root.ZIndex = fallback.ZIndex
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Active = false
	root.Interactable = false

	fallback.Name = "Fallback"
	fallback.AnchorPoint = Vector2.zero
	fallback.Position = UDim2.fromScale(0, 0)
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.Rotation = glyphRotation or 0
	fallback.Parent = root

	local image = SvgIcons.image(root, "Art", UDim2.fromScale(1, 1), root.ZIndex)
	image.Rotation = offset
	SvgIcons.loaded(image, function(ready)
		fallback.Visible = not ready -- a imagem fica visível: escondida, ela nem começa a baixar
	end)
	if art then
		image.ImageColor3 = fallback.TextColor3
	end
	image.Image = SvgIcons.id(art or "Arrow")
	root.Parent = parent
	return root
end

-- An inline badge reserves the same square for the asset and its original text fallback.
function SvgIcons.badge(parent: Instance, key: string, fallback: TextLabel, side: number): Frame
	local root = Instance.new("Frame")
	root.Name = key
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(side, side)
	root.ZIndex = fallback.ZIndex
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.Parent = root
	local image = SvgIcons.image(root, "Art", UDim2.fromScale(1, 1), root.ZIndex)
	SvgIcons.loaded(image, function(ready)
		fallback.Visible = not ready -- a imagem fica visível: escondida, ela nem começa a baixar
	end)
	image.Image = SvgIcons.id(key)
	root.Parent = parent
	return root
end

return SvgIcons
