--!strict
-- Visual de cada skill desenhado em Parts e partículas, feito a partir das folhas de concept (assets/skills/concepts).
-- SkillFx escolhe pelo campo `Look` da skill: new(look) devolve { Update, Destroy } para uma zona;
-- burst(look, ...) é o clarão do fim. Só aparência: dano e zonas vêm de Logic/Skills (servidor e cliente iguais).

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GuiService = game:GetService("GuiService")
local SkillMeshConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.SkillMeshConfig)
local WhirlpoolConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.WhirlpoolFxConfig)
local AshfallConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.AshfallFxConfig)
local WindBurstLook = require(ReplicatedStorage:WaitForChild("Shared").Config.WindBurstLookConfig)
local CrosswindFx = require(script.Parent.CrosswindFx)
local GroundHoleFx = require(script.Parent.GroundHoleFx)
local FangMeshFx = require(script.Parent.FangMeshFx)
local Feedback = require(script.Parent.Parent.Feedback)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local SkillLooks = {
	Aim = nil :: Vector3?,
	Run = 0,
	Scale = 1,
	Head = nil :: Vector3?,
	HeadT = 0,
	Model = nil :: string?,
	ModelHeight = 1,
}

-- Malhas do Blender: criadas uma vez (CreateMeshPartAsync espera a rede) e clonadas a cada uso.
local templates: { [string]: MeshPart } = {}

-- Chame no início (em task.spawn). Se alguma malha falhar, o visual cai nas peças simples.
function SkillLooks.preload()
	for name, def in SkillMeshConfig do
		local ok, mesh = pcall(function()
			return AssetService:CreateMeshPartAsync(Content.fromUri(def.MeshId))
		end)
		if ok and mesh then
			mesh.Anchored = true
			mesh.CanCollide = false
			mesh.CanQuery = false
			mesh.CanTouch = false
			mesh.CastShadow = false
			templates[name] = mesh
		end
	end
end

-- Cópia da malha `name` ou nil se ainda não carregou. `scale` multiplica o tamanho original.
local function solid(
	parent: Instance,
	name: string,
	color: Color3,
	material: Enum.Material,
	transparency: number
): MeshPart?
	local template = templates[name]
	if template == nil then
		return nil
	end
	local m = template:Clone()
	m.Color = color
	m.Material = material
	m.Transparency = transparency
	m.Parent = parent
	return m
end

-- Escala uniforme da malha `name` (1 = tamanho do Blender, em studs).
local function scaled(m: MeshPart, name: string, k: number)
	local s = SkillMeshConfig[name].Size
	m.Size = Vector3.new(s[1], s[2], s[3]) * k
end

export type Look = {
	Update: (center: Vector3, radius: number, t: number, index: number, progress: number) -> (),
	Destroy: () -> (),
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- tremida de câmera que enfraquece com a distância do efeito (os outros jogadores sentem de longe, mais fraco)
local function shakeAt(at: Vector3, amount: number, seconds: number)
	local cam = Workspace.CurrentCamera
	local dist = if cam then (cam.CFrame.Position - at).Magnitude else 0
	local k = math.clamp(1 - dist / 140, 0, 1)
	if k > 0.05 then
		Feedback.shake(amount * k, seconds)
	end
end

-- nuvem de poeira: fumaça de partículas (textura de fumaça do engine) que incha e some; sem bolas sólidas
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local function smokeEmitter(
	parent: Instance,
	color: Color3,
	life: number,
	size0: number,
	size1: number
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(color, color:Lerp(Color3.new(0.35, 0.3, 0.25), 0.5))
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size0), NumberSequenceKeypoint.new(1, size1) })
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.6, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Speed = NumberRange.new(0, size1 * 0.4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 2
	e.LightEmission = 0
	e.LightInfluence = 1
	e.Rate = 0
	e.Parent = parent
	return e
end

local function dustPuff(parent: Instance, at: Vector3, size: number, seconds: number, color: Color3?)
	local holder = Instance.new("Part")
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow =
		true, false, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.Position = at
	holder.Parent = parent
	smokeEmitter(holder, color or Color3.fromRGB(205, 192, 168), seconds, size * 0.5, size * 1.8):Emit(
		math.ceil(7 * Options.fxScale())
	)
	task.delay(seconds + 0.2, function()
		holder:Destroy()
	end)
end

local function make(
	parent: Instance,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	transparency: number,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function wedge(parent: Instance, color: Color3, material: Enum.Material, transparency: number): WedgePart
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.CanCollide = false
	w.CanQuery = false
	w.CanTouch = false
	w.CastShadow = false
	w.Color = color
	w.Material = material
	w.Transparency = transparency
	w.Parent = parent
	return w
end

-- partículas contínuas escalam com a qualidade do aparelho (Low = metade) e o slider EFFECTS
local function pq(rate: number): number
	return rate * Options.fxScale()
end

local function emitter(
	parent: Instance,
	color: Color3,
	rate: number,
	lifetime: number,
	speed: number,
	size: number
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	if size >= 1 then
		e.Texture = SMOKE -- partícula grande vira fumaça de verdade, não bolinha
		e.RotSpeed = NumberRange.new(-50, 50)
	end
	e.Rate = pq(rate)
	e.Lifetime = NumberRange.new(lifetime * 0.7, lifetime)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 0.3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission = 0
	e.Parent = parent
	return e
end

-- pilha de discos que sobem alargando: um funil de tornado barato
local function funnel(parent: Instance, color: Color3, count: number): { Part }
	local discs = {}
	for _ = 1, count do
		local d = make(parent, Vector3.one, color, Enum.Material.ForceField, 0.35, Enum.PartType.Cylinder)
		table.insert(discs, d)
	end
	return discs
end

local function placeFunnel(discs: { Part }, center: Vector3, radius: number, height: number, t: number, speed: number)
	local n = #discs
	for i, d in discs do
		local f = i / n -- 0 embaixo, 1 em cima
		local r = radius * (0.25 + 0.75 * f)
		d.Size = Vector3.new(height / n * 1.2, r * 2, r * 2)
		d.CFrame = CFrame.new(center + Vector3.new(math.sin(t * speed + f * 4) * radius * 0.08, height * f, 0))
			* CFrame.Angles(0, t * speed * (1 + f), math.rad(90))
	end
end

local function ring(parent: Instance, color: Color3, material: Enum.Material): Part
	return make(parent, Vector3.one, color, material, 0.4, Enum.PartType.Cylinder)
end

local function flatDisc(disc: Part, center: Vector3, radius: number, lift: number?)
	disc.Size = Vector3.new(0.3, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(center + Vector3.new(0, lift or 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
end

local builders: { [string]: (parent: Instance) -> Look } = {}

-- 1. Breeze — Wind Burst: várias rajadas finas e instáveis; carregam atrás/ao lado e disparam à frente em leque,
-- com folhas voando junto. O alcance aparece nos rastros (Trail) que elas deixam, sem círculo no chão.
local BREEZE_LAT = { -1, -0.55, -0.15, 0.2, 0.6, 1 }
local BREEZE_RND = { 0.7, 1, 0.45, 0.85, 0.6, 0.95 }
builders.Breeze = function(parent)
	local ribbons: { MeshPart } = {}
	local trails: { Trail } = {}
	local rc, tc = WindBurstLook.Ribbon.Color, WindBurstLook.Trail.Color
	local ribbonColor, trailColor = rgb(rc[1], rc[2], rc[3]), rgb(tc[1], tc[2], tc[3])
	for _ = 1, #BREEZE_LAT do
		local m = solid(parent, "WindBurstArc", ribbonColor, Enum.Material[WindBurstLook.Ribbon.Material], 0.5)
		if m then
			table.insert(ribbons, m)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, 1.8, 0), Vector3.new(0, -1.8, 0)
			a0.Parent, a1.Parent = m, m
			local tr = Instance.new("Trail")
			tr.Enabled = Options.trails()
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = WindBurstLook.Trail.Lifetime
			tr.MinLength = 0.05
			tr.FaceCamera = true
			tr.LightEmission = WindBurstLook.Trail.LightEmission
			tr.Color = ColorSequence.new(trailColor)
			tr.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, WindBurstLook.Trail.StartTransparency),
				NumberSequenceKeypoint.new(1, 1),
			})
			tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
			tr.Enabled = false
			tr.Parent = m
			table.insert(trails, tr)
		end
	end
	local leaves: { MeshPart } = {}
	for _ = 1, 12 do
		local m = solid(parent, "WindLeaf", rgb(174, 213, 129), Enum.Material.SmoothPlastic, 0)
		if m then
			table.insert(leaves, m)
		end
	end
	local last: Vector3? = nil
	local dir = Vector3.new(1, 0, 0)
	local scale = 1 -- tamanho da forma do tornado no disparo
	local run = 0 -- 0 parado .. 1 correndo no momento do disparo
	local pos: { Vector3 } = {}
	local nextDebris = 0
	-- pedaços e poeira arrancados do chão enquanto a rajada passa: peso e impacto durante todo o movimento
	local function kick(at: Vector3, r: number, dirv: Vector3)
		dustPuff(parent, Vector3.new(at.X, at.Y - r * 0.5, at.Z), r * 0.9, 0.7)
		for _ = 1, 5 do
			local size = r * (0.12 + math.random() * 0.14)
			local c = make(
				parent,
				Vector3.one * size,
				rgb(150 + math.random(60), 140 + math.random(50), 120),
				Enum.Material.Slate,
				0
			)
			local ground = Vector3.new(at.X, at.Y - r * 0.6, at.Z)
			c.Position = ground
			local goal = ground
				+ dirv * r * (1 + math.random())
				+ Vector3.new((math.random() - 0.5) * r, r * (0.5 + math.random() * 0.7), (math.random() - 0.5) * r)
			TweenService:Create(
				c,
				TweenInfo.new(0.6, Enum.EasingStyle.Quad),
				{ Position = goal, Transparency = 1, Orientation = Vector3.new(math.random(360), math.random(360), 0) }
			):Play()
			task.delay(0.7, function()
				c:Destroy()
			end)
		end
	end
	return {
		Update = function(center, zoneRadius, t, _, progress)
			if last == nil then
				scale = SkillLooks.Scale
			end
			local radius = zoneRadius * scale
			if last == nil then
				run = SkillLooks.Run
				if SkillLooks.Aim then
					dir = SkillLooks.Aim -- 1º frame já aponta para onde o tornado anda
				end
			end
			if last then
				local d = Vector3.new(center.X - last.X, 0, center.Z - last.Z)
				if d.Magnitude > 0.01 then
					dir = d.Unit
				end
			end
			last = center
			local p = math.clamp(progress or 0, 0, 1)
			local side = Vector3.new(-dir.Z, 0, dir.X)
			local ahead0 = radius * (2.6 + 2.2 * run) -- andando sai mais à frente
			local tl = 0.3 - 0.12 * run -- e dispara mais cedo (mais rápida)
			local cp = math.clamp(p / tl, 0, 1)
			local fade = 1 -- sem fade: quem faz sumir é o burst do fim (SkillFx.onEnd)
			for i, m in ribbons do
				local rnd, lat = BREEZE_RND[i], BREEZE_LAT[i]
				local pl = math.clamp((p - tl - (i - 1) * 0.004) / 0.45, 0, 1)
				local el = 1 - (1 - pl) ^ 2
				-- carga: a rajada vem de trás e dos lados e se junta na frente do tornado; disparo: leque para a frente
				local gather = center
					+ dir * (ahead0 * 0.7 - radius * 1.2 * (1 - cp))
					+ side * lat * radius * (1.2 * (1 - cp) + 0.04)
				local launch = center
					+ dir * (ahead0 + radius * (2.6 + 1.6 * run) * el)
					+ side * lat * radius * (0.05 + 0.1 * el)
				local at = gather:Lerp(launch, el)
					- dir * radius * 0.3 * (i - 1) -- feixe comprido, não bola
					+ Vector3.new(0, radius * 0.6 + math.sin(t * 7 + i * 2) * radius * 0.1, 0)
					+ side * math.sin(t * 9 + i * 1.9) * radius * 0.2 * (0.4 + el) -- instável, em colapso
				pos[i] = at
				local vis = math.min(1, cp * 1.5) * fade
				local k = radius * (1.3 + 0.5 * rnd) / SkillMeshConfig.WindBurstArc.Size[1]
				local sz = SkillMeshConfig.WindBurstArc.Size
				local grow = (0.3 + 0.7 * cp) * (1 + 0.3 * el)
				m.Size = Vector3.new(sz[1] * k * 1.3, sz[2] * k * 1.1, sz[3] * k * 0.5) * grow -- esticada na direção do voo
				m.Transparency = 1 - (WindBurstLook.Ribbon.BaseAlpha + WindBurstLook.Ribbon.RandAlpha * rnd) * vis
				local yaw = math.sin(t * 6 + i * 2.3) * 0.35 + lat * 0.15 * el
				local roll = math.rad(30 + 40 * rnd) * (if lat < 0 then -1 else 1) + math.sin(t * 11 + i * 1.3) * 0.7
				m.CFrame = CFrame.lookAt(at, at + dir)
					* CFrame.Angles(0, yaw, 0)
					* CFrame.Angles(0, 0, roll)
					* CFrame.Angles(0, math.rad(90), 0)
				trails[i].Enabled = pl > 0 and fade > 0.05 and Options.trails()
			end
			if pos[1] then
				SkillLooks.Head, SkillLooks.HeadT = pos[1], os.clock() -- o burst do fim estoura onde o feixe está
			end
			if p > tl and fade > 0.2 and t >= nextDebris and pos[1] then
				nextDebris = t + 0.07
				kick(pos[(math.random(#ribbons))], radius, dir)
				shakeAt(pos[1], 0.35, 0.14) -- trepida enquanto passa
			end
			local n = #ribbons
			for j, m in leaves do
				local base = pos[(j - 1) % math.max(n, 1) + 1] or center
				local a = t * 6 + j * 1.9
				scaled(m, "WindLeaf", radius * 0.9 * math.min(1, cp * 1.5) * fade)
				m.CFrame = CFrame.new(
					base
						- dir * radius * 0.3 * ((j - 1) // math.max(n, 1) + 1)
						+ side * math.sin(a) * radius * 0.4
						+ Vector3.new(0, math.cos(a * 1.3) * radius * 0.3, 0)
				) * CFrame.Angles(a * 2, a, a * 1.5)
			end
		end,
		Destroy = function()
			for _, m in ribbons do
				m.Transparency = 1
				task.delay(1, function()
					m:Destroy() -- o rastro (Trail) termina de sumir antes
				end)
			end
			for _, tr in trails do
				tr.Enabled = false
			end
			for _, m in leaves do
				m:Destroy()
			end
		end,
	}
end

-- 2. Dust Devil — Dust Dash: o PRÓPRIO tornado do jogador corre (SpeedBoost no servidor); aqui só a poeira que ele
-- arrasta (fumaça de partículas) e pedras; sem fade, burst de chão onde ele para.
builders.Dust = function(parent)
	local brown = rgb(140, 98, 57)
	local tracker = make(parent, Vector3.one, rgb(233, 196, 106), Enum.Material.SmoothPlastic, 1)
	local trail = smokeEmitter(tracker, rgb(222, 196, 150), 1.6, 3, 9) -- cauda larga que fica para trás
	local lead = smokeEmitter(tracker, rgb(244, 226, 187), 0.9, 2, 6) -- ponta densa e clara
	local rocks: { Part } = {}
	for _ = 1, 8 do
		table.insert(rocks, make(parent, Vector3.one, brown, Enum.Material.Slate, 0))
	end
	local last: Vector3? = nil
	local dir = Vector3.new(1, 0, 0)
	local scale = 1
	local nextKick = 0
	return {
		Update = function(center, zoneRadius, t, _, progress)
			if last == nil then
				scale = SkillLooks.Scale
				if SkillLooks.Aim then
					dir = SkillLooks.Aim
				end
			end
			local radius = zoneRadius * scale
			if last then
				local d = Vector3.new(center.X - last.X, 0, center.Z - last.Z)
				if d.Magnitude > 0.01 then
					dir = d.Unit
				end
			end
			last = center
			local p = math.clamp(progress or 0, 0, 1)
			local go = if p > 0 then 1 else 0
			local side = Vector3.new(-dir.Z, 0, dir.X)
			tracker.Position = center + Vector3.new(0, radius * 0.4, 0)
			trail.Rate = pq((12 + 70 * go) * math.clamp(radius / 6, 0.5, 4))
			lead.Rate = pq(45 * go * math.clamp(radius / 6, 0.5, 4))
			for i, r in rocks do
				local a = t * 5 + i * 0.8
				r.Size = Vector3.one * radius * (0.12 + 0.05 * (i % 3))
				r.CFrame = CFrame.new(
					center
						- dir * radius * (0.4 + 0.3 * i) * go
						+ side * math.sin(a) * radius * 0.7
						+ Vector3.new(0, radius * (0.3 + 0.5 * math.abs(math.cos(a))), 0)
				) * CFrame.Angles(a, a * 1.3, 0)
			end
			SkillLooks.Head, SkillLooks.HeadT = center, os.clock()
			if go == 1 and t >= nextKick then -- destruição ao longo do caminho
				nextKick = t + 0.08
				dustPuff(parent, center - dir * radius * math.random() + Vector3.new(0, 0.5, 0), radius * 1.1, 0.8)
				shakeAt(center, 0.35, 0.14)
				local c =
					make(parent, Vector3.one * radius * (0.1 + math.random() * 0.12), brown, Enum.Material.Slate, 0)
				c.Position = center + Vector3.new(0, 0.5, 0)
				TweenService:Create(c, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
					Position = center
						+ side * (math.random() - 0.5) * radius * 3
						+ dir * radius * math.random() * 2
						+ Vector3.new(0, radius * (0.6 + math.random()), 0),
					Transparency = 1,
				}):Play()
				task.delay(0.7, function()
					c:Destroy()
				end)
			end
		end,
		Destroy = function()
			trail.Rate, lead.Rate = 0, 0
			task.delay(2, function()
				tracker:Destroy() -- a fumaça que sobrou termina de dissipar
			end)
			for _, r in rocks do
				r:Destroy()
			end
		end,
	}
end

-- fogo: chama do engine, brilhando; sobe e some
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local function fireEmitter(parent: Instance, life: number, size0: number, size1: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = FIRE
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 69, 0)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 20, 10)),
	})
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size0), NumberSequenceKeypoint.new(1, size1) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-80, 80)
	e.Speed = NumberRange.new(2, 6)
	e.Acceleration = Vector3.new(0, 10, 0)
	e.SpreadAngle = Vector2.new(35, 35)
	e.LightEmission = 1
	e.Rate = 0
	e.Parent = parent
	return e
end

-- ponto invisível que segura emissores/trails
local function holder(parent: Instance, size: Vector3?): Part
	local h = make(parent, size or Vector3.one, rgb(255, 255, 255), Enum.Material.SmoothPlastic, 1)
	return h
end

-- 4. Supertornado — Twin Cyclones: dois mini-ciclones azuis que giram em volta do tornado com poeira no pé,
-- detritos soltos e uma faixa de vento atrás (cada zona = um ciclone)
builders.Twin = function(parent)
	local discs = funnel(parent, rgb(74, 144, 226), 9)
	local feet = holder(parent)
	local dust = smokeEmitter(feet, rgb(214, 196, 160), 0.9, 1.5, 4.5)
	local top = holder(parent, Vector3.new(0.2, 1, 0.2))
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 1.4, 0), Vector3.new(0, -1.4, 0)
	a0.Parent, a1.Parent = top, top
	local tr = Instance.new("Trail")
	tr.Enabled = Options.trails()
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = 0.8
	tr.LightEmission = 0.6
	tr.FaceCamera = true
	tr.Color = ColorSequence.new(rgb(165, 216, 255))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	tr.Parent = top
	local bits: { Part } = {}
	for i = 1, 6 do
		table.insert(
			bits,
			make(
				parent,
				Vector3.one,
				if i % 2 == 0 then rgb(230, 126, 34) else rgb(120, 90, 60),
				Enum.Material.Slate,
				0
			)
		)
	end
	return {
		Update = function(center, radius, t, _, _)
			placeFunnel(discs, center, radius, radius * 2.4, t, 9)
			feet.Position = center + Vector3.new(0, 0.5, 0)
			dust.Rate = pq(22)
			top.Position = center + Vector3.new(0, radius * 1.6, 0)
			for i, b in bits do
				local a = t * 6 + i * 1.05
				b.Size = Vector3.one * radius * (0.1 + 0.04 * (i % 3))
				b.CFrame = CFrame.new(
					center
						+ Vector3.new(
							math.cos(a) * radius * 0.9,
							radius * (0.3 + 0.6 * math.abs(math.sin(a * 0.7))),
							math.sin(a) * radius * 0.9
						)
				) * CFrame.Angles(a, a * 1.3, 0)
			end
		end,
		Destroy = function()
			for _, d in discs do
				d:Destroy()
			end
			for _, b in bits do
				b:Destroy()
			end
			dust.Rate = 0
			feet.Name = "Fading"
			task.delay(1.5, function()
				feet:Destroy()
				top:Destroy()
			end)
		end,
	}
end

-- 5. Hurricane — Eye of the Storm: parede cilíndrica de chuva que fecha em volta e puxa detritos para o olho calmo
builders.Eye = function(parent)
	local N = 28
	local panels: { Part } = {}
	for i = 1, N do
		table.insert(
			panels,
			make(
				parent,
				Vector3.one,
				if i % 4 == 0 then rgb(118, 228, 215) else rgb(43, 108, 176),
				Enum.Material.Neon,
				0.55
			)
		)
	end
	local mist = holder(parent)
	local spray = smokeEmitter(mist, rgb(226, 232, 240), 1.4, 3, 8)
	local junk: { Part } = {}
	for i = 1, 8 do
		table.insert(junk, make(parent, Vector3.one, rgb(160, 115, 70), Enum.Material.Wood, 0))
		junk[i].Name = "Junk"
	end
	return {
		Update = function(center, radius, t, _, progress)
			local close = math.min(1, progress / 0.25) -- a parede fecha nos primeiros 25%
			local wall = radius * (1.7 - 0.7 * close)
			local h = radius * (0.5 + 0.5 * close)
			for i, p in panels do
				local a = i / N * math.pi * 2 + t * 0.9
				local wob = 1 + 0.04 * math.sin(t * 5 + i)
				p.Size = Vector3.new(wall * math.pi * 2 / N * 1.15, h, 0.4)
				local pos = center + Vector3.new(math.cos(a) * wall * wob, h * 0.5, math.sin(a) * wall * wob)
				p.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
					* CFrame.Angles(math.rad(-12), 0, math.rad(8)) -- chuva inclinada
				p.Transparency = 0.45 + 0.2 * math.sin(t * 8 + i * 1.7)
			end
			mist.Size = Vector3.new(wall * 1.6, 1, wall * 1.6)
			mist.Position = center + Vector3.new(0, 0.6, 0)
			spray.Rate = pq(40 * close)
			for i, j in junk do
				local ph = (t * 0.5 + i / #junk) % 1 -- desliza da parede para o olho
				local a = i * 2.4 + t * 1.5
				local d = wall * (1 - ph)
				j.Size = Vector3.one * radius * 0.14
				j.CFrame = CFrame.new(
					center + Vector3.new(math.cos(a) * d, 0.6 + radius * 0.1 * math.sin(ph * math.pi), math.sin(a) * d)
				) * CFrame.Angles(t * 3 + i, t * 2, 0)
			end
		end,
		Destroy = function()
			for _, p in panels do
				p:Destroy()
			end
			for _, j in junk do
				j:Destroy()
			end
			spray.Rate = 0
			task.delay(1.5, function()
				mist:Destroy()
			end)
		end,
	}
end

-- 6. Typhoon — Tidal Surge: onda turquesa que avança em linha com crista de espuma, borrifo e poça que fica
builders.Tide = function(parent)
	local layers: { Part } = {}
	local colors = { rgb(0, 128, 128), rgb(32, 178, 170), rgb(64, 224, 208), rgb(255, 255, 255) }
	for i = 1, 4 do
		table.insert(
			layers,
			make(
				parent,
				Vector3.one,
				colors[i],
				if i == 4 then Enum.Material.Neon else Enum.Material.Glass,
				0.35,
				Enum.PartType.Cylinder
			)
		)
	end
	local crest = holder(parent)
	local foam = smokeEmitter(crest, rgb(255, 255, 255), 0.8, 2.5, 6)
	local last: Vector3? = nil
	local dir = Vector3.new(1, 0, 0)
	local nextPuddle = 0
	return {
		Update = function(center, radius, t, _, progress)
			if last == nil and SkillLooks.Aim then
				dir = SkillLooks.Aim
			end
			if last then
				local d = Vector3.new(center.X - last.X, 0, center.Z - last.Z)
				if d.Magnitude > 0.01 then -- só desloca na horizontal; parado mantém a última direção
					dir = d.Unit
				end
			end
			last = center
			local rise = math.min(1, progress / 0.18) -- a água se acumula antes de avançar
			local width = radius * 2.6
			for i, l in layers do
				-- perfil da onda: camadas escalonadas para trás, a da frente mais alta (cilindros deitados na largura)
				local back = (i - 1) * radius * 0.35
				local hgt = radius * (1.5 - 0.25 * (i - 1)) * rise * (1 + 0.08 * math.sin(t * 6 + i))
				l.Size = Vector3.new(width, hgt, hgt)
				local pos = center - dir * back + Vector3.new(0, hgt * 0.3, 0)
				l.CFrame = CFrame.lookAt(pos, pos + dir)
					* CFrame.Angles(0, math.rad(90), 0)
					* CFrame.Angles(0, 0, math.rad(90))
			end
			crest.Size = Vector3.new(width, 1, 1)
			crest.CFrame = CFrame.lookAt(
				center + Vector3.new(0, radius * 1.1 * rise, 0),
				center + Vector3.new(0, radius * 1.1 * rise, 0) + dir
			) * CFrame.Angles(0, math.rad(90), 0)
			foam.Rate = pq(70 * rise)
			SkillLooks.Head, SkillLooks.HeadT = center, os.clock()
			if progress > 0.18 and t >= nextPuddle then -- poça e espirro por onde passa
				nextPuddle = t + 0.1
				local side = Vector3.new(-dir.Z, 0, dir.X)
				local puddle = make(
					parent,
					Vector3.new(radius * 1.4, 0.12, width * 0.8),
					rgb(32, 178, 170),
					Enum.Material.Glass,
					0.4
				)
				puddle.CFrame = CFrame.lookAt(
					center + Vector3.new(0, 0.15, 0) - dir * radius,
					center + Vector3.new(0, 0.15, 0) - dir * radius + dir
				)
				TweenService:Create(puddle, TweenInfo.new(1.4), { Transparency = 1 }):Play()
				task.delay(1.5, function()
					puddle:Destroy()
				end)
				dustPuff(
					parent,
					center + side * (math.random() - 0.5) * width + Vector3.new(0, 1, 0),
					radius * 0.9,
					0.6
				)
				shakeAt(center, 0.35, 0.14)
			end
		end,
		Destroy = function()
			for _, l in layers do
				l:Destroy()
			end
			foam.Rate = 0
			task.delay(1.2, function()
				crest:Destroy()
			end)
		end,
	}
end

-- 7. Firenado — Inferno Spiral: funil de fogo zigue-zagueando; deixa brasa e queimado no chão que vai apagando
builders.Inferno = function(parent)
	local discs = funnel(parent, rgb(255, 90, 20), 10)
	for _, d in discs do
		d.Material = Enum.Material.Neon
		d.Transparency = 0.45
	end
	local base = holder(parent)
	local flame = fireEmitter(base, 1.1, 3, 7)
	local smoke = smokeEmitter(base, rgb(70, 65, 62), 1.6, 3, 8)
	local nextPatch = 0
	return {
		Update = function(center, radius, t, _, _)
			placeFunnel(discs, center, radius, radius * 2.8, t, 12)
			base.Size = Vector3.new(radius, 1, radius)
			base.Position = center + Vector3.new(0, 1, 0)
			flame.Rate = pq(45)
			smoke.Rate = pq(12)
			SkillLooks.Head, SkillLooks.HeadT = center, os.clock()
			if t >= nextPatch then -- rastro: chamas na ponta, brasa e carvão para trás (somem em ~3 s)
				nextPatch = t + 0.1
				local char = make(
					parent,
					Vector3.new(radius * 1.2, 0.1, radius * 1.2),
					rgb(35, 30, 28),
					Enum.Material.Slate,
					0.1,
					Enum.PartType.Cylinder
				)
				char.CFrame = CFrame.new(center + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
				local ember = make(
					parent,
					Vector3.new(0.2, radius * 0.8, radius * 0.8),
					rgb(255, 120, 20),
					Enum.Material.Neon,
					0.2,
					Enum.PartType.Cylinder
				)
				ember.CFrame = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
				TweenService:Create(ember, TweenInfo.new(2.2), { Transparency = 1, Color = rgb(139, 0, 0) }):Play()
				TweenService:Create(char, TweenInfo.new(3), { Transparency = 1 }):Play()
				task.delay(3.1, function()
					char:Destroy()
					ember:Destroy()
				end)
				shakeAt(center, 0.25, 0.12)
			end
		end,
		Destroy = function()
			for _, d in discs do
				d:Destroy()
			end
			flame.Rate, smoke.Rate = 0, 0
			task.delay(1.8, function()
				base:Destroy()
			end)
		end,
	}
end

-- 8. Void Storm — Black Hole: núcleo preto com anel de acreção violeta inclinado, espirais de sucção e detritos caindo para dentro
builders.Hole = function(parent)
	local core = make(parent, Vector3.one, rgb(10, 0, 20), Enum.Material.SmoothPlastic, 0, Enum.PartType.Ball)
	local glow = make(parent, Vector3.one, rgb(138, 43, 226), Enum.Material.Neon, 0.7, Enum.PartType.Ball)
	local disk = make(parent, Vector3.one, rgb(138, 43, 226), Enum.Material.Neon, 0.25, Enum.PartType.Cylinder)
	local disk2 = make(parent, Vector3.one, rgb(216, 191, 216), Enum.Material.Neon, 0.45, Enum.PartType.Cylinder)
	local arms: { Part } = {}
	local trails: { Trail } = {}
	for i = 1, 4 do
		local arm = holder(parent, Vector3.new(0.2, 0.2, 0.2))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.6, 0), Vector3.new(0, -0.6, 0)
		a0.Parent, a1.Parent = arm, arm
		local tr = Instance.new("Trail")
		tr.Enabled = Options.trails()
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.9
		tr.LightEmission = 1
		tr.FaceCamera = true
		tr.Color = ColorSequence.new(if i % 2 == 0 then rgb(216, 191, 216) else rgb(138, 43, 226))
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		tr.Parent = arm
		table.insert(arms, arm)
		table.insert(trails, tr)
	end
	local junk: { Part } = {}
	for i = 1, 10 do
		table.insert(
			junk,
			make(parent, Vector3.one, if i % 2 == 0 then rgb(120, 90, 60) else rgb(90, 90, 96), Enum.Material.Slate, 0)
		)
	end
	return {
		Update = function(center, radius, t, _, progress)
			local c = center + Vector3.new(0, radius * 0.9, 0)
			local open = math.min(1, progress / 0.12) -- o núcleo abre no começo
			local cr = radius * 0.28 * open
			core.Size = Vector3.one * cr * 2
			core.Position = c
			glow.Size = Vector3.one * cr * 2.5 * (1 + 0.05 * math.sin(t * 9))
			glow.Position = c
			local tilt = CFrame.Angles(math.rad(20), t * 1.2, math.rad(90))
			disk.Size = Vector3.new(0.3, cr * 5.2, cr * 5.2)
			disk.CFrame = CFrame.new(c) * tilt
			disk2.Size = Vector3.new(0.2, cr * 3.4, cr * 3.4)
			disk2.CFrame = CFrame.new(c) * CFrame.Angles(math.rad(20), -t * 1.8, math.rad(90))
			for i, arm in arms do -- braços em espiral: o raio diminui em ciclos
				local ph = (t * 0.6 + i / #arms) % 1
				local a = i * math.pi / 2 + t * 3 + ph * 5
				local d = radius * (1.6 - 1.3 * ph)
				arm.Position = c + Vector3.new(math.cos(a) * d, math.sin(a * 0.5) * radius * 0.25, math.sin(a) * d)
				trails[i].Enabled = Options.trails()
			end
			for i, j in junk do
				local ph = (t * 0.35 + i / #junk) % 1
				local a = i * 1.9 + t * 2 + ph * 4
				local d = radius * 2 * (1 - ph) + cr
				j.Size = Vector3.one * radius * 0.16 * (1 - ph * 0.7)
				j.CFrame = CFrame.new(
					c + Vector3.new(math.cos(a) * d, (1 - ph) * radius * 0.6 - radius * 0.5, math.sin(a) * d)
				) * CFrame.Angles(t * 4 + i, t * 3, 0)
			end
		end,
		Destroy = function()
			core:Destroy()
			glow:Destroy()
			disk:Destroy()
			disk2:Destroy()
			for _, a in arms do
				a:Destroy()
			end
			for _, j in junk do
				j:Destroy()
			end
		end,
	}
end

-- Ashfall: erupção de fumaça de partículas (textura de fumaça do engine, AshfallFxConfig): explosão no início para todos os lados,
-- coluna central, saia rasteira, brasas/faíscas e depois fumaça mais fraca que acompanha a zona e some. Tudo em partículas, sem blocos.
local function ashEmitter(
	parent: Instance,
	life: { number },
	size0: number,
	size1: number,
	speed: { number },
	drag: number
): ParticleEmitter
	local ac = AshfallConfig
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	local c0, c1 = ac.Color[1], ac.Color[2]
	e.Color = ColorSequence.new(rgb(c0[1], c0[2], c0[3]), rgb(c1[1], c1[2], c1[3]))
	e.Lifetime = NumberRange.new(life[1], life[2])
	e.Size = NumberSequence.new(size0, size1)
	local keys = {}
	for _, k in ac.Transparency do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	e.Transparency = NumberSequence.new(keys)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-ac.RotSpeed, ac.RotSpeed)
	e.Speed = NumberRange.new(speed[1], speed[2])
	e.Drag = drag
	e.LightEmission = 0
	e.LightInfluence = 1
	e.Orientation = Enum.ParticleOrientation.FacingCamera
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = parent
	return e
end

local function ashfallSmoke(parent: Instance)
	local ac = AshfallConfig
	local reduced = GuiService.ReducedMotionEnabled
	local lowQ = QualityTier.current().Name == "Low"
	local n = Options.fxScale() * (if lowQ then ac.LowScale else 1) * (if reduced then ac.ReducedScale else 1)
	local holders: { Part } = {}
	local function smokeHolder(): Part
		local h = Instance.new("Part")
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = true, false, false, false, false
		h.Transparency = 1
		h.Size = Vector3.one
		h.Parent = parent
		table.insert(holders, h)
		return h
	end
	local started = false
	local stopped = false
	local columnPart: Part, sustainPart: Part
	local columnEm: ParticleEmitter, sustainEm: ParticleEmitter
	local cloudPart: Part, cloudEm: ParticleEmitter
	local skirts: { { part: Part, em: ParticleEmitter, a: number } } = {}
	local emberPart: Part?
	local emberEm: ParticleEmitter?
	local nextPulse = 0
	local spots: { { part: Part, em: ParticleEmitter, frac: number } } = {}
	local spotOffsets: { Vector3 } = {} -- posição de cada ponto em relação ao centro da zona (re-sorteada a cada sopro)
	local function rollSpots(radius: number)
		local j = ac.Spots.Jitter
		for i, s in spots do
			local a = math.random() * math.pi * 2
			local d = math.clamp(s.frac + (math.random() * 2 - 1) * j, 0.05, ac.Spots.MaxFrac) * radius
			spotOffsets[i] = Vector3.new(math.cos(a) * d, radius * 0.1, math.sin(a) * d)
		end
	end
	local sparkEm: ParticleEmitter?
	-- uma onda da explosão inicial: frac = fração das partículas (a 1ª onda leva também as brasas e faíscas)
	local function burstWave(frac: number, first: boolean)
		local cl, co, sk = ac.Cloud, ac.Column, ac.Skirt
		cloudEm:Emit(math.ceil(cl.Count * n * frac))
		columnEm:Emit(math.ceil(co.Count * n * frac))
		for _, s in skirts do
			s.em:Emit(math.ceil(sk.PerHolder * n * frac))
		end
		if first and emberEm then
			emberEm:Emit(math.ceil(ac.Embers.Count * n))
		end
		if first and sparkEm then
			sparkEm:Emit(math.ceil(ac.Sparks.Count * n))
		end
	end
	-- ponto do disco: olha para fora do centro (a fumaça deriva para fora)
	local function placeSpot(part: Part, center: Vector3, offset: Vector3)
		local at = center + offset
		part.CFrame = CFrame.lookAt(at, at + Vector3.new(offset.X, 0, offset.Z))
	end
	local function start(center: Vector3, radius: number)
		started = true
		local r = radius
		local cl, co, sk, su = ac.Cloud, ac.Column, ac.Skirt, ac.Sustain
		-- clarão curto
		local flash = make(
			parent,
			Vector3.one * r * ac.Flash.From,
			rgb(ac.Flash.Color[1], ac.Flash.Color[2], ac.Flash.Color[3]),
			Enum.Material.Neon,
			ac.Flash.Transparency,
			Enum.PartType.Ball
		)
		flash.Position = center + Vector3.new(0, r * 0.3, 0)
		local tw = TweenService:Create(
			flash,
			TweenInfo.new(ac.Flash.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = Vector3.one * r * ac.Flash.To, Transparency = 1 }
		)
		tw.Completed:Once(function()
			flash:Destroy()
		end)
		tw:Play()
		if not reduced then
			shakeAt(center, ac.Shake.Amount, ac.Shake.Seconds)
		end
		-- nuvem para todos os lados
		cloudPart = smokeHolder()
		cloudPart.Position = center + Vector3.new(0, r * 0.35, 0)
		cloudEm = ashEmitter(
			cloudPart,
			cl.Life,
			cl.SizeStart * r,
			cl.SizeEnd * r,
			{ cl.SpeedMin * r, cl.SpeedMax * r },
			cl.Drag
		)
		cloudEm.Acceleration = Vector3.new(0, cl.Lift * r, 0)
		-- coluna central (cogumelo)
		columnPart = smokeHolder()
		columnEm = ashEmitter(
			columnPart,
			co.Life,
			co.SizeStart * r,
			co.SizeEnd * r,
			{ co.SpeedMin * r, co.SpeedMax * r },
			co.Drag
		)
		columnEm.SpreadAngle = Vector2.new(co.Spread, co.Spread)
		columnEm.Acceleration = Vector3.new(0, co.Lift * r, 0)
		columnEm.Rate = co.Rate * n
		-- saia rasteira: pequenos jatos horizontais em volta
		for i = 1, sk.Holders do
			local a = i / sk.Holders * math.pi * 2
			local from = center + Vector3.new(0, r * sk.Height, 0)
			local h = smokeHolder()
			h.CFrame = CFrame.lookAt(from, from + Vector3.new(math.cos(a), 0, math.sin(a)))
			local e =
				ashEmitter(h, sk.Life, sk.SizeStart * r, sk.SizeEnd * r, { sk.SpeedMin * r, sk.SpeedMax * r }, sk.Drag)
			e.EmissionDirection = Enum.NormalId.Front
			e.SpreadAngle = Vector2.new(sk.SpreadV, sk.SpreadH)
			e.Acceleration = Vector3.new(0, sk.Lift * r, 0) -- sobe devagar enquanto se espalha
			table.insert(skirts, { part = h, em = e, a = a })
		end
		-- brasas escuras e faíscas fracas (nada disso no Low)
		if not lowQ then
			local eh = smokeHolder()
			eh.Position = center + Vector3.new(0, r * 0.3, 0)
			local em = ac.Embers
			local be = ashEmitter(eh, em.Life, em.Size, em.Size * 0.4, { em.SpeedMin * r, em.SpeedMax * r }, em.Drag)
			be.Color = ColorSequence.new(rgb(em.Color[1], em.Color[2], em.Color[3]))
			be.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.7, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			})
			be.Acceleration = Vector3.new(0, -em.Gravity, 0)
			emberPart, emberEm = eh, be
			local sp = ac.Sparks
			local se = ashEmitter(eh, sp.Life, sp.Size, sp.Size * 0.3, { sp.SpeedMin * r, sp.SpeedMax * r }, sp.Drag)
			se.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			se.Color = ColorSequence.new(rgb(sp.Color[1], sp.Color[2], sp.Color[3]))
			se.LightEmission = sp.LightEmission
			se.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.6, 0.3),
				NumberSequenceKeypoint.new(1, 1),
			})
			se.Acceleration = Vector3.new(0, -sp.Gravity, 0)
			sparkEm = se
		end
		-- fumaça que continua saindo da zona
		sustainPart = smokeHolder()
		sustainEm = ashEmitter(
			sustainPart,
			su.Life,
			su.SizeStart * r,
			su.SizeEnd * r,
			{ su.SpeedMin * r, su.SpeedMax * r },
			su.Drag
		)
		sustainEm.Acceleration = Vector3.new(0, su.Lift * r, 0)
		-- pontos de emissão espalhados no disco (anéis interno/médio/externo): fumaça no raio todo, não só no centro
		local sp = ac.Spots
		for _, spotRing in sp.Rings do
			for _ = 1, spotRing[2] do
				local h = smokeHolder()
				local e = ashEmitter(
					h,
					sp.Life,
					sp.SizeStart * r,
					sp.SizeEnd * r,
					{ sp.SpeedMin * r, sp.SpeedMax * r },
					sp.Drag
				)
				e.Acceleration = Vector3.new(0, sp.Lift * r, 0)
				e.EmissionDirection = Enum.NormalId.Front -- a peça olha para fora do centro: deriva radial
				e.SpreadAngle = Vector2.new(sp.Spread, sp.Spread)
				table.insert(spots, { part = h, em = e, frac = spotRing[1] })
			end
		end
	end
	return {
		Update = function(center, radius, t, _, progress)
			if not started then
				start(center, radius)
				rollSpots(radius)
				nextPulse = t + ac.Pulse.Interval
				-- explosão em ondas rápidas (0 s, 0,15 s, 0,35 s)
				for i, w in ac.Waves do
					if i == 1 then
						burstWave(w[2], true)
					else
						task.delay(w[1], function()
							if not stopped then
								burstWave(w[2], false)
							end
						end)
					end
				end
			end
			local su = ac.Sustain
			columnPart.Position = center + Vector3.new(0, radius * 0.2, 0)
			if t > ac.Column.Seconds then
				columnEm.Rate = 0
			end
			sustainPart.Position = center + Vector3.new(0, radius * 0.25, 0)
			local fade = math.clamp((1 - progress) / (1 - su.FullUntil), 0, 1)
			sustainEm.Rate = su.Rate * n * fade
			-- mini erupções: a cada ~Interval s um sopro de fumaça em todos os lados + coluna subindo (reusa os emissores da explosão)
			local pu = ac.Pulse
			if t >= nextPulse and progress < pu.Until then
				nextPulse = t + pu.Interval * (0.85 + math.random() * 0.3)
				rollSpots(radius) -- pontos de emissão mudam de lugar a cada sopro
				for _ = 1, math.min(pu.Spots, #spots) do -- mini erupções em pontos aleatórios do raio
					local i = math.random(#spots)
					placeSpot(spots[i].part, center, spotOffsets[i])
					spots[i].em:Emit(math.ceil(pu.PerSpot * n))
				end
				local up = Vector3.new(0, radius * 0.2, 0)
				cloudPart.Position = center + Vector3.new(0, radius * 0.35, 0)
				cloudEm:Emit(math.ceil(pu.Cloud * n))
				columnEm:Emit(math.ceil(pu.Column * n))
				for _, s in skirts do
					s.em:Emit(math.ceil(pu.PerHolder * n))
				end
				if emberEm and emberPart and math.random() < pu.EmberChance then
					emberPart.Position = center + Vector3.new(0, radius * 0.3, 0)
					emberEm:Emit(math.ceil(pu.Embers * n))
				end
				columnPart.Position = center + up
			end
			for i, s in spots do
				placeSpot(s.part, center, spotOffsets[i])
				s.em.Rate = ac.Spots.Rate * n * fade
			end
			local from = center + Vector3.new(0, radius * ac.Skirt.Height, 0)
			for _, s in skirts do
				s.part.CFrame = CFrame.lookAt(from, from + Vector3.new(math.cos(s.a), 0, math.sin(s.a)))
			end
		end,
		Destroy = function()
			stopped = true
			-- para de soltar e deixa as partículas já no ar terminarem a vida antes de apagar
			for _, h in holders do
				for _, e in h:GetChildren() do
					if e:IsA("ParticleEmitter") then
						e.Rate = 0
					end
				end
			end
			task.delay(ac.CleanupSeconds, function()
				for _, h in holders do
					h:Destroy()
				end
			end)
		end,
	}
end

-- 9. Ashfall: erupção de fumaça de partículas (ashfallSmoke); o visual antigo (nuvem e fuligem) só se isso falhar
builders.Ashfall = function(parent)
	local ok, fx = pcall(ashfallSmoke, parent)
	if ok then
		return fx
	end
	local greys = { rgb(58, 58, 60), rgb(92, 92, 94), rgb(138, 138, 140), rgb(30, 30, 30) }
	local clouds = {}
	for i = 1, 9 do
		table.insert(
			clouds,
			make(
				parent,
				Vector3.one,
				greys[(i - 1) % #greys + 1],
				Enum.Material.SmoothPlastic,
				0.25,
				Enum.PartType.Ball
			)
		)
	end
	local soot = make(parent, Vector3.one, rgb(30, 30, 30), Enum.Material.SmoothPlastic, 0.35, Enum.PartType.Cylinder)
	local puffs: { MeshPart } = {}
	for i = 1, 6 do
		local m = solid(parent, "AshCloud", greys[(i - 1) % #greys + 1], Enum.Material.SmoothPlastic, 0.2)
		if m then
			table.insert(puffs, m)
		end
	end
	if #puffs > 0 then -- malha do Blender no lugar das bolas
		for _, c in clouds do
			c:Destroy()
		end
		clouds = {}
	end
	local ash = make(parent, Vector3.one, rgb(60, 60, 60), Enum.Material.SmoothPlastic, 1)
	local particles = emitter(ash, rgb(70, 70, 72), 45, 2.2, 3, 0.7)
	particles.Acceleration = Vector3.new(0, -7, 0)
	return {
		Update = function(center, radius, t, _, _)
			for i, c in clouds do
				local a = t * 0.5 + i * (math.pi * 2 / #clouds)
				local d = radius * (0.35 + 0.35 * ((i % 3) / 2))
				local s = radius * (0.9 + 0.35 * math.sin(t * 1.3 + i))
				c.Size = Vector3.one * s
				c.Position = center
					+ Vector3.new(math.cos(a) * d, radius * (0.45 + 0.2 * math.sin(t + i)), math.sin(a) * d)
			end
			for i, m in puffs do
				local a = t * 0.4 + i * (math.pi * 2 / #puffs)
				scaled(m, "AshCloud", radius * (0.55 + 0.1 * math.sin(t + i)))
				local dist = radius * 0.5
				local up = radius * (0.35 + 0.12 * math.sin(t * 1.2 + i))
				m.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * dist, up, math.sin(a) * dist))
					* CFrame.Angles(0, -a + i, 0)
			end
			flatDisc(soot, center, radius)
			ash.Size = Vector3.new(radius * 1.6, 0.5, radius * 1.6)
			ash.Position = center + Vector3.new(0, radius * 1.3, 0)
		end,
		Destroy = function()
			for _, c in clouds do
				c:Destroy()
			end
			for _, m in puffs do
				m:Destroy()
			end
			soot:Destroy()
			ash:Destroy()
		end,
	}
end

-- true se alguma malha do redemoinho 3D (WhirlpoolFxConfig.Models) está em ReplicatedStorage.Assets
function SkillLooks.hasWhirlpool(): boolean
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	for _, m in WhirlpoolConfig.Models do
		if assets and assets:FindFirstChild(m.Mesh) then
			return true
		end
	end
	return false
end

-- 10. Maelstrom: poça de água e destroços entrando em espiral que aperta, com um funil pequeno no meio
builders.Maelstrom = function(parent)
	-- redemoinho 3D (Whirlpool_v2); nil se a malha não está em Assets (aí vale o visual antigo)
	local wc = WhirlpoolConfig
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	-- primeira malha da lista que existe em Assets (V3, depois V2); nenhuma = visual antigo
	local whirlSrc: MeshPart? = nil
	local model = wc.Models[1]
	for _, m in wc.Models do
		local found = assets and assets:FindFirstChild(m.Mesh)
		if found and found:IsA("MeshPart") then
			whirlSrc, model = found, m
			break
		end
	end
	local whirl: MeshPart? = nil
	if whirlSrc then
		local w = whirlSrc:Clone()
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
		w.Material = (Enum.Material :: any)[wc.Material]
		w.Reflectance = wc.Reflectance
		w.Color = Color3.new(1, 1, 1)
		w.TextureID = model.Texture
		w.Transparency = wc.Transparency
		w.Size = Vector3.one * 0.05 -- o 1º Update põe o tamanho certo (sem transparência, não pode piscar no tamanho cheio)
		w.Parent = parent
		whirl = w
	end
	local spinSpeed = wc.SpinSpeed * (if GuiService.ReducedMotionEnabled then wc.ReducedMotionSpin else 1)
	local srcSize = if whirlSrc then whirlSrc.Size else Vector3.one
	local boxOffset = Vector3.new(model.BoxOffset[1], model.BoxOffset[2], model.BoxOffset[3])
	local baseRot =
		CFrame.Angles(math.rad(wc.BaseRotationDeg[1]), math.rad(wc.BaseRotationDeg[2]), math.rad(wc.BaseRotationDeg[3]))
	local lowQ = QualityTier.current().Name == "Low"
	local holeOn = whirl ~= nil and wc.Ground.Enabled and not lowQ
	local depthScale = model.DepthScale
	local hole: GroundHoleFx.Hole? = nil
	local ringPieces: { Part } = {}
	if whirl then
		local n = if lowQ then wc.Ring.LowCount else wc.Ring.Count
		local rc = wc.Ring.Color
		for _ = 1, n do
			local piece = make(
				parent,
				Vector3.one * 0.05,
				rgb(rc[1], rc[2], rc[3]),
				(Enum.Material :: any)[wc.Material],
				wc.Ring.Transparency,
				Enum.PartType.Ball
			)
			piece.Reflectance = wc.Reflectance
			piece.CastShadow = false
			table.insert(ringPieces, piece)
		end
	end
	local base = if whirl then nil else ring(parent, rgb(0, 168, 150), Enum.Material.Glass)
	local core = if whirl then nil else ring(parent, rgb(72, 202, 228), Enum.Material.Neon)
	local swirlMesh = if whirl
		then nil
		else solid(parent, "MaelstromSpiral", rgb(0, 168, 150), Enum.Material.Glass, 0.25)
	local pieces: { Part } = {}
	for i = 1, (if whirl then 0 else 16) do -- com o redemoinho 3D: sem tábuas/pneus/espuma falsos orbitando
		local kind = i % 3
		local p = if kind == 0
			then make(parent, Vector3.new(2.2, 0.35, 0.6), rgb(120, 80, 45), Enum.Material.Wood, 0) -- tábua
			elseif kind == 1 then make(
				parent,
				Vector3.one,
				rgb(255, 255, 255),
				Enum.Material.Neon,
				0.2,
				Enum.PartType.Ball
			) -- espuma
			else make(
				parent,
				Vector3.new(1.2, 1.2, 0.6),
				rgb(35, 35, 40),
				Enum.Material.SmoothPlastic,
				0,
				Enum.PartType.Cylinder
			) -- pneu
		table.insert(pieces, p)
	end
	-- com o redemoinho 3D: sem o funil de discos translúcido (parecia um tornado por cima do disco)
	local discs = if whirl then {} else funnel(parent, rgb(0, 168, 150), 6)
	local spray = make(parent, Vector3.one, rgb(255, 255, 255), Enum.Material.SmoothPlastic, 1)
	local foam = emitter(spray, rgb(235, 250, 255), 60, 1.1, 10, 0.5)
	foam.Acceleration = Vector3.new(0, -14, 0)
	foam.LightEmission = 0.5
	return {
		Update = function(center, radius, t, _, progress)
			spray.Size = Vector3.new(radius * 0.8, 0.5, radius * 0.8)
			spray.Position = center + Vector3.new(0, 1.5, 0)
			if whirl then
				-- fade in/out: transparência e tamanho; a escala segue o raio da zona
				local fadeIn = math.clamp(progress / wc.FadeIn, 0, 1)
				local fadeOut = math.clamp((1 - progress) / wc.FadeOut, 0, 1)
				local f = math.min(fadeIn, fadeOut)
				local k = radius * 2 / model.MeshWidth * (wc.StartScale + (1 - wc.StartScale) * f)
				local kv = k * depthScale -- só o eixo vertical é achatado; o diâmetro fica
				-- chão: abre o buraco quando o redemoinho está inteiro; fecha quando começa a sumir
				if holeOn then
					if f >= 1 and hole == nil then
						hole = GroundHoleFx.open(center, radius)
					elseif f < 1 and hole ~= nil then
						GroundHoleFx.close(hole)
						hole = nil
					end
				end
				whirl.Size = Vector3.new(srcSize.X * k, srcSize.Y * kv, srcSize.Z * k)
				for i, p in ringPieces do
					local a = i / #ringPieces * math.pi * 2
						+ (if GuiService.ReducedMotionEnabled then 0 else t * wc.Ring.Spin)
					local r = radius * wc.Ring.Radius
					local s = wc.Ring.Size * (0.7 + 0.6 * ((i * 7) % 5) / 4) * f
					p.Size = Vector3.one * s
					p.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * r, wc.Ring.Height, math.sin(a) * r))
				end
				-- gira em volta do eixo vertical que passa pela origem do Blender, no sentido da espiral dos destroços
				-- origem (borda) = chão + RimGap; só o miolo afunda
				whirl.CFrame = CFrame.new(center + Vector3.new(0, model.Gap, 0))
					* CFrame.Angles(0, -t * spinSpeed, 0)
					* baseRot
					* CFrame.new(boxOffset.X * k, boxOffset.Y * kv, boxOffset.Z * k)
			else
				flatDisc(base :: Part, center, radius, 0.1)
				flatDisc(core :: Part, center, radius * 0.45, 0.2)
			end
			if swirlMesh then
				scaled(swirlMesh, "MaelstromSpiral", radius * 2 / SkillMeshConfig.MaelstromSpiral.Size[1])
				swirlMesh.CFrame = CFrame.new(center + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, t * 3, 0)
			end
			for i, p in pieces do
				local phase = (t * 0.45 + i / #pieces) % 1
				local r = radius * (1 - phase) -- anda para dentro em espiral
				local a = i * 2.4 + t * 2.5 + phase * 5
				p.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * r, 0.6 + (1 - phase) * 0.5, math.sin(a) * r))
					* CFrame.Angles(0, -a, 0)
				if p.Shape == Enum.PartType.Ball then
					p.Size = Vector3.one * (0.5 + 0.8 * (1 - phase))
				end
			end
			if #discs > 0 then
				placeFunnel(discs, center, radius * 0.4, radius * 1.1, t, 4)
			end
		end,
		Destroy = function()
			if base then
				base:Destroy()
			end
			if core then
				core:Destroy()
			end
			if hole then
				GroundHoleFx.close(hole)
				hole = nil
			end
			if whirl then
				whirl:Destroy()
			end
			for _, p in ringPieces do
				p:Destroy()
			end
			if swirlMesh then
				swirlMesh:Destroy()
			end
			spray:Destroy()
			for _, p in pieces do
				p:Destroy()
			end
			for _, d in discs do
				d:Destroy()
			end
		end,
	}
end

-- 11. Coral Crush: chão rachado e recife vermelho-laranja subindo no centro
builders.Reef = function(parent)
	local crack = make(parent, Vector3.one, rgb(46, 58, 66), Enum.Material.Slate, 0.15, Enum.PartType.Cylinder)
	local water = make(parent, Vector3.one, rgb(32, 178, 170), Enum.Material.Glass, 0.4, Enum.PartType.Cylinder)
	local lines: { Part } = {}
	for _ = 1, 6 do
		table.insert(lines, make(parent, Vector3.one, rgb(20, 24, 28), Enum.Material.Slate, 0))
	end
	local spikes: { WedgePart } = {}
	local seeds: { { number } } = {}
	for i = 1, 8 do
		local color = if i % 3 == 0 then rgb(217, 119, 6) else rgb(231, 84, 54)
		for _ = 1, 2 do -- 2 cunhas cruzadas por ponta
			table.insert(spikes, wedge(parent, color, Enum.Material.SmoothPlastic, 0))
		end
		table.insert(seeds, { i * 0.8, 0.15 + (i % 4) * 0.13, 0.7 + (i % 3) * 0.2 })
	end
	local clusters: { MeshPart } = {}
	for i = 1, 3 do
		local color = if i == 2 then rgb(217, 119, 6) else rgb(231, 84, 54)
		local m = solid(parent, "CoralCluster", color, Enum.Material.SmoothPlastic, 0)
		if m then
			table.insert(clusters, m)
		end
	end
	if #clusters > 0 then -- malha do Blender no lugar das cunhas
		for _, w in spikes do
			w:Destroy()
		end
		spikes = {}
	end
	local rocks: { Part } = {}
	for _ = 1, 5 do
		table.insert(rocks, make(parent, Vector3.one * 1.2, rgb(46, 58, 66), Enum.Material.Slate, 0))
	end
	local jet = make(parent, Vector3.one, rgb(255, 255, 255), Enum.Material.SmoothPlastic, 1)
	local jetFx = emitter(jet, rgb(120, 230, 220), 55, 0.9, 16, 0.6)
	jetFx.Acceleration = Vector3.new(0, -30, 0)
	jetFx.SpreadAngle = Vector2.new(25, 25)
	local dust = emitter(jet, rgb(90, 90, 95), 25, 1.2, 6, 1.2)
	return {
		Update = function(center, radius, t, _, progress)
			jet.Size = Vector3.new(radius * 0.4, 0.5, radius * 0.4)
			jet.CFrame = CFrame.new(center + Vector3.new(0, 1, 0)) * CFrame.Angles(math.rad(-90), 0, 0)
			dust.Rate = pq(10 + 40 * progress)
			flatDisc(crack, center, radius * 0.9, 0.1)
			flatDisc(water, center, radius * 0.5, 0.2)
			for i, l in lines do
				local a = i * (math.pi / 3)
				l.Size = Vector3.new(radius * 1.8 * math.min(1, progress * 3), 0.1, 0.35)
				l.CFrame = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, a, 0)
			end
			for i, m in clusters do
				local seed = seeds[i * 2]
				local h = radius * (0.3 + 1.2 * math.min(1, progress * 1.6)) * (0.8 + 0.2 * i)
				scaled(m, "CoralCluster", h / SkillMeshConfig.CoralCluster.Size[2])
				local at = center
					+ Vector3.new(math.cos(seed[1]) * radius * seed[2], h / 2, math.sin(seed[1]) * radius * seed[2])
				m.CFrame = CFrame.new(at) * CFrame.Angles(0, seed[1], 0)
			end
			for i = 1, #spikes, 2 do
				local seed = seeds[(i + 1) / 2]
				local h = radius * seed[3] * (0.2 + 1.1 * math.min(1, progress * 1.6))
				local base = center
					+ Vector3.new(math.cos(seed[1]) * radius * seed[2], 0, math.sin(seed[1]) * radius * seed[2])
				for k = 0, 1 do
					local w = spikes[i + k]
					w.Size = Vector3.new(0.5 + h * 0.1, h, h * 0.35)
					w.CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0))
						* CFrame.Angles(0, seed[1] + k * math.pi / 2, math.rad(math.sin(t * 6 + i) * 3))
				end
			end
			for i, r in rocks do
				local a = i * 1.7
				local up = math.max(0, math.sin(progress * math.pi * 2 + i)) * radius * 0.6
				r.CFrame = CFrame.new(
					center + Vector3.new(math.cos(a) * radius * 0.7, 0.8 + up, math.sin(a) * radius * 0.7)
				) * CFrame.Angles(a, t * 3, 0)
			end
		end,
		Destroy = function()
			crack:Destroy()
			water:Destroy()
			jet:Destroy()
			for _, m in clusters do
				m:Destroy()
			end
			for _, p in lines do
				p:Destroy()
			end
			for _, p in spikes do
				p:Destroy()
			end
			for _, p in rocks do
				p:Destroy()
			end
		end,
	}
end

-- 12. Crosswind Collapse: um funil turquesa por zona, deixando fita de vento curva atrás
-- Cada funil é um dos dois tornados do modelo Twin_Vortex (client/City/CrosswindFx; zona 1 = A, 2 = B);
-- sem o modelo no place usa o funil antigo de discos (oldCrosswind).
local oldCrosswind: (Instance) -> Look
builders.Crosswind = function(parent)
	local model: CrosswindFx.Funnel? = nil
	local old: Look? = nil
	local tried = false
	return {
		Update = function(center, radius, t, index, progress)
			if not tried then
				tried = true
				model = CrosswindFx.new(parent, index)
				if model == nil then
					old = oldCrosswind(parent)
				end
			end
			if model then
				CrosswindFx.update(model, center, radius, progress)
			elseif old then
				old.Update(center, radius, t, index, progress)
			end
		end,
		Destroy = function()
			if model then
				CrosswindFx.destroy(model)
			elseif old then
				old.Destroy()
			end
		end,
	}
end

oldCrosswind = function(parent: Instance): Look
	local discs = funnel(parent, rgb(32, 178, 170), 7)
	local swirl = ring(parent, rgb(128, 222, 234), Enum.Material.Neon)
	local ribbons: { MeshPart } = {}
	for _ = 1, 2 do
		local m = solid(parent, "WindRibbon", rgb(128, 222, 234), Enum.Material.Neon, 0.35)
		if m then
			table.insert(ribbons, m)
		end
	end
	local tracker = make(parent, Vector3.one, rgb(255, 255, 255), Enum.Material.SmoothPlastic, 1)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.5, 0)
	a0.Parent = tracker
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.5, 0)
	a1.Parent = tracker
	local leaves = emitter(tracker, rgb(174, 213, 129), 14, 1.4, 6, 0.7)
	leaves.Acceleration = Vector3.new(0, 2, 0)
	local gust = emitter(tracker, rgb(235, 250, 255), 30, 0.8, 4, 1.4)
	gust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	local trail = Instance.new("Trail")
	trail.Enabled = Options.trails()
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.7
	trail.Color = ColorSequence.new(rgb(128, 222, 234))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	trail.LightEmission = 0.4
	trail.Parent = tracker
	return {
		Update = function(center, radius, t, _, _)
			placeFunnel(discs, center, radius, radius * 2.2, t, 5)
			flatDisc(swirl, center, radius * 1.1, 0.2)
			for i, m in ribbons do
				scaled(m, "WindRibbon", radius * 2.4 / SkillMeshConfig.WindRibbon.Size[1])
				local at = center + Vector3.new(0, radius * (0.6 + 0.4 * i), 0)
				m.CFrame = CFrame.new(at) * CFrame.Angles(0, t * 5 + i * math.pi, 0)
			end
			tracker.Size = Vector3.new(0.2, 3 + radius * 0.5, 0.2)
			tracker.CFrame = CFrame.new(center + Vector3.new(0, radius * 0.8, 0))
			a0.Position = Vector3.new(0, 1 + radius * 0.5, 0)
			a1.Position = Vector3.new(0, -1 - radius * 0.5, 0)
		end,
		Destroy = function()
			for _, d in discs do
				d:Destroy()
			end
			swirl:Destroy()
			for _, m in ribbons do
				m:Destroy()
			end
			tracker:Destroy()
		end,
	}
end

-- 13. Fang Storm: uma presa de obsidiana (casco escuro com brilho violeta) por zona, com fumaça violeta
builders.Fang = function(parent)
	local body = wedge(parent, rgb(20, 14, 34), Enum.Material.Slate, 0)
	local glow = wedge(parent, rgb(138, 43, 226), Enum.Material.Neon, 0.35)
	-- presa nova (Fang.glb, client/City/FangMeshFx) se as malhas estão em Assets; senão a malha antiga; senão as cunhas
	local fangMesh = FangMeshFx.new(parent)
	local meshBody = if fangMesh
		then nil
		else solid(parent, "ObsidianFang", rgb(24, 16, 40), Enum.Material.SmoothPlastic, 0)
	local meshGlow = if fangMesh then nil else solid(parent, "ObsidianFang", rgb(138, 43, 226), Enum.Material.Neon, 0.6)
	if fangMesh or (meshBody and meshGlow) then
		body:Destroy()
		glow:Destroy()
	end
	local smoke = make(parent, Vector3.one, rgb(44, 26, 61), Enum.Material.SmoothPlastic, 1)
	local particles = emitter(smoke, rgb(138, 43, 226), 30, 0.9, 1, 0.9)
	particles.Acceleration = Vector3.new(0, 1, 0)
	particles.Enabled = not (fangMesh and fangMesh.Low) -- qualidade Low com a presa nova: sem partículas
	local a0 = Instance.new("Attachment")
	a0.Parent = smoke
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 1.5, 0)
	a1.Parent = smoke
	local trail = Instance.new("Trail")
	trail.Enabled = Options.trails()
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	trail.Color = ColorSequence.new(rgb(138, 43, 226))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	trail.Parent = smoke
	return {
		Update = function(center, radius, t, index, _)
			local len = radius * 3.2
			local lift = radius * (0.6 + 0.9 * (0.5 + 0.5 * math.sin(t * 2 + index * 1.7)))
			local at = center + Vector3.new(0, lift, 0)
			-- a ponta aponta para a frente da órbita (tangente), inclinada como no concept
			-- shortcut: ângulo da órbita com Spin 3.2 e 5 presas fixos aqui (SkillConfig "Fang Storm"); mude junto
			local ang = t * 3.2 + index * math.pi * 2 / 5
			local look = CFrame.lookAt(at, at + Vector3.new(-math.sin(ang), 0.3, math.cos(ang)))
			if fangMesh then
				FangMeshFx.update(fangMesh, look, len, t, index)
			elseif meshBody and meshGlow then
				local k = len / SkillMeshConfig.ObsidianFang.Size[1]
				scaled(meshBody, "ObsidianFang", k)
				scaled(meshGlow, "ObsidianFang", k * 1.08)
				-- a ponta da malha está em +X e a base na origem: recua meio comprimento e vira +X para a frente
				local cf = look * CFrame.new(0, 0, len * 0.5) * CFrame.Angles(0, math.rad(90), 0)
				meshBody.CFrame = cf
				meshGlow.CFrame = cf
			else
				body.Size = Vector3.new(radius * 0.8, radius * 0.9, len)
				glow.Size = Vector3.new(radius * 0.4, radius * 1.0, len * 1.05)
				body.CFrame = look
				glow.CFrame = look
			end
			smoke.Size = Vector3.one
			smoke.CFrame = look * CFrame.new(0, 0, len * 0.5)
		end,
		Destroy = function()
			body:Destroy()
			glow:Destroy()
			if fangMesh then
				FangMeshFx.destroy(fangMesh)
			end
			if meshBody then
				meshBody:Destroy()
			end
			if meshGlow then
				meshGlow:Destroy()
			end
			smoke:Destroy()
		end,
	}
end

-- 14. Volcanic Cataclysm: fissuras de lava em estrela no chão, rochas pulando e brasas
builders.Magma = function(parent)
	local crust = make(parent, Vector3.one, rgb(28, 25, 23), Enum.Material.Slate, 0.2, Enum.PartType.Cylinder)
	local core = make(parent, Vector3.one, rgb(255, 215, 0), Enum.Material.Neon, 0.1, Enum.PartType.Cylinder)
	local veins: { Part } = {}
	for _ = 1, 9 do
		table.insert(veins, make(parent, Vector3.one, rgb(255, 69, 0), Enum.Material.Neon, 0.05))
	end
	local fissure = solid(parent, "MagmaFissure", rgb(255, 69, 0), Enum.Material.Neon, 0.1)
	local rocks: { BasePart } = {}
	for _ = 1, 7 do
		local rock = solid(parent, "MagmaRock", rgb(87, 83, 78), Enum.Material.Slate, 0)
		if rock then
			scaled(rock, "MagmaRock", 0.5)
			table.insert(rocks, rock)
		else
			table.insert(rocks, make(parent, Vector3.one * 2, rgb(87, 83, 78), Enum.Material.Slate, 0))
		end
	end
	local embers = make(parent, Vector3.one, rgb(255, 120, 0), Enum.Material.SmoothPlastic, 1)
	local particles = emitter(embers, rgb(255, 140, 20), 50, 1.4, 14, 0.6)
	particles.Acceleration = Vector3.new(0, -10, 0)
	particles.LightEmission = 1
	local smokeFx = emitter(embers, rgb(60, 55, 52), 18, 2.2, 5, 2)
	smokeFx.Acceleration = Vector3.new(0, 6, 0)
	smokeFx.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	return {
		Update = function(center, radius, t, _, progress)
			local spread = math.min(1, progress * 4 + 0.2) -- as fissuras abrem nos primeiros instantes
			flatDisc(crust, center, radius * 1.1, 0.1)
			if fissure then
				scaled(fissure, "MagmaFissure", radius * 2.4 * spread / SkillMeshConfig.MagmaFissure.Size[1])
				fissure.CFrame = CFrame.new(center + Vector3.new(0, 0.28, 0))
			end
			flatDisc(core, center, radius * 0.3, 0.25)
			for i, v in veins do
				local a = i * (math.pi * 2 / #veins) + math.sin(i * 3.1) * 0.25
				local len = radius * 1.4 * spread
				v.Size = Vector3.new(len, 0.15, 0.5 + 0.2 * math.sin(t * 5 + i))
				v.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * len / 2, 0.3, math.sin(a) * len / 2))
					* CFrame.Angles(0, -a, 0)
			end
			for i, r in rocks do
				local ph = (t * 0.9 + i / #rocks) % 1
				local a = i * 2.1
				local d = radius * (0.2 + 0.6 * ph)
				r.CFrame = CFrame.new(
					center + Vector3.new(math.cos(a) * d, math.sin(ph * math.pi) * radius * 1.3 + 1, math.sin(a) * d)
				) * CFrame.Angles(t * 4 + i, t * 3, 0)
			end
			embers.Size = Vector3.new(radius * 0.5, 0.5, radius * 0.5)
			embers.Position = center + Vector3.new(0, 1, 0)
		end,
		Destroy = function()
			crust:Destroy()
			core:Destroy()
			if fissure then
				fissure:Destroy()
			end
			for _, p in veins do
				p:Destroy()
			end
			for _, p in rocks do
				p:Destroy()
			end
			embers:Destroy()
		end,
	}
end

-- Poeira/faíscas na cor da skill para as zonas que usam modelo (skills 1–8): peça invisível com partículas.
function SkillLooks.aura(parent: Instance, color: Color3): Part
	local p = make(parent, Vector3.one, color, Enum.Material.SmoothPlastic, 1)
	local e = emitter(p, color:Lerp(rgb(255, 255, 255), 0.35), 28, 1.1, 5, 0.9)
	e.Acceleration = Vector3.new(0, 4, 0)
	e.LightEmission = 0.3
	return p
end

-- zona nova da skill com esse Look (nil se o Look não existe)
function SkillLooks.new(look: string, parent: Instance): Look?
	local build = builders[look]
	if look == "Breeze" and templates.WindBurstArc == nil then
		return nil -- sem a malha o modelo antigo (Wind_Burst) fica melhor que só partículas
	end
	return if build then build(parent) else nil
end

local function fadeOutLater(p: BasePart)
	TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1 }):Play()
	task.delay(0.6, function()
		p:Destroy()
	end)
end

local function fadeOut(p: BasePart, seconds: number, goal: { [string]: any }?)
	local g: { [string]: any } = goal or {}
	g.Transparency = 1
	local tween = TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), g)
	tween.Completed:Once(function()
		p:Destroy()
	end)
	tween:Play()
end

local function shockRing(parent: Instance, center: Vector3, radius: number, color: Color3, seconds: number)
	local r = make(parent, Vector3.new(0.4, 2, 2), color, Enum.Material.Neon, 0.2, Enum.PartType.Cylinder)
	r.CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	fadeOut(r, seconds, { Size = Vector3.new(0.4, radius * 2.2, radius * 2.2) })
end

-- pedaços que voam para fora e somem
local function chunks(
	parent: Instance,
	center: Vector3,
	radius: number,
	color: Color3,
	count: number,
	up: number,
	seconds: number
)
	for i = 1, count do
		local a = i * (math.pi * 2 / count) + math.random() * 0.4
		local size = (0.6 + math.random()) * math.max(1, radius * 0.12)
		local c = make(parent, Vector3.one * size, color, Enum.Material.Slate, 0)
		c.Position = center + Vector3.new(0, 1, 0)
		local goal = center + Vector3.new(math.cos(a) * radius, up * (0.4 + math.random() * 0.6), math.sin(a) * radius)
		TweenService:Create(
			c,
			TweenInfo.new(seconds, Enum.EasingStyle.Quad),
			{ Position = goal, Orientation = Vector3.new(math.random(360), math.random(360), 0) }
		):Play()
		fadeOut(c, seconds)
	end
end

-- chão e objetos explodindo: pedaços com a cor/material reais do que está debaixo e em volta do burst
-- noFloor: só estilhaços dos objetos (sem lascas nem cratera na cor escura do chão)
local function groundBurst(parent: Instance, center: Vector3, radius: number, noFloor: boolean?)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { parent }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = Workspace:Raycast(center + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), params)
	local gColor, gMaterial, floorY = Color3.fromRGB(110, 110, 112), Enum.Material.Slate, center.Y
	if hit then
		floorY = hit.Position.Y
		gMaterial = hit.Material
		gColor = if hit.Instance:IsA("Terrain") then gColor else hit.Instance.Color
	end
	local pieces: { { Color3 | Enum.Material } } = {}
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = { parent }
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.MaxParts = 40
	for _, part in Workspace:GetPartBoundsInRadius(center, radius * 1.3, overlap) do
		if
			part.Size.Magnitude < 80
			and not (part.Parent and part.Parent:FindFirstChildOfClass("Humanoid"))
			and part.Transparency < 0.6
		then
			table.insert(pieces, { part.Color, part.Material })
		end
	end
	local function fly(
		color: Color3,
		material: Enum.Material,
		size: number,
		spread: number,
		rise: number,
		seconds: number
	)
		local c = make(
			parent,
			Vector3.new(size, size * (0.5 + math.random() * 0.6), size * (0.7 + math.random() * 0.5)),
			color,
			material,
			0
		)
		local a = math.random() * math.pi * 2
		local from = Vector3.new(center.X, floorY + 0.5, center.Z)
		c.Position = from
		c.Orientation = Vector3.new(math.random(360), math.random(360), 0)
		local apex = from + Vector3.new(math.cos(a), 0, math.sin(a)) * spread * 0.5 + Vector3.new(0, rise, 0)
		local land = from + Vector3.new(math.cos(a), 0, math.sin(a)) * spread + Vector3.new(0, 0.2, 0)
		local up =
			TweenService:Create(c, TweenInfo.new(seconds * 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = apex,
				Orientation = Vector3.new(math.random(360), math.random(360), math.random(360)),
			})
		up.Completed:Once(function()
			local down = TweenService:Create(
				c,
				TweenInfo.new(seconds * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = land }
			)
			down.Completed:Once(function()
				fadeOutLater(c)
			end)
			down:Play()
		end)
		up:Play()
	end
	for _ = 1, if noFloor then 0 else math.ceil(34 * Options.fxScale()) do -- lascas do chão (menos no celular)
		fly(
			gColor,
			gMaterial,
			radius * (0.1 + math.random() * 0.16),
			radius * (0.8 + math.random() * 1.6),
			radius * (0.9 + math.random() * 1.3),
			0.9 + math.random() * 0.5
		)
	end
	for _ = 1, math.min(#pieces, 16) do -- estilhaços dos objetos em volta, com a cor deles
		local pc = pieces[math.random(#pieces)]
		fly(
			pc[1] :: Color3,
			pc[2] :: Enum.Material,
			radius * (0.1 + math.random() * 0.12),
			radius * (0.6 + math.random() * 1.8),
			radius * (1 + math.random() * 1.4),
			1 + math.random() * 0.5
		)
	end
	if noFloor then
		return
	end
	-- cratera: disco do material do chão estoura para fora e some
	local crater =
		make(parent, Vector3.new(0.3, radius * 0.4, radius * 0.4), gColor, gMaterial, 0.1, Enum.PartType.Cylinder)
	crater.CFrame = CFrame.new(center.X, floorY + 0.15, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(
		crater,
		TweenInfo.new(1.2, Enum.EasingStyle.Quad),
		{ Size = Vector3.new(0.3, radius * 2.2, radius * 2.2), Transparency = 1 }
	):Play()
	task.delay(1.3, function()
		crater:Destroy()
	end)
end

-- explosão final de cada skill
-- noShake: quem chama já tremeu a câmera (ex.: erupção do Magma, que respeita o movimento reduzido)
function SkillLooks.burst(look: string, center: Vector3, radius: number, strength: number, noShake: boolean?): boolean
	local parent = Workspace:FindFirstChild("SkillFx") or Workspace
	local seconds = 0.45 + 0.1 * strength
	if look == "Maelstrom" and SkillLooks.hasWhirlpool() then
		return true -- redemoinho 3D: sem explosão no fim (tremida, chão estourando, poeira, anel); só o fade de tamanho
	end
	if look == "Ashfall" then
		return true -- a erupção de fumaça é no início; no fim só some (sem pedaços escuros, poeira nem anel)
	end
	if
		look == "Ashfall"
		or look == "Maelstrom"
		or look == "Reef"
		or look == "Crosswind"
		or look == "Fang"
		or look == "Magma"
	then
		-- chão e objetos estourando + tremida + poeira, igual às skills novas (o burst específico vem depois)
		if not noShake then
			shakeAt(center, 1.4, 0.8)
		end
		groundBurst(parent, center, radius * 1.1)
		for h = 0, 2 do
			dustPuff(parent, center + Vector3.new(0, h * radius * 0.35, 0), radius * (1.1 - h * 0.1), 1 + h * 0.15)
		end
	end
	if look == "Breeze" then
		radius = radius * 2.2 * SkillLooks.Scale -- impacto bem maior que a zona
		if SkillLooks.Head and os.clock() - SkillLooks.HeadT < 1 and (SkillLooks.Head - center).Magnitude < 200 then
			center = Vector3.new(SkillLooks.Head.X, center.Y, SkillLooks.Head.Z)
		end
		shakeAt(center, 1.5, 0.9)
		groundBurst(parent, center, radius, true)
		for h = 0, 3 do -- coluna de poeira alta
			dustPuff(parent, center + Vector3.new(0, h * radius * 0.35, 0), radius * (1.2 - h * 0.1), 1 + h * 0.15)
		end
		for _ = 1, 3 do -- clarão duplo + estouro de folhas
			local f =
				make(parent, Vector3.one * radius * 0.5, rgb(255, 255, 255), Enum.Material.Neon, 0, Enum.PartType.Ball)
			f.Position = center + Vector3.new(0, radius * 0.4, 0)
			fadeOut(f, seconds * (0.3 + 0.15 * _), { Size = Vector3.one * radius * (1.2 + 0.7 * _) })
		end
		task.delay(0.12, function() -- segundo pulso: onda no chão + pedaços
			shockRing(parent, center, radius * 2, rgb(255, 255, 255), seconds)
			shockRing(parent, center, radius * 2.6, rgb(255, 255, 255), seconds * 1.4)
			chunks(parent, center, radius * 1.4, rgb(150, 140, 125), 14, radius * 1.2, seconds * 1.3)
		end)
		for i = 1, 8 do -- nuvens de poeira subindo do impacto
			local a = i * math.pi / 2 + math.random() * 0.8
			dustPuff(parent, center + Vector3.new(math.cos(a), 0.5, math.sin(a)) * radius * 0.5, radius * 1.1, 0.9)
		end
		local flash =
			make(parent, Vector3.one * radius * 0.6, rgb(255, 255, 255), Enum.Material.Neon, 0.1, Enum.PartType.Ball)
		flash.Position = center + Vector3.new(0, radius * 0.4, 0)
		fadeOut(flash, seconds * 0.5, { Size = Vector3.one * radius * 1.8 })
		local column = make(
			parent,
			Vector3.new(radius * 0.4, radius * 0.5, radius * 0.5),
			rgb(255, 255, 255),
			Enum.Material.Neon,
			0.3,
			Enum.PartType.Cylinder
		)
		column.CFrame = CFrame.new(center + Vector3.new(0, radius * 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		fadeOut(column, seconds, {
			Size = Vector3.new(radius * 1.6, radius * 1.2, radius * 1.2),
			Position = center + Vector3.new(0, radius * 0.9, 0),
		})
		local swirl = solid(parent, "WindSwirlRing", rgb(255, 255, 255), Enum.Material.Neon, 0.3)
		if swirl then
			scaled(swirl, "WindSwirlRing", radius * 0.8 / SkillMeshConfig.WindSwirlRing.Size[1])
			swirl.CFrame = CFrame.new(center + Vector3.new(0, 0.5, 0))
			local goal = SkillMeshConfig.WindSwirlRing.Size
			local final = Vector3.new(goal[1], goal[2], goal[3]) * radius * 2.4 / goal[1]
			TweenService:Create(swirl, TweenInfo.new(seconds), { Size = final, Transparency = 1 }):Play()
			task.delay(seconds, function()
				swirl:Destroy()
			end)
		else
			shockRing(parent, center, radius, rgb(255, 255, 255), seconds)
		end
		shockRing(parent, center, radius * 1.4, rgb(255, 255, 255), seconds * 1.3)
		shockRing(parent, center, radius * 0.8, rgb(255, 255, 255), seconds * 0.7)
		chunks(parent, center, radius * 1.2, rgb(255, 255, 255), 8, radius * 0.9, seconds)
		chunks(parent, center, radius * 1.3, rgb(174, 213, 129), 16, radius * 1.1, seconds * 1.2)
		chunks(parent, center, radius * 1.5, rgb(210, 190, 150), 12, radius * 0.5, seconds * 1.4) -- poeira do chão
		for i = 1, 10 do -- riscos de vento saindo do impacto
			local s = make(parent, Vector3.new(radius * 1.2, 0.25, 0.25), rgb(255, 255, 255), Enum.Material.Neon, 0.1)
			s.CFrame = CFrame.new(center + Vector3.new(0, 1 + i * 0.15, 0)) * CFrame.Angles(0, i * math.pi / 5, 0)
			fadeOut(s, seconds, { Size = Vector3.new(radius * 3, 0.1, 0.1) })
		end
	elseif look == "Dust" then
		radius = radius * 2 * SkillLooks.Scale
		if SkillLooks.Head and os.clock() - SkillLooks.HeadT < 1 and (SkillLooks.Head - center).Magnitude < 200 then
			center = Vector3.new(SkillLooks.Head.X, center.Y, SkillLooks.Head.Z)
		end
		shakeAt(center, 1.5, 0.9)
		groundBurst(parent, center, radius)
		for h = 0, 4 do -- nuvem de poeira enorme subindo
			local a = h * 1.3
			dustPuff(
				parent,
				center + Vector3.new(math.cos(a), h * 0.3, math.sin(a)) * radius * 0.4,
				radius * (1.4 - h * 0.1),
				1.1 + h * 0.15
			)
		end
		shockRing(parent, center, radius * 1.8, rgb(233, 196, 106), seconds * 1.2)
		shockRing(parent, center, radius * 1.1, rgb(244, 226, 187), seconds)
		chunks(parent, center, radius * 1.4, rgb(140, 98, 57), 14, radius * 1.1, seconds * 1.3)
	elseif look == "Twin" or look == "Eye" or look == "Tide" or look == "Inferno" or look == "Hole" then
		radius = radius * (if look == "Eye" then 1.2 else 1.8) * SkillLooks.Scale
		if look ~= "Eye" and look ~= "Hole" and look ~= "Twin" then
			if SkillLooks.Head and os.clock() - SkillLooks.HeadT < 1 and (SkillLooks.Head - center).Magnitude < 200 then
				center = Vector3.new(SkillLooks.Head.X, center.Y, SkillLooks.Head.Z)
			end
		end
		shakeAt(center, 1.5, 0.9)
		groundBurst(parent, center, radius)
		local c1, c2, dustCol
		if look == "Twin" then
			c1, c2 = rgb(74, 144, 226), rgb(165, 216, 255)
		elseif look == "Eye" then
			c1, c2 = rgb(43, 108, 176), rgb(226, 232, 240)
		elseif look == "Tide" then
			c1, c2 = rgb(32, 178, 170), rgb(255, 255, 255)
		elseif look == "Inferno" then
			c1, c2 = rgb(255, 69, 0), rgb(255, 215, 0)
		else
			c1, c2 = rgb(138, 43, 226), rgb(216, 191, 216)
		end
		dustCol = c1
		do -- clarão: um só, translúcido e curto (vários Neon opacos viravam uma coluna branca sólida)
			local f = make(parent, Vector3.one * radius * 0.3, c2, Enum.Material.Neon, 0.55, Enum.PartType.Ball)
			f.Position = center + Vector3.new(0, radius * 0.3, 0)
			fadeOut(f, 0.22, { Size = Vector3.one * radius * 1.5 })
		end
		shockRing(parent, center, radius * 1.6, c1, seconds * 1.2)
		shockRing(parent, center, radius * 1.0, c2, seconds)
		for h = 0, 3 do
			dustPuff(parent, center + Vector3.new(0, h * radius * 0.35, 0), radius * (1.2 - h * 0.1), 1 + h * 0.15)
		end
		task.delay(0.12, function() -- segundo pulso
			shockRing(parent, center, radius * 2.2, c2, seconds * 1.3)
			chunks(parent, center, radius * 1.4, dustCol, 14, radius * 1.2, seconds * 1.3)
		end)
		for i = 1, 10 do -- riscos radiais
			local s = make(parent, Vector3.new(radius * 1.2, 0.25, 0.25), c2, Enum.Material.Neon, 0.1)
			s.CFrame = CFrame.new(center + Vector3.new(0, 1 + i * 0.15, 0)) * CFrame.Angles(0, i * math.pi / 5, 0)
			fadeOut(s, seconds, { Size = Vector3.new(radius * 3, 0.1, 0.1) })
		end
		if look == "Inferno" then -- bola de fogo
			local holderPart = make(parent, Vector3.one, c1, Enum.Material.SmoothPlastic, 1)
			holderPart.Position = center + Vector3.new(0, radius * 0.4, 0)
			fireEmitter(holderPart, 1.2, radius * 1.2, radius * 3):Emit(math.ceil(24 * Options.fxScale()))
			task.delay(1.5, function()
				holderPart:Destroy()
			end)
		end
	elseif look == "Maelstrom" then
		-- visual antigo (sem a malha): jato de água sobe no centro e joga os destroços para os lados
		if not SkillLooks.hasWhirlpool() then
			local jet = make(parent, Vector3.one, rgb(210, 245, 255), Enum.Material.Neon, 0.15, Enum.PartType.Cylinder)
			jet.CFrame = CFrame.new(center + Vector3.new(0, radius * 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
			jet.Size = Vector3.new(radius * 0.8, radius * 0.4, radius * 0.4)
			fadeOut(jet, seconds, {
				Size = Vector3.new(radius * 2.6, radius * 0.7, radius * 0.7),
				Position = center + Vector3.new(0, radius * 1.3, 0),
			})
			shockRing(parent, center, radius, rgb(72, 202, 228), seconds)
			chunks(parent, center, radius, rgb(120, 80, 45), 10, radius * 0.9, seconds)
		end
	elseif look == "Reef" then
		shockRing(parent, center, radius, rgb(231, 84, 54), seconds)
		chunks(parent, center, radius, rgb(231, 84, 54), 8, radius * 0.9, seconds)
		chunks(parent, center, radius * 0.8, rgb(46, 58, 66), 6, radius * 0.7, seconds)
	elseif look == "Crosswind" then
		-- as duas rajadas se chocam no centro: estrela branca e onda
		shockRing(parent, center, radius, rgb(255, 255, 255), seconds)
		for i = 1, 8 do
			local s = make(parent, Vector3.new(radius * 1.6, 0.2, 0.5), rgb(255, 255, 255), Enum.Material.Neon, 0.1)
			s.CFrame = CFrame.new(center + Vector3.new(0, 1, 0)) * CFrame.Angles(0, i * math.pi / 4, 0)
			fadeOut(s, seconds, { Size = Vector3.new(radius * 2.6, 0.2, 0.2) })
		end
	elseif look == "Fang" then
		shockRing(parent, center, radius, rgb(138, 43, 226), seconds)
		chunks(parent, center, radius, rgb(20, 14, 34), 8, radius * 0.5, seconds)
	elseif look == "Magma" then
		local ball = make(parent, Vector3.one * 3, rgb(255, 120, 20), Enum.Material.Neon, 0.1, Enum.PartType.Ball)
		ball.Position = center + Vector3.new(0, radius * 0.3, 0)
		fadeOut(ball, seconds, { Size = Vector3.one * radius * 1.6 })
		shockRing(parent, center, radius, rgb(255, 215, 0), seconds)
		chunks(parent, center, radius, rgb(87, 83, 78), 12, radius * 1.4, seconds * 1.4)
	else
		return false
	end
	return true
end

return SkillLooks
