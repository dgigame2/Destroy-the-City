--!strict
-- Chão dos tornados em peças (um por forma, números em Config/GroundFxConfig, caminhos em Logic/GroundFx).
--   Área de contato: blocos e cunhas baixos, translúcidos e irregulares em volta da ponta, com buracos onde o piso aparece.
--     Ficam parados em relação ao tornado (acompanham o jogador e o relevo); parado, não custam nada por quadro.
--   Rajadas: riscos curtos que surgem na área, atravessam em curva no sentido do giro e somem.
--   Material subindo: tufos que saem do chão perto da ponta e entram na primeira volta do funil.
-- Tudo fica numa pasta presa à raiz do tornado (some junto com ela) e é destruído quando a forma muda.

local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GroundFxConfig = require(Shared.Config.GroundFxConfig)
local GroundMath = require(Shared.Logic.GroundFx)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)

local GroundFx = {}

local common = GroundFxConfig.Common
local GOLDEN = 2.399963229728653

type PatchPart = { Part: BasePart, Local: CFrame }
type Streak = {
	Parts: { BasePart },
	Path: GroundMath.Path,
	Offset: number,
	Period: number,
	Cycle: number,
	Lobe: Vector3,
}
type Puff = { Part: BasePart, Offset: number, Cycle: number, Spin: number, Lobe: Vector3 }
export type Fx = {
	Folder: Folder,
	Cfg: GroundFxConfig.Form,
	Def: SpinModelConfig.Model,
	Height: number, -- altura do modelo em studs
	Patches: { PatchPart },
	Streaks: { Streak },
	Puffs: { Puff },
	Radius: number, -- raio de contato em studs
	Unit: number,
	Clock: number,
	Ground: CFrame,
	Placed: CFrame?,
	Frame: number,
	Shown: boolean,
	Own: boolean,
	Params: RaycastParams,
	Character: Instance?,
	Rise: { R1: number, Y: number },
}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function newPart(parent: Instance, kind: string, material: string, color: Color3, size: Vector3): BasePart
	local p = Instance.new(if kind == "Wedge" then "WedgePart" else "Part")
	if kind == "Ball" then
		(p :: Part).Shape = Enum.PartType.Ball
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = (Enum.Material :: any)[material] or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.Transparency = 1
	p.Parent = parent
	return p
end

local function clear(fx: Fx)
	fx.Folder:ClearAllChildren()
	fx.Patches, fx.Streaks, fx.Puffs = {}, {}, {}
	fx.Placed = nil
end

function GroundFx.new(root: BasePart, key: string, def: SpinModelConfig.Model, own: boolean): Fx?
	local cfg = GroundFxConfig.Forms[key]
	if cfg == nil then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "GroundFx"
	folder.Parent = root
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	pcall(function()
		params.CollisionGroup = "Tornado" -- só o chão: construções e destroços o tornado atravessa
	end)
	return {
		Folder = folder,
		Cfg = cfg,
		Def = def,
		Height = 0,
		Patches = {},
		Streaks = {},
		Puffs = {},
		Radius = 4,
		Unit = 1,
		Clock = 0,
		Ground = root.CFrame,
		Placed = nil,
		Frame = 0,
		Shown = true,
		Own = own,
		Params = params,
		Character = nil,
		Rise = { R1 = 0.4, Y = 1 },
	}
end

-- unit: studs por unidade do modelo. quality: multiplicador de partículas (aparelho, dono e tornado dos outros).
-- Qualidade baixa tira primeiro rajadas e tufos; a área de contato só encolhe até MinPatchShare.
function GroundFx.resize(fx: Fx, unit: number, quality: number)
	clear(fx)
	local cfg, def = fx.Cfg, fx.Def
	fx.Unit = unit
	fx.Height = def.Height * unit
	local lobes = cfg.Lobes
	local radius = if lobes and cfg.LobeRadius
		then cfg.LobeRadius * unit
		else GroundMath.contactRadius(def.Profile, unit, common.ProfileAt, cfg.Scale)
	local function lobeAt(i: number): Vector3
		local l = if lobes then lobes[(i - 1) % #lobes + 1] else nil
		return if l then Vector3.new(l[1] * unit, 0, l[2] * unit) else Vector3.zero
	end
	fx.Radius = radius
	local share = math.clamp(quality, common.MinPatchShare, 1)
	local rise = common.RiseTo * cfg.Rise.Height
	fx.Rise = {
		R1 = if lobes then 0.4 else GroundMath.contactRadius(def.Profile, unit, rise, 1.15) / radius,
		Y = rise * def.Height * unit / radius,
	}
	local color = rgb(cfg.Patch.Color)
	local thick = common.Thickness
	local patches = GroundMath.layout({
		Count = math.ceil(cfg.Patch.Count * share),
		Holes = cfg.Patch.Holes,
		BiasX = cfg.Patch.Bias[1],
		BiasZ = cfg.Patch.Bias[2],
	}, cfg.Seed)
	for i, p in patches do
		local w = radius * p.Size * 2
		local d = w * p.Aspect
		local shade = 0.9 + 0.2 * ((i * 0.37) % 1)
		local part = newPart(
			fx.Folder,
			if p.Wedge then "Wedge" else "Block",
			cfg.Patch.Material,
			Color3.new(color.R * shade, color.G * shade, color.B * shade),
			if p.Wedge then Vector3.new(thick, w, d) else Vector3.new(w, thick, d)
		)
		part.Transparency = cfg.Patch.Transparency
		local y = thick / 2 + (i % 5) * 0.012 -- alturas diferentes: sem as peças brigarem no mesmo plano
		local at = CFrame.new(lobeAt(i) + Vector3.new(p.X * radius, y, p.Z * radius)) * CFrame.Angles(0, p.Yaw, 0)
		table.insert(fx.Patches, { Part = part, Local = if p.Wedge then at * CFrame.Angles(0, 0, math.pi / 2) else at })
	end

	local streaks = math.floor(cfg.Streak.Count * quality + 0.5)
	local scolor = rgb(cfg.Streak.Color)
	for i = 1, streaks do
		local parts = {}
		for k = 1, common.StreakSegments do
			local len = radius * 0.2
			local p = newPart(
				fx.Folder,
				"Block",
				if cfg.Streak.Glow then "Neon" else "SmoothPlastic",
				scolor,
				Vector3.new(radius * cfg.Streak.Width * (1.2 - 0.6 * k / common.StreakSegments), thick, len)
			)
			parts[k] = p
		end
		local period = cfg.Streak.Seconds * 1.7
		table.insert(fx.Streaks, {
			Parts = parts,
			Path = { A0 = i * GOLDEN, Sweep = 1.4 + 0.3 * (i % 2), R0 = 0.95 - 0.1 * (i % 3), R1 = 0.38 },
			Offset = (i - 1) / math.max(streaks, 1) * period,
			Period = period,
			Cycle = -1,
			Lobe = lobeAt(i),
		})
	end

	local puffs = math.floor(cfg.Rise.Count * quality + 0.5)
	local pcolor = rgb(cfg.Rise.Color)
	for i = 1, puffs do
		local size = math.max(radius * cfg.Rise.Size * 1.6, 0.2)
		local part = newPart(
			fx.Folder,
			if cfg.Rise.Shape == "Drop" then "Ball" else "Block",
			cfg.Rise.Material,
			pcolor,
			Vector3.new(size, size, size)
		)
		table.insert(fx.Puffs, {
			Part = part,
			Offset = (i - 1) / math.max(puffs, 1) * cfg.Rise.Seconds,
			Cycle = -1,
			Spin = i * 1.3,
			Lobe = lobeAt(i),
		})
	end
end

-- Chão sob o tornado: raio para baixo (um por quadro no seu, a cada OthersEvery nos dos outros).
local function surface(fx: Fx, base: CFrame, character: Instance?)
	if fx.Character ~= character then
		fx.Character = character
		local skip: { Instance } = {}
		local root = fx.Folder.Parent
		for _, i in { root and root.Parent, character } do
			if i then
				table.insert(skip, i)
			end
		end
		fx.Params.FilterDescendantsInstances = skip
	end
	local origin = base.Position + Vector3.new(0, common.RayUp, 0)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -(common.RayUp + common.RayDown), 0), fx.Params)
	if hit == nil then
		fx.Ground = base
		return
	end
	local up = hit.Normal
	local look = Vector3.zAxis - up * up.Z
	if look.Magnitude < 1e-3 then
		look = Vector3.xAxis
	end
	fx.Ground = CFrame.lookAt(hit.Position + up * 0.03, hit.Position + look, up)
end

local function hide(fx: Fx)
	for _, s in fx.Streaks do
		for _, p in s.Parts do
			p.Transparency = 1
		end
	end
	for _, p in fx.Puffs do
		p.Part.Transparency = 1
	end
end

-- base: pé do tornado (sem giro). mx, mz: velocidade / velocidade de andar. hidden: câmera dentro do tornado.
function GroundFx.update(
	fx: Fx,
	base: CFrame,
	dt: number,
	mx: number,
	mz: number,
	hidden: boolean,
	character: Instance?
)
	fx.Frame += 1
	local camera = Workspace.CurrentCamera
	local far = camera ~= nil and (camera.CFrame.Position - base.Position).Magnitude > common.MaxDistance + fx.Unit * 10
	-- longe da câmera nada aparece: nem raio no chão nem mover as manchas
	if far and not fx.Shown then
		return
	end
	if fx.Own or fx.Frame % common.OthersEvery == 0 then
		surface(fx, base, character)
	end
	-- área parada: só muda de lugar se o chão se mexeu
	local placed = fx.Placed
	if
		placed == nil
		or (placed.Position - fx.Ground.Position).Magnitude > 0.005
		or placed.UpVector:Dot(fx.Ground.UpVector) < 0.9999
	then
		local parts, frames = {}, {}
		for i, p in fx.Patches do
			parts[i], frames[i] = p.Part, fx.Ground * p.Local
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		fx.Placed = fx.Ground
	end

	local show = not hidden and not far
	if not show then
		if fx.Shown then
			fx.Shown = false
			hide(fx)
		end
		return
	end
	fx.Shown = true

	local moving = math.min(math.sqrt(mx * mx + mz * mz), 1)
	fx.Clock += dt * (1 + 0.6 * moving)
	local cfg, radius, ground, thick = fx.Cfg, fx.Radius, fx.Ground, common.Thickness
	local scfg = cfg.Streak
	local frames: { CFrame } = {}
	local parts: { BasePart } = {}
	for _, s in fx.Streaks do
		local clock = fx.Clock + s.Offset
		local cycle = math.floor(clock / s.Period)
		if cycle ~= s.Cycle then
			s.Cycle = cycle
			s.Path = { A0 = s.Path.A0 + GOLDEN, Sweep = s.Path.Sweep, R0 = s.Path.R0, R1 = s.Path.R1 }
		end
		local t = (clock % s.Period) / scfg.Seconds
		local count = #s.Parts
		for k, part in s.Parts do
			local tt = t - (k - 1) * 0.045
			if tt <= 0 or tt >= 1 then
				part.Transparency = 1
				continue
			end
			local x, z, alpha, lift = GroundMath.streak(s.Path, tt)
			local x2, z2 = GroundMath.streak(s.Path, math.min(tt + 0.02, 1))
			local pos = s.Lobe + Vector3.new(x * radius, thick + 0.04 + lift * radius * 0.12, z * radius)
			local dir = Vector3.new(x2 * radius + s.Lobe.X - pos.X, 0, z2 * radius + s.Lobe.Z - pos.Z)
			if dir.Magnitude < 1e-4 then
				dir = Vector3.zAxis
			end
			if scfg.Broken and (k + math.floor(fx.Clock * 5)) % 2 == 1 then
				alpha *= 0.1
			end
			part.Transparency = 1 - alpha * 0.85 * (1 - 0.5 * (k - 1) / count)
			table.insert(parts, part)
			table.insert(frames, ground * CFrame.lookAt(pos, pos + dir))
		end
	end

	local rcfg = cfg.Rise
	local bias = Vector2.new(cfg.Patch.Bias[1], cfg.Patch.Bias[2])
	for _, p in fx.Puffs do
		local clock = fx.Clock + p.Offset
		local cycle = math.floor(clock / rcfg.Seconds)
		p.Cycle = cycle
		local t = (clock % rcfg.Seconds) / rcfg.Seconds
		local a0 = cycle * GOLDEN + p.Spin
		if rcfg.Side == "Opposite" and bias.Magnitude > 0.01 then
			a0 = math.atan2(bias.Y, -bias.X) + math.sin(cycle * 1.7 + p.Spin) * 0.7
		end
		local x, y, z, scale, alpha =
			GroundMath.rise({ A0 = a0, Turn = 1.8, R0 = 0.7, R1 = fx.Rise.R1, Height = fx.Rise.Y }, t)
		p.Part.Transparency = 1 - alpha * 0.85
		table.insert(parts, p.Part)
		local spin = CFrame.Angles(t * 3 + p.Spin, t * 2, t * 4)
		table.insert(
			frames,
			ground * CFrame.new(p.Lobe + Vector3.new(x * radius, y * radius + thick, z * radius)) * spin
		)
		p.Part.Size = Vector3.one * math.max(radius * rcfg.Size * 1.6, 0.2) * scale
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function GroundFx.destroy(fx: Fx)
	fx.Folder:Destroy()
end

return GroundFx
