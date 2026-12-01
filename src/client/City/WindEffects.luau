--!strict
-- Visual dos Objetos no Vento: miniaturas próprias (Vaca, OVNI, Tubarão não existem na cidade) e o efeito de cada
-- objeto quando o servidor avisa que o buff disparou (WindFx). Só aparência: o dano é todo do servidor.

local RunService = game:GetService("RunService")

local WindEffects = {}

export type Context = {
	Folder: Instance,
	From: Vector3, -- centro do tornado de quem disparou
	At: Vector3, -- alvo, no chão
	Radius: number, -- área atingida (0 = alvo único)
	Tornado: number, -- raio do tornado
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
	UFO = {
		{ 3, 0.5, 3, 0, 1.2, 0, 150, 156, 170 },
		{ 4.6, 0.35, 2.2, 0, 1.2, 0, 175, 182, 196 },
		{ 2.2, 0.35, 4.6, 0, 1.2, 0, 175, 182, 196 },
		{ 1.8, 0.9, 1.8, 0, 1.85, 0, 90, 235, 110 },
		{ 1.1, 0.5, 1.1, 0, 2.5, 0, 140, 255, 160 },
		{ 1.6, 0.4, 1.6, 0, 0.75, 0, 90, 96, 112 },
		{ 0.4, 0.2, 0.4, 2, 1.45, 0, 150, 255, 60 },
		{ 0.4, 0.2, 0.4, -2, 1.45, 0, 150, 255, 60 },
		{ 0.4, 0.2, 0.4, 0, 1.45, 2, 150, 255, 60 },
		{ 0.4, 0.2, 0.4, 0, 1.45, -2, 150, 255, 60 },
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

function WindEffects.model(id: string): Model?
	local boxes = MODELS[id]
	if boxes == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = id
	for _, b in boxes do
		part(Vector3.new(b[1], b[2], b[3]), rgb(b[7], b[8], b[9]), CFrame.new(b[4], b[5], b[6])).Parent = model
	end
	local extent = model:GetExtentsSize()
	model:SetAttribute("UnitScale", model:GetScale() / math.max(extent.X, extent.Y, extent.Z, 0.1))
	return model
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
	ring(c, at, radius, rgb(255, 140, 30), 0.5)
	debris(c, at + Vector3.new(0, 2, 0), 10, math.max(radius * 0.18, 1.5), radius, FIRE, 0.7, nil)
end

-- ===== um efeito por objeto =====

local EFFECTS: { [string]: (Context) -> () } = {
	Barrel = function(c)
		explode(c, c.At, math.max(c.Radius, c.Tornado))
	end,
	Hydrant = function(c)
		local from = c.From + Vector3.new(0, c.Tornado, 0)
		stream(c, from, c.At, 14, math.max(c.Tornado * 0.22, 1.2), rgb(70, 170, 255), 0.4, c.Tornado)
		task.delay(0.45, function()
			ring(c, c.At, math.max(c.Tornado, 5), rgb(150, 220, 255), 0.5)
			debris(c, c.At, 8, 1.4, math.max(c.Tornado, 5), { rgb(120, 200, 255) }, 0.5, Enum.PartType.Ball)
		end)
	end,
	UFO = function(c)
		local height = math.max(c.Tornado * 5, 50)
		local top = c.At + Vector3.new(0, height, 0)
		actor(c, "UFO", math.max(c.Tornado * 0.9, 7), 0.9, function(a)
			return CFrame.new(top) * CFrame.Angles(0, a * 10, 0)
		end)
		local beam = part(
			Vector3.new(height, 1, 1),
			rgb(120, 255, 120),
			CFrame.new(c.At:Lerp(top, 0.5)) * CFrame.Angles(0, 0, math.pi / 2),
			Enum.Material.Neon,
			Enum.PartType.Cylinder
		)
		beam.Parent = c.Folder
		animate(0.7, function(a)
			local w = math.max(c.Tornado * 0.35, 2) * math.sin(math.min(a * 1.3, 1) * math.pi) + 0.2
			beam.Size = Vector3.new(height, w, w)
			beam.Transparency = 0.15 + 0.85 * a
		end, function()
			beam:Destroy()
		end)
		ring(c, c.At, math.max(c.Tornado, 5), rgb(120, 255, 120), 0.7)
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
		local size = math.max(c.Tornado * 1.1, 8)
		local high = c.At + Vector3.new(0, size * 4, 0)
		actor(c, "Cow", size, 0.55, function(a)
			return CFrame.new(high:Lerp(c.At, a * a)) * CFrame.Angles(0, a * 5, math.sin(a * 9) * 0.3)
		end, function()
			local radius = math.max(c.Radius, size)
			ring(c, c.At, radius, rgb(255, 255, 255), 0.5)
			debris(c, c.At, 8, 1.6, radius * 0.8, { rgb(190, 160, 120), rgb(245, 245, 245) }, 0.6, nil)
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
		stream(
			c,
			c.At + Vector3.new(0, 4, 0),
			c.From + Vector3.new(0, c.Tornado, 0),
			6,
			math.max(c.Tornado * 0.18, 1),
			rgb(255, 255, 255),
			0.6,
			c.Tornado * 2
		)
	end,
	FoodCart = function(c)
		-- cura: "+" verdes subindo em volta do tornado
		for i = 1, 4 do
			local angle = i * math.pi / 2
			local base = c.From + Vector3.new(math.cos(angle), 0, math.sin(angle)) * c.Tornado * 1.1
			local s = math.max(c.Tornado * 0.4, 2)
			for _, size in { Vector3.new(s, s * 0.3, s * 0.3), Vector3.new(s * 0.3, s, s * 0.3) } do
				local p = part(size, rgb(80, 240, 90), CFrame.new(base), Enum.Material.Neon, nil)
				p.Parent = c.Folder
				animate(0.8, function(a)
					p.CFrame = CFrame.new(base + Vector3.new(0, a * c.Tornado * 2, 0))
					p.Transparency = a
				end, function()
					p:Destroy()
				end)
			end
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
