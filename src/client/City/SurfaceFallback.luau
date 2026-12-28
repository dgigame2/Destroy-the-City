--!strict
-- Somente clones visuais. O pacote PBR não é legível pelo cliente. Guarde a imagem de cor
-- na peça e use o aviso detalhado do motor como sinal adicional para retirar o material.
local ContentProvider = game:GetService("ContentProvider")
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local failurePath = require(ReplicatedStorage.Shared.Logic.SurfaceFailure)

local SurfaceFallback = {}
local watched: { [SurfaceAppearance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local failed: { [string]: boolean } = {}

local function recover(surface: SurfaceAppearance)
	local part = surface.Parent
	if not part or not part:IsA("MeshPart") or not watched[surface] then
		return
	end
	local uri = part.TextureID
	watched[surface] = false
	task.defer(function()
		local loaded = false
		-- Um URI sozinho não especifica que queremos a representação de imagem.
		local image = Instance.new("ImageLabel")
		image.Image = if uri == "" then "rbxasset://textures/face.png" else uri
		local ok = pcall(function()
			ContentProvider:PreloadAsync({ image }, function(_, status)
				loaded = status == Enum.AssetFetchStatus.Success
			end)
		end)
		image:Destroy()
		if surface.Parent ~= part or part.TextureID ~= uri then
			return
		end
		if not ok or not loaded then
			watched[surface] = true
			return
		end
		if uri == "" then
			if part.Name ~= "Head" or part:FindFirstChildOfClass("Decal") then
				return
			end
			local face = Instance.new("Decal")
			face.Name = "face"
			face.Texture = "rbxasset://textures/face.png"
			face.Parent = part
		elseif part.Name ~= "Head" then
			failed[uri] = true
			part.Color = surface.Color
		end
		surface:Destroy()
	end)
end

function SurfaceFallback.watch(part: Instance?, useColorOnly: boolean?)
	if not part or not part:IsA("MeshPart") then
		return
	end
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	if not surface or watched[surface] ~= nil then
		return
	end
	if part.TextureID == "" then
		local ok, uri = pcall(function()
			return surface.ColorMapContent.Uri
		end)
		if ok and uri and uri ~= "" then
			part.TextureID = uri
		elseif part.Name ~= "Head" or part:FindFirstChildOfClass("Decal") then
			return
		end
	end
	-- O dragão no Low usa a imagem de cor já identificada. Não depende do aviso
	-- de falha do pacote nem carrega mapas de brilho no clone que vai para a cena.
	if useColorOnly and part.TextureID ~= "" then
		part.Color = surface.Color
		surface:Destroy()
		return
	end
	watched[surface] = true
	if failed[part.TextureID] then
		recover(surface)
	end
end

LogService.MessageOut:Connect(function(message, kind)
	if kind ~= Enum.MessageType.MessageError and kind ~= Enum.MessageType.MessageWarning then
		return
	end
	local path = failurePath(message)
	if path then
		for surface, active in watched do
			if active and surface:GetFullName() == path then
				recover(surface)
			end
		end
	end
end)

return SurfaceFallback
