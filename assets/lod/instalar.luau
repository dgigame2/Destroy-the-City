-- Coloca as versões simples da cidade no place: ReplicatedStorage.CityLod (o Rojo ao vivo não grava MeshId).
-- Antes: importar assets/lod/CidadeLod.glb no Studio (Importar 3D), com o GRUPO como criador, e deixar o modelo
-- importado em qualquer lugar do place. Depois, no modo Edit, rodar isto na Command Bar e salvar o place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.CityLodConfig)
local found = {}
for _, root in { workspace, ReplicatedStorage, game:GetService("ServerStorage") } do
	for _, part in root:GetDescendants() do
		if part:IsA("MeshPart") and part.Name:match("^L_%w+_%w+$") then
			found[part.Name] = part
		end
	end
end
local missing = {}
for name in Config do
	for _, level in { "Det", "Mid", "Far", "PngF", "PngR" } do
		if not found[`L_{name}_{level}`] then
			table.insert(missing, `L_{name}_{level}`)
		end
	end
end
assert(
	#missing == 0,
	`faltam {#missing} malhas (nada foi trocado): {table.concat(missing, ", ", 1, math.min(#missing, 10))}`
)
local folder = Instance.new("Folder")
folder.Name = "CityLod"
for name, part in found do
	local copy = part:Clone()
	copy.Anchored = true
	copy.Material = Enum.Material.SmoothPlastic
	copy.Color = Color3.new(1, 1, 1)
	copy.DoubleSided = name:match("_Png[FR]$") ~= nil
	copy.CollisionFidelity = Enum.CollisionFidelity.Box
	-- o importador pode pôr a textura em SurfaceAppearance: a malha usa TextureID (mais leve), o PNG reto precisa do recorte
	local surface = copy:FindFirstChildOfClass("SurfaceAppearance")
	local image = if surface then surface.ColorMap else copy.TextureID
	assert(image ~= "", `{name} veio sem textura (nada foi trocado)`)
	if surface then
		surface:Destroy()
	end
	if copy.DoubleSided then
		copy.TextureID = ""
		surface = Instance.new("SurfaceAppearance")
		surface.AlphaMode = Enum.AlphaMode.Transparency
		surface.ColorMap = image
		surface.Parent = copy
	else
		copy.TextureID = image
	end
	copy.Parent = folder
end
local old = ReplicatedStorage:FindFirstChild("CityLod")
if old then
	old:Destroy()
end
folder.Parent = ReplicatedStorage
print(`CityLod: {#folder:GetChildren()} malhas prontas. Salve o place (Ctrl+S).`)
