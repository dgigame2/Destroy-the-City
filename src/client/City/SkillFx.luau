--!strict
-- Efeitos das skills (Q) de todos os jogadores.
-- O servidor manda só o início (SkillFx); o cliente recalcula as zonas a cada frame com Logic/Skills,
-- igual ao servidor. Cada zona: coluna girando + disco no chão + blocos sendo arrastados em volta
-- (cosmético: a cidade é dado no servidor, nada voa de verdade). Rastro de fogo e explosão final (SkillEndFx).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared.Logic.Skills)
local SkillConfig = require(Shared.Config.SkillConfig)
local Remotes = require(Shared.Remotes)

local NoDebrisZones = require(script.Parent.NoDebrisZones)
local VisualModels = require(script.Parent.VisualModels)
local VortexSlamFx = require(script.Parent.VortexSlamFx)
local SkillLooks = require(script.Parent.SkillLooks)
local TwinCyclonesFx = require(script.Parent.TwinCyclonesFx)
local TidalWaveFx = require(script.Parent.TidalWaveFx)
local InfernoMiniFx = require(script.Parent.InfernoMiniFx)
local BlackHoleFx = require(script.Parent.BlackHoleFx)
local CrosswindFx = require(script.Parent.CrosswindFx)
local BlackHoleTargets = require(script.Parent.BlackHoleTargets)
local ReefCoralFx = require(script.Parent.ReefCoralFx)
local CoralMeshFx = require(script.Parent.CoralMeshFx)
local MagmaCrackFx = require(script.Parent.MagmaCrackFx)
local LightningFx = require(script.Parent.LightningFx)
local LightningFxConfig = require(Shared.Config.LightningFxConfig)
local RainFx = require(script.Parent.RainFx)
local MagmaCracks = require(Shared.Logic.MagmaCracks)
local MagmaCrackFxConfig = require(Shared.Config.MagmaCrackFxConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Tornado = require(Shared.Logic.Tornado)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local Feedback = require(script.Parent.Parent.Feedback)
local SkillFx = {}

local DEBRIS_PER_ZONE = 6

type ZoneFx = {
	Column: Part?,
	Model: Model?,
	ScalePerRadius: number,
	Disc: BasePart?,
	Debris: { BasePart },
	Look: SkillLooks.Look?,
	Aura: BasePart?,
	Wave: TidalWaveFx.Wave?, -- onda de malha própria (Def.Fx == "TidalWave")
	Hole: BlackHoleFx.State?, -- buraco negro de malha própria (Def.Fx == "BlackHole")
	Coral: ReefCoralFx.State?, -- coral que brota do chão (Def.Fx == "ReefCoral")
	CoralMesh: CoralMeshFx.State?, -- coral de malha (Def.Fx == "ReefCoral"); sem as malhas usa o Coral de Parts
	Magma: MagmaCrackFx.State?, -- rachaduras de lava de malha (Def.Fx == "MagmaCracks"); sem as malhas usa o Look
}
type Running = {
	Def: any,
	UserId: number,
	Start: number,
	OX: number,
	OY: number,
	OZ: number,
	DX: number,
	DZ: number,
	Radius: number,
	Zones: { ZoneFx },
	NextTrail: number,
	Suction: VortexSlamFx.Suction?, -- efeito próprio (Def.Fx), no lugar das zonas genéricas
	Twin: TwinCyclonesFx.State?, -- extras dos Twin Cyclones, por cima das zonas
	Inferno: InfernoMiniFx.State?, -- mini Firenado (Def.Fx == "InfernoMini"), no lugar das zonas genéricas
	InfernoFailed: boolean?, -- sem o modelo: usa o visual antigo (Look)
	HoleEntry: BlackHoleTargets.Entry?, -- onde está o núcleo agora (destino das construções sugadas, BlackHoleTargets)
	Rain: RainFx.State?, -- chuva do Hurricane (Def.Fx == "Rain"), no lugar das zonas genéricas
	RainFailed: boolean?, -- RainFx deu erro: usa o visual antigo (Look)
}

local running: { Running } = {}
local lastY: { [number]: number } = {} -- altura do chão de cada jogador (para a explosão)
local tidalAim: { [number]: Vector3 } = {}
local acceptedEnd: { [number]: { [number]: number } } = {}
local function boundedEnd(def: any): boolean
	return def.Fx == "TidalWave"
		or def.Fx == "InfernoMini"
		or def.Fx == "ReefCoral"
		or def.Fx == "MagmaCracks"
		or def.Look == "Crosswind"
		or def.Look == "Dust"
		or def.Look == "Ashfall"
end
local magmaYaw: { [number]: number } = {} -- giro das rachaduras de lava do último Q de cada jogador
local folder: Folder? = nil

local function container(): Folder
	if folder == nil or folder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "SkillFx"
		f.Parent = Workspace
		folder = f
	end
	return folder :: Folder
end

local function part(name: string, color: Color3, material: Enum.Material, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material
	p.Color = color
	p.Transparency = transparency
	p.Parent = container()
	return p
end

local function colorOf(def: any): Color3
	return Color3.fromRGB(def.Color[1], def.Color[2], def.Color[3])
end

local function newZone(def: any, radius: number, index: number): ZoneFx
	if def.Fx == "TidalWave" then
		local wave = TidalWaveFx.new(container())
		if wave then
			return {
				Column = nil,
				Model = nil,
				ScalePerRadius = 0,
				Disc = nil,
				Debris = {},
				Look = nil,
				Aura = nil,
				Wave = wave,
			}
		end
	end
	if def.Fx == "BlackHole" then
		local hole = BlackHoleFx.new(container(), radius)
		if hole then
			return {
				Column = nil,
				Model = nil,
				ScalePerRadius = 0,
				Disc = nil,
				Debris = {},
				Look = nil,
				Aura = nil,
				Hole = hole,
			}
		end
	end
	if def.Fx == "ReefCoral" then
		local mesh = CoralMeshFx.new(container())
		return {
			Column = nil,
			Model = nil,
			ScalePerRadius = 0,
			Disc = nil,
			Debris = {},
			Look = nil,
			Aura = nil,
			Coral = if mesh then nil else ReefCoralFx.new(container()),
			CoralMesh = mesh,
		}
	end
	if def.Fx == "MagmaCracks" then
		local cracks = MagmaCrackFx.new(container(), MagmaCrackFx.lowQuality())
		if cracks then
			return {
				Column = nil,
				Model = nil,
				ScalePerRadius = 0,
				Disc = nil,
				Debris = {},
				Look = nil,
				Aura = nil,
				Magma = cracks,
			}
		end
	end
	if def.Look then
		local look = SkillLooks.new(def.Look, container())
		if look then
			return { Column = nil, Model = nil, ScalePerRadius = 0, Disc = nil, Debris = {}, Look = look, Aura = nil }
		end
	end
	local color = colorOf(def)
	local visual = def.VisualModel
	local model = VisualModels.clone(if visual.Zones then visual.Zones[index] else visual.Name)
	if model then
		VisualModels.fitWidth(model, radius * 2)
	end
	local column = nil
	local disc = part("Disc", color, Enum.Material.Neon, 0.7)
	disc.Shape = Enum.PartType.Cylinder
	local debris = {}
	if def.Fx == "TwinCyclones" then
		-- os gêmeos são desenhados por TwinCyclonesFx (mini tornados); aqui só o disco de alcance
		if model then
			model:Destroy()
		end
		return { Column = nil, Model = nil, ScalePerRadius = 0, Disc = disc, Debris = debris }
	end
	if model == nil then
		local hole = def.Name == "Black Hole"
		column = part("Column", if hole then Color3.fromRGB(20, 5, 35) else color, Enum.Material.ForceField, 0.1)
		column.Shape = if hole then Enum.PartType.Ball else Enum.PartType.Cylinder
		for _ = 1, DEBRIS_PER_ZONE do
			local block = part("Debris", Color3.fromRGB(150, 140, 130), Enum.Material.Concrete, 0)
			block.Size = Vector3.new(1.5, 1.2, 1.5) * (0.7 + math.random() * 0.8)
			table.insert(debris, block)
		end
	end
	return {
		Column = column,
		Model = model,
		ScalePerRadius = if model then model:GetScale() / radius else 0,
		Disc = disc,
		Debris = debris,
		Look = nil,
		Aura = SkillLooks.aura(container(), color),
	}
end

local function destroyZone(z: ZoneFx)
	if z.Wave then
		TidalWaveFx.destroy(z.Wave)
		return
	end
	if z.Hole then
		BlackHoleFx.destroy(z.Hole)
		return
	end
	if z.CoralMesh then
		CoralMeshFx.destroy(z.CoralMesh)
		return
	end
	if z.Magma then
		MagmaCrackFx.release(z.Magma) -- fica um instante (erupção) e some com fade
		return
	end
	if z.Coral then
		ReefCoralFx.destroy(z.Coral)
		return
	end
	if z.Look then
		z.Look.Destroy()
		return
	end
	if z.Model then
		z.Model:Destroy()
	elseif z.Column then
		z.Column:Destroy()
	end
	if z.Aura then
		z.Aura:Destroy()
	end
	if z.Disc then
		z.Disc:Destroy()
	end
	for _, d in z.Debris do
		d:Destroy()
	end
end

local function fade(p: BasePart, seconds: number, size: Vector3?)
	local goal: { [string]: any } = { Transparency = 1 }
	if size then
		goal.Size = size
	end
	local tween = TweenService:Create(p, TweenInfo.new(seconds), goal)
	tween.Completed:Once(function()
		p:Destroy()
	end)
	tween:Play()
end

local function phase(name: string, center: Vector3, width: number, seconds: number): boolean
	local model = VisualModels.clone(name)
	if not model then
		return false
	end
	VisualModels.fitWidth(model, width)
	model:PivotTo(CFrame.new(center))
	model.Parent = container()
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			fade(p, seconds)
		end
	end
	game:GetService("Debris"):AddItem(model, seconds)
	return true
end

-- quanto a forma atual do tornado do jogador é maior que a primeira: o visual da skill acompanha
local function formScale(userId: number): number
	local player = Players:GetPlayerByUserId(userId)
	local level = player and player:GetAttribute("TornadoLevel")
	if type(level) ~= "number" then
		return 1
	end
	local forms = TornadoConfig.Forms
	return forms[Tornado.form(TornadoConfig, level)].Height / forms[1].Height
end

local function casterPosition(r: Running): (number, number)
	local player = Players:GetPlayerByUserId(r.UserId)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position.X, root.Position.Z
	end
	return r.OX, r.OZ
end

local function step()
	local now = Workspace:GetServerTimeNow()
	local spin = os.clock() * 3
	for i = #running, 1, -1 do
		local r = running[i]
		local t = now - r.Start
		local duration = Skills.duration(r.Def)
		if t >= duration then
			for _, z in r.Zones do
				if z.Wave then
					local finish =
						Skills.zones(Skills.drawn(r.Def), duration, r.OX, r.OZ, r.OX, r.OZ, r.DX, r.DZ, r.Radius)[1]
					local at = Vector3.new(finish.X, r.OY - TornadoConfig.RootToGround, finish.Z)
					TidalWaveFx.finish(z.Wave, at, r.DX, r.DZ, finish.R, duration)
				else
					destroyZone(z)
				end
			end
			local entry = r.HoleEntry
			if entry then
				-- fim: o núcleo sumiu, a sucção acaba na hora (get devolve nil) e a explosão fecha a skill
				BlackHoleTargets.finish(entry)
				BlackHoleFx.explode(container(), entry.Pos, r.Radius)
				BlackHoleTargets.sweep()
			end
			if r.Suction then
				r.Suction.Folder:Destroy()
			end
			if r.Twin then
				TwinCyclonesFx.destroy(r.Twin)
			end
			if r.Rain then
				RainFx.destroy(r.Rain)
			end
			if r.Inferno then
				InfernoMiniFx.destroy(r.Inferno)
			end
			table.remove(running, i)
			continue
		end
		local cx, cz = casterPosition(r)
		local zones = Skills.zones(Skills.drawn(r.Def), math.max(t, 0), cx, cz, r.OX, r.OZ, r.DX, r.DZ, r.Radius)
		local ground = r.OY - TornadoConfig.RootToGround
		if r.Def.Fx == "VortexSlam" then
			local zone = zones[1]
			local suction = r.Suction or VortexSlamFx.newSuction(container())
			r.Suction = suction
			VortexSlamFx.updateSuction(suction, Vector3.new(zone.X, ground, zone.Z), zone.R, math.max(t, 0), duration)
			continue
		end
		if r.Def.Fx == "InfernoMini" and not r.InfernoFailed and zones[1] then
			local mini = r.Inferno or InfernoMiniFx.new(container(), r.Radius)
			if mini then
				r.Inferno = mini
				InfernoMiniFx.update(mini, Vector3.new(zones[1].X, ground, zones[1].Z), math.max(t, 0), container())
				continue -- sem as zonas genéricas e sem o rastro antigo (Trail do VisualModel)
			end
			r.InfernoFailed = true
		end
		if r.Def.Fx == "Rain" and not r.RainFailed and zones[1] then
			local ok = pcall(function()
				local rain = r.Rain or RainFx.new(container(), zones[1].R)
				r.Rain = rain
				RainFx.update(rain, Vector3.new(zones[1].X, ground, zones[1].Z), zones[1].R, math.max(t, 0), duration)
			end)
			if ok then
				continue -- sem as zonas genéricas: só a nuvem e a chuva
			end
			r.RainFailed = true
			if r.Rain then
				RainFx.destroy(r.Rain)
				r.Rain = nil
			end
		end
		local twin = r.Def.Fx == "TwinCyclones"
		local detach = if twin then TwinCyclonesFx.detach(math.max(t, 0)) else 1
		for k, zone in zones do
			local fx = r.Zones[k]
			if fx == nil then
				fx = newZone(r.Def, zone.R, k)
				r.Zones[k] = fx
			end
			local center = Vector3.new(zone.X, ground, zone.Z)
			if twin then
				-- os gêmeos saem de dentro do tornado até a órbita
				center = Vector3.new(cx + (zone.X - cx) * detach, ground, cz + (zone.Z - cz) * detach)
			end
			if fx.Wave then
				TidalWaveFx.update(fx.Wave, center, r.DX, r.DZ, zone.R, math.max(t, 0), duration)
				continue
			end
			if fx.Hole then
				local entry = r.HoleEntry
				local pos, coreR = BlackHoleFx.update(
					fx.Hole,
					center,
					zone.R,
					math.max(t, 0),
					duration,
					if entry then entry.InFlight else 0
				)
				if entry then
					BlackHoleTargets.update(entry, pos, coreR)
				else
					r.HoleEntry = BlackHoleTargets.register(r.UserId, r.Start, r.Start + duration, pos, coreR)
				end
				continue
			end
			if fx.CoralMesh then
				CoralMeshFx.update(fx.CoralMesh, center, zone.R, math.max(t, 0), duration, r.DX, r.DZ)
				continue
			end
			if fx.Coral then
				ReefCoralFx.update(fx.Coral, center, zone.R, math.max(t, 0), r.DX, r.DZ, duration)
				continue
			end
			if fx.Magma then
				MagmaCrackFx.update(fx.Magma, center, zone.R, math.max(t, 0), MagmaCracks.yaw(r.DX, r.DZ))
				continue
			end
			if fx.Look then
				local root = Players:GetPlayerByUserId(r.UserId)
					and Players:GetPlayerByUserId(r.UserId).Character
					and Players:GetPlayerByUserId(r.UserId).Character:FindFirstChild("HumanoidRootPart")
				local v = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity else Vector3.zero
				SkillLooks.Run = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 30, 0, 1) -- só vale no 1º frame da skill
				SkillLooks.Scale = formScale(r.UserId)
				local aim = Vector3.new(r.DX, 0, r.DZ)
				SkillLooks.Aim = if aim.Magnitude > 0.01 then aim.Unit else nil
				local pinch = if r.Def.Look == "Crosswind" then Vector3.new(cx, ground, cz) else nil
				fx.Look.Update(center, zone.R, math.max(t, 0), k, math.clamp(t / duration, 0, 1), pinch)
				continue
			end
			local model, column = fx.Model, fx.Column
			if model then
				if r.Def.Grow then
					model:ScaleTo(fx.ScalePerRadius * zone.R)
				end
				local yaw = -math.atan2(r.DZ, r.DX) + math.max(t, 0) * r.Def.VisualModel.Spin
				model:PivotTo(CFrame.new(center) * CFrame.Angles(0, yaw, 0))
				if model.Parent == nil then
					model.Parent = container()
				end
			elseif column then
				if column.Shape == Enum.PartType.Ball then
					column.Size = Vector3.one * zone.R * 1.2
					column.CFrame = CFrame.new(center + Vector3.new(0, zone.R * 0.8, 0))
				else
					local height = zone.R * 1.6
					column.Size = Vector3.new(height, zone.R * 1.4, zone.R * 1.4)
					column.CFrame = CFrame.new(center + Vector3.new(0, height / 2, 0))
						* CFrame.Angles(0, spin, math.rad(90))
				end
			end
			if fx.Aura then
				fx.Aura.Size = Vector3.new(zone.R * 1.6, 0.5, zone.R * 1.6)
				fx.Aura.Position = center + Vector3.new(0, zone.R * 0.4, 0)
			end
			local disc = fx.Disc :: BasePart
			disc.Size = Vector3.new(0.3, zone.R * 2, zone.R * 2)
			disc.CFrame = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, spin, math.rad(90))
			-- blocos "arrastados": giram em volta subindo e descendo
			for j, block in fx.Debris do
				local a = spin * 1.5 + j * (math.pi * 2 / #fx.Debris)
				local d = zone.R * (0.4 + 0.3 * math.sin(spin + j))
				local h = zone.R * (0.3 + 0.5 * (0.5 + 0.5 * math.sin(spin * 2 + j * 1.3)))
				block.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * d, h, math.sin(a) * d))
					* CFrame.Angles(a, a * 0.7, 0)
			end
		end
		if twin then
			local extra = r.Twin or TwinCyclonesFx.new(container(), r.Radius)
			r.Twin = extra
			TwinCyclonesFx.update(extra, zones, Vector3.new(cx, ground, cz), ground, math.max(t, 0), duration)
		end
		if r.Def.Trail and not r.Def.TrailHidden and now >= r.NextTrail then
			r.NextTrail = now + 0.4
			local zone = zones[1]
			if
				phase(r.Def.VisualModel.Trail, Vector3.new(zone.X, ground, zone.Z), zone.R * 1.4, r.Def.TrailSeconds)
			then
				continue
			end
			local fire = part("Fire", Color3.fromRGB(255, 110, 30), Enum.Material.Neon, 0.35)
			fire.Shape = Enum.PartType.Cylinder
			fire.Size = Vector3.new(0.4, zone.R * 1.4, zone.R * 1.4)
			fire.CFrame = CFrame.new(zone.X, ground + 0.25, zone.Z) * CFrame.Angles(0, 0, math.rad(90))
			fade(fire, r.Def.TrailSeconds)
		end
	end
end

-- Som só de skill perto da câmera (160 studs).
local function nearCamera(at: Vector3): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude < 160
end

local function onStart(
	index: any,
	userId: any,
	start: any,
	ox: any,
	oy: any,
	oz: any,
	dx: any,
	dz: any,
	radius: any,
	aimed: any
)
	if userId ~= Players.LocalPlayer.UserId and not Options.get().OtherFx then
		return
	end
	local def = if type(index) == "number" then SkillConfig[index] else nil
	for _, v in { userId, start, ox, oy, oz, dx, dz, radius } do
		if type(v) ~= "number" then
			return
		end
	end
	if def == nil then
		return
	end
	lastY[userId] = oy
	if def.Fx == "MagmaCracks" then
		magmaYaw[userId] = MagmaCracks.yaw(dx, dz) -- a erupção do fim põe os jatos nos veios das rachaduras
	end
	if def.NoDebris then
		-- o que cair na zona (ou no estouro final) some sem destroços; vale mesmo se o desenho da skill for cortado abaixo
		local used = if aimed == true then Skills.aimed(def) else def
		local zone = Skills.zones(used, 0, ox, oz, ox, oz, dx, dz, radius)[1]
		local reach = math.max(zone.R, if def.Burst then def.Burst.Size * radius else 0)
		NoDebrisZones.add(zone.X, zone.Z, reach, zone.R, Skills.duration(def) + 1.5)
	end
	-- teto de efeitos de skill ao mesmo tempo por nível de gráfico (MaxOwn: meus; MaxOthers: dos outros).
	-- Só o desenho: o dano é do servidor.
	local own = userId == Players.LocalPlayer.UserId
	local active = 0
	for _, r in running do
		if (r.UserId == Players.LocalPlayer.UserId) == own then
			active += 1
		end
	end
	local tier = QualityTier.current()
	if active >= (if own then tier.MaxOwn else tier.MaxOthers) then
		return
	end
	if boundedEnd(def) then
		local ends = acceptedEnd[userId] or {}
		ends[index] = os.clock() + Skills.duration(def) + 2
		acceptedEnd[userId] = ends
	end
	if def.Fx == "TidalWave" then
		tidalAim[userId] = Vector3.new(dx, 0, dz)
	end
	if nearCamera(Vector3.new(ox, oy, oz)) then
		Feedback.play("SkillCast", { NoNumber = true })
	end
	if def.Fx == "Lightning" then -- só o aviso; o raio cai no SkillEndFx, junto com o dano
		local used = if aimed == true then Skills.aimed(def) else def
		local zone = Skills.zones(used, 0, ox, oz, ox, oz, dx, dz, radius)[1]
		local at = Vector3.new(zone.X, oy - TornadoConfig.RootToGround, zone.Z)
		LightningFx.warn(container(), at, def.Burst.Size * radius, def.Duration)
		return
	end
	table.insert(running, {
		Def = if aimed == true then Skills.aimed(def) else def,
		UserId = userId,
		Start = start,
		OX = ox,
		OY = oy,
		OZ = oz,
		DX = dx,
		DZ = dz,
		Radius = radius,
		Zones = {},
		NextTrail = 0,
	})
end

local function onEnd(userId: any, x: any, z: any, radius: any, mult: any, index: any, originY: any)
	if userId ~= Players.LocalPlayer.UserId and not Options.get().OtherFx then
		return
	end
	if type(userId) ~= "number" or type(x) ~= "number" or type(z) ~= "number" or type(radius) ~= "number" then
		return
	end
	local strength = if type(mult) == "number" then math.clamp(mult, 1, 4) else 1
	local ground = (originY or lastY[userId] or 0) - TornadoConfig.RootToGround
	local def = SkillConfig[index]
	if def and boundedEnd(def) then
		local ends = acceptedEnd[userId]
		local expiry = ends and ends[index]
		if ends then
			ends[index] = nil
		end
		if not expiry or os.clock() > expiry then
			return -- o inicio foi descartado pelo teto (ou nao chegou), sem impacto orfao
		end
	end
	if def and def.SpeedBoost then -- correndo, o ponto do servidor fica para trás, em cima da câmera: explode onde o tornado está
		local owner = Players:GetPlayerByUserId(userId)
		local root = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			x, z = root.Position.X, root.Position.Z
		end
	end
	if def and (def.NoEndFx or def.Look == "Maelstrom" or def.Look == "Fang") then
		return -- a skill só some: sem explosão, som nem tremida no fim
	end
	if def and def.Fx == "Lightning" then
		local at = Vector3.new(x, ground, z)
		LightningFx.strike(container(), at, radius)
		local camera = workspace.CurrentCamera
		local k = if camera
			then MagmaCracks.falloff((camera.CFrame.Position - at).Magnitude, LightningFxConfig.ShakeRange)
			else 0
		if k > 0.05 then
			Feedback.play("Thunder", {
				NoNumber = true,
				Strength = if GuiService.ReducedMotionEnabled then 0 else k,
				Volume = math.max(k, 0.3),
			})
		end
		return
	end
	if def and def.Fx == "VortexSlam" then
		VortexSlamFx.slam(container(), Vector3.new(x, ground, z), radius)
		if nearCamera(Vector3.new(x, ground, z)) then
			Feedback.play("VortexSlam", { NoNumber = true })
		end
		return
	end
	if def and def.Fx == "BlackHole" then
		-- saída própria: a explosão (BlackHoleFx.explode, no fim do step) já tem clarão, som e tremida. Sem blocos
		-- arremessados nem clarão duplicado (SkillLooks.burst "Hole" fica só para quem não tem a malha). Dano é do servidor.
		return
	end
	if def and def.Fx == "TwinCyclones" then
		return -- sem explosão azul no fim: os mini tornados só somem (o dano da explosão continua no servidor)
	end
	if def and def.Fx == "InfernoMini" then
		local at = Vector3.new(x, ground, z)
		if nearCamera(at) then
			Feedback.play("SkillBurst", { NoNumber = true, Pitch = 1 / strength ^ 0.3, Strength = 0 })
		end
		InfernoMiniFx.impact(container(), at, radius * formScale(userId))
		return
	end
	if def and def.Fx == "MagmaCracks" then
		local low = MagmaCrackFx.lowQuality()
		if MagmaCrackFx.available(low) then
			-- erupção das rachaduras JUNTO com a explosão grande "Magma" de antes (bola laranja, anel, lascas, poeira);
			-- a tremida fica só a da erupção (zera no movimento reduzido), sem somar a do burst
			local at = Vector3.new(x, ground, z)
			local camera = workspace.CurrentCamera
			local k = if camera
				then MagmaCracks.falloff((camera.CFrame.Position - at).Magnitude, MagmaCrackFxConfig.Erupt.ShakeRange)
				else 0
			if k > 0.05 then
				Feedback.play("MagmaErupt", {
					NoNumber = true,
					Strength = if GuiService.ReducedMotionEnabled then 0 else k,
					Volume = math.max(k, 0.3),
				})
			end
			local zoneR = MagmaCracks.zoneRadius(radius, def.Size, def.Burst and def.Burst.Size)
			MagmaCrackFx.erupt(container(), at, zoneR, magmaYaw[userId] or 0, low)

			return
		end
	end
	SkillLooks.Scale = formScale(userId)
	local at = Vector3.new(x, ground, z)
	if def and def.Fx == "TidalWave" then
		if nearCamera(at) then
			local camera = workspace.CurrentCamera
			local distance = if camera then (camera.CFrame.Position - at).Magnitude else 160
			local weight = math.clamp(1 - distance / 160, 0, 1)
			Feedback.play("SkillBurst", {
				NoNumber = true,
				Pitch = 1 / strength ^ 0.3,
				Strength = if GuiService.ReducedMotionEnabled then 0 else 3 * weight,
			})
		end
		TidalWaveFx.splash(container(), at, radius, tidalAim[userId])
		tidalAim[userId] = nil
		return
	end
	if nearCamera(at) then
		Feedback.play("SkillBurst", { NoNumber = true, Pitch = 1 / strength ^ 0.3 })
	end
	if def and def.Fx == "ReefCoral" then
		ReefCoralFx.impact(container(), at, radius)
		return
	elseif def and def.Look == "Crosswind" then
		local angle = Skills.duration(def) * (def.Spin or 0)
		CrosswindFx.impact(container(), at, radius, Vector3.new(math.cos(angle), 0, math.sin(angle)))
		return
	end
	if def and def.Look and SkillLooks.burst(def.Look, at, radius, strength) then
		return
	end
	if
		def
		and def.VisualModel.Impact
		and phase(def.VisualModel.Impact, Vector3.new(x, ground, z), radius * 2, 0.35 + 0.1 * strength)
	then
		return
	end
	local ball = part("Burst", Color3.fromRGB(255, 255, 255), Enum.Material.ForceField, 0)
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * radius * 0.3
	ball.Position = Vector3.new(x, ground + radius * 0.3, z)
	fade(ball, 0.35 + 0.1 * strength, Vector3.one * radius * 2)
end

function SkillFx.init()
	task.spawn(SkillLooks.preload)
	Remotes.unreliable(Remotes.Names.Unreliable.SkillFx).OnClientEvent:Connect(onStart)
	Remotes.unreliable(Remotes.Names.Unreliable.SkillEndFx).OnClientEvent:Connect(onEnd)
	RunService.RenderStepped:Connect(step)
	Players.PlayerRemoving:Connect(function(player)
		lastY[player.UserId] = nil
		tidalAim[player.UserId] = nil
		acceptedEnd[player.UserId] = nil
		magmaYaw[player.UserId] = nil
	end)
end

return SkillFx
