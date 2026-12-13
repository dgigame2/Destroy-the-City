--!strict
-- Desabamento e destroço de cada construção no CLIENTE (AUDITORIA §8.3). O servidor só diz "caiu" (id);
-- O QUE fica é igual em todo cliente (Logic/Wreck.pick + Logic/Ruins pela semente = id); COMO cai é de cada
-- cliente, pelo Tier (client/City/QualityTier):
--   * perto/médio e dentro do teto de desabamentos: o prédio afunda e inclina (CFrame, sem física), solta
--     pedaços que voam em arco (pool, teto do Tier, só perto) e poeira (pool, Tier Medium/High);
--   * longe, fora do teto ou na entrada (snapshot): troca direto pelo destroço.
-- O destroço fica para sempre (a cidade parece devastada): pilha de blocos perto/médio, 1 caixa baixa longe
-- (LodManager). Na Etapa 3 a pilha vira a mesh do Blender escolhida pelo mesmo Wreck.pick.
-- Um único Heartbeat anima desabamentos e pedaços; nada é criado durante a animação além do que vem do pool.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ruins = require(Shared.Logic.Ruins)
local Wreck = require(Shared.Logic.Wreck)
local Swallow = require(Shared.Logic.Swallow)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WreckConfig = require(Shared.Config.WreckConfig)
local WhirlpoolConfig = require(Shared.Config.WhirlpoolFxConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ElementFxConfig = require(Shared.Config.ElementFxConfig)
local Templates = require(Shared.Buildings.Templates)
local Builder = require(Shared.City.Builder)

local LodManager = require(script.Parent.LodManager)
local QualityTier = require(script.Parent.QualityTier)
local Options = require(script.Parent.Parent.Options)

local WreckPresenter = {}

type Placement = { Template: string, X: number, Y: number, Z: number, Rotation: number }

type Collapse = {
	Model: Model,
	Id: number,
	Start: CFrame, -- pivô do modelo no começo
	Base: CFrame, -- ponto no chão (centro do lote)
	Axis: Vector3,
	Height: number,
	Age: number,
}

-- engolido: espiral até o eixo do tornado (segue o tornado enquanto ele anda)
type Swallowing = {
	Model: Model,
	Root: BasePart?, -- HumanoidRootPart do tornado que destruiu (nil = ponto fixo: centro do redemoinho do Maelstrom)
	Cfg: Swallow.Config, -- voltas/subida/sentido (o do redemoinho vem de WhirlpoolFxConfig.Suck)
	Center: Vector3, -- último centro conhecido (se o tornado sumir, termina nele)
	Radius: number,
	R0: number,
	A0: number,
	Y0: number,
	Rotation: CFrame, -- rotação do pivô no começo
	Parts: number,
	Seconds: number,
	Age: number,
	Scale: number, -- escala aplicada (ScaleTo só a cada degrau S.ScaleStep)
}

type Flying = {
	Part: BasePart,
	Piece: Wreck.Piece,
	Origin: Vector3,
	StartY: number,
	Age: number,
	Spin: Vector3,
}

export type Suck = { X: number, Z: number, Radius: number }

local C = WreckConfig.Collapse
local S = WreckConfig.Swallow
-- sucção do redemoinho: a mesma animação (tempos, voltas, encolher), subida menor e sentido = o do giro do redemoinho
-- (xz-ângulo cresce com SpinSpeed positivo; o disco gira em Y com -t*SpinSpeed)
local SUCK_CFG: Swallow.Config = {
	Turns = S.Turns,
	SpinTurns = S.SpinTurns,
	Rise = WhirlpoolConfig.Suck.Rise,
	EndScale = S.EndScale,
	Direction = if WhirlpoolConfig.SpinSpeed < 0 then -1 else 1,
}
local P = WreckConfig.Pieces

-- Evento LOW GRAVITY (aba ADMIN do Shop): o servidor marca o fim em "AdminGravityUntil"; os destroços ficam mais leves.
-- shortcut: troca a gravidade de quem já está voando (a peça dá um salto no começo/fim do evento).
local lowGravity = 1
for _, def in MonetizationConfig.Admin do
	if def.Kind == "Gravity" then
		lowGravity = def.Mult
	end
end
local function gravity(): number
	local untilAt = ReplicatedStorage:GetAttribute("AdminGravityUntil") :: number?
	return if untilAt and os.time() < untilAt then P.Gravity * lowGravity else P.Gravity
end
local CONCRETE = Color3.fromRGB(table.unpack(WreckConfig.Ruins.Concrete))
local DARK = Color3.fromRGB(table.unpack(WreckConfig.Ruins.DarkConcrete))

-- cores dos destroços do avião (casco branco, faixa/cauda azul)
local ROLE_COLOR: { [string]: Color3 } = {
	RubbleWhite = Color3.fromRGB(226, 228, 238),
	RubbleBlue = Color3.fromRGB(70, 140, 215),
}

local collapses: { Collapse } = {}
local flying: { Flying } = {}
local swallows: { Swallowing } = {}
local swallowParts = 0
local piecePool: { BasePart } = {}
local fxFolder: Folder? = nil
local dust: ParticleEmitter? = nil
local dustAnchor: Attachment? = nil

local function folder(): Folder
	if fxFolder == nil or fxFolder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "WreckFx"
		f.Parent = Workspace
		fxFolder = f
	end
	return fxFolder :: Folder
end

local function takePiece(): BasePart
	local part = table.remove(piecePool)
	if part == nil then
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		part = p
	end
	return part :: BasePart
end

local function givePiece(part: BasePart)
	part.Parent = nil
	table.insert(piecePool, part)
end

-- Poeira: um único emissor (Emit) que muda de lugar a cada desabamento.
local function emitDust(at: Vector3, size: number)
	if dust == nil then
		local holder = Instance.new("Part")
		holder.Name = "Dust"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.one
		local a = Instance.new("Attachment")
		a.Parent = holder
		local e = Instance.new("ParticleEmitter")
		e.Texture = ElementFxConfig.Textures.Smoke
		e.Color = ColorSequence.new(Color3.fromRGB(196, 186, 168))
		e.LightInfluence = 1
		e.Enabled = false
		e.Lifetime = NumberRange.new(0.6, 0.9)
		e.SpreadAngle = Vector2.new(180, 10)
		e.Drag = 3
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-40, 40)
		e.Transparency = NumberSequence.new(0.35, 1)
		e.Parent = a
		holder.Parent = folder()
		dust, dustAnchor = e, a
	end
	local e = dust :: ParticleEmitter
	(dustAnchor :: Attachment).WorldPosition = at
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.3),
		NumberSequenceKeypoint.new(1, size * 0.8),
	})
	e.Speed = NumberRange.new(size * 0.8, size * 1.6)
	e:Emit(math.ceil(math.clamp(math.floor(size / 2), 4, 10) * Options.get().Effects / 100)) -- slider EFFECTS
end

local function wallColor(model: Model?): Color3
	local wall = model and model:FindFirstChild("Wall", true)
	return if wall and wall:IsA("BasePart") then wall.Color else CONCRETE
end

-- Pilha de blocos (provisória) no lugar da construção, girada/espelhada pelo Wreck.pick + caixa baixa de longe.
local function buildWreck(id: number, placement: Placement, color: Color3): (Model?, BasePart?, Wreck.Pick?)
	local template = Templates[placement.Template]
	if template == nil or template.Footprint == nil then
		return nil, nil, nil
	end
	local w, d = template.Footprint[1], template.Footprint[2]
	local pick = Wreck.pick(id, placement.Template, w, d, WreckConfig)
	local boxes = if placement.Template == "Plane"
		then Ruins.plane(w, d, id)
		else Ruins.pile(w, d, template.Tier, id, WreckConfig.Ruins)
	if #boxes == 0 then
		return nil, nil, pick
	end
	local cframe = CFrame.new(placement.X, placement.Y, placement.Z)
		* CFrame.Angles(0, math.rad(placement.Rotation + pick.Rotation), 0)
	local mirror = if pick.Mirror then -1 else 1
	local pile = Instance.new("Model")
	pile.Name = "Wreck" .. id
	local top = 0
	for _, b in boxes do
		local part = Instance.new("Part")
		part.Size = Vector3.new(b.Size[1], b.Size[2], b.Size[3])
		part.CFrame = cframe
			* CFrame.new(b.Pos[1] * mirror, b.Pos[2], b.Pos[3])
			* (
				if b.Rot
					then CFrame.Angles(math.rad(b.Rot[1]), math.rad(b.Rot[2]), math.rad(b.Rot[3]))
					else CFrame.identity
			)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Color = ROLE_COLOR[b.Role]
			or (if b.Role == "RubbleWall" then color elseif b.Role == "RubbleDark" then DARK else CONCRETE)
		Builder.studify(part)
		part.Parent = pile
		top = math.max(top, b.Pos[2] + b.Size[2] / 2)
	end
	-- longe: uma caixa baixa só (a cor da parede)
	local box = Instance.new("Part")
	box.Name = "WreckBox" .. id
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.CastShadow = false
	box.Material = Enum.Material.SmoothPlastic
	box.Color = color:Lerp(CONCRETE, 0.5)
	box.Size = Vector3.new(w * WreckConfig.Ruins.Margin, math.max(top * 0.6, 0.4), d * WreckConfig.Ruins.Margin)
	box.CFrame = cframe * CFrame.new(0, box.Size.Y / 2, 0)
	return pile, box, pick
end

local function launchPieces(id: number, placement: Placement, sizeName: string, color: Color3, height: number)
	local template = Templates[placement.Template]
	local tier = QualityTier.current()
	local limit = math.floor(tier.FlyingPieces * Options.get().Effects / 100)
	local count = Wreck.budget(sizeName, P.PerSize, #flying, limit)
	if count <= 0 or template == nil then
		return
	end
	local origin = Vector3.new(placement.X, placement.Y, placement.Z)
	local startY = math.min(height * 0.5, 12)
	for _, piece in Wreck.pieces(id, count, template.Footprint[1], template.Footprint[2], P.Speed, P.MaxSize) do
		local part = takePiece()
		part.Size = Vector3.new(piece.Size, piece.Size * 0.7, piece.Size)
		part.Color = if piece.Size > P.MaxSize * 0.7 then color else CONCRETE
		part.Transparency = 0
		part.CFrame = CFrame.new(origin + Vector3.new(piece.Ox, startY, piece.Oz))
		part.Parent = folder()
		table.insert(flying, {
			Part = part,
			Piece = piece,
			Origin = origin,
			StartY = startY,
			Age = 0,
			Spin = Vector3.new(piece.Spin, piece.Spin * 0.6, 0),
		})
	end
end

-- Tornado vivo mais perto (no plano) de `at`, se estiver a até MaxDistance x raio dele.
local function nearestTornado(at: Vector3): (BasePart?, number)
	local best, bestRadius, bestRatio = nil, 0, S.MaxDistance
	for _, player in Players:GetPlayers() do
		local character = player.Character
		-- fwjelaa-ignore: findfirstchild-chain (checado no if abaixo)
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and ((player:GetAttribute("Hp") :: number?) or 1) > 0 then
			local radius = Tornado.radius(TornadoConfig, (player:GetAttribute("TornadoLevel") :: number?) or 1)
			local ratio = Vector2.new(root.Position.X - at.X, root.Position.Z - at.Z).Magnitude / radius
			if ratio <= bestRatio then
				best, bestRadius, bestRatio = root, radius, ratio
			end
		end
	end
	return best, bestRadius
end

local function countParts(model: Model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- Tenta começar a engolir; false = sem tornado perto ou acima dos tetos (quem chamou usa o desabamento).
-- suck = centro e raio do redemoinho do Maelstrom: engole para esse ponto fixo (no sentido do giro dele) em vez de ir ao tornado.
local function startSwallow(model: Model, placement: Placement, height: number, limit: number, suck: Suck?): boolean
	if #swallows + #collapses >= limit then
		return false
	end
	local root: BasePart? = nil
	local radius = 0
	local cfg: Swallow.Config = S
	if suck then
		radius, cfg = suck.Radius, SUCK_CFG
	else
		root, radius = nearestTornado(Vector3.new(placement.X, placement.Y, placement.Z))
		if root == nil then
			return false
		end
	end
	local parts = countParts(model)
	if swallowParts + parts > QualityTier.current().SwallowParts then
		return false
	end
	local pivot = model:GetPivot()
	local center = if root then root.Position else Vector3.new((suck :: Suck).X, placement.Y, (suck :: Suck).Z)
	local dx, dz = pivot.Position.X - center.X, pivot.Position.Z - center.Z
	swallowParts += parts
	table.insert(swallows, {
		Model = model,
		Root = root,
		Cfg = cfg,
		Center = center,
		Radius = radius,
		R0 = math.sqrt(dx * dx + dz * dz),
		A0 = math.atan2(dz, dx),
		Y0 = pivot.Position.Y,
		Rotation = pivot.Rotation,
		Parts = parts,
		Seconds = Swallow.seconds(height, S),
		Age = 0,
		Scale = 1,
	})
	return true
end

local function finishCollapse(c: Collapse)
	c.Model:Destroy()
	LodManager.reveal(c.Id)
end

local function step(dt: number)
	for i = #swallows, 1, -1 do
		local s = swallows[i]
		s.Age += dt
		local t = s.Age / s.Seconds
		if t >= 1 or s.Model.Parent == nil then
			s.Model:Destroy()
			swallowParts -= s.Parts
			swallows[i] = swallows[#swallows]
			swallows[#swallows] = nil
		else
			if s.Root and s.Root.Parent ~= nil then
				s.Center = s.Root.Position
			end
			local dist, angle, rise, scale, spin = Swallow.at(t, s.R0, s.A0, s.Radius, s.Cfg)
			-- ScaleTo em todas as partes é a parte cara: só troca de tamanho a cada degrau
			local stepped = math.max(math.round(scale / S.ScaleStep) * S.ScaleStep, S.EndScale)
			if stepped ~= s.Scale then
				s.Scale = stepped
				s.Model:ScaleTo(stepped)
			end
			s.Model:PivotTo(
				CFrame.new(s.Center.X + math.cos(angle) * dist, s.Y0 + rise, s.Center.Z + math.sin(angle) * dist)
					* CFrame.Angles(0, -spin, 0)
					* s.Rotation
			)
		end
	end
	for i = #collapses, 1, -1 do
		local c = collapses[i]
		c.Age += dt
		local t = c.Age / C.Seconds
		if t >= 1 then
			finishCollapse(c)
			collapses[i] = collapses[#collapses]
			collapses[#collapses] = nil
		else
			local sink, tilt = Wreck.collapse(t, c.Height, C.MaxTilt, C.Sink)
			local offset = CFrame.new(0, -sink, 0) * CFrame.fromAxisAngle(c.Axis, math.rad(tilt))
			c.Model:PivotTo(c.Base * offset * c.Base:Inverse() * c.Start)
		end
	end
	local g = gravity() -- 1x por frame (lia atributo + relógio por peça)
	for i = #flying, 1, -1 do
		local f = flying[i]
		f.Age += dt
		local x, y, z = Wreck.piece(f.Piece, f.Age, g, f.StartY)
		local spin = f.Spin * math.rad(f.Age)
		f.Part.CFrame = CFrame.new(f.Origin + Vector3.new(x, y, z)) * CFrame.Angles(spin.X, spin.Y, 0)
		local fade = (f.Age - P.Seconds * 0.6) / (P.Seconds * 0.4)
		if fade > 0 then
			f.Part.Transparency = math.min(fade, 1)
		end
		if f.Age >= P.Seconds then
			givePiece(f.Part)
			flying[i] = flying[#flying]
			flying[#flying] = nil
		end
	end
end

-- A construção `id` caiu. model = o modelo vivo (pode estar escondido pelo LOD); animate = veio de um golpe
-- agora (false na entrada/snapshot: troca direto). height = altura do modelo (Info.Height).
-- leavesWreck = false: objetos que não contam no progresso (carros, árvores, postes) só somem.
function WreckPresenter.destroy(
	id: number,
	model: Model,
	placement: Placement,
	height: number,
	animate: boolean,
	leavesWreck: boolean,
	suck: Suck? -- caiu na zona do Maelstrom: sugado para o centro dela, sem pilha de blocos nem peças voando
)
	local noDebris = suck ~= nil
	local color = wallColor(model)
	local pile, box, pick = nil, nil, nil
	if leavesWreck and not noDebris then
		pile, box, pick = buildWreck(id, placement, color)
	end
	local band = LodManager.band(id)
	local tier = QualityTier.current()
	local visible = model.Parent ~= nil and band ~= "Far"
	-- redemoinho: sem a sucção no movimento reduzido (cai simples, sem destroço); Low já tem tetos menores no Tier
	local simple = suck ~= nil and GuiService.ReducedMotionEnabled
	local swallowed = animate
		and visible
		and not simple
		and startSwallow(model, placement, height, tier.Collapses, suck)
	if swallowed then
		-- o objeto sobe do lote: o destroço aparece já
		LodManager.markDead(id, pile, box, true)
		if tier.Dust then
			emitDust(Vector3.new(placement.X, placement.Y + 1, placement.Z), math.clamp(height, 4, 30))
		end
	elseif animate and visible and #collapses < tier.Collapses then
		LodManager.markDead(id, pile, box, false)
		local base = CFrame.new(placement.X, placement.Y, placement.Z)
		local a = Wreck.noise(id, 7) * math.pi * 2
		table.insert(collapses, {
			Model = model,
			Id = id,
			Start = model:GetPivot(),
			Base = base,
			Axis = Vector3.new(math.cos(a), 0, math.sin(a)),
			Height = height,
			Age = 0,
		})
		if band == "Near" and pick and not noDebris then
			launchPieces(id, placement, pick.Size, color, height)
		end
		if tier.Dust then
			emitDust(Vector3.new(placement.X, placement.Y + 1, placement.Z), math.clamp(height, 4, 30))
		end
	else
		LodManager.markDead(id, pile, box, true)
		model:Destroy()
	end
end

-- Para medição: o que está animando agora.
function WreckPresenter.stats(): { [string]: number }
	return {
		Collapses = #collapses,
		Swallows = #swallows,
		SwallowParts = swallowParts,
		Flying = #flying,
		Pool = #piecePool,
	}
end

function WreckPresenter.init()
	RunService.Heartbeat:Connect(function(dt)
		if #collapses > 0 or #flying > 0 or #swallows > 0 then
			step(dt)
		end
	end)
end

return WreckPresenter
