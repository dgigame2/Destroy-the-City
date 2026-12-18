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
	StreetAsphalt = Color3.fromRGB(196, 174, 142),
	StreetWalk = Color3.fromRGB(236, 232, 222),
	StreetRunway = Color3.fromRGB(84, 86, 96),
}
local BLOCKS = {
	{ name = "StreetAsphalt_1", kind = "StreetAsphalt", center = Vector3.new(-695.0, 0.1813, -505.072), size = Vector3.new(1070.0, 0.3625, 1107.856) },
	{ name = "StreetAsphalt_2", kind = "StreetAsphalt", center = Vector3.new(532.0957, 0.1813, -576.0), size = Vector3.new(1407.8085, 0.3625, 960.0) },
	{ name = "StreetAsphalt_3", kind = "StreetAsphalt", center = Vector3.new(481.5, 0.1813, 479.477), size = Vector3.new(1509.0, 0.3625, 1195.046) },
	{ name = "StreetAsphalt_4", kind = "StreetAsphalt", center = Vector3.new(-693.5, 0.1813, 542.5), size = Vector3.new(1067.0, 0.3625, 1021.0) },
	{ name = "StreetWalk_1", kind = "StreetWalk", center = Vector3.new(-570.0, 0.156, -589.9546), size = Vector3.new(1326.0, 0.312, 944.0908) },
	{ name = "StreetWalk_2", kind = "StreetWalk", center = Vector3.new(544.5, 0.156, -586.5), size = Vector3.new(1383.0, 0.312, 945.0) },
	{ name = "StreetWalk_3", kind = "StreetWalk", center = Vector3.new(-619.5, 0.156, 456.0), size = Vector3.new(1227.0, 0.312, 1182.0) },
	{ name = "StreetWalk_4", kind = "StreetWalk", center = Vector3.new(477.0, 0.156, 399.0), size = Vector3.new(1512.0, 0.312, 1350.0) },
	{ name = "StreetRunway_1", kind = "StreetRunway", center = Vector3.new(-76.5, 0.06, 535.5), size = Vector3.new(1341.0, 0.12, 969.0) },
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
