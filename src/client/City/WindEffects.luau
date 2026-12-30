--!strict
-- Visual dos Objetos no Vento: miniaturas próprias (Vaca, OVNI, Tubarão não existem na cidade) e o efeito de cada
-- objeto quando o servidor avisa que o buff disparou (WindFx). Só aparência: o dano é todo do servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbitModels = require(Shared.Config.OrbitModels)
local OrbitVisualConfig = require(Shared.Config.OrbitVisualConfig)
local Kit = require(script.Parent.ObjectFxKit)
local VisualModels = require(script.Parent.VisualModels)

local WindEffects = {}

export type Context = {
	Folder: Instance,
	From: Vector3, -- centro do tornado de quem disparou
	At: Vector3, -- alvo, no chão
	Radius: number, -- área atingida (0 = alvo único)
	Tornado: number, -- raio do tornado
	Skill: () -> boolean, -- skill do tornado rodando: nada do efeito voa para ele
	Build: (string) -> PVInstance, -- miniatura do objeto (maior lado = atributo UnitScale)
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function part(size: Vector3, color: Color3, cf: CFrame, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.CFrame = cf
	return p
end

-- ===== miniaturas =====

type Box = { number } -- sx, sy, sz, x, y, z, r, g, b
local MODELS: { [string]: { Box } } = {
	Cow = {
		{ 4, 2.4, 2.4, 0, 2.2, 0, 245, 245, 245 },
		{ 1.2, 1.1, 2.5, 0.6, 2.7, 0, 30, 30, 34 },
		{ 0.9, 1, 2.5, -1.3, 1.7, 0, 30, 30, 34 },
		{ 1.6, 1.7, 1.8, 2.6, 3, 0, 245, 245, 245 },
		{ 0.6, 0.8, 1.5, 3.55, 2.6, 0, 250, 150, 165 },
		{ 0.25, 0.3, 0.25, 3.45, 3.4, -0.5, 20, 20, 24 },
		{ 0.25, 0.3, 0.25, 3.45, 3.4, 0.5, 20, 20, 24 },
		{ 0.35, 0.7, 0.35, 2.5, 4.15, -0.7, 215, 170, 90 },
		{ 0.35, 0.7, 0.35, 2.5, 4.15, 0.7, 215, 170, 90 },
		{ 0.6, 1.1, 0.6, 1.4, 0.55, -0.8, 225, 225, 225 },
		{ 0.6, 1.1, 0.6, 1.4, 0.55, 0.8, 225, 225, 225 },
		{ 0.6, 1.1, 0.6, -1.4, 0.55, -0.8, 225, 225, 225 },
		{ 0.6, 1.1, 0.6, -1.4, 0.55, 0.8, 225, 225, 225 },
		{ 0.25, 1.5, 0.25, -2.15, 2.4, 0, 30, 30, 34 },
	},
	Shark = {
		{ 4.2, 1.5, 1.4, 0, 2, 0, 74, 110, 150 },
		{ 3.6, 0.5, 1.2, 0.2, 1.15, 0, 235, 240, 245 },
		{ 1.3, 1.1, 1.1, 2.6, 2.1, 0, 74, 110, 150 },
		{ 0.7, 0.6, 0.7, 3.5, 2.2, 0, 74, 110, 150 },
		{ 1.1, 0.2, 1, 2.8, 1.4, 0, 255, 255, 255 },
		{ 1.1, 1.4, 0.3, -0.2, 3.4, 0, 60, 92, 128 },
		{ 1.2, 0.8, 0.8, -2.6, 2.1, 0, 74, 110, 150 },
		{ 0.7, 2.2, 0.3, -3.4, 2.4, 0, 60, 92, 128 },
		{ 1, 0.25, 3.2, 0.4, 1.5, 0, 60, 92, 128 },
		{ 0.25, 0.25, 0.1, 2.9, 2.45, -0.6, 10, 10, 14 },
		{ 0.25, 0.25, 0.1, 2.9, 2.45, 0.6, 10, 10, 14 },
	},
	BabyDragon = {
		{ 2.6, 1.7, 1.6, 0, 2, 0, 150, 80, 230 },
		{ 2.2, 0.6, 1.3, 0.2, 1.25, 0, 255, 200, 90 },
		{ 1.7, 1.5, 1.7, 1.9, 3, 0, 165, 95, 245 },
		{ 0.9, 0.6, 1.1, 3, 2.7, 0, 175, 110, 255 },
		{ 0.3, 0.35, 0.2, 2.6, 3.35, -0.9, 255, 240, 90 },
		{ 0.3, 0.35, 0.2, 2.6, 3.35, 0.9, 255, 240, 90 },
		{ 0.3, 0.8, 0.3, 1.6, 4.1, -0.5, 255, 215, 120 },
		{ 0.3, 0.8, 0.3, 1.6, 4.1, 0.5, 255, 215, 120 },
		{ 1.6, 0.2, 2, -0.3, 3.2, -1.7, 110, 50, 190 },
		{ 1.6, 0.2, 2, -0.3, 3.2, 1.7, 110, 50, 190 },
		{ 1.3, 0.8, 0.8, -1.8, 1.8, 0, 150, 80, 230 },
		{ 0.9, 0.5, 0.5, -2.8, 1.7, 0, 110, 50, 190 },
		{ 0.6, 0.8, 0.6, 0.8, 0.8, -0.6, 130, 65, 210 },
		{ 0.6, 0.8, 0.6, 0.8, 0.8, 0.6, 130, 65, 210 },
		{ 0.6, 0.8, 0.6, -0.8, 0.8, -0.6, 130, 65, 210 },
		{ 0.6, 0.8, 0.6, -0.8, 0.8, 0.6, 130, 65, 210 },
	},
}

export type MeteorTrail = {
	Ribbons: { Trail },
	Sparks: ParticleEmitter,
	Root: BasePart?,
	LastPosition: Vector3?,
	Active: boolean,
}

local function fitUnit(model: Model): Model
	local extent = model:GetExtentsSize()
	model:SetAttribute("UnitScale", model:GetScale() / math.max(extent.X, extent.Y, extent.Z, 0.1))
	return model
end

local function meshModel(id: string, name: string?): Model?
	if not name then
		return nil
	end
	local model = VisualModels.clone(name)
	if not model then
		return nil
	end
	for _, mesh in model:GetChildren() do
		if mesh:IsA("MeshPart") and mesh.MeshId == "" then
			model:Destroy()
			return nil
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	local bounds = model:GetBoundingBox()
	local rotation = model:GetPivot().Rotation
	model.PrimaryPart = nil
	model.WorldPivot = CFrame.new(bounds.Position) * rotation
	model.Name = id
	model:SetAttribute("OrbitMesh", true)
	return fitUnit(model)
end

-- Rastro do meteoro equipado: sem malha extra e sem efeito de evento/skill.
function WindEffects.meteorTrail(model: Model): MeteorTrail?
	if model.Name ~= "Meteor" or model:GetAttribute("OrbitMesh") ~= true then
		return nil
	end
	local anchor = model:FindFirstChildWhichIsA("MeshPart")
	if not anchor then
		return nil
	end
	local settings = OrbitVisualConfig.MeteorTrail
	local extent = model:GetExtentsSize()
	local size = math.max(extent.X, extent.Y, extent.Z)
	local basis = model:GetPivot()
	local function attach(offset: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Position = anchor.CFrame:PointToObjectSpace(basis:PointToWorldSpace(offset))
		a.Parent = anchor
		return a
	end
	local function ribbon(name: string, width: number, lifetime: number, color: ColorSequence): Trail
		local half = Vector3.yAxis * (size * width / 2)
		local trail = Instance.new("Trail")
		trail.Name = name
		trail.Attachment0 = attach(half)
		trail.Attachment1 = attach(-half)
		trail.Enabled = false
		trail.FaceCamera = true
		trail.Lifetime = lifetime
		trail.MinLength = 0.025
		trail.LightEmission = 0.8
		trail.Color = color
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.55, 0.54),
			NumberSequenceKeypoint.new(1, 0),
		})
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.14),
			NumberSequenceKeypoint.new(0.63, 0.38),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Parent = anchor
		return trail
	end
	local outer = ribbon(
		"MeteorTrailOrange",
		settings.OuterWidth,
		settings.OuterLifetime,
		ColorSequence.new(rgb(255, 117, 27), rgb(222, 54, 14))
	)
	local core = ribbon(
		"MeteorTrailGold",
		settings.CoreWidth,
		settings.CoreLifetime,
		ColorSequence.new(rgb(255, 232, 126), rgb(255, 146, 28))
	)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "MeteorTrailSparks"
	sparks.Enabled = false
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(rgb(255, 221, 118), rgb(236, 76, 20))
	sparks.LightEmission = 0.8
	sparks.Lifetime = NumberRange.new(0.12, 0.2)
	sparks.Rate = settings.SparkRate
	sparks.Speed = NumberRange.new(2, 5)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.045),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Parent = attach(Vector3.zero)
	return { Ribbons = { outer, core }, Sparks = sparks, Root = nil, LastPosition = nil, Active = false }
end

function WindEffects.setMeteorTrail(trail: MeteorTrail, enabled: boolean, sparks: boolean?)
	if trail.Active ~= enabled then
		trail.Active = enabled
		for _, ribbon in trail.Ribbons do
			ribbon.Enabled = enabled
			if not enabled then
				ribbon:Clear()
			end
		end
		if not enabled then
			trail.Sparks:Clear()
		end
	end
	local emitSparks = enabled and sparks == true
	if trail.Sparks.Enabled ~= emitSparks then
		trail.Sparks.Enabled = emitSparks
	end
end

-- Baby Dragon com ossos (assets/blender/DragaoRoxo). nil = a malha não chegou: vale o modelo antigo.
local function riggedDragon(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local source = assets and assets:FindFirstChild("M_DX_BabyDragon_corpo")
	if not source or not source:IsA("MeshPart") or not source:FindFirstChildWhichIsA("Bone", true) then
		return nil
	end
	local body = source:Clone()
	body.Anchored, body.CanCollide, body.CanQuery, body.CanTouch, body.CastShadow = true, false, false, false, false
	body.CFrame = CFrame.Angles(0, math.pi, 0) -- o importador gira a malha meia volta: a frente do Model fica em +X
	local model = Instance.new("Model")
	model.Name = "BabyDragon"
	body.Parent = model
	model.WorldPivot = CFrame.identity
	return fitUnit(model)
end

function WindEffects.orbitOverride(id: string): Model?
	if id == "BabyDragon" then
		return riggedDragon()
	end
	return meshModel(id, (OrbitVisualConfig.OrbitOnlyPrefabs :: { [string]: string })[id])
end

function WindEffects.model(id: string): Model?
	local mesh = meshModel(id, (OrbitVisualConfig.Prefabs :: { [string]: string })[id])
	if mesh then
		return mesh
	end
	local boxes = MODELS[id] or (OrbitModels :: any)[id]
	if boxes == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = id
	for _, b in boxes do
		part(Vector3.new(b[1], b[2], b[3]), rgb(b[7], b[8], b[9]), CFrame.new(b[4], b[5], b[6])).Parent = model
	end
	return fitUnit(model)
end

-- ===== peças dos efeitos =====

-- roda `step(alpha 0..1)` por `seconds` e chama `done`
local function animate(seconds: number, step: (number) -> (), done: (() -> ())?)
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local alpha = math.min((os.clock() - start) / seconds, 1)
		step(alpha)
		if alpha >= 1 then
			connection:Disconnect()
			if done then
				done()
			end
		end
	end)
end

local function ring(c: Context, at: Vector3, radius: number, color: Color3, seconds: number)
	local p = part(
		Vector3.new(0.6, radius * 0.4, radius * 0.4),
		color,
		CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2),
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	p.Parent = c.Folder
	animate(seconds, function(a)
		p.Size = Vector3.new(0.6, radius * (0.4 + 1.6 * a), radius * (0.4 + 1.6 * a))
		p.Transparency = 0.2 + 0.8 * a
	end, function()
		p:Destroy()
	end)
end

-- pedaços que saem de `at` em arco
local function debris(
	c: Context,
	at: Vector3,
	count: number,
	size: number,
	spread: number,
	colors: { Color3 },
	seconds: number,
	shape: Enum.PartType?
)
	for i = 1, count do
		local angle = i * math.pi * 2 / count
		local goal = at + Vector3.new(math.cos(angle) * spread, 0, math.sin(angle) * spread)
		local p = part(Vector3.one * size, colors[(i - 1) % #colors + 1], CFrame.new(at), Enum.Material.Neon, shape)
		p.Parent = c.Folder
		animate(seconds, function(a)
			p.CFrame = CFrame.new(at:Lerp(goal, a) + Vector3.new(0, math.sin(a * math.pi) * spread * 0.8, 0))
				* CFrame.Angles(a * 6, a * 4, 0)
			p.Transparency = a * a
		end, function()
			p:Destroy()
		end)
	end
end

-- bolinhas que vão de um ponto a outro, uma atrás da outra
local function stream(
	c: Context,
	from: Vector3,
	to: Vector3,
	count: number,
	size: number,
	color: Color3,
	seconds: number,
	arc: number
)
	for i = 1, count do
		task.delay((i - 1) * 0.04, function()
			local p = part(Vector3.one * size, color, CFrame.new(from), Enum.Material.Neon, Enum.PartType.Ball)
			p.Parent = c.Folder
			animate(seconds, function(a)
				p.CFrame = CFrame.new(from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * arc, 0))
				p.Transparency = a * 0.5
			end, function()
				p:Destroy()
			end)
		end)
	end
end

-- miniatura do objeto andando por um caminho
local function actor(c: Context, id: string, size: number, seconds: number, path: (number) -> CFrame, done: (() -> ())?)
	local model = c.Build(id)
	if model:IsA("Model") then
		model:ScaleTo(((model:GetAttribute("UnitScale") :: number?) or 1) * size)
	elseif model:IsA("BasePart") then
		model.Size = Vector3.one * size
	end
	model:PivotTo(path(0))
	model.Parent = c.Folder
	animate(seconds, function(a)
		model:PivotTo(path(a))
	end, function()
		model:Destroy()
		if done then
			done()
		end
	end)
end

local FIRE = { rgb(255, 214, 40), rgb(255, 120, 20), rgb(230, 40, 20) }

local function explode(c: Context, at: Vector3, radius: number)
	Kit.explode(c.Folder, at, radius, FIRE) -- a mesma bola de fogo, pedaços e tremida dos objetos grandes
	Kit.ring(c.Folder, at + Vector3.new(0, 0.2, 0), radius * 1.6, 0.6, rgb(255, 190, 90), 0.8)
end

-- objeto arremessado do tornado ao alvo; `arc` = altura do arco (0 = rasante), `spin` = voltas
local function throw(c: Context, id: string, arc: number, spin: number, done: () -> ())
	local size = math.max(c.Tornado * 1.2, 8)
	local start = c.From + Vector3.new(0, c.Tornado * (if arc > 0 then 1.5 else 0.4), 0)
	local flat = Vector3.new(c.At.X - start.X, 0, c.At.Z - start.Z)
	-- os modelos olham para +X
	local look = CFrame.lookAlong(Vector3.zero, if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis)
		* CFrame.Angles(0, math.pi / 2, 0)
	actor(c, id, size, 0.5, function(a)
		local pos = start:Lerp(c.At, a) + Vector3.new(0, math.sin(a * math.pi) * size * arc, 0)
		return CFrame.new(pos) * look * CFrame.Angles(0, 0, a * spin * math.pi * 2)
	end, done)
end

-- objeto que cai do céu em cima do alvo
local function drop(c: Context, id: string, colors: { Color3 })
	local size = math.max(c.Tornado * 1.1, 8)
	local high = c.At + Vector3.new(0, size * 4, 0)
	actor(c, id, size, 0.55, function(a)
		return CFrame.new(high:Lerp(c.At, a * a)) * CFrame.Angles(0, a * 5, math.sin(a * 9) * 0.3)
	end, function()
		local radius = math.max(c.Radius, size)
		ring(c, c.At, radius, rgb(255, 255, 255), 0.5)
		debris(c, c.At, 8, 1.6, radius * 0.8, colors, 0.6, nil)
	end)
end

-- ===== um efeito por objeto =====

local EFFECTS: { [string]: (Context) -> () } = {
	Hydrant = function(c)
		local from = c.From + Vector3.new(0, c.Tornado, 0)
		stream(c, from, c.At, 14, math.max(c.Tornado * 0.22, 1.2), rgb(70, 170, 255), 0.4, c.Tornado)
		task.delay(0.45, function()
			ring(c, c.At, math.max(c.Tornado, 5), rgb(150, 220, 255), 0.5)
			debris(c, c.At, 8, 1.4, math.max(c.Tornado, 5), { rgb(120, 200, 255) }, 0.5, Enum.PartType.Ball)
		end)
	end,
	Shark = function(c)
		local size = math.max(c.Tornado * 1.4, 10)
		local start = c.From + Vector3.new(0, c.Tornado * 2, 0)
		actor(c, "Shark", size, 0.55, function(a)
			local pos = start:Lerp(c.At, a) + Vector3.new(0, math.sin(a * math.pi) * size, 0)
			local ahead = start:Lerp(c.At, math.min(a + 0.05, 1))
				+ Vector3.new(0, math.sin(math.min(a + 0.05, 1) * math.pi) * size, 0)
			-- o modelo olha para +X
			return CFrame.lookAt(pos, if (ahead - pos).Magnitude > 0.01 then ahead else pos + Vector3.xAxis)
				* CFrame.Angles(0, math.pi / 2, 0)
		end, function()
			ring(c, c.At, size * 0.7, rgb(235, 40, 50), 0.4)
			debris(
				c,
				c.At + Vector3.new(0, 2, 0),
				8,
				1.6,
				size * 0.6,
				{ rgb(255, 255, 255), rgb(230, 40, 50) },
				0.5,
				nil
			)
		end)
	end,
	BabyDragon = function(c)
		-- o filhote paira em cima do tornado e cospe fogo na construção
		local perch = c.From + Vector3.new(0, math.max(c.Tornado * 2.5, 14), 0)
		local look = CFrame.lookAt(perch, Vector3.new(c.At.X, perch.Y, c.At.Z + 0.01))
		actor(c, "BabyDragon", math.max(c.Tornado * 1.1, 8), 0.9, function(a)
			-- o modelo olha para +X
			return (look + Vector3.new(0, math.sin(a * math.pi * 4), 0)) * CFrame.Angles(0, math.pi / 2, 0)
		end)
		local size = math.max(c.Tornado * 0.35, 2)
		for i = 1, 3 do
			stream(c, perch, c.At, 6, size, FIRE[i], 0.35 + i * 0.05, 0)
		end
		task.delay(0.45, function()
			explode(c, c.At, math.max(c.Tornado, 6))
		end)
	end,
	Cow = function(c)
		drop(c, "Cow", { rgb(190, 160, 120), rgb(245, 245, 245) })
	end,
	BankVault = function(c)
		drop(c, "BankVault", { rgb(255, 214, 40), rgb(170, 180, 195) })
	end,
	Car = function(c)
		throw(c, "Car", 1, 2, function()
			local radius = math.max(c.Tornado * 1.1, 7)
			explode(c, c.At, radius)
			Kit.puff(c.Folder, "Dust", CFrame.new(c.At + Vector3.new(0, 0.5, 0)), Vector3.new(radius, 0.2, radius), 9, {
				Size = radius * 0.4,
				Color = rgb(205, 187, 164),
				Speed = NumberRange.new(radius * 0.6, radius * 1.4),
				Out = true,
			})
		end)
	end,
	OilTank = function(c)
		throw(c, "OilTank", 1, 1, function()
			explode(c, c.At, math.max(c.Tornado * 1.4, 8))
		end)
	end,
	Submarine = function(c)
		throw(c, "Submarine", 0, 0, function()
			ring(c, c.At, math.max(c.Tornado * 1.2, 7), rgb(150, 220, 255), 0.5)
			debris(c, c.At, 8, 1.4, math.max(c.Tornado, 6), { rgb(120, 200, 255) }, 0.5, Enum.PartType.Ball)
		end)
	end,
	Plane = function(c)
		local size = math.max(c.Tornado * 1.6, 14)
		local flat = Vector3.new(c.At.X - c.From.X, 0, c.At.Z - c.From.Z)
		local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
		local height = Vector3.new(0, math.max(c.Tornado * 4, 40), 0)
		local reach = math.max(c.Radius, c.Tornado * 2)
		local a0, a1 = c.At - dir * (reach + 60) + height, c.At + dir * (reach + 60) + height
		actor(c, "Plane", size, 1.2, function(a)
			local pos = a0:Lerp(a1, a)
			return CFrame.lookAt(pos, pos + dir)
		end)
		for i = -2, 2 do
			task.delay(0.35 + (i + 2) * 0.12, function()
				local target = c.At + dir * (i * reach * 0.4)
				local bomb = part(
					Vector3.one * math.max(c.Tornado * 0.25, 2),
					rgb(30, 30, 36),
					CFrame.new(target + height),
					nil,
					Enum.PartType.Ball
				)
				bomb.Parent = c.Folder
				animate(0.35, function(a)
					bomb.CFrame = CFrame.new((target + height):Lerp(target, a * a))
				end, function()
					bomb:Destroy()
					explode(c, target, math.max(reach * 0.4, 5))
				end)
			end)
		end
	end,
	Mailbox = function(c)
		-- cartas pulam do entulho, fazem um arco e somem dentro do tornado (poucas: caem muitas construções de uma vez)
		local goal = c.From + Vector3.new(0, c.Tornado, 0)
		local s = math.max(c.Tornado * 0.22, 1.1)
		local paper = Vector3.new(1, 0.65, 0.08) * s
		for i = 1, 4 do
			local angle = i * 2.4
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local start = c.At + out * s * 1.5 + Vector3.new(0, 1, 0)
			local lifted = start + out * s + Vector3.new(0, s * (2 + i % 3), 0)
			task.delay(i * 0.035, function()
				if c.Skill() then
					return
				end
				-- papel fosco: em Neon branco estourava a tela com Bloom (30/12)
				local p = part(paper, rgb(226, 220, 204), CFrame.new(start))
				p.Parent = c.Folder
				animate(0.9, function(a)
					local pos: Vector3
					if a < 0.25 then
						pos = start:Lerp(lifted, math.sin(a / 0.25 * math.pi / 2))
					else
						local t = (a - 0.25) / 0.75
						local swirl = Vector3.new(math.cos(angle + t * 9), 0, math.sin(angle + t * 9))
						pos = lifted:Lerp(goal, t * t)
							+ Vector3.new(0, math.sin(t * math.pi) * s * 5, 0)
							+ swirl * c.Tornado * 0.8 * math.sin(t * math.pi)
					end
					p.CFrame = CFrame.new(pos) * CFrame.Angles(a * 7, a * 5, 0)
					p.Size = paper * (if a < 0.8 then 1 else (1 - a) * 5)
					p.Transparency = if c.Skill() then 1 else math.max(a - 0.8, 0) * 5
				end, function()
					p:Destroy()
				end)
			end)
		end
	end,
	FoodCart = function(c)
		-- cura (Food Cart e Cruise Ship): "+" verdes sobem em volta do tornado, crescem e somem
		local green = rgb(80, 240, 90)
		local camera = workspace.CurrentCamera
		ring(c, c.From - Vector3.new(0, 1, 0), math.max(c.Tornado * 1.4, 5), green, 0.7)
		for i = 1, 6 do
			local angle = i * math.pi / 3
			local base = c.From + Vector3.new(math.cos(angle), 0, math.sin(angle)) * c.Tornado * 1.25
			local s = math.max(c.Tornado * (if i % 2 == 0 then 0.65 else 0.4), 1.6)
			-- de frente para a câmera, senão o "+" vira um risco visto de lado
			local facing = if camera then camera.CFrame.Rotation else CFrame.identity
			task.delay(i * 0.07, function()
				for _, shape in { Vector3.new(1, 0.34, 0.34), Vector3.new(0.34, 1, 0.34) } do
					local p = part(shape * s * 0.3, green, CFrame.new(base) * facing, Enum.Material.Neon, nil)
					p.Parent = c.Folder
					animate(0.9, function(a)
						local grow = math.min(a * 4, 1) + a * 0.25
						p.Size = shape * s * math.max(grow, 0.3)
						p.CFrame = CFrame.new(base + Vector3.new(0, a * c.Tornado * 2.4, 0)) * facing
						p.Transparency = math.max(a - 0.55, 0) / 0.45
					end, function()
						p:Destroy()
					end)
				end
			end)
		end
	end,
	IceCreamStand = function(c)
		debris(
			c,
			c.At + Vector3.new(0, 2, 0),
			12,
			math.max(c.Tornado * 0.25, 1.2),
			math.max(c.Radius, c.Tornado),
			{ rgb(255, 170, 215), rgb(190, 245, 220), rgb(255, 240, 190) },
			0.8,
			Enum.PartType.Ball
		)
		ring(c, c.At, math.max(c.Radius, c.Tornado), rgb(255, 170, 215), 0.5)
	end,
}

function WindEffects.play(id: string, context: Context)
	local effect = EFFECTS[id]
	if effect then
		effect(context)
	else
		ring(context, context.At, math.max(context.Radius, context.Tornado), Color3.new(1, 1, 1), 0.5)
	end
end

return WindEffects
