--!strict
-- Efeitos grandes dos Objetos, copiados das animações do Blender (assets/blender/ObjectFx/animacoes/cenas.py).
-- Só aparência: o servidor dá o dano nos tempos de ObjectFxConfig.Strikes. As medidas daqui são as do Blender
-- (x = frente, y = para longe do tornado, z = para cima); `stage` converte para studs.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.ObjectFxConfig)
local DragonMotion = require(Shared.Config.DragonMotion)
local Rigs = require(Shared.Config.ObjectFxRigs)
local PvpConfig = require(Shared.Config.PvpConfig)
local Takes = require(Shared.Config.ObjectFxTakes)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local BoneClip = require(Shared.Logic.BoneClip)
local WindMotion = require(Shared.Logic.WindMotion)
local AreaFill = require(script.Parent.AreaFill)
local BlackHoleTargets = require(script.Parent.BlackHoleTargets)
local DragonPose = require(script.Parent.DragonPose)
local Kit = require(script.Parent.ObjectFxKit)
local SkillRangeOutline = require(script.Parent.SkillRangeOutline)

local ObjectFx = {}

type Context = Kit.Context

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local RUBBLE = { hex("ececf0"), hex("c45c3c"), hex("787c8a"), hex("96623a") }
local TANK = { hex("ce3e2c"), hex("e2e4ea"), hex("585c6a"), hex("f5aa28") }
local METAL = { hex("e2342c"), hex("f4f5fa"), hex("39404f"), hex("f0b23a") }
local ROCK = { hex("3a3140"), hex("5a4a55"), hex("ff7a1a"), hex("2b2130") }
local BOXES = { hex("e2543a"), hex("f0b23a"), hex("3f7be0"), hex("9b5ae0"), hex("37b56a") }
local SCRAP = { hex("f07a1c"), hex("9fb0d0"), hex("c3cfe6"), hex("8496bd"), hex("ffd23a") }
local WHITE, SAND, WATER = hex("ffffff"), hex("e6dccb"), hex("39c8ff")

-- ===== palco: do Blender para a cidade =====

type Stage = {
	C: Context,
	K: number, -- studs por unidade do Blender
	Floor: number,
	Dir: Vector3,
	Course: CFrame, -- giro que põe +X no caminho; +Z aponta para o lado do tornado
	Center: Vector3,
	Ground: { Vector3 }, -- pé de cada alvo
	High: { number }, -- altura de cada alvo, em unidades
	Hit: (number) -> number, -- segundo do golpe no alvo i
	Last: number, -- segundo do último golpe
	Home: Vector3, -- de onde o objeto sai (a órbita)
	Small: number, -- tamanho dele na órbita, em fração
}

local function stage(id: string, c: Context, targets: { Vector3 }, ahead: boolean?): Stage
	local unit = Config.Unit
	local k = math.clamp(c.Tornado * unit.PerRadius, unit.Min, unit.Max)
	local floor = c.From.Y - TornadoConfig.RootToGround
	local center = Vector3.zero
	local ground, high = {}, {}
	for _, target in targets do
		center += Vector3.new(target.X, floor, target.Z) / #targets
		table.insert(ground, Vector3.new(target.X, floor, target.Z))
		table.insert(high, math.max((target.Y - floor) / k, 2))
	end
	local line = Kit.flat(center - c.From)
	local dx, dz = WindMotion.crossDir(line.X, line.Z, if ahead then 0 else Config.Cross)
	local dir = Vector3.new(dx, 0, dz)
	local timing = Config.Strikes[id] or { Lead = 0, Gap = 0 } -- os que só dão Scrap não têm golpe
	return {
		C = c,
		K = k,
		Floor = floor,
		Dir = dir,
		Course = CFrame.fromMatrix(Vector3.zero, dir, Vector3.yAxis, dir:Cross(Vector3.yAxis)),
		Center = center,
		Ground = ground,
		High = high,
		Hit = function(i)
			return timing.Lead + (i - 1) * timing.Gap
		end,
		Last = timing.Lead + (#targets - 1) * timing.Gap,
		Home = if c.Home then c.Home().Position else c.From + Vector3.new(0, c.Tornado, 0),
		Small = c.Tornado * 0.45 / (Rigs[id].Unit * k),
	}
end

local function at(s: Stage, base: Vector3, x: number, y: number, z: number): Vector3
	return base + s.Course * (Vector3.new(x, z, -y) * s.K)
end

local function up(s: Stage, base: Vector3, z: number): Vector3
	return base + Vector3.new(0, z * s.K, 0)
end

-- guinada (graus) que aponta o nariz para `to`
local function yawTo(s: Stage, from: Vector3, to: Vector3): number
	local v = s.Course:VectorToObjectSpace(Kit.flat(to - from))
	return math.deg(math.atan2(-v.Z, v.X))
end

-- Boneco seguindo uma curva até `seconds`. each roda depois de posicionar.
local function perform(
	s: Stage,
	name: string,
	keys: { Kit.Key },
	each: ((number, Kit.Actor, Vector3, Vector3, Vector3) -> ())?
): Kit.Actor?
	local actor = Kit.actor(name, s.C.Folder, s.K)
	if not actor then
		return nil
	end
	local curve = Kit.curve(keys)
	local function step(age: number)
		local position, rotation, scale = curve(age)
		actor.Place(CFrame.new(position) * s.Course * Kit.turn(rotation), scale * s.K)
		if each then
			each(age, actor, position, rotation, scale)
		end
	end
	step(0)
	Kit.run(keys[#keys][1], step, actor.Destroy)
	return actor
end

local function away(s: Stage, seconds: number)
	if s.C.Away then
		s.C.Away(seconds)
	end
end

local function dust(s: Stage, position: Vector3, radius: number, count: number, size: number, color: Color3?)
	local r = radius * s.K
	Kit.puff(
		s.C.Folder,
		"Dust",
		CFrame.new(position + Vector3.new(0, size * s.K * 0.75, 0)),
		Vector3.new(r * 0.6, 0.1, r * 0.6),
		count,
		{
			Size = size * s.K * 1.7,
			Speed = NumberRange.new(r * 1.4, r * 2.2),
			Drag = 3,
			Rise = 4,
			Life = NumberRange.new(0.7, 1.1),
			Color = color or SAND,
			Out = true,
			Front = size * s.K,
		}
	)
end

local function sparks(s: Stage, position: Vector3, radius: number, count: number, color: Color3)
	local r = radius * s.K
	Kit.puff(s.C.Folder, "Spark", CFrame.new(position), Vector3.zero, count, {
		Size = r * 0.16,
		Speed = NumberRange.new(r * 1.6, r * 3),
		Drag = 3,
		Life = NumberRange.new(0.25, 0.5),
		Color = color,
		Spread = 100,
	})
end

local function star(s: Stage, position: Vector3, size: number, color: Color3?)
	Kit.puff(s.C.Folder, "Flash", CFrame.new(position), Vector3.zero, 1, {
		Size = size * s.K * 1.6,
		Life = NumberRange.new(0.12, 0.16),
		Color = color or hex("fff2a8"),
		Front = 2,
	})
end

-- Explosão completa: bola de fogo, pedaços, onda e poeira.
local function boom(
	s: Stage,
	position: Vector3,
	size: number,
	colors: { Color3 }?,
	grounded: boolean?,
	purple: boolean?
)
	Kit.explode(s.C.Folder, position, size * s.K, colors or RUBBLE, purple)
	if grounded ~= false then
		Kit.ring(
			s.C.Folder,
			position + Vector3.new(0, 0.4, 0),
			size * 2.3 * s.K,
			0.55,
			if purple then hex("b06bff") else hex("fff1c9")
		)
		dust(s, position, size * 1.9, 9, size * 0.3)
	end
end

-- Bolas de fogo em volta, uma depois da outra. Celular: só a metade.
local function pops(s: Stage, center: Vector3, list: { { number } }, purple: boolean?)
	local every = if Kit.quality() == "Low" then 2 else 1
	for i = 1, #list, every do
		local p = list[i]
		task.delay(p[5], function()
			Kit.pop(s.C.Folder, at(s, center, p[1], p[2], p[3]), p[4] * s.K, purple)
		end)
	end
end

local function cracks(s: Stage, position: Vector3, radius: number, color: Color3, glow: boolean?)
	local turn = CFrame.new(position + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, math.random() * 6, 0)
	Kit.shape(s.C.Folder, "M_DX_Racha", 2.6, color, glow == true, function(u)
		local r = radius * s.K * math.min(1, 0.15 + u * 12)
		return turn, Vector3.new(r, 1, r), if u < 0.7 then 0 else (u - 0.7) / 0.3
	end)
end

-- Círculo vermelho no chão até o golpe: cobre todos os alvos dele (no mínimo `least` unidades). Devolve o centro.
local function marker(s: Stage, least: number, seconds: number): Vector3
	local position = Vector3.new(s.C.At.X, s.Floor, s.C.At.Z)
	local far = 0
	for _, foot in s.Ground do
		far = math.max(far, (foot - position).Magnitude)
	end
	local r = math.min(math.max(far + 4 * s.K, least * s.K), s.C.Radius)
	-- mesmo desenho de área do PULL e das skills, em vermelho
	local color, look = hex("ff2a12"), PvpConfig.AreaLook
	local fill = AreaFill.new(s.C.Folder, color)
	local line = SkillRangeOutline.new(color, Kit.quality() == "Low")
	Kit.run(seconds, function(age: number)
		local shown = math.min(age / look.FadeIn, 1)
		AreaFill.update(fill, position, r, shown)
		SkillRangeOutline.update(line, position, r, shown, look.Bold)
	end, function()
		SkillRangeOutline.destroy(line)
		AreaFill.destroy(fill)
	end)
	return position
end

-- Água: jato para cima, coroa e ondas.
local function splash(s: Stage, position: Vector3, size: number, count: number)
	local r = size * s.K
	for i, color in { WATER, WHITE } do
		Kit.puff(s.C.Folder, "Dust", CFrame.new(position), Vector3.new(r * 0.4, 0.1, r * 0.4), math.ceil(count / 2), {
			Size = r * (if i == 1 then 0.75 else 0.5),
			Speed = NumberRange.new(r * 2, r * 3.8),
			Rise = -r * 5,
			Life = NumberRange.new(0.75, 1.1),
			Color = color,
			Spread = 28,
			Front = r * 0.6,
		})
	end
	Kit.ring(s.C.Folder, position + Vector3.new(0, 0.5, 0), r * 3, 0.7, hex("8fe6ff"))
	Kit.ring(s.C.Folder, position + Vector3.new(0, 0.7, 0), r * 2, 0.55, WHITE)
end

local PIECES = { "M_DX_Tabua", "M_DX_Viga", "M_DX_Porca", "M_DX_Chapa", "M_DX_Porca" }

-- Scrap jorra de `mouth`, faz um arco e é sugado pelo tornado.
local function cash(s: Stage, mouth: CFrame, count: number, size: number)
	local top = s.C.From + Vector3.new(0, s.C.Tornado * 1.5, 0)
	local total = Kit.amount(count)
	local a = mouth.Position
	local unit = math.max(s.K, s.C.Tornado * Config.Unit.PerRadius) -- na órbita o objeto é pequeno: o Scrap não pode sumir
	for i = 1, total do
		task.delay((i - 1) * 0.035, function()
			if s.C.Skill() then
				return
			end
			local out = (mouth.LookVector + Vector3.new(0, 0.75, 0)).Unit
			local side = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3.6
			local q = a + (out * (5 + math.random() * 3) + side) * unit
			local flat = Vector3.new(q.X - top.X, 0, q.Z - top.Z)
			local angle, far = math.atan2(flat.Z, flat.X), flat.Magnitude
			local wx, wy = math.random(-9, 9), math.random(-9, 9)
			local mesh = PIECES[(i - 1) % #PIECES + 1]
			local source = Kit.takePiece(mesh)
			if not source then
				return
			end
			local piece = source:GetAttribute("Unit") :: Vector3
			Kit.givePiece(mesh, source)
			local fit = size * unit / math.max(piece.X, piece.Y, piece.Z)
			Kit.shape(s.C.Folder, mesh, 1.25, SCRAP[(i - 1) % #SCRAP + 1], false, function(u)
				local position, scale
				if u < 0.42 then
					local k = u / 0.42
					position = a:Lerp(q, 1 - (1 - k) ^ 2.2) + Vector3.new(0, math.sin(k * math.pi) * unit, 0)
					scale = math.min(1, 0.35 + k * 2.4)
				else
					local k = (u - 0.42) / 0.58
					local turn, r = angle + k * k * 5, far * (1 - k) ^ 0.8 + s.C.Tornado * 0.1
					position =
						Vector3.new(top.X + math.cos(turn) * r, q.Y + (top.Y - q.Y) * k, top.Z + math.sin(turn) * r)
					scale = 1 - k * 0.6
				end
				return CFrame.new(position) * CFrame.Angles(wx * u, wy * u, 0),
					Vector3.one * fit * scale,
					if s.C.Skill() then 1 else 0
			end)
		end)
	end
	star(s, a, 3.2)
	sparks(s, a, 4, 7, hex("ffd84a"))
end

local EFFECTS: { [string]: (Context, { Vector3 }) -> () } = {
	-- mergulha por trás do tornado, passa rasante soltando uma bomba em cada alvo e sobe
	Plane = function(c, targets)
		local cfg, take, strike = Config.Plane, Takes.Plane, Config.Strikes.Plane
		local size = math.clamp(c.Tornado * cfg.Size, cfg.MinSize, cfg.MaxSize)
		local center, roof = Vector3.zero, -math.huge
		for _, target in targets do
			center += target / #targets
			roof = math.max(roof, target.Y)
		end
		-- atravessa a visão de lado: indo embora do jogador, o avião some atrás do tornado
		local dir = CFrame.Angles(0, cfg.Cross * (if math.random() < 0.5 then 1 else -1), 0) * Kit.flat(center - c.From)
		local reach = size * cfg.Run
		local first = Vector3.new(center.X, roof, center.Z) - dir * reach
		-- modelo de frente para +X: eixo X = direção do voo
		local course = CFrame.fromMatrix(Vector3.zero, dir, Vector3.yAxis, dir:Cross(Vector3.yAxis))
		local model = Kit.takeModel("Plane", c.Build)
		Kit.sized(model, size)
		local function place(age: number): CFrame
			local a, b, t = Kit.sample(take.Keys, age * take.Fps * cfg.Speed)
			local function v(i: number): number
				return a[i] + (b[i] - a[i]) * t
			end
			local position = first + dir * (v(1) * reach * 2) + Vector3.new(0, v(2) * size, 0)
			return CFrame.new(position)
				* course
				* CFrame.Angles(0, v(5), 0)
				* CFrame.Angles(0, 0, v(3))
				* CFrame.Angles(v(4), 0, 0)
		end
		model:PivotTo(place(0))
		model.Parent = c.Folder
		Kit.run((#take.Keys - 1) / (take.Fps * cfg.Speed), function(age)
			model:PivotTo(place(age))
		end, function()
			Kit.giveModel("Plane", model)
		end)
		for i, target in targets do
			local impact = strike.Lead + (i - 1) * strike.Gap
			task.delay(impact - cfg.Fall, function()
				local start = (place(impact - cfg.Fall) * CFrame.new(0, -size * 0.12, 0)).Position
				-- começa deitada na direção do voo e aponta o nariz para o alvo (nariz da malha = -Y)
				local level = course.Rotation * CFrame.Angles(0, 0, math.pi / 2)
				local bomb = Kit.takePiece("M_DX_Bomba")
				if bomb then
					bomb.Size = (bomb:GetAttribute("Unit") :: Vector3) * size * cfg.Bomb
					bomb.CFrame = CFrame.new(start) * level
					bomb.Parent = c.Folder
				end
				Kit.run(cfg.Fall, function(age)
					local a = age / cfg.Fall
					if bomb then
						local position = Vector3.new(
							start.X + (target.X - start.X) * a,
							start.Y + (target.Y - start.Y) * a * a,
							start.Z + (target.Z - start.Z) * a
						)
						bomb.CFrame = CFrame.new(position)
							* level:Lerp(course.Rotation, math.min(a * 1.4, 1))
							* CFrame.Angles(0, a * cfg.Spin, 0)
					end
				end, function()
					if bomb then
						Kit.givePiece("M_DX_Bomba", bomb)
					end
					Kit.explode(c.Folder, target, size * cfg.Blast, RUBBLE)
				end)
			end)
		end
	end,
	-- sai da órbita em chamas, um barril em cada alvo
	Barrel = function(c, targets)
		local cfg, strike = Config.Barrel, Config.Strikes.Barrel
		local size = math.max(c.Tornado * cfg.Size, cfg.MinSize)
		local home = if c.Home then c.Home().Position else c.From + Vector3.new(0, c.Tornado * 1.5, 0)
		if c.Away then
			c.Away(strike.Lead + (#targets - 1) * strike.Gap)
		end
		for i, target in targets do
			task.delay((i - 1) * strike.Gap, function()
				local dir = Kit.flat(target - home)
				local look = CFrame.fromMatrix(Vector3.zero, dir, Vector3.yAxis, dir:Cross(Vector3.yAxis))
				local model = Kit.takeModel("Barrel", c.Build)
				Kit.sized(model, size)
				local function frame(age: number): CFrame
					local a = math.min(age / strike.Lead, 1)
					local position = home:Lerp(target, a) + Vector3.new(0, math.sin(a * math.pi) * size * cfg.Arc, 0)
					return CFrame.new(position) * look * CFrame.Angles(0, 0, -a * math.pi * 4)
				end
				model:PivotTo(frame(0))
				model.Parent = c.Folder
				Kit.stream(c.Folder, "Fire", strike.Lead, 28, frame, {
					Size = size * cfg.Fire,
					Grow = 1.6,
					Life = NumberRange.new(0.3, 0.45),
					Front = size,
				})
				Kit.run(strike.Lead, function(age)
					model:PivotTo(frame(age))
				end, function()
					Kit.giveModel("Barrel", model)
					local blast = math.max(c.Tornado * cfg.Blast, cfg.MinBlast)
					Kit.explode(c.Folder, target, blast, TANK)
					local floor = c.From.Y - TornadoConfig.RootToGround
					Kit.ring(c.Folder, Vector3.new(target.X, floor + 0.4, target.Z), blast * 1.8, 0.5, hex("ffb03a"))
				end)
			end)
		end
	end,
	-- um tanque arremessado em cada alvo
	OilTank = function(c, targets)
		local cfg, strike = Config.Tank, Config.Strikes.OilTank
		local size = math.max(c.Tornado * cfg.Size, cfg.MinSize)
		for i, target in targets do
			task.delay((i - 1) * strike.Gap, function()
				local start = c.From + Vector3.new(0, c.Tornado * 1.5, 0)
				local dir = Kit.flat(target - start)
				local look = CFrame.fromMatrix(Vector3.zero, dir, Vector3.yAxis, dir:Cross(Vector3.yAxis))
				local model = Kit.takeModel("OilTank", c.Build)
				Kit.sized(model, size)
				model:PivotTo(CFrame.new(start) * look)
				model.Parent = c.Folder
				Kit.run(strike.Lead, function(age)
					local a = age / strike.Lead
					local position = start:Lerp(target, a) + Vector3.new(0, math.sin(a * math.pi) * size * cfg.Arc, 0)
					model:PivotTo(CFrame.new(position) * look * CFrame.Angles(0, 0, -a * math.pi * 2))
				end, function()
					Kit.giveModel("OilTank", model)
					Kit.explode(c.Folder, target, math.max(c.Tornado * cfg.Blast, cfg.MinBlast), TANK)
				end)
			end)
		end
	end,
	-- cofre cai em cada alvo, a porta abre e o Scrap jorra
	BankVault = function(c, targets)
		local s = stage("BankVault", c, targets)
		marker(s, 9, s.Hit(1))
		away(s, s.Last + 2.4)
		for i, foot in s.Ground do
			local hit = s.Hit(i)
			local half = Rigs.BankVault.Half * 1.7
			local yaw = -90 - 25 -- a porta fica virada para o jogador
			perform(s, "BankVault", {
				{ 0, s.Home, Vector3.zero, s.Small },
				{ hit - 0.4, up(s, foot, 30 + s.High[i]), Vector3.new(20, 30, yaw - 200), 1.7 },
				{ hit, up(s, foot, half), Vector3.new(0, 0, yaw), 1.7 },
				{ hit + 0.07, up(s, foot, half * 0.75), Vector3.new(0, 0, yaw), Vector3.new(2, 1.25, 2) },
				{ hit + 0.22, up(s, foot, half * 1.15), Vector3.new(0, 0, yaw), Vector3.new(1.6, 1.85, 1.6) },
				{ hit + 0.36, up(s, foot, half), Vector3.new(0, 0, yaw), 1.7 },
				{ hit + 1.7, up(s, foot, half), Vector3.new(0, 0, yaw), 1.7 },
				{ hit + 2, up(s, foot, half), Vector3.new(0, 0, yaw), 0.05 },
			}, function(age, actor)
				local open = math.clamp((age - hit - 0.35) / 0.16, 0, 1)
				actor.Pose.volante = CFrame.Angles(math.clamp((age - hit) / 0.35, 0, 1) * 6, 0, 0)
				actor.Pose.porta = CFrame.Angles(0, -math.rad(118) * open, 0)
			end)
			task.delay(hit, function()
				boom(s, foot, 7.5, { hex("ffb52e"), hex("8496bd"), hex("ececf0"), hex("5b6480") })
				cracks(s, foot, 12, hex("2b2f3d"))
			end)
			for burst = 0, 2 do
				task.delay(hit + 0.45 + burst * 0.4, function()
					local mouth = up(s, foot, half) + Kit.flat(c.From - foot) * 5 * s.K
					cash(s, CFrame.lookAt(mouth, mouth + Kit.flat(c.From - foot)), 6, 2.6)
				end)
			end
		end
	end,
	-- guindaste para em cima de cada alvo e solta um container que explode
	Crane = function(c, targets)
		local s = stage("Crane", c, targets)
		local tip = Rigs.Crane.Tip :: Vector3
		local keys: { Kit.Key } = { { 0, s.Home, Vector3.zero, s.Small } }
		for i, foot in s.Ground do
			local drop = s.Hit(i) - 0.48
			local base = at(s, foot, -tip.X, 0, s.High[i] + 5 - tip.Y)
			if i == 1 then
				table.insert(keys, { drop - 1, at(s, base, -6, 0, 4), Vector3.new(0, -10, 0), 0.8 })
			end
			table.insert(keys, { drop - 0.55, base, Vector3.new(0, 5, 0), 1 })
			table.insert(keys, { drop - 0.33, base, Vector3.new(0, -3, 0), 1 })
			table.insert(keys, { drop, base, Vector3.zero, 1 })
			table.insert(keys, { drop + 0.1, up(s, base, 0.9), Vector3.new(0, -2.5, 0), 1 })
		end
		local lastBase = keys[#keys][2]
		table.insert(keys, { s.Last + 0.45, at(s, lastBase, 4, 6, 4), Vector3.new(0, -8, 0), 0.9 })
		table.insert(keys, { s.Last + 1, s.Home, Vector3.new(0, -16, 30), s.Small })
		away(s, s.Last + 1)
		local curve = Kit.curve(keys)
		perform(s, "Crane", keys)
		for i, foot in s.Ground do
			local hit = s.Hit(i)
			local drop = hit - 0.48
			local from = math.max(0.15, drop - 1.1)
			local land = up(s, foot, s.High[i] * 0.7)
			local function hang(t: number): Vector3
				local position, rotation, scale = curve(t)
				return (CFrame.new(position) * s.Course * Kit.turn(rotation) * CFrame.new(
					(tip - Vector3.new(0, 2, 0)) * scale * s.K
				)).Position
			end
			local released = hang(drop)
			task.delay(from, function()
				Kit.shape(c.Folder, "M_DX_Carga", hit - from, BOXES[(i - 1) % #BOXES + 1], false, function(_, age)
					local t = from + age
					if t < drop then
						return CFrame.new(hang(t)) * s.Course * CFrame.Angles(0, 0, math.sin(t * 6) * 0.12),
							Vector3.one * s.K * 1.35 * math.min(age / 0.2 + 0.05, 1),
							0
					end
					local u = (t - drop) / 0.48
					return CFrame.new(released:Lerp(land, u) + Vector3.new(0, (released.Y - land.Y) * (u - u * u), 0))
						* s.Course
						* CFrame.Angles(u * 0.6, 0, -u * 0.9),
						Vector3.one * s.K * 1.35,
						0
				end)
			end)
			task.delay(hit, function()
				boom(s, foot, 9, BOXES)
				pops(s, foot, { { -5, -2, 3, 5, 0.12 }, { 5, -2, 4, 5.5, 0.2 } })
				Kit.ring(c.Folder, up(s, foot, 0.2), 26 * s.K, 0.7, hex("ffd98a"))
			end)
		end
	end,
	-- navio passa por cima balançando e larga containers
	CargoShip = function(c, targets)
		local s = stage("CargoShip", c, targets)
		local n = #targets
		local top = 0
		for _, h in s.High do
			top = math.max(top, h)
		end
		local first, last = at(s, s.Ground[1], -12, 0, top + 11), at(s, s.Ground[n], 9, 0, top + 11)
		local keys: { Kit.Key } = { { 0, s.Home, Vector3.zero, s.Small }, { 0.55, first, Vector3.new(-8, -8, 0), 0.9 } }
		for i, foot in s.Ground do
			table.insert(
				keys,
				{ s.Hit(i) - 0.8, at(s, foot, -2, 0, top + 11), Vector3.new(9 * (-1) ^ i, 4 * math.cos(i * 1.4), 0), 1 }
			)
		end
		table.insert(keys, { s.Last + 0.1, last, Vector3.new(-6, 0, 0), 1 })
		table.insert(keys, { s.Last + 0.6, at(s, last, 14, 6, 5), Vector3.new(-18, -14, 14), 0.9 })
		table.insert(keys, { s.Last + 1.1, s.Home, Vector3.new(-26, -20, 28), s.Small })
		away(s, s.Last + 1.1)
		local actor = perform(s, "CargoShip", keys)
		local curve = Kit.curve(keys)
		if actor then
			Kit.stream(c.Folder, "Dust", s.Last + 0.6, 14, function()
				return actor.Frame * CFrame.new(Vector3.new(-10.5, 6, 0) * actor.Scale)
			end, {
				Size = 3.2 * s.K,
				Life = NumberRange.new(0.6, 0.9),
				Color = hex("c9cddb"),
				Speed = NumberRange.new(4, 9),
				Rise = 10,
			})
		end
		local each = if Kit.quality() == "Low" then 1 else 3
		for i, foot in s.Ground do
			for b = 1, each do
				local final = b == each
				local hit = s.Hit(i) - (each - b) * 0.14
				local side = if final then 0 else (b - 1.5) * 7
				local land = at(s, foot, side, -2, if final then s.High[i] * 0.6 else 0.6)
				task.delay(hit - 0.8, function()
					local position, rotation = curve(hit - 0.8)
					local start = (CFrame.new(position) * s.Course * Kit.turn(rotation) * CFrame.new(
						Vector3.new(b * 4 - 6, 2.5, 0) * s.K
					)).Position
					local wx, wz = 3 + math.random() * 3, 3 + math.random() * 3
					star(s, start, 4)
					Kit.shape(c.Folder, "M_DX_Carga", 0.8, BOXES[(i + b) % #BOXES + 1], false, function(u)
						return CFrame.new(start:Lerp(land, u) + Vector3.new(0, 18 * s.K * u * (1 - u), 0))
							* s.Course
							* CFrame.Angles(wx * u, 0, wz * u),
							Vector3.one * s.K * math.min(0.5 + u * 2, 1.25),
							0
					end)
				end)
				task.delay(hit, function()
					if final then
						boom(s, foot, if i == n then 9 else 7, BOXES)
					else
						Kit.pop(c.Folder, land, 5 * s.K)
					end
				end)
			end
		end
	end,
	-- submarino para no ar e dispara um torpedo que atravessa os alvos em fila
	Submarine = function(c, targets)
		local s = stage("Submarine", c, targets, true)
		local n = #targets
		local fire = s.Hit(1) - 0.6
		local hover = at(s, s.Ground[1], -10, -11, 9.5) -- ao lado do tornado, para não tampar
		local yaw = yawTo(s, hover, s.Ground[1])
		away(s, s.Last + 0.9)
		local keys: { Kit.Key } = {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.4, at(s, hover, -2, 0, 1.5), Vector3.new(0, -12, yaw), 0.9 },
			{ 0.62, hover, Vector3.new(0, 3, yaw), 1 },
			{ fire, at(s, hover, -0.6, 0, 0.3), Vector3.new(0, -2, yaw), 1 },
			{ fire + 0.12, at(s, hover, -2.4, 0, 0.7), Vector3.new(0, -9, yaw), 1 },
			{ fire + 0.45, at(s, hover, -1, 0, 0.1), Vector3.new(0, 2, yaw), 1 },
			{ s.Last + 0.4, at(s, hover, -3, 0, 1.5), Vector3.zero, 0.9 },
			{ s.Last + 0.9, s.Home, Vector3.zero, s.Small },
		}
		perform(s, "Submarine", keys, function(age, actor)
			actor.Pose.helice = CFrame.Angles(age * 15, 0, 0)
		end)
		local tube = up(s, hover + Kit.flat(s.Ground[1] - hover) * 6 * s.K, -0.4)
		local path: { Kit.Key } = { { 0, tube, Vector3.zero, 1 } }
		for i, foot in s.Ground do
			table.insert(path, { s.Hit(i) - fire, up(s, foot, math.min(4.5, s.High[i] * 0.5)) })
		end
		task.delay(fire, function()
			star(s, tube, 6, hex("bff2ff"))
			Kit.ring(c.Folder, tube, 7 * s.K, 0.4, hex("bff2ff"))
			local torpedo = Kit.actor("Torpedo", c.Folder, s.K * 1.2)
			if not torpedo then
				return
			end
			local curve = Kit.curve(path)
			local seconds = path[#path][1]
			local function place(age: number)
				local a, b = curve(age), curve(math.min(age + 0.04, seconds))
				local dir = if (b - a).Magnitude > 0.05 then (b - a).Unit else torpedo.Frame.RightVector
				torpedo.Place(
					CFrame.lookAt(a, a + dir) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(age * 9, 0, 0)
				)
			end
			place(0)
			for i, color in { hex("c9f4ff"), WATER } do
				Kit.stream(c.Folder, "Dust", seconds, 45, function()
					return torpedo.Frame
				end, {
					Size = s.K * (if i == 1 then 1.9 else 1.2),
					Life = NumberRange.new(0.4, 0.6),
					Color = color,
					Speed = NumberRange.new(1, 5),
				})
			end
			Kit.run(seconds, place, torpedo.Destroy)
		end)
		for i, foot in s.Ground do
			task.delay(s.Hit(i), function()
				boom(s, foot, if i == n then 9 else 6.5)
				splash(s, foot, if i == n then 8.5 else 5.5, if i == n then 34 else 22)
			end)
		end
	end,
	-- trem cai nos trilhos, atravessa os alvos e explode no último
	Train = function(c, targets)
		local s = stage("Train", c, targets)
		local n, half = #targets, Rigs.Train.Half + 0.4
		local points = { at(s, s.Ground[1], -18, 0, 0) }
		for _, foot in s.Ground do
			table.insert(points, foot)
		end
		local keys: { Kit.Key } = { { 0, s.Home, Vector3.zero, s.Small } }
		local yaw = yawTo(s, points[1], points[2])
		table.insert(keys, { 0.3, at(s, points[1], -4, 0, 15), Vector3.new(0, -14, yaw), 0.8 })
		table.insert(keys, { 0.6, up(s, points[1], half), Vector3.new(0, 5, yaw), 1 })
		table.insert(keys, { 0.8, at(s, points[1], 1, 0, half), Vector3.new(0, -3, yaw), 1 })
		for i = 1, n do
			local nextYaw = if i < n then yawTo(s, points[i + 1], points[i + 2]) else yaw
			table.insert(keys, { s.Hit(i), up(s, points[i + 1], half), Vector3.new(0, 0, (yaw + nextYaw) / 2), 1 })
			yaw = nextYaw
		end
		away(s, s.Last + 0.6)
		-- trilhos amarelos e dormentes, que aparecem na frente do trem
		local sleepers = if Kit.quality() == "Low" then 4 else 8
		for i = 1, n do
			local a, b = points[i], points[i + 1]
			if i == n then
				b += Kit.flat(b - a) * 6 * s.K
			end
			local side = Kit.flat(b - a):Cross(Vector3.yAxis) * 1.6 * s.K
			local appear = 0.3 + (i - 1) * 0.12
			local seconds = s.Last + 0.5 - appear
			task.delay(appear, function()
				for _, k in { -1, 1 } do
					Kit.rod(c.Folder, seconds, hex("ffcf3a"), function(u)
						local lift = Vector3.new(0, 0.4 * s.K, 0)
						return a + side * k + lift,
							a:Lerp(b, math.min(u * 6 + 0.02, 1)) + side * k + lift,
							0.4 * s.K,
							math.max(0, (u - 0.9) * 10)
					end)
				end
				for j = 1, sleepers do
					local p = a:Lerp(b, j / sleepers) + Vector3.new(0, 0.2 * s.K, 0)
					Kit.rod(c.Folder, seconds, hex("8a5a34"), function(u)
						local w = math.min(u * 8, 1) * 1.6
						return p - side * w, p + side * w, 0.3 * s.K, 0
					end)
				end
			end)
		end
		local actor = perform(s, "Train", keys)
		task.delay(0.6, function()
			dust(s, points[1], 9, 12, 1.7)
			Kit.shake(points[1], 1)
		end)
		if actor then
			Kit.stream(c.Folder, "Dust", s.Last - 0.1, 26, function()
				return actor.Frame * CFrame.new(Vector3.new(6, 5, 0) * actor.Scale)
			end, { Size = 3 * s.K, Life = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(4, 9), Rise = 12 })
			Kit.stream(c.Folder, "Spark", s.Last - 0.1, 50, function()
				return actor.Frame * CFrame.new(Vector3.new(0, -4, 1.5) * actor.Scale)
			end, {
				Size = s.K * 0.8,
				Life = NumberRange.new(0.2, 0.4),
				Speed = NumberRange.new(20, 60),
				Color = hex("ffb52e"),
				Spread = 60,
			})
		end
		for i, foot in s.Ground do
			task.delay(s.Hit(i), function()
				if i < n then
					boom(s, foot, 7.5)
					return
				end
				boom(s, foot, 13, METAL)
				pops(s, foot, { { -7, -1, 0, 8, 0.1 }, { 6, 1, 4, 8.5, 0.17 }, { -1, -2, 9, 7.5, 0.29 } })
				Kit.ring(c.Folder, up(s, foot, 0.3), 42 * s.K, 0.9, hex("ffd98a"))
				Kit.ring(c.Folder, up(s, foot, 0.4), 30 * s.K, 0.8, WHITE)
				dust(s, foot, 19, 18, 3.4)
				Kit.shake(foot, 2.5)
			end)
		end
	end,
	-- arranha-céu despenca no meio dos alvos: mira, impacto, onda e rachaduras
	Skyscraper = function(c, targets)
		local s = stage("Skyscraper", c, targets)
		local hit, half = s.Hit(1), Rigs.Skyscraper.Half
		local foot = marker(s, 16, hit)
		away(s, hit + 2.9)
		perform(s, "Skyscraper", {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.35, at(s, foot, -14, 0, 55), Vector3.new(0, -30, 60), 0.5 },
			{ 0.6, up(s, foot, 80), Vector3.new(0, 0, 90), 0.9 },
			{ hit - 0.45, up(s, foot, 74), Vector3.new(0, 0, 90), 1 },
			{ hit, up(s, foot, half - 2), Vector3.new(0, 0, 90), Vector3.new(0.94, 1.08, 0.94) },
			{ hit + 0.07, up(s, foot, half - 4), Vector3.new(0, 0, 90), Vector3.new(1.22, 0.8, 1.22) },
			{ hit + 0.2, up(s, foot, half - 2.4), Vector3.new(0, 0, 90), Vector3.new(0.95, 1.06, 0.95) },
			{ hit + 0.34, up(s, foot, half - 3), Vector3.new(0, 0, 90), 1 },
			{ hit + 1, up(s, foot, half - 3), Vector3.new(0, 0, 90), 1 },
			{ hit + 1.3, up(s, foot, half - 3.4), Vector3.new(-1.5, -1, 91), 1 },
			{ hit + 2.2, up(s, foot, -half - 3), Vector3.new(2, 3, 94), 1 },
		})
		if Kit.quality() ~= "Low" then
			for i = 1, 8 do
				local x, y = math.random(-40, 40) / 10, math.random(-40, 40) / 10
				task.delay(hit - 0.42 + i * 0.02, function()
					Kit.rod(c.Folder, 0.3, WHITE, function(u)
						local p = at(s, foot, x, y, 78 - 60 * u * u)
						return p, up(s, p, 14), 0.14 * s.K, 0.3 + u * 0.5
					end)
				end)
			end
		end
		task.delay(hit, function()
			Kit.explode(c.Folder, foot, 12 * s.K, { hex("a39a92"), hex("7d756e"), hex("6c7286"), hex("c9cfdd") })
			for i, ring in { { 34, WHITE }, { 46, hex("ffe2a6") }, { 26, WHITE } } :: { any } do
				task.delay((i - 1) * 0.1, function()
					Kit.ring(c.Folder, up(s, foot, 0.2), ring[1] * s.K, 0.85, ring[2], 1.7)
				end)
			end
			dust(s, foot, 15, 18, 3.6)
			dust(s, foot, 27, 20, 3.2)
			cracks(s, foot, 24, hex("2b2f3d"))
			Kit.shake(foot, 3)
		end)
		for _, later in { 1.4, 1.65, 1.9 } do
			task.delay(hit + later, function()
				dust(s, foot, 9, 10, 2.6, hex("d9c4a0"))
			end)
		end
		for i, ground in s.Ground do
			task.delay(s.Hit(i), function()
				dust(s, ground, 7, 8, 2.4)
			end)
		end
	end,
	-- helicóptero para na frente de cada alvo e metralha até ele cair
	Helicopter = function(c, targets)
		local s = stage("Helicopter", c, targets)
		local keys: { Kit.Key } = { { 0, s.Home, Vector3.zero, s.Small } }
		for i, foot in s.Ground do
			local hover = at(s, foot, -12, -7, math.max(13, s.High[i] * 0.7 + 5))
			local yaw = yawTo(s, hover, foot)
			table.insert(keys, { s.Hit(i) - 0.85, hover, Vector3.new(0, 14, yaw), 1 })
			table.insert(keys, { s.Hit(i), at(s, hover, 2.5, 0, -0.8), Vector3.new(0, 16, yaw), 1 })
		end
		local off = keys[#keys][2]
		table.insert(keys, { s.Last + 0.45, at(s, off, 6, 3, 4), Vector3.new(-22, -8, 26), 0.95 })
		table.insert(keys, { s.Last + 1, s.Home, Vector3.new(-30, -14, 50), s.Small })
		away(s, s.Last + 1)
		local actor = perform(s, "Helicopter", keys, function(age, rig)
			rig.Pose.rotor = CFrame.Angles(0, age * 26, 0)
			rig.Pose.cauda = CFrame.Angles(0, 0, age * 33)
		end)
		if not actor then
			return
		end
		local rate = if Kit.quality() == "Low" then 8 else 15
		for i, foot in s.Ground do
			local from, shots = s.Hit(i) - 0.8, math.floor(0.75 * rate)
			for shot = 0, shots - 1 do
				task.delay(from + shot / rate, function()
					local a = (actor.Frame * CFrame.new(
						Vector3.new(5, -2.6, if shot % 2 == 0 then 1.5 else -1.5) * actor.Scale
					)).Position
					local e = at(s, foot, math.random(-16, 16) / 10, 0, s.High[i] * (0.3 + math.random() * 0.4))
					local d = e - a
					local dash = d.Unit * math.min(4.6 * s.K, d.Magnitude * 0.6)
					Kit.rod(c.Folder, 0.13, hex("ffd23a"), function(u)
						local p = a:Lerp(e - dash, u)
						return p, p + dash, 0.3 * s.K, 0
					end)
					star(s, a, 2.1)
					if shot % 2 == 0 then
						task.delay(0.12, function()
							sparks(s, e, 4, 4, hex("ffd84a"))
						end)
					end
				end)
			end
			task.delay(s.Hit(i), function()
				boom(s, foot, 8)
			end)
		end
	end,
	-- jato passa rasante e cada prédio explode quando ele encosta
	Jet = function(c, targets)
		local s = stage("Jet", c, targets)
		local n = #targets
		local yaw = yawTo(s, at(s, s.Ground[1], -10, 0, 0), s.Ground[1])
		local keys: { Kit.Key } = {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.4, at(s, s.Ground[1], -36, -10, 24), Vector3.new(-34, -14, 6), 0.9 },
			{ s.Hit(1) - 0.5, at(s, s.Ground[1], -16, -3, 11), Vector3.new(14, 14, yaw), 1 },
		}
		for i, foot in s.Ground do
			local heading = if i < n then yawTo(s, foot, s.Ground[i + 1]) else yaw
			table.insert(keys, { s.Hit(i), up(s, foot, 7), Vector3.new(6 * (-1) ^ i, 0, (yaw + heading) / 2), 1 })
			yaw = heading
		end
		local last = s.Ground[n]
		table.insert(keys, { s.Last + 0.45, at(s, last, 16, 1, 16), Vector3.new(30, -34, yaw), 0.95 })
		table.insert(keys, { s.Last + 0.95, at(s, last, 36, 10, 40), Vector3.new(70, -46, yaw), 0.4 })
		away(s, s.Last + 1)
		local actor = perform(s, "Jet", keys)
		if actor then
			Kit.stream(c.Folder, "Fire", s.Last + 0.8, 45, function()
				return actor.Frame * CFrame.new(Vector3.new(-5.6, 0.2, 0) * actor.Scale)
			end, { Size = 1.9 * s.K, Grow = 1.4, Life = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(1, 5) })
			-- riscos brancos nas pontas das asas
			local body = actor.Parts[1]
			for _, side in { -1, 1 } do
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Position = Vector3.new(1.5, 0, 5.4 * side) * s.K
				b.Position = a.Position + Vector3.new(0, 0.25 * s.K, 0)
				a.Parent, b.Parent = body, body
				local trail = Instance.new("Trail")
				trail.Attachment0, trail.Attachment1 = a, b
				trail.Lifetime = 0.45
				trail.FaceCamera = true
				trail.LightEmission = 0.6
				trail.Color = ColorSequence.new(hex("cdf4ff"))
				trail.Transparency = NumberSequence.new(0.2, 1)
				trail.Parent = body
				for _, item in { a, b, trail } :: { Instance } do
					Debris:AddItem(item, s.Last + 0.9)
				end
			end
		end
		for i, foot in s.Ground do
			task.delay(s.Hit(i), function()
				boom(s, foot, if i == n then 9 else 7)
				pops(s, foot, { { 4, -1, 5, 4.5, 0.13 } })
			end)
		end
	end,
	-- foguete para no ar e solta uma chuva de foguetinhos em arco
	Rocket = function(c, targets)
		local s = stage("Rocket", c, targets)
		local n = #targets
		local line = Kit.flat(s.Center - c.From)
		local base = Vector3.new(c.From.X, s.Floor, c.From.Z) + line * (c.Tornado + 7 * s.K)
		away(s, s.Last + 1.2)
		local actor = perform(s, "Rocket", {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.4, up(s, base, 15), Vector3.new(0, -8, 0), 0.95 },
			{ 0.7, up(s, base, 17), Vector3.new(0, 6, 0), 1 },
			{ s.Last - 0.5, up(s, base, 18), Vector3.new(0, 10, 0), 1 },
			{ s.Last - 0.2, up(s, base, 16.6), Vector3.new(0, -4, 0), Vector3.new(1.12, 0.84, 1.12) },
			{ s.Last + 0.4, up(s, base, 34), Vector3.new(0, 6, 0), Vector3.new(0.9, 1.12, 0.9) },
			{ s.Last + 1, up(s, base, 70), Vector3.new(0, 8, 0), 0.5 },
		})
		if not actor then
			return
		end
		Kit.stream(c.Folder, "Fire", s.Last + 0.9, 32, function()
			return actor.Frame * CFrame.new(Vector3.new(0, -7.8, 0) * actor.Scale) * CFrame.Angles(math.pi, 0, 0)
		end, {
			Size = 3.4 * s.K,
			Grow = 1.3,
			Life = NumberRange.new(0.3, 0.5),
			Speed = NumberRange.new(4 * s.K, 7 * s.K),
			Spread = 12,
		})
		local each = if Kit.quality() == "Low" then 1 else 3
		for i, foot in s.Ground do
			for b = 1, each do
				local index = (i - 1) * each + b
				local final = b == each
				local hit = s.Hit(i) - (each - b) * 0.1
				local flight = 0.95
				task.delay(math.max(hit - flight, 0.55), function()
					local side = if index % 2 == 0 then 1 else -1
					local a = (actor.Frame * CFrame.new(Vector3.new(1.2, index % 4, 2.2 * side) * actor.Scale)).Position
					local e = if final
						then up(s, foot, s.High[i] * 0.6)
						else at(s, foot, math.random(-4, 4), -2, s.High[i] * math.random() * 0.8)
					local c1 = at(s, a, math.random(-3, 5), 8 * side, math.random(9, 15))
					local c2 = at(s, e, math.random(-9, -3), math.random(-5, 1), math.random(10, 16))
					local function point(u: number): Vector3
						local v = 1 - u
						return a * v ^ 3 + c1 * 3 * u * v ^ 2 + c2 * 3 * u * u * v + e * u ^ 3
					end
					local seconds = math.min(flight, hit - 0.55)
					local place = CFrame.new(a)
					star(s, a, 3)
					Kit.shape(c.Folder, "M_DX_Foguetinho", seconds, WHITE, false, function(u)
						local v = u ^ 1.25
						local p, q = point(v), point(math.min(v + 0.03, 1))
						if (q - p).Magnitude > 0.05 then
							-- nariz da malha importada = -X
							place = CFrame.lookAt(p, q) * CFrame.Angles(0, -math.pi / 2, 0)
						end
						return place, Vector3.one * s.K * 1.5 * math.min(0.3 + u * 4, 1), 0
					end)
					Kit.stream(c.Folder, "Dust", seconds, 16, function()
						return place
					end, { Size = 1.3 * s.K, Life = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0, 3) })
					task.delay(seconds, function()
						if final then
							boom(s, foot, 7.5, METAL)
						else
							Kit.pop(c.Folder, e, 5 * s.K)
						end
					end)
				end)
			end
		end
		task.delay(s.Last + 0.25, function()
			Kit.ring(c.Folder, up(s, s.Ground[n], 0.3), 32 * s.K, 0.8, hex("ffd98a"))
		end)
	end,
	-- satélite carrega e varre os alvos com um laser contínuo
	Satellite = function(c, targets)
		local s = stage("Satellite", c, targets)
		local n = #targets
		local start, stop = s.Hit(1) - 0.45, s.Last + 0.4
		local path: { Kit.Key } = { { start, at(s, s.Ground[1], -9, 0, 0.2) } }
		for i, foot in s.Ground do
			table.insert(path, { s.Hit(i), up(s, foot, 0.2) })
		end
		table.insert(path, { stop, at(s, s.Ground[n], 7, 0, 0.2) })
		local spot = Kit.curve(path)
		local top = 0
		for _, h in s.High do
			top = math.max(top, h)
		end
		local high = math.max(30, top + 14)
		local keys: { Kit.Key } = {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.55, at(s, path[1][2], -2, -6, high), Vector3.new(0, 40, -40), 0.9 },
		}
		for i, key in path do
			local lean = if i == 1 then 0 else 2
			table.insert(keys, { key[1], at(s, key[2], -lean, -6, high), Vector3.new(0, 48, -40), 1 })
		end
		table.insert(keys, { stop + 0.35, at(s, path[#path][2], 6, 0, high + 5), Vector3.new(0, 20, 20), 0.8 })
		table.insert(keys, { stop + 0.85, s.Home, Vector3.new(0, 20, 50), s.Small })
		away(s, stop + 0.85)
		local actor = perform(s, "Satellite", keys)
		if not actor then
			return
		end
		local function mouth(): Vector3
			return actor.Frame.Position - Vector3.new(0, 3 * s.K, 0)
		end
		task.delay(0.6, function()
			Kit.rod(c.Folder, start - 0.6, hex("ff2020"), function(_, age)
				return mouth(), path[1][2], 0.12 * s.K, if math.floor(age * 20) % 2 == 0 then 0 else 0.6
			end)
			Kit.puff(
				c.Folder,
				"Flash",
				CFrame.new(mouth()),
				Vector3.zero,
				1,
				{ Size = 9 * s.K, Life = NumberRange.new(start - 0.6, start - 0.6), Color = hex("22c8ff"), Front = 3 }
			)
		end)
		task.delay(start, function()
			for i, layer in { { hex("0b7cff"), 3.2, 0.6 }, { hex("22c8ff"), 2, 0.3 }, { WHITE, 1, 0 } } :: { any } do
				Kit.rod(c.Folder, stop - start, layer[1], function(u, age)
					local grow = math.min(u * 14, 1) * math.min((1 - u) * 20, 1)
					local a = mouth()
					return a,
						spot(start + age),
						layer[2] * s.K * grow * (1 + 0.14 * math.sin(age * 70 + i)) + 0.05,
						layer[3]
				end)
			end
			local function ground(age: number): CFrame
				return CFrame.new((spot(start + age)))
			end
			Kit.stream(
				c.Folder,
				"Flash",
				stop - start,
				18,
				ground,
				{ Size = 13 * s.K, Life = NumberRange.new(0.1, 0.16), Color = hex("7fe0ff"), Front = 4 }
			)
			Kit.stream(c.Folder, "Spark", stop - start, 60, ground, {
				Size = 1.2 * s.K,
				Life = NumberRange.new(0.3, 0.5),
				Speed = NumberRange.new(8 * s.K, 18 * s.K),
				Drag = 2,
				Color = hex("9beaff"),
				Spread = 70,
			})
			Kit.stream(c.Folder, "Fire", stop - start, 22, ground, {
				Size = 2.6 * s.K,
				Grow = 1.4,
				Life = NumberRange.new(0.7, 1),
				Speed = NumberRange.new(4, 10),
				Rise = 8,
				Spread = 30,
			})
			-- risco queimado no chão
			local every = if Kit.quality() == "Low" then 0.12 else 0.06
			local t, before = 0, path[1][2]
			while t < stop - start do
				t += every
				local from, to = before, (spot(start + t))
				before = to
				task.delay(t, function()
					Kit.rod(c.Folder, 1.6, if math.random() < 0.4 then hex("ff7a1a") else hex("3a2a3a"), function(u)
						return from, to, 0.9 * s.K * (1 - u ^ 3), 0
					end)
				end)
			end
		end)
		for i, foot in s.Ground do
			task.delay(s.Hit(i), function()
				boom(s, foot, 7.5)
				Kit.ring(c.Folder, up(s, foot, 0.2), 18 * s.K, 0.6, hex("7fe0ff"))
			end)
		end
	end,
	-- mira no chão, meteoro com rastro de fogo, cratera com lava
	Meteor = function(c, targets)
		local s = stage("Meteor", c, targets)
		local hit = s.Hit(1)
		local foot = marker(s, 16, hit)
		local sky = at(s, foot, -47, 15, 78)
		away(s, hit + 0.5)
		local actor = Kit.actor("Meteor", c.Folder, s.K)
		if actor then
			local function place(age: number)
				local rise = 0.5
				local position, scale
				if age < rise then
					local u = age / rise
					position = s.Home:Lerp(sky, u * u)
					scale = s.Small + (1 - s.Small) * u
				else
					position = sky:Lerp(up(s, foot, 3), ((age - rise) / (hit - rise)) ^ 1.35)
					scale = 1
				end
				actor.Place(CFrame.new(position) * CFrame.Angles(age * 5, age * 7, 0), Vector3.one * s.K * scale)
			end
			place(0)
			Kit.run(hit, place, actor.Destroy)
			task.delay(0.5, function()
				Kit.stream(c.Folder, "Fire", hit - 0.5, 75, function()
					return actor.Frame.Rotation + actor.Frame.Position
				end, {
					Size = 9 * s.K,
					Grow = 1.2,
					Life = NumberRange.new(0.45, 0.7),
					Speed = NumberRange.new(2, 14),
				})
				Kit.stream(c.Folder, "Dust", hit - 0.5, 20, function()
					return CFrame.new(actor.Frame.Position)
				end, {
					Size = 7 * s.K,
					Life = NumberRange.new(0.8, 1.2),
					Color = hex("6a5b78"),
					Speed = NumberRange.new(2, 8),
				})
			end)
		end
		task.delay(hit, function()
			boom(s, foot, 15, ROCK)
			pops(s, foot, {
				{ -10, 1, 1, 8, 0.1 },
				{ 10, 1, 1, 8.5, 0.14 },
				{ -4, -1, 9, 8, 0.22 },
				{ 0, -6, 1, 8, 0.18 },
				{ 6, -1, 8, 7.5, 0.3 },
			})
			for i, ring in { { 44, WHITE }, { 34, hex("ffb347") }, { 52, hex("ffd98a") } } :: { any } do
				task.delay((i - 1) * 0.09, function()
					Kit.ring(c.Folder, up(s, foot, 0.2), ring[1] * s.K, 0.9, ring[2], 1.6)
				end)
			end
			cracks(s, foot, 24, hex("2b2130"))
			cracks(s, foot, 20, hex("ff6a12"), true)
			dust(s, foot, 26, 22, 3.6, hex("cdbba4"))
			Kit.shake(foot, 3.5)
			for i, layer in { { hex("2a1a24"), 8.5 }, { hex("ff5a10"), 6.4 } } :: { any } do
				local base = up(s, foot, 0.06 + i * 0.05)
				Kit.rod(c.Folder, 2.6, layer[1], function(u)
					local r = layer[2] * s.K * 2 * math.min(1, u * 14) * math.min(1, (1 - u) * 5)
					return base, base + Vector3.new(0, 0.3, 0), r, 0
				end)
			end
			Kit.puff(c.Folder, "Fire", CFrame.new(up(s, foot, 1)), Vector3.new(14, 0.1, 14) * s.K, 14, {
				Size = 3 * s.K,
				Grow = 1.3,
				Life = NumberRange.new(0.9, 1.6),
				Speed = NumberRange.new(3, 9),
				Rise = 6,
				Spread = 20,
			})
		end)
	end,
	-- buraco negro abre no meio, suga os prédios em espiral e explode roxo
	MiniBlackHole = function(c, targets)
		local s = stage("MiniBlackHole", c, targets)
		local foot = marker(s, 16, s.Hit(1))
		local open, close = 0.7, s.Last + 2.2
		local center = up(s, foot, 13)
		away(s, close + 0.3)
		perform(s, "MiniBlackHole", {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ open - 0.15, center, Vector3.new(14, 8, 220), 0.55 },
			{ open, center, Vector3.new(14, 8, 320), 1.35 },
			{ open + 0.18, center, Vector3.new(14, 8, 440), 1.12 },
			{ close - 0.45, center, Vector3.new(14, 8, 1600), 1.45 },
			{ close - 0.08, center, Vector3.new(14, 8, 2100), 1.6 },
			{ close + 0.06, center, Vector3.new(14, 8, 2300), 0.05 },
		})
		-- registra o centro: as construções que caírem agora entram nele em espiral (WreckPresenter)
		if c.Owner and c.Stamp then
			local entry = BlackHoleTargets.register(c.Owner, c.Stamp, c.Stamp + close, center, 4 * s.K)
			task.delay(close, function()
				BlackHoleTargets.finish(entry)
				task.delay(5, BlackHoleTargets.sweep)
			end)
		end
		local tilt = CFrame.new(center) * CFrame.Angles(0.28, 0, 0.14)
		task.delay(open - 0.05, function()
			local seconds = close - open + 0.05
			for _, disc in
				{
					{ "M_DX_Disco1", hex("c98bff"), 8.7, 0.1 },
					{ "M_DX_Disco2", hex("7a3cff"), 6.6, 0.15 },
					{ "M_DX_Disco3", hex("ff7ae6"), 5, 0.4 },
				} :: { any }
			do
				Kit.shape(c.Folder, disc[1], seconds, disc[2], true, function(u, age)
					local r = 16 * s.K * math.min(age * 3, 1) * math.min((1 - u) * seconds / 0.3, 1)
					return tilt * CFrame.Angles(0, age * disc[3], 0), Vector3.new(r, 4, r), disc[4]
				end)
			end
			Kit.stream(c.Folder, "Flash", seconds, 10, function()
				return CFrame.new(center)
			end, { Size = 15 * s.K, Life = NumberRange.new(0.2, 0.3), Color = hex("b06bff"), Front = -4 * s.K })
		end)
		-- entulho do chão indo embora em espiral
		local count = if Kit.quality() == "Low" then 10 else 26
		for i = 1, count do
			task.delay(open + i * (close - open - 0.9) / count, function()
				local angle, far = math.random() * 6.28, (14 + math.random() * 12) * s.K
				local spin, mesh = math.random(-8, 8), PIECES[i % #PIECES + 1]
				local size = s.K * (0.9 + math.random())
				Kit.shape(c.Folder, mesh, 0.9, RUBBLE[i % #RUBBLE + 1], false, function(u)
					local e = u ^ 1.7
					local r, a = far * (1 - e), angle + e * 5.2
					return CFrame.new(
						center.X + math.cos(a) * r,
						s.Floor + 1 + (center.Y - s.Floor) * e,
						center.Z + math.sin(a) * r
					) * CFrame.Angles(spin * u, spin * u, 0),
						Vector3.one * size * 0.8 * (1 - 0.85 * u ^ 3),
						0
				end)
			end)
		end
		for i = 0, 3 do
			task.delay(open + i * 0.5, function()
				Kit.shake(center, 0.5)
			end)
		end
		task.delay(close, function()
			star(s, center, 20, hex("f2d9ff"))
			boom(s, foot, 12, ROCK, true, true)
			pops(s, center, { { -8, -1, -6, 7, 0.1 }, { 9, -1, -5, 7.5, 0.14 } }, true)
			Kit.ring(c.Folder, up(s, foot, 0.3), 40 * s.K, 0.8, WHITE, 1.6)
			Kit.ring(c.Folder, up(s, foot, 0.4), 48 * s.K, 0.9, hex("6a2cf0"), 1.6)
			sparks(s, center, 26, 22, hex("d9a8ff"))
			Kit.shake(foot, 3)
		end)
	end,
	-- vaca pula em cima de cada alvo e pisa
	Cow = function(c, targets)
		local s = stage("Cow", c, targets)
		local n, half = #targets, Rigs.Cow.Half
		local keys: { Kit.Key } = { { 0, s.Home, Vector3.zero, s.Small } }
		local from = at(s, s.Ground[1], -16, 0, 0)
		table.insert(keys, { 0.25, up(s, from, half), Vector3.zero, 1 })
		table.insert(keys, { 0.4, up(s, from, half - 1.4), Vector3.new(0, 6, 0), Vector3.new(1.18, 0.68, 1.18) })
		local t, spin = 0.4, 0
		for i, foot in s.Ground do
			local hit = s.Hit(i)
			local top = math.max(24, s.High[i] + 14)
			local yaw = yawTo(s, from, foot)
			local turn = if i == n and n > 1 then -360 else 0
			table.insert(keys, {
				t + 0.1,
				up(s, from:Lerp(foot, 0.1), half + 6),
				Vector3.new(0, spin - 30, yaw),
				Vector3.new(0.85, 1.3, 0.85),
			})
			table.insert(keys, {
				(t + hit) / 2 + 0.05,
				up(s, from:Lerp(foot, 0.6), top),
				Vector3.new(0, spin + turn / 2 - 5, yaw),
				1.05,
			})
			spin += turn
			table.insert(
				keys,
				{ hit, up(s, foot, half + 0.4), Vector3.new(0, spin + 14, yaw), Vector3.new(0.88, 1.25, 0.88) }
			)
			table.insert(
				keys,
				{ hit + 0.07, up(s, foot, half - 1.6), Vector3.new(0, spin, yaw), Vector3.new(1.35, 0.6, 1.35) }
			)
			table.insert(
				keys,
				{ hit + 0.26, up(s, foot, half - 0.9), Vector3.new(0, spin, yaw), Vector3.new(1.12, 0.82, 1.12) }
			)
			from, t = foot, hit + 0.26
			task.delay(hit, function()
				local size = if i == n then 11 else 8.5
				boom(s, foot, size)
				pops(
					s,
					foot,
					{ { -size * 0.8, -1, 1.5, size * 0.55, 0.12 }, { size * 0.8, -1, 1.5, size * 0.55, 0.12 } }
				)
				Kit.ring(c.Folder, up(s, foot, 0.2), size * 3.4 * s.K, 0.7, WHITE, 1.5)
				dust(s, foot, size * 1.8, 12, 2.3)
				cracks(s, foot, size * 1.7, hex("2b2f3d"))
				Kit.shake(foot, if i == n then 2.5 else 1.5)
			end)
		end
		table.insert(keys, { t + 0.35, up(s, from, half), Vector3.new(0, spin, 0), 1 })
		table.insert(keys, { t + 0.6, up(s, from, half + 9), Vector3.new(0, spin, 0), 0.9 })
		table.insert(keys, { t + 0.95, s.Home, Vector3.new(0, spin, 0), s.Small })
		away(s, t + 0.95)
		perform(s, "Cow", keys)
	end,
	-- tubarão salta da água, morde o prédio de boca aberta, sacode e solta
	Shark = function(c, targets)
		local s = stage("Shark", c, targets)
		local n = #targets
		local dive = at(s, s.Ground[1], -18, -4, 0)
		local keys: { Kit.Key } = {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.3, up(s, dive, 5), Vector3.new(0, 30, 0), 0.9 },
			{ 0.45, up(s, dive, 3.4), Vector3.new(0, -38, 0), Vector3.new(0.92, 1.08, 1.08) },
		}
		task.delay(0.32, function()
			splash(s, dive, 3.6, 16)
		end)
		local t, from, bites = 0.45, dive, {}
		for i, foot in s.Ground do
			local k = 1.45 + math.min(i - 1, 2) * 0.12
			local release = s.Hit(i)
			local bite = release - 0.44
			local yaw = yawTo(s, from, foot)
			local nose = Kit.flat(foot - from) * -7 * k * s.K
			local high = math.clamp(s.High[i] * 0.5 + 2, 4, 14)
			local grip = up(s, foot + nose, high)
			table.insert(bites, bite)
			table.insert(keys, {
				t + (bite - t) * 0.25,
				up(s, from:Lerp(foot + nose, 0.15), 14),
				Vector3.new(0, -46, yaw),
				Vector3.new(k * 1.1, k * 0.95, k * 0.95),
			})
			table.insert(keys, {
				t + (bite - t) * 0.6,
				up(s, from:Lerp(foot + nose, 0.6), math.max(20, high + 9)),
				Vector3.new(0, 0, yaw),
				k,
			})
			table.insert(keys, { bite - 0.07, up(s, grip, 1.6), Vector3.new(0, 26, yaw), Vector3.new(k * 1.06, k, k) })
			table.insert(keys, { bite + 0.06, grip, Vector3.new(0, 14, yaw), Vector3.new(k * 0.9, k * 1.06, k * 1.06) })
			for shake = 0, 4 do
				local side = (-1) ^ shake
				table.insert(keys, { bite + 0.13 + shake * 0.06, grip, Vector3.new(15 * side, 10, yaw + 11 * side), k })
			end
			table.insert(keys, { release, up(s, grip, 0.6), Vector3.new(0, -10, yaw), k })
			from, t = foot + nose, release
			task.delay(bite, function()
				local jaws = up(s, foot, high)
				star(s, jaws, 5, WHITE)
				sparks(s, jaws, 10, 10, WHITE)
				Kit.shake(foot, 1)
			end)
			task.delay(release, function()
				boom(s, foot, if i == n then 9 else 6.5)
				splash(s, foot, if i == n then 8.5 else 6.5, if i == n then 34 else 22)
			end)
		end
		local out = at(s, from, 12, -3, 0)
		table.insert(keys, { t + 0.4, up(s, out, 18), Vector3.new(0, -14, 0), 1.5 })
		table.insert(keys, { t + 0.95, s.Home, Vector3.new(0, 30, 0), s.Small })
		away(s, t + 0.95)
		local phase, before = 0, 0
		perform(s, "Shark", keys, function(age, actor)
			-- nada do focinho à cauda e abre a boca no mergulho (assets/blender/ObjectFx/animacoes/rig_shark.py)
			local open = 0
			for _, bite in bites do
				local rise = math.clamp((age - bite + 0.62) / 0.36, 0, 1)
				open = math.max(
					open,
					rise * rise * (3 - 2 * rise) * (1 - math.clamp((age - bite + 0.03) / 0.08, 0, 1)),
					0.42
						* math.clamp((age - bite - 0.03) / 0.04, 0, 1)
						* (1 - math.clamp((age - bite - 0.42) / 0.1, 0, 1))
				)
			end
			phase += (age - before) * 8.4
			before = age
			local function bend(name: string, x: number, y: number, z: number)
				local bone = actor.Bones[name]
				if bone then
					bone.Transform = CFrame.Angles(0, 0, math.rad(z))
						* CFrame.Angles(0, math.rad(y), 0)
						* CFrame.Angles(math.rad(x), 0, 0)
				end
			end
			bend("Body", 0, 0, 3.7 * math.sin(phase))
			bend("Head", 0, -17 * open, -8.7 * math.sin(phase + 0.5))
			bend("Jaw", 0, 44 * open, 0)
			bend("Tail1", 0, 0, 16 * math.sin(phase - 0.9))
			bend("Tail2", 0, 0, 27 * math.sin(phase - 1.9))
			bend("FinL", 11 * math.sin(phase * 0.8) + 16 * open, 0, 0)
			bend("FinR", -11 * math.sin(phase * 0.8) - 16 * open, 0, 0)
		end)
	end,
	-- dragão puxa o ar e varre os alvos com um jato de fogo
	BabyDragon = function(c, targets)
		local s = stage("BabyDragon", c, targets)
		local n = #targets
		local start, stop = s.Hit(1) - 0.65, s.Last + 0.35
		local first = at(s, s.Ground[1], -15, -8, 16)
		local last = at(s, s.Ground[n], -12, -8, 15)
		local aimPath: { Kit.Key } = { { start, at(s, s.Ground[1], -5, 0, 2.5) } }
		for i, foot in s.Ground do
			table.insert(aimPath, { s.Hit(i), up(s, foot, math.min(4, s.High[i] * 0.4)) })
		end
		table.insert(aimPath, { stop, at(s, s.Ground[n], 3, 0, 2.5) })
		local aim = Kit.curve(aimPath)
		local yaw = yawTo(s, first, s.Ground[1])
		local bones: { Bone }? = nil
		away(s, stop + 0.85)
		local actor = perform(s, "BabyDragon", {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.35, first, Vector3.new(0, -4, yaw), 1 },
			{ start - 0.22, up(s, first, 0.5), Vector3.new(0, -8, yaw), 1.06 },
			{ start - 0.06, up(s, first, 0.2), Vector3.new(0, -8, yaw), 1.1 },
			{ start + 0.05, at(s, first, 1.5, 0, -1.4), Vector3.new(0, 14, yaw), 1.06 },
			{ s.Hit(1), at(s, first, 3, 0, -1), Vector3.new(4, 14, yaw), 1.05 },
			{ stop, at(s, last, 0, 0, 0), Vector3.new(0, 10, yawTo(s, last, s.Ground[n])), 1.05 },
			{ stop + 0.35, at(s, last, 0, 0, 3), Vector3.new(0, -8, yaw), 1 },
			{ stop + 0.85, s.Home, Vector3.zero, s.Small },
		}, function(age, rig)
			-- voa até lá, puxa o ar, sopra de boca aberta e volta voando (Config/DragonMotion)
			bones = bones or DragonPose.bones(rig.Parts[1])
			if bones then
				local from = start - DragonMotion.Breath.Fire
				local breath = math.clamp((age - from + 0.12) / 0.14, 0, 1) * math.clamp((stop + 0.5 - age) / 0.2, 0, 1)
				DragonPose.apply(
					bones,
					rig.Scale.X,
					os.clock(),
					breath,
					BoneClip.breath(DragonMotion.Breath, start, stop, age)
				)
			end
		end)
		if not actor then
			return
		end
		local function jet(age: number): CFrame
			local head = actor.Bones.Head
			local m = if head
				then (head.TransformedWorldCFrame * CFrame.new(
					Vector3.new(table.unpack(DragonMotion.Mouth)) * actor.Scale
				)).Position
				else (actor.Frame * CFrame.new(Vector3.new(6.2, 0.6, 0) * actor.Scale)).Position
			return CFrame.lookAt(m, (aim(start + age))) * CFrame.Angles(-math.pi / 2, 0, 0) -- partículas saem para +Y
		end
		task.delay(start, function()
			local far = (jet(0).Position - aimPath[2][2]).Magnitude
			-- miolo claro e rápido, corpo laranja, ponta com fumaça
			for _, layer in { { 45, 2.2, 1.6, 0.4, 3 }, { 65, 3.8, 2.2, 0.55, 7 }, { 35, 5, 2.1, 0.72, 11 } } :: { any } do
				Kit.stream(c.Folder, "Fire", stop - start, layer[1], jet, {
					Size = layer[2] * s.K,
					Grow = layer[3],
					Life = NumberRange.new(layer[4] * 0.9, layer[4] * 1.1),
					Speed = NumberRange.new(far / layer[4] * 1.05, far / layer[4] * 1.25),
					Spread = layer[5],
				})
			end
			Kit.stream(c.Folder, "Fire", stop - start, 24, function(age)
				return CFrame.new(
					(aim(start + math.max(age - 0.2, 0)))
						+ Vector3.new(math.random(-3, 3), -1.5, math.random(-3, 3)) * s.K
				)
			end, {
				Size = 4 * s.K,
				Grow = 1.4,
				Life = NumberRange.new(0.8, 1.2),
				Speed = NumberRange.new(4, 12),
				Rise = 10,
				Spread = 25,
			})
			Kit.stream(c.Folder, "Spark", stop - start, 30, function(age)
				return CFrame.new((aim(start + age)))
			end, {
				Size = s.K,
				Life = NumberRange.new(0.4, 0.6),
				Speed = NumberRange.new(6 * s.K, 14 * s.K),
				Drag = 2,
				Color = hex("ff9a2a"),
				Spread = 70,
			})
		end)
		for i, foot in s.Ground do
			task.delay(s.Hit(i), function()
				boom(s, foot, if i == n then 8.5 else 6.5)
				Kit.puff(c.Folder, "Fire", CFrame.new(up(s, foot, 0.6)), Vector3.new(16, 0.1, 16) * s.K, 14, {
					Size = 3 * s.K,
					Grow = 1.3,
					Life = NumberRange.new(0.9, 1.7),
					Speed = NumberRange.new(3, 9),
					Rise = 6,
					Spread = 20,
				})
			end)
		end
	end,
}

-- Objetos que só dão Scrap: ninguém leva dano, então não têm alvos.
local SOLO: { [string]: (Context, Vector3) -> () } = {
	-- cai ao lado do prédio que acabou de ruir, bate a caçamba, gira e desenterra Scrap
	Excavator = function(c, place)
		local s = stage("Excavator", c, { place + Vector3.new(0, 1, 0) })
		local foot, h = s.Ground[1], Rigs.Excavator.Half - 0.3
		local spot = at(s, foot, -10.6, -2, h)
		away(s, 4.4)
		local actor = perform(s, "Excavator", {
			{ 0, s.Home, Vector3.zero, s.Small },
			{ 0.3, at(s, spot, -6, -2, 14), Vector3.new(0, -22, -8), 0.85 },
			{ 0.6, up(s, spot, 0.2), Vector3.new(0, 6, 0), 1 },
			{ 0.68, up(s, spot, -0.5), Vector3.zero, Vector3.new(1.12, 0.82, 1.12) },
			{ 0.8, spot, Vector3.zero, 1 },
			{ 1.25, at(s, spot, 0.8, 0, 0), Vector3.new(0, -5, 0), 1 },
			{ 1.42, at(s, spot, 2.6, 0, 0), Vector3.new(0, 5, 0), 1 },
			{ 1.7, at(s, spot, 3.9, 0, 0), Vector3.zero, 1 },
			{ 4, at(s, spot, 5, 0, 0), Vector3.zero, 1 },
			{ 4.4, s.Home, Vector3.new(0, -20, 40), s.Small },
		})
		if not actor then
			return
		end
		local joints: { [string]: { { number } } } = {
			lanca = {
				{ 0, 0 },
				{ 0.55, -14 },
				{ 0.7, 8 },
				{ 0.95, -22 },
				{ 1.25, -34 },
				{ 1.4, 30 },
				{ 1.65, 24 },
				{ 2, 6 },
				{ 2.7, 6 },
				{ 2.95, -28 },
				{ 3.12, 34 },
				{ 3.4, 26 },
				{ 3.62, -30 },
				{ 4.4, -34 },
			},
			braco = {
				{ 0, 0 },
				{ 0.95, -30 },
				{ 1.25, -42 },
				{ 1.4, 6 },
				{ 2, -34 },
				{ 2.7, -34 },
				{ 2.95, -30 },
				{ 3.12, 4 },
				{ 3.4, 26 },
				{ 3.62, -26 },
				{ 4.4, -20 },
			},
			pa = {
				{ 0, 0 },
				{ 1.25, -30 },
				{ 1.4, 20 },
				{ 2, -10 },
				{ 2.95, -28 },
				{ 3.12, 10 },
				{ 3.4, 60 },
				{ 3.62, -40 },
				{ 4.4, -20 },
			},
			giro = { { 0, 0 }, { 1.75, 0 }, { 2, 55 }, { 2.2, -20 }, { 2.7, -378 }, { 2.95, -360 }, { 4.4, -360 } },
		}
		for name, list in joints do
			local keys: { Kit.Key } = {}
			for _, pair in list do
				table.insert(keys, { pair[1], Vector3.new(pair[2], 0, 0) })
			end
			local curve = Kit.curve(keys)
			Kit.run(4.4, function(age)
				local turn = math.rad(curve(age).X)
				actor.Pose[name] = if name == "giro" then CFrame.Angles(0, turn, 0) else CFrame.Angles(0, 0, -turn)
			end, function() end)
		end
		task.delay(0.62, function()
			local ground = at(s, spot, 0, 0, -h)
			Kit.ring(c.Folder, ground + Vector3.new(0, 0.4, 0), 13 * s.K, 0.55, WHITE)
			dust(s, ground, 9, 12, 2.2)
			Kit.shake(ground, 1.2)
		end)
		task.delay(1.4, function()
			boom(s, foot, 5.5)
		end)
		task.delay(2.45, function()
			pops(s, foot, { { 6, -3, 2, 5, 0 }, { -3, 5, 2, 5, 0.18 } })
			dust(s, foot, 10, 10, 2)
		end)
		local dig = at(s, spot, 12.5, 0, 1 - h)
		task.delay(3.12, function()
			dust(s, dig, 6, 12, 1.8, hex("b98a5a"))
			star(s, dig, 5)
			Kit.shake(dig, 1)
		end)
		for i = 0, 1 do
			task.delay(3.5 + i * 0.2, function()
				cash(s, CFrame.lookAt(dig, dig + Kit.flat(c.From - dig) * 0.3 + Vector3.yAxis), 9, 2.4)
			end)
		end
	end,
	-- continua na órbita e cospe Scrap em três jatos
	ATM = function(c)
		local home = c.Home
		if not home then
			return
		end
		local s = stage("ATM", c, { home().Position })
		s.K = c.Tornado * 0.45 / Rigs.ATM.Unit * Config.OrbitShow
		away(s, 3.4)
		local spits = { 0.45, 1.35, 2.25 }
		local actor = Kit.actor("ATM", c.Folder, s.K)
		if not actor then
			return
		end
		local squash = Kit.curve({
			{ 0, Vector3.zero, Vector3.zero, 1 },
			{ 0.16, Vector3.zero, nil, Vector3.new(1.13, 0.84, 1.13) },
			{ 0.27, Vector3.zero, nil, Vector3.new(0.9, 1.2, 0.9) },
			{ 0.38, Vector3.zero, nil, Vector3.new(1.07, 0.93, 1.07) },
			{ 0.55, Vector3.zero, nil, 1 },
		})
		local function place(age: number)
			local position = home().Position
			local out = Kit.flat(position - c.From)
			local grow = math.clamp(age / 0.25, 1 / Config.OrbitShow, 1)
				* math.clamp((3.4 - age) / 0.25, 1 / Config.OrbitShow, 1)
			local scale = Vector3.one
			for _, spit in spits do
				if age > spit - 0.24 and age < spit + 0.31 then
					local _, _, now = squash(age - spit + 0.24)
					scale = now
				end
			end
			actor.Place(
				CFrame.lookAt(position, position + out) * CFrame.Angles(0, math.pi / 2 + math.sin(age * 5) * 0.2, 0),
				scale * s.K * grow
			)
		end
		place(0)
		Kit.run(3.4, place, actor.Destroy)
		for _, spit in spits do
			task.delay(spit, function()
				local mouth = (actor.Frame * CFrame.new(Vector3.new(2.4, -0.9, 0) * actor.Scale)).Position
				cash(s, CFrame.lookAt(mouth, mouth + actor.Frame.RightVector), 8, 2)
			end)
		end
	end,
	-- na órbita: gira o volante, abre a porta, jorra Scrap e fecha
	BankVault = function(c)
		local home = c.Home
		if not home then
			return
		end
		local s = stage("BankVault", c, { home().Position })
		s.K = c.Tornado * 0.45 / Rigs.BankVault.Unit * Config.OrbitShow
		away(s, 4)
		local actor = Kit.actor("BankVault", c.Folder, s.K)
		if not actor then
			return
		end
		local door = Kit.curve({
			{ 0, Vector3.zero },
			{ 0.6, Vector3.zero },
			{ 0.8, Vector3.new(-128, 0, 0) },
			{ 0.92, Vector3.new(-112, 0, 0) },
			{ 1.05, Vector3.new(-118, 0, 0) },
			{ 3, Vector3.new(-118, 0, 0) },
			{ 3.3, Vector3.zero },
			{ 4, Vector3.zero },
		})
		local function place(age: number)
			local position = home().Position
			local out = Kit.flat(position - c.From)
			local grow = math.clamp(age / 0.25, 1 / Config.OrbitShow, 1)
				* math.clamp((4 - age) / 0.25, 1 / Config.OrbitShow, 1)
			actor.Pose.volante = CFrame.Angles(math.clamp((age - 0.25) / 0.4, 0, 1) * math.pi * 2, 0, 0)
			actor.Pose.porta = CFrame.Angles(0, math.rad(door(age).X), 0)
			actor.Place(
				CFrame.lookAt(position, position + out) * CFrame.Angles(0, math.pi / 2 + math.sin(age * 5) * 0.15, 0),
				Vector3.one * s.K * grow
			)
		end
		place(0)
		Kit.run(4, place, actor.Destroy)
		for i = 0, 3 do
			task.delay(0.8 + i * 0.55, function()
				local mouth = (actor.Frame * CFrame.new(Vector3.new(3.3, 0, 0) * actor.Scale)).Position
				cash(s, CFrame.lookAt(mouth, mouth + actor.Frame.RightVector), 8, 2)
			end)
		end
	end,
}

-- sem isto a 1ª explosão sai sem imagem e o 1º boneco invisível (só começam a baixar quando aparecem)
task.spawn(function()
	local list: { Instance } = { Kit.explosionEmitter(1, 1, 0) }
	for _, texture in Config.Puffs do
		local e = Instance.new("ParticleEmitter")
		e.Texture = texture
		table.insert(list, e)
	end
	local assets = ReplicatedStorage:WaitForChild("Assets")
	for _, child in assets:GetChildren() do
		if string.sub(child.Name, 1, 5) == "M_DX_" then
			table.insert(list, child)
		end
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
end)

local warmed: { [string]: boolean } = {}

-- O Roblox só manda a malha e a imagem nítida para a placa depois de desenhá-las. Quando alguém equipa um objeto
-- destes, cópias quase invisíveis na frente da câmera evitam o 1º boneco cinza, a 1ª explosão borrada e o tranco.
function ObjectFx.warm(id: string)
	if warmed[id] then
		return
	end
	warmed[id] = true
	local rig = Rigs[id]
	local names = if rig then {} else { "M_DX_Bomba" }
	for _, info in if rig then rig.Parts else {} do
		table.insert(names, info.Mesh)
	end
	local seconds = 5
	local samples: { MeshPart }, taken: { string } = {}, {}
	for _, name in names do
		local sample = Kit.takePiece(name)
		if sample then
			sample.Transparency = 0.98
			sample.Size = (sample:GetAttribute("Unit") :: Vector3).Unit * 10
			table.insert(samples, sample)
			table.insert(taken, name)
		end
	end
	if #samples == 0 then
		warmed[id] = nil -- malhas ainda não chegaram: tenta na próxima vez
		return
	end
	local ghost = Kit.explosionEmitter(40, seconds, 0, id == "MiniBlackHole")
	ghost.Transparency = NumberSequence.new(0.99)
	ghost.LockedToPart = true
	ghost.Parent = samples[1]
	Debris:AddItem(ghost, seconds)
	local function place()
		for _, sample in samples do
			sample.CFrame = Workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -30)
		end
	end
	place()
	for _, sample in samples do
		sample.Parent = Workspace.CurrentCamera
	end
	ghost:Emit(1)
	Kit.run(seconds, place, function()
		for i, sample in samples do
			sample.Transparency = 0
			Kit.givePiece(taken[i], sample)
		end
	end)
end

local playing: { [string]: number } = {}
local others = 0 -- efeitos inteiros de outros jogadores agora

function ObjectFx.has(id: string): boolean
	return EFFECTS[id] ~= nil or SOLO[id] ~= nil
end

-- targets = telhados na ordem dos golpes; nil = o objeto só deu Scrap, perto de `place`.
function ObjectFx.play(id: string, context: Context, targets: { Vector3 }?, place: Vector3): boolean
	local effect, solo = EFFECTS[id], SOLO[id]
	if (targets and (#targets == 0 or not effect)) or (not targets and not solo) then
		return false
	end
	local key = `{context.Owner or 0}:{id}`
	local now = playing[key] or 0
	local timing = Config.Strikes[id]
	local foreign = context.Owner ~= Players.LocalPlayer.UserId
	local crowded = foreign and others >= (Config.MaxOthers[Kit.quality()] or Config.MaxOthers.High)
	if targets and (now >= Config.MaxShows or crowded) then
		for i, target in targets do
			task.delay(
				timing.Lead + (i - 1) * timing.Gap,
				Kit.explode,
				context.Folder,
				target,
				math.max(context.Tornado, 12),
				RUBBLE
			)
		end
		return true
	elseif not targets and (now >= 1 or crowded) then
		return true -- já está cavando ou cuspindo Scrap
	end
	playing[key] = now + 1
	others += if foreign then 1 else 0
	task.delay(if targets then timing.Lead + (#targets - 1) * timing.Gap + 1 else 4.4, function()
		playing[key] -= 1
		others -= if foreign then 1 else 0
	end)
	if targets then
		-- o Roblox descarta a imagem que fica sem uso: esta cópia quase invisível traz de volta antes do 1º golpe
		local anchor = Instance.new("Part")
		Kit.quiet(anchor)
		anchor.Transparency = 1
		anchor.Size = Vector3.one * 0.05
		anchor.Position = targets[1]
		local ghost = Kit.explosionEmitter(60, 4, 0, id == "MiniBlackHole")
		ghost.Transparency = NumberSequence.new(0.99)
		ghost.Parent = anchor
		anchor.Parent = context.Folder
		ghost:Emit(1)
		Debris:AddItem(anchor, 4)
		effect(context, targets)
	else
		solo(context, place)
	end
	return true
end

return ObjectFx
