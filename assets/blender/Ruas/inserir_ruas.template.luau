-- GERADO por build_ruas.py a partir de inserir_ruas.template.luau (edite o template, não o .luau gerado).
-- Monta Workspace.BakedMap.Streets com as MeshParts das ruas únicas. Rodar no Studio (Edit, Command Bar ou execute_luau)
-- SÓ DEPOIS do upload aprovado pelo usuário:
--   1. Upload (Open Cloud, assetType Model) de cada export/<nome>.fbx -> insert_asset em Workspace.StreetsImport (Folder).
--   2. Upload (assetType Image) dos 3 PNG de textura/final/ -> cole os ids em IMAGES abaixo.
--   3. Rode este script. Ele acha cada bloco pelo nome, força Size/Position do manifest (corrige escala do importador),
--      aplica as propriedades e move para BakedMap.Streets. Depois: Reassar o chão no plugin City Preview
--      (BakedSingleStreets), senão o cliente ignora a pasta Streets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local IMAGES = {
	StreetAsphalt = "rbxassetid://PREENCHER", -- textura/final/streets_asfalto_atlas.png
	StreetWalk = "rbxassetid://PREENCHER", -- textura/final/streets_calcada.png
	StreetRunway = "rbxassetid://PREENCHER", -- textura/final/streets_runway_atlas.png
}
local COLORS = {
--@COLORS@
}
local BLOCKS = {
--@BLOCKS@
}

for kind, id in IMAGES do
	assert(not string.find(id, "PREENCHER"), "falta o id da imagem de " .. kind)
end
local source = workspace:FindFirstChild("StreetsImport")
assert(source, "insira os modelos do upload em Workspace.StreetsImport primeiro")
local baked = workspace:FindFirstChild("BakedMap")
assert(baked, "Workspace.BakedMap não existe: asse o chão antes")
local CityConfig = require(ReplicatedStorage.Shared.Config.CityConfig)

-- nome exato primeiro; senão o importador pode ter chamado de <nome>_mesh / <nome>.001
local function find(name: string): MeshPart?
	local loose
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			if d.Name == name then
				return d
			elseif string.sub(d.Name, 1, #name + 1) == name .. "_" or string.sub(d.Name, 1, #name + 1) == name .. "." then
				loose = loose or d
			end
		end
	end
	return loose
end

local parts, problems = {}, {}
for _, b in BLOCKS do
	local part = find(b.name)
	if not part then
		table.insert(problems, "faltou " .. b.name)
		continue
	end
	-- proporção em planta tem que bater (eixos trocados = importador girou o bloco)
	local m = part.MeshSize
	local want = b.size.X / b.size.Z
	local have = m.X / m.Z
	if math.abs(have / want - 1) > 0.02 then
		table.insert(problems, string.format("%s: proporção X/Z %.3f, esperado %.3f (girado?)", b.name, have, want))
	end
	parts[b.name] = { part = part, block = b }
end
if #problems > 0 then
	error("nada foi mudado:\n" .. table.concat(problems, "\n"))
end

local old = baked:FindFirstChild("Streets")
if old then
	old.Parent = nil -- Ctrl+Z traz de volta
end
local folder = Instance.new("Folder")
folder.Name = "Streets"
folder:SetAttribute("StreetsLayoutVersion", CityConfig.LayoutVersion)
folder:SetAttribute("BakedMap", "GardenVillage")
folder:SetAttribute("BakedScale", 1.414)
for _, b in BLOCKS do
	local part = parts[b.name].part
	part.Name = b.name
	part.Anchored = true
	part.CanCollide = true
	part.CanQuery = true
	part.CanTouch = true
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = COLORS[b.kind] -- textura é opaca: a cor só aparece se a textura não carregar
	part.TextureID = IMAGES[b.kind]
	part.Transparency = 0
	part.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
	part.Size = b.size
	part.CFrame = CFrame.new(b.center)
	part.Parent = folder
end
folder.Parent = baked
if #source:GetDescendants() == 0 or not source:FindFirstChildWhichIsA("MeshPart", true) then
	source:Destroy()
end
ChangeHistoryService:SetWaypoint("Ruas únicas em BakedMap.Streets")
print(string.format("[Ruas] %d MeshParts em BakedMap.Streets (LayoutVersion %d). Reasse o chão no City Preview.", #BLOCKS, CityConfig.LayoutVersion))
