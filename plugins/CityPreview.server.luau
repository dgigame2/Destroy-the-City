--!strict
-- City Preview v2 (plugin do Studio, só no modo Edit). Guia: docs/EDITAR-MAPA.md
-- * Desenha sozinho a cidade que o jogo gera por código em Workspace.CityPreview (Archivable=false: não vai ao
--   arquivo nem ao Play) e mantém os prédios num raio em volta da câmera (atributo PreviewRadius de Workspace.MapEdits).
-- * O usuário apaga, move ou gira prédios do preview; "Salvar edições" grava a lista no ModuleScript
--   ReplicatedStorage.Shared.Config.MapEditsData (o jogo aplica em CityWorld.layout, servidor e cliente) e uma cópia
--   em texto em ReplicatedStorage.MapEditsExport (para levar ao repo se o Rojo não sincronizar de volta).
-- * "Assar chão e praça" grava chão, ruas, costa, decoração e praça segura como peças NORMAIS em Workspace.BakedMap
--   (salvas no place, editáveis à mão); o jogo usa essas peças em vez de gerar (CityClient.build). Prédios seguem pelo preview.
-- Cada prédio leva os atributos Template, X, Z, Rotation ORIGINAIS (chave estável, Logic/MapEdits.key).
-- shortcut: require guarda o módulo da 1ª vez; se o código da cidade mudar, reabra o Studio (MapEditsData é relido sempre).

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ScriptEditorService = game:GetService("ScriptEditorService")
local Workspace = game:GetService("Workspace")

if RunService:IsRunning() then
	return -- no Play o jogo monta a cidade de verdade
end

local DEFAULT_RADIUS = 250
local MAX_PARTS = 30000 -- shortcut: teto fixo de peças dos prédios; subir se o PC aguentar
local CHECK_EVERY = 1 -- segundos entre olhadas na câmera
local MOVE_STEP = 40 -- a câmera andou isso (studs) -> atualiza os prédios
local EPS = 0.05 -- studs: menos que isso = não mexeu
local CONFIRM_SECONDS = 6 -- assar/remover por cima do BakedMap pede um 2º clique nesse tempo

local toolbar = plugin:CreateToolbar("City Preview")
local refreshButton = toolbar:CreateButton("CityPreviewRefresh", "Refaz a pré-visualização inteira", "", "Atualizar")
local saveButton = toolbar:CreateButton(
	"CityPreviewSave",
	"Grava os prédios apagados/movidos/girados em Shared.Config.MapEditsData (vale no Play)",
	"",
	"Salvar edições"
)
local discardButton =
	toolbar:CreateButton("CityPreviewDiscard", "Desfaz o que não foi salvo (volta ao último salvo)", "", "Descartar edições")
local toggleButton = toolbar:CreateButton("CityPreviewToggle", "Liga/desliga a pré-visualização", "", "Ligar/Desligar")
local bakeButton = toolbar:CreateButton(
	"CityPreviewBake",
	"Grava chão, ruas, costa e praça segura em Workspace.BakedMap (peças normais, o jogo usa). Reassar APAGA as edições à mão no BakedMap",
	"",
	"Assar chão e praça"
)
local unbakeButton = toolbar:CreateButton(
	"CityPreviewUnbake",
	"Apaga Workspace.BakedMap: o jogo volta a gerar o chão por código",
	"",
	"Remover chão assado"
)
local unbakeStreetsButton = toolbar:CreateButton(
	"CityPreviewUnbakeStreets",
	"Apaga Workspace.BakedMap.Streets (ruas únicas do Blender); depois reasse o chão para as ruas por peça voltarem",
	"",
	"Remover ruas únicas"
)
for _, button in { refreshButton, saveButton, discardButton, toggleButton, bakeButton, unbakeButton, unbakeStreetsButton } do
	button.ClickableWhenViewportHidden = true
end

type City = { CityWorld: any, MapEdits: any, map: any, scale: number, layout: any }
type Entry = { Model: Model?, Raw: any, X: number, Z: number, R: number, Parts: number }

local enabled = plugin:GetSetting("CityPreviewEnabled") ~= false
local city: City? = nil
local drawn: { [string]: Entry } = {} -- chave -> prédio desenhado (Model nil = removido por edição salva)
local saved: { any } = {} -- edições gravadas (lidas do módulo)
local partsTotal = 0
local lastAt: Vector3? = nil
local busy, unloaded, capWarned = false, false, false
local lastError: string? = nil

toggleButton:SetActive(enabled)

local function config(): Instance?
	local s = ReplicatedStorage:FindFirstChild("Shared")
	return s and s:FindFirstChild("Config")
end

local function dataModule(): ModuleScript?
	local c = config()
	local m = c and c:FindFirstChild("MapEditsData")
	return if m and m:IsA("ModuleScript") then m else nil
end

-- a cópia lê o Source de agora (require do original guarda a 1ª versão)
local function readSaved(): { any }
	local m = dataModule()
	if m == nil then
		return {}
	end
	local export = ReplicatedStorage:FindFirstChild("MapEditsExport")
	if export and export:IsA("StringValue") and export.Value ~= m.Source then
		warn(
			"[City Preview] MapEditsData mudou (o Rojo trouxe a versão do repo?) e é diferente do último Salvar."
				.. " O último Salvar está em ReplicatedStorage.MapEditsExport: peça para levar ao repo."
		)
	end
	local copy = m:Clone()
	local ok, list = pcall(require, copy)
	copy:Destroy()
	if not ok or type(list) ~= "table" then
		warn("[City Preview] MapEditsData com erro, uso lista vazia:", list)
		return {}
	end
	return list
end

-- Mesma escolha do MatchService.run: mapa do RunConfig e escala da dificuldade. Layout SEM as edições.
local function generate(): City
	local found = ReplicatedStorage:FindFirstChild("Shared")
	assert(found, "ReplicatedStorage.Shared não existe: ligue o Rojo antes")
	local s = found :: any -- módulo faltando dá erro com o nome dele
	local RunConfig = require(s.Config.RunConfig) :: any
	local DifficultyConfig = require(s.Config.DifficultyConfig) :: any
	local MapConfig = require(s.Config.MapConfig) :: any
	local CityWorld = require(s.City.CityWorld) :: any
	local map = CityWorld.map(RunConfig.City.Map) or MapConfig[1]
	local scale = DifficultyConfig[1].MapScale
	for _, d in DifficultyConfig do
		if d.Id == RunConfig.City.Difficulty then
			scale = d.MapScale
		end
	end
	return {
		CityWorld = CityWorld,
		MapEdits = require(s.Logic.MapEdits) :: any,
		map = map,
		scale = scale,
		layout = CityWorld.layout(map, scale, true, true),
	}
end

local function root(): Instance
	local r = Workspace:FindFirstChild("CityPreview")
	if r == nil then
		r = Instance.new("Folder")
		r.Name = "CityPreview"
		r.Archivable = false
		r.Parent = Workspace
	end
	return r :: Instance
end

local function folder(name: string): Instance
	local r = root()
	local f = r:FindFirstChild(name)
	if f == nil then
		f = Instance.new("Folder")
		f.Name = name
		f.Archivable = false
		f.Parent = r
	end
	return f :: Instance
end

-- nada da pré-visualização vai para o arquivo nem para o Play; locked = chão não seleciona no clique
local function hide(item: Instance, locked: boolean): number
	local parts = 0
	item.Archivable = false
	for _, d in item:GetDescendants() do
		d.Archivable = false
		if d:IsA("BasePart") then
			parts += 1
			d.Locked = locked
		end
	end
	return parts
end

local function yawOf(cf: CFrame): number
	local _, y = cf:ToEulerAnglesYXZ()
	return (math.round(math.deg(y) * 10) / 10) % 360
end

local function moved(cf: CFrame, x: number, z: number, r: number): boolean
	local d = math.abs((yawOf(cf) - r) % 360)
	return math.abs(cf.X - x) > EPS or math.abs(cf.Z - z) > EPS or math.min(d, 360 - d) > 0.5
end

-- mexido e ainda não salvo (apagado, movido ou girado)
local function dirty(e: Entry): boolean
	local m = e.Model
	if m == nil then
		return false
	end
	return not m:IsDescendantOf(Workspace) or moved(m:GetPivot(), e.X, e.Z, e.R)
end

local function anyDirty(): boolean
	for _, e in drawn do
		if dirty(e) then
			return true
		end
	end
	return false
end

local function clear()
	local r = Workspace:FindFirstChild("CityPreview")
	if r then
		r:Destroy()
	end
	table.clear(drawn)
	partsTotal, lastAt, city, capWarned = 0, nil, nil, false
end

local function drawOne(c: City, key: string, raw: any, edit: any, parent: Instance)
	if edit and edit.Remove then
		drawn[key] = { Model = nil, Raw = raw, X = raw.X, Z = raw.Z, R = raw.Rotation, Parts = 0 }
		return
	end
	local p = raw
	if edit then
		p = table.clone(raw)
		p.X, p.Z, p.Rotation = edit.NewX or raw.X, edit.NewZ or raw.Z, edit.NewRotation or raw.Rotation
	end
	local model = c.CityWorld.building(c.map, p, 0) :: Model
	model:SetAttribute("BuildingId", nil) -- o id do jogo muda com as edições; a chave é Template + X + Z
	model:SetAttribute("X", raw.X)
	model:SetAttribute("Z", raw.Z)
	model:SetAttribute("Rotation", raw.Rotation)
	local parts = hide(model, false)
	model.Parent = parent
	partsTotal += parts
	drawn[key] = { Model = model, Raw = raw, X = p.X, Z = p.Z, R = p.Rotation, Parts = parts }
end

local function radius(): number
	local edits = Workspace:FindFirstChild("MapEdits")
	return (edits and tonumber(edits:GetAttribute("PreviewRadius"))) or DEFAULT_RADIUS
end

-- Prédios em volta da câmera: tira os longe (se não foram mexidos) e põe os novos perto, do mais perto ao mais longe.
local function updateBuildings(force: boolean)
	local c = city :: City
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local at = camera.CFrame.Position
	local last = lastAt
	if not force and last and Vector2.new(at.X - last.X, at.Z - last.Z).Magnitude < MOVE_STEP then
		return
	end
	lastAt = at
	local r = radius()
	local function dist(p: any): number
		return math.sqrt((p.X - at.X) ^ 2 + (p.Z - at.Z) ^ 2)
	end
	for key, e in drawn do
		if dist(e.Raw) > r * 1.15 and not dirty(e) then
			if e.Model then
				e.Model:Destroy()
			end
			partsTotal -= e.Parts
			drawn[key] = nil
		end
	end
	local near = {}
	for _, p in c.layout.Placements do
		local d = dist(p)
		if d <= r then
			local key = c.MapEdits.key(p.Template, p.X, p.Z)
			if drawn[key] == nil then
				table.insert(near, { key = key, p = p, d = d })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	local byKey = c.MapEdits.index(saved)
	local parent = folder("Buildings")
	for i, item in near do
		if partsTotal >= MAX_PARTS then
			if not capWarned then
				warn(string.format("[City Preview] teto de %d peças: chegue a câmera mais perto ou baixe PreviewRadius", MAX_PARTS))
				capWarned = true
			end
			break
		end
		drawOne(c, item.key, item.p, byKey[item.key], parent)
		if i % 25 == 0 then
			task.wait()
		end
	end
end

local function build()
	local started = os.clock()
	clear()
	if Workspace:FindFirstChild("MapEdits") == nil then
		local edits = Instance.new("Folder")
		edits.Name = "MapEdits"
		edits:SetAttribute("PreviewRadius", DEFAULT_RADIUS)
		edits.Parent = Workspace
	end
	saved = readSaved()
	local c = generate()
	city = c
	local parts = 0
	local baked = Workspace:FindFirstChild("BakedMap")
	if baked == nil or baked:FindFirstChild("Ground") == nil then -- assado: o chão já está no place, não duplica
		local ground = folder("City")
		-- ruas únicas (BakedMap.Streets) já estão no place: o preview não desenha as ruas por peça por cima delas
		local streets = baked ~= nil and baked:FindFirstChild("Streets") ~= nil
		c.CityWorld.terrain(c.map, c.layout, ground, true, streets)
		if baked ~= nil and baked:FindFirstChild("Terrain") ~= nil then -- chão único: o preview não duplica o visual
			c.CityWorld.hideUnderTerrain(ground:FindFirstChild("Ground") :: Instance)
		end
		parts = hide(ground, true)
	end
	updateBuildings(true)
	print(
		string.format(
			"[City Preview] cidade pronta: chão %d peças, prédios %d peças, %d edições salvas (%.1f s)",
			parts,
			partsTotal,
			#saved,
			os.clock() - started
		)
	)
end

local function writeSource(text: string)
	local m = dataModule()
	assert(m, "Shared.Config.MapEditsData não existe: ligue o Rojo (ligar-rojo.bat) e conecte")
	local ok, err = pcall(function()
		ScriptEditorService:UpdateSourceAsync(m, function()
			return text
		end)
	end)
	if not ok then
		warn("[City Preview] UpdateSourceAsync falhou, gravo direto:", err)
		m.Source = text
	end
	local export = ReplicatedStorage:FindFirstChild("MapEditsExport")
	if export == nil then
		export = Instance.new("StringValue")
		export.Name = "MapEditsExport"
		export.Parent = ReplicatedStorage
	end
	(export :: StringValue).Value = text
end

local function save()
	local c = city
	assert(c, "a pré-visualização não está pronta")
	local out = c.MapEdits.index(saved)
	local removed, changed = 0, 0
	for key, e in drawn do
		local m, raw = e.Model, e.Raw
		if m == nil then
			continue -- removido numa edição salva antes
		end
		if not m:IsDescendantOf(Workspace) then
			out[key] = { Template = raw.Template, X = raw.X, Z = raw.Z, Remove = true }
			removed += 1
		else
			local cf = m:GetPivot()
			if moved(cf, raw.X, raw.Z, raw.Rotation) then
				out[key] = {
					Template = raw.Template,
					X = raw.X,
					Z = raw.Z,
					NewX = math.round(cf.X * 100) / 100,
					NewZ = math.round(cf.Z * 100) / 100,
					NewRotation = yawOf(cf),
				}
			else
				out[key] = nil -- voltou ao lugar original
			end
			if dirty(e) then
				changed += 1
			end
		end
	end
	local keys = {}
	for key in out do
		table.insert(keys, key)
	end
	table.sort(keys)
	local list = {}
	for _, key in keys do
		table.insert(list, out[key])
	end
	writeSource(c.MapEdits.source(list))
	saved = list
	-- o salvo vira a nova referência
	for _, e in drawn do
		local m = e.Model
		if m and not m:IsDescendantOf(Workspace) then
			e.Model, partsTotal = nil, partsTotal - e.Parts
		elseif m then
			local cf = m:GetPivot()
			e.X, e.Z, e.R = cf.X, cf.Z, yawOf(cf)
		end
	end
	print(
		string.format(
			"[City Preview] salvo: %d apagados agora, %d movidos/girados agora, %d edições no total -> Shared.Config.MapEditsData (cópia em ReplicatedStorage.MapEditsExport)",
			removed,
			changed,
			#list
		)
	)
	for _, edit in list do
		print(
			"  ",
			edit.Template,
			edit.X,
			edit.Z,
			if edit.Remove then "APAGADO" else string.format("-> %s, %s, giro %s", edit.NewX, edit.NewZ, edit.NewRotation)
		)
	end
end

-- 2º clique em CONFIRM_SECONDS confirma (só quando já existe BakedMap: assar por cima apaga as edições à mão)
local confirmAt: { [string]: number } = {}
local function confirmed(what: string, message: string): boolean
	if Workspace:FindFirstChild("BakedMap") == nil then
		return true
	end
	local at = confirmAt[what]
	if at and os.clock() - at <= CONFIRM_SECONDS then
		confirmAt[what] = nil
		return true
	end
	confirmAt[what] = os.clock()
	warn(string.format("[City Preview] %s Clique de novo em %d s para confirmar (Ctrl+Z desfaz).", message, CONFIRM_SECONDS))
	return false
end

-- Chão, ruas, costa, decoração e praça segura (CityWorld.terrain, o mesmo do jogo) como peças normais e salvas.
local function bake(): boolean
	if
		not confirmed(
			"bake",
			"Reassar APAGA tudo que você mexeu à mão em Workspace.BakedMap. Quer guardar? Copie a pasta antes (Ctrl+C / Ctrl+V em ServerStorage)."
		)
	then
		return false
	end
	local started = os.clock()
	local c = generate() -- layout novo: não reusa a grade do preview
	local baked = Instance.new("Folder")
	baked.Name = "BakedMap"
	-- ruas únicas (malhas do Blender) sobrevivem ao reassar: o chão novo sai sem ruas e a pasta Streets é reencaixada
	local oldBaked = Workspace:FindFirstChild("BakedMap")
	local streets = oldBaked and oldBaked:FindFirstChild("Streets")
	c.CityWorld.terrain(c.map, c.layout, baked, true, streets ~= nil) -- fora do Workspace até terminar (não desenha peça por peça)
	if streets then
		baked:SetAttribute("BakedSingleStreets", true)
	end
	-- chão único (BakedMap.Terrain): as peças de chão cobertas pela malha saem invisíveis (só colisão) e a pasta é reencaixada
	local terrain = oldBaked and oldBaked:FindFirstChild("Terrain")
	if terrain then
		c.CityWorld.hideUnderTerrain(baked:FindFirstChild("Ground"))
		baked:SetAttribute("BakedSingleTerrain", true)
	end
	local s =ReplicatedStorage:FindFirstChild("Shared") :: any
	baked:SetAttribute("BakedLayoutVersion", (require(s.Config.CityConfig) :: any).LayoutVersion)
	baked:SetAttribute("BakedMap", c.map.Id)
	baked:SetAttribute("BakedScale", c.scale)
	local parts = 0
	for _, d in baked:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	ChangeHistoryService:SetWaypoint("Antes de assar o chão")
	if streets then
		streets.Parent = baked -- sai do BakedMap velho antes dele ser apagado
	end
	if terrain then
		terrain.Parent = baked
	end
	if oldBaked then
		oldBaked:Destroy()
	end
	baked.Parent = Workspace
	ChangeHistoryService:SetWaypoint("Chão assado")
	print(
		string.format(
			"[City Preview] chão assado em Workspace.BakedMap: %d peças, mapa %s, escala %s, versão %s (%.1f s). Salve o place (Ctrl+S).",
			parts,
			c.map.Id,
			tostring(c.scale),
			tostring(baked:GetAttribute("BakedLayoutVersion")),
			os.clock() - started
		)
	)
	return true
end

local function unbake(): boolean
	local baked = Workspace:FindFirstChild("BakedMap")
	if baked == nil then
		print("[City Preview] não há Workspace.BakedMap")
		return false
	end
	if not confirmed("unbake", "Remover APAGA Workspace.BakedMap e tudo que você mexeu nele.") then
		return false
	end
	ChangeHistoryService:SetWaypoint("Antes de remover o chão assado")
	baked:Destroy()
	ChangeHistoryService:SetWaypoint("Chão assado removido")
	print("[City Preview] BakedMap removido: o jogo volta a gerar o chão por código. Salve o place (Ctrl+S).")
	return true
end

-- Remove só as ruas únicas. O atributo BakedSingleStreets continua: o cliente vê "Ground sem ruas e sem Streets" e gera tudo por código.
local function unbakeStreets(): boolean
	local baked = Workspace:FindFirstChild("BakedMap")
	local streets = baked and baked:FindFirstChild("Streets")
	if baked == nil or streets == nil then
		print("[City Preview] não há Workspace.BakedMap.Streets")
		return false
	end
	if not confirmed("unbakeStreets", "Remover APAGA Workspace.BakedMap.Streets (ruas únicas).") then
		return false
	end
	ChangeHistoryService:SetWaypoint("Antes de remover as ruas únicas")
	streets:Destroy()
	ChangeHistoryService:SetWaypoint("Ruas únicas removidas")
	print(
		"[City Preview] ruas únicas removidas. O Ground assado não tem ruas: o jogo gera tudo por código até você clicar Assar chão e praça de novo. Salve o place (Ctrl+S)."
	)
	return true
end

local function run(button: PluginToolbarButton, action: () -> ())
	button:SetActive(false)
	if busy then
		warn("[City Preview] espere terminar")
		return
	end
	busy = true
	local ok, err = pcall(action)
	if not ok then
		warn("[City Preview] falhou:", err)
	end
	busy = false
	toggleButton:SetActive(enabled)
end

refreshButton.Click:Connect(function()
	run(refreshButton, function()
		if anyDirty() then
			warn("[City Preview] há edições não salvas: clique Salvar edições ou Descartar edições antes")
			return
		end
		build()
	end)
end)
saveButton.Click:Connect(function()
	run(saveButton, save)
end)
discardButton.Click:Connect(function()
	run(discardButton, function()
		build()
		print("[City Preview] edições não salvas descartadas")
	end)
end)
-- depois de assar/remover, o preview refaz (sem/com o chão próprio); não refaz por cima de edição não salva
local function rebuildIfClean()
	if city ~= nil and enabled and not anyDirty() then
		build()
	end
end
bakeButton.Click:Connect(function()
	run(bakeButton, function()
		if bake() then
			rebuildIfClean()
		end
	end)
end)
unbakeButton.Click:Connect(function()
	run(unbakeButton, function()
		if unbake() then
			rebuildIfClean()
		end
	end)
end)
unbakeStreetsButton.Click:Connect(function()
	run(unbakeStreetsButton, function()
		if unbakeStreets() then
			rebuildIfClean()
		end
	end)
end)
toggleButton.Click:Connect(function()
	run(toggleButton, function()
		if enabled and anyDirty() then
			warn("[City Preview] há edições não salvas: Salve ou Descarte antes de desligar")
			return
		end
		enabled = not enabled
		plugin:SetSetting("CityPreviewEnabled", enabled)
		if not enabled then
			clear()
		end
		print("[City Preview]", if enabled then "ligado" else "desligado")
	end)
end)

-- laço: monta sozinho quando o Rojo entrega o Shared e acompanha a câmera
task.spawn(function()
	while not unloaded do
		if enabled and not busy and ReplicatedStorage:FindFirstChild("Shared") then
			busy = true
			local ok, err = pcall(function()
				if city == nil then
					build()
				else
					updateBuildings(false)
				end
			end)
			if not ok and tostring(err) ~= lastError then
				lastError = tostring(err)
				warn("[City Preview] falhou:", err)
			end
			busy = false
		end
		task.wait(CHECK_EVERY)
	end
end)

plugin.Unloading:Connect(function()
	unloaded = true
	clear()
end)
