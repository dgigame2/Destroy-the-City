--!strict
-- Versões simples dos modelos da cidade (CityLodConfig, geradas por assets/lod). As malhas ficam em
-- ReplicatedStorage.CityLod (L_<modelo>_<nível>). Modelo com malha faltando não tem versão simples: vale a caixa antiga.
-- Níveis: Det (faixa Mid) -> Mid -> Far -> PNG reto, que gira para a câmera e usa a foto do lado mais virado para ela.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityLodConfig = require(Shared.Config.CityLodConfig)
local SlimTowerConfig = require(Shared.Config.SlimTowerConfig)

local LodMeshes = {}

type Piece = { Size: { number }, Center: { number } }
type Entry = { Levels: { [string]: { Part: BasePart, Piece: Piece } }, Scale: Vector3 }

local LEVELS = { "Det", "Mid", "Far", "PngF", "PngR" }
local YAW = CFrame.Angles(0, math.pi, 0) -- GLB chega ao Roblox virado 180
local CARD_MOVE = 8 -- studs que a câmera anda para girar os PNGs de novo
local CARD_BUDGET = 0.001 -- segundos por quadro girando PNGs
local CARD_TURN = math.rad(1) -- giro menor que isso não se vê de longe: o PNG fica como está

local cache: { [string]: Entry | false } = {}
-- PNG montado -> lote dele (some sozinho quando a peça é destruída)
-- First = foto da peça; Other = a outra foto, filha dela, criada só quando a câmera muda de lado
type Card = { Entry: Entry, Base: CFrame, First: string, Face: string, Other: BasePart?, Yaw: number? }
local cards: { [BasePart]: Card } = setmetatable({}, { __mode = "k" }) :: any
local lastCamera: Vector3? = nil
local dirty = false

local function entry(name: string): Entry?
	local found = cache[name]
	if found == nil then
		local slim = SlimTowerConfig.Variants[name]
		local base = if CityLodConfig[name] or slim == nil then name else slim.Base
		local pieces = CityLodConfig[base]
		local folder = ReplicatedStorage:FindFirstChild("CityLod")
		local levels = {}
		if pieces and folder then
			for _, level in LEVELS do
				local part = folder:FindFirstChild(`L_{base}_{level}`)
				if not (part and part:IsA("BasePart")) then
					levels = {}
					break
				end
				levels[level] = { Part = part, Piece = pieces[level] }
			end
		end
		found = if next(levels)
			then {
				Levels = levels,
				Scale = if slim and base ~= name then Vector3.new(slim.Squeeze, 1, slim.Squeeze) else Vector3.one,
			}
			else false
		cache[name] = found
	end
	return found or nil
end

function LodMeshes.has(name: string): boolean
	return entry(name) ~= nil
end

local function spot(e: Entry, level: string, base: CFrame): CFrame
	local center = e.Levels[level].Piece.Center
	return base * CFrame.new(Vector3.new(center[1], center[2], center[3]) * e.Scale) * YAW
end

local function clone(e: Entry, level: string, base: CFrame): BasePart
	local part = e.Levels[level].Part:Clone()
	part.Name = "Far"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = level == "Det"
	local size = e.Levels[level].Piece.Size
	part.Size = Vector3.new(size[1], size[2], size[3]) * e.Scale
	part.CFrame = spot(e, level, base)
	return part
end

-- Faixa Mid: 1 malha dentro de um Model igual ao da construção (o desabamento usa esse Model).
function LodMeshes.model(name: string, base: CFrame, id: number, tier: number): Model
	local model = Instance.new("Model")
	model.Name = name
	local part = clone(entry(name) :: Entry, "Det", base)
	part.Parent = model
	part.PivotOffset = part.CFrame:ToObjectSpace(base) -- pivô no chão, como na construção inteira (o desabamento usa)
	model.PrimaryPart = part
	model:SetAttribute("BuildingId", id)
	model:SetAttribute("Tier", tier)
	model:SetAttribute("Template", name)
	return model
end

-- Foto que olha para a câmera e o giro dela (a da frente olha para -Z e a do lado para +X).
local function facing(base: CFrame, at: Vector3): (string, number)
	local to = base:PointToObjectSpace(at)
	local side = math.abs(to.X) > math.abs(to.Z)
	local yaw = if side then math.atan2(-to.Z, to.X) else math.atan2(-to.X, -to.Z)
	if side and to.X < 0 or not side and to.Z > 0 then
		yaw += math.pi -- do outro lado: o PNG tem as duas faces, basta alinhar
	end
	return if side then "PngR" else "PngF", yaw
end

-- Faixa Far, degrau de Quality.step.
-- fit (pátio de contêineres): estica o modelo até este tamanho.
function LodMeshes.far(name: string, step: number, base: CFrame, fit: Vector3?): BasePart
	local e = entry(name) :: Entry
	if fit then
		local size = e.Levels.Det.Piece.Size
		e = { Levels = e.Levels, Scale = fit / Vector3.new(size[1], size[2], size[3]) }
	end
	if step < 3 then
		return clone(e, if step == 1 then "Mid" else "Far", base)
	end
	local camera = Workspace.CurrentCamera
	local face = facing(base, if camera then camera.CFrame.Position else Vector3.zero)
	local part = clone(e, face, base)
	cards[part] = { Entry = e, Base = base, First = face, Face = face }
	dirty = true
	return part
end

-- Gira os PNGs para a câmera, só quando ela andou.
function LodMeshes.refresh()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	if not dirty and lastCamera and (eye - lastCamera).Magnitude < CARD_MOVE then
		return
	end
	dirty, lastCamera = false, eye
	local list: { BasePart } = {}
	for part in cards do
		table.insert(list, part)
	end
	local started = os.clock()
	for _, part in list do
		if os.clock() - started > CARD_BUDGET then
			task.wait()
			started = os.clock()
		end
		local card = cards[part]
		if card == nil or part.Parent == nil then
			continue
		end
		local face, yaw = facing(card.Base, eye)
		if face == card.Face and card.Yaw and math.abs(yaw - card.Yaw) < CARD_TURN then
			continue
		end
		card.Yaw = yaw
		if face ~= card.Face then
			-- MeshPart:ApplyMesh custa ~30 ms por peça (travava a carga): esconde uma foto e mostra a outra
			card.Face = face
			local first = face == card.First
			if not first and card.Other == nil then
				local other = clone(card.Entry, face, card.Base)
				other.Parent = part
				card.Other = other
			end
			part.Transparency = if first then 0 else 1
			if card.Other then
				card.Other.Transparency = if first then 1 else 0
			end
		end
		local shown = if face == card.First then part else card.Other :: BasePart
		shown.CFrame = spot(card.Entry, face, card.Base * CFrame.Angles(0, yaw, 0))
	end
end

return LodMeshes
