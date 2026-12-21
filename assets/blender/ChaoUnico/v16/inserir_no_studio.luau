--!strict
-- Inserção do chão único no Studio (rodar com execute_luau, modo Edit, DEPOIS do upload aprovado pelo usuário).
-- Passo a passo: 1) upload de export/ChaoUnico_tudo.fbx (ou .glb) como Model (1 asset) e de ChaoGrama.png como
-- Image (só se o importador não trouxer a textura); 2) insert_asset do Model em Workspace; 3) preencher MODEL_PATH
-- e TEXTURE_ID abaixo e rodar este script. Ele corrige escala/posição pelo manifest (o importador muda escala).
-- Não salva o place: confira e salve à mão (Ctrl+S).

local MODEL_PATH = "Workspace.ChaoUnico_tudo" -- onde o insert_asset deixou o modelo
local TEXTURE_ID = "rbxassetid://80289202172381" -- "rbxassetid://<id>" se precisar repor a textura; vazio = mantém a do import
local VISUAL_ONLY = true -- recomendado: malha só visual; a colisão segue nas peças atuais (invisíveis)
local LAYOUT_VERSION, MAP, SCALE = 16, "GardenVillage", 1.414

-- manifest.json (studs, mundo Roblox). Size.Y = 0 nos blocos planos do campo de fora.
local BLOCKS = {
	ChaoUnico_00 = { Center = Vector3.new(-2467.5, 0.05, -2339.0), Size = Vector3.new(1645.0, 0.0, 1560.0) },
	ChaoUnico_01 = { Center = Vector3.new(-2467.5, 0.05, -779.5), Size = Vector3.new(1645.0, 0.0, 1559.0) },
	ChaoUnico_02 = { Center = Vector3.new(-2467.5, 0.05, 780.0), Size = Vector3.new(1645.0, 0.0, 1560.0) },
	ChaoUnico_03 = { Center = Vector3.new(-2467.5, 0.05, 2339.5), Size = Vector3.new(1645.0, 0.0, 1559.0) },
	ChaoUnico_10 = { Center = Vector3.new(-822.5, 0.05, -2339.0), Size = Vector3.new(1645.0, 0.0, 1560.0) },
	ChaoUnico_11 = { Center = Vector3.new(-822.5, 0.175, -779.5), Size = Vector3.new(1645.0, 0.25, 1559.0) },
	ChaoUnico_12 = { Center = Vector3.new(-822.5, -7.025, 780.0), Size = Vector3.new(1645.0, 21.95, 1560.0) },
	ChaoUnico_13 = { Center = Vector3.new(-822.5, -8.975, 2339.5), Size = Vector3.new(1645.0, 18.05, 1559.0) },
	ChaoUnico_20 = { Center = Vector3.new(822.5, 0.05, -2339.0), Size = Vector3.new(1645.0, 0.0, 1560.0) },
	ChaoUnico_21 = { Center = Vector3.new(822.5, 1.425, -779.5), Size = Vector3.new(1645.0, 2.75, 1559.0) },
	ChaoUnico_22 = { Center = Vector3.new(822.5, -6.375, 780.0), Size = Vector3.new(1645.0, 23.25, 1560.0) },
	ChaoUnico_23 = { Center = Vector3.new(822.5, -8.975, 2339.5), Size = Vector3.new(1645.0, 18.05, 1559.0) },
	ChaoUnico_30 = { Center = Vector3.new(2467.5, 0.05, -2339.0), Size = Vector3.new(1645.0, 0.0, 1560.0) },
	ChaoUnico_31 = { Center = Vector3.new(2467.5, 0.05, -779.5), Size = Vector3.new(1645.0, 0.0, 1559.0) },
	ChaoUnico_32 = { Center = Vector3.new(2467.5, 0.05, 780.0), Size = Vector3.new(1645.0, 0.0, 1560.0) },
	ChaoUnico_33 = { Center = Vector3.new(2467.5, 0.05, 2339.5), Size = Vector3.new(1645.0, 0.0, 1559.0) },
}

local node: Instance = game
for name in string.gmatch(MODEL_PATH, "[^%.]+") do
	node = if node == game then game:GetService(name) else node:FindFirstChild(name) :: Instance
	assert(node, "não achei " .. MODEL_PATH)
end
local baked = workspace:FindFirstChild("BakedMap")
assert(baked, "Workspace.BakedMap não existe (asse o chão antes)")
local old = baked:FindFirstChild("Terrain")
if old then
	old.Parent = game:GetService("ServerStorage") -- guarda a versão anterior em vez de apagar
	old.Name = "Terrain_old"
end
local folder = Instance.new("Folder")
folder.Name = "Terrain"
folder:SetAttribute("TerrainLayoutVersion", LAYOUT_VERSION)
folder:SetAttribute("BakedMap", MAP)
folder:SetAttribute("BakedScale", SCALE)
local found = 0
for _, part in node:GetDescendants() do
	if not part:IsA("MeshPart") then
		continue
	end
	local key = string.match(part.Name, "ChaoUnico_%d%d")
	local spec = key and BLOCKS[key]
	if not spec then
		warn("[ChaoUnico] peça sem bloco no manifest: " .. part:GetFullName())
		continue
	end
	found += 1
	part.Name = key :: string
	part.Size = Vector3.new(spec.Size.X, math.max(spec.Size.Y, 0.001), spec.Size.Z)
	part.CFrame = CFrame.new(spec.Center)
	part.Anchored = true
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	if TEXTURE_ID ~= "" then
		part.TextureID = TEXTURE_ID
	end
	if VISUAL_ONLY then
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	else
		part.CanCollide, part.CanQuery, part.CanTouch = true, true, true
		part.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
	end
	part.Parent = folder
end
folder.Parent = baked
node:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("ChaoUnico: inserir Terrain")
return string.format("ChaoUnico: %d/16 blocos em Workspace.BakedMap.Terrain", found)
