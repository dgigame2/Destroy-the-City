-- Coloca os modelos de perto otimizados no place: ReplicatedStorage.CityNear (o Rojo ao vivo não grava MeshId).
-- Antes: importar assets/perto/CidadePerto.glb no Studio (Importar 3D), com o GRUPO como criador, e deixar o modelo
-- importado no Workspace. Depois, no modo Edit, rodar isto na Command Bar e salvar o place.
-- Desfazer: apagar ReplicatedStorage.CityNear e WindMotionMeshes (o jogo volta sozinho aos modelos originais).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.CityNearConfig)
local found = {}
for _, part in workspace:GetDescendants() do
	if part:IsA("MeshPart") and part.Name:match("^[NO]_%w+_%w+$") then
		found[part.Name] = part
	end
end
local folder = Instance.new("Folder")
folder.Name = "CityNear"
local missing = {}
-- o importador pode pôr a textura em SurfaceAppearance: aqui vale TextureID (mais leve)
local function ready(part: MeshPart, painted: boolean): MeshPart
	local copy = part:Clone()
	copy.Anchored = true
	copy.Material = Enum.Material.SmoothPlastic
	copy.Color = Color3.new(1, 1, 1)
	copy.CollisionFidelity = Enum.CollisionFidelity.Box
	local surface = copy:FindFirstChildOfClass("SurfaceAppearance")
	local image = if surface then surface.ColorMap else copy.TextureID
	if surface then
		surface:Destroy()
	end
	assert(not painted or image ~= "", `{part.Name} veio sem textura (nada foi trocado)`)
	copy.TextureID = if painted then image else ""
	return copy
end
for _, pieces in Config do
	for _, piece in pieces do
		local part = found[piece.Mesh]
		if not part then
			table.insert(missing, piece.Mesh)
			continue
		end
		ready(part, piece.Role == nil).Parent = folder
	end
end
assert(
	#missing == 0,
	`faltam {#missing} malhas (nada foi trocado): {table.concat(missing, ", ", 1, math.min(#missing, 10))}`
)
-- malhas das animações dos objetos (WindMotionPlayer); sem elas o jogo monta cada uma na hora
local motion = Instance.new("Folder")
motion.Name = "WindMotionMeshes"
for name, part in found do
	if name:match("^O_") then
		ready(part, true).Parent = motion
	end
end
for _, new in { folder, motion } do
	local old = ReplicatedStorage:FindFirstChild(new.Name)
	if old then
		old:Destroy()
	end
	new.Parent = ReplicatedStorage
end
print(
	`CityNear: {#folder:GetChildren()} malhas e {#motion:GetChildren()} de animação prontas. Salve o place (Ctrl+S).`
)
