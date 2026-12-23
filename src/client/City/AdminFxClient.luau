--!strict
-- Desenha os shows dos eventos ADMIN (COW PARTY, SHARK ATTACK, METEOR STORM, SHARK & COW PARTY). Só aparência: o servidor derruba e paga.
-- O servidor manda AdminFx(tipo, x, z, y, s que a vaca fica, segundos); poças de tubarão vêm do atributo "AdminSharkPools"
-- (andam: cada uma é um trecho com hora de início, mais o início do anel branco).

local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminDrop = require(Shared.Logic.AdminDrop)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)
local Feedback = require(script.Parent.Parent.Feedback)
local WindEffects = require(script.Parent.WindEffects)

local AdminFxClient = {}

local drop = MonetizationConfig.EventDrop
local ALERT_IMAGE = "rbxassetid://86859333707158"
local LIFT = 4 -- studs acima do chão do servidor: há lotes elevados (até ~3,95) que escondiam a zona e a água
local COW_SIZE = 60 -- studs no maior eixo
local SHARK_SIZE = 85
local METEOR_SIZE = 32
local SKY = 900 -- studs: vaca e meteoro nascem fora da vista
local DIVE = 0.8 -- s de queda, no fim da contagem
local MAX_COWS = 30 -- no chão ao mesmo tempo; a mais antiga sai
local SHAKE_REACH = 400 -- studs: até onde o impacto da vaca treme a câmera
local RED = Color3.fromRGB(255, 45, 35)
local FOAM_DOTS = 36
local WATER = Color3.fromRGB(25, 120, 215)
local SHALLOW = Color3.fromRGB(80, 200, 245)
local FOAM = Color3.fromRGB(225, 248, 255)
local CHARGE = Color3.fromRGB(255, 220, 40) -- enchimento; vira RED no fim

local function part(size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = Workspace
	return p
end

local function tween(
	instance: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	TweenService:Create(
		instance,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goal
	):Play()
end

local function boom(x: number, y: number, z: number, radius: number, color: Color3?)
	local ball = part(Vector3.one * 4, color or Color3.fromRGB(255, 170, 40), Enum.Material.Neon)
	ball.Shape = Enum.PartType.Ball
	ball.Transparency = 0.1
	ball.Position = Vector3.new(x, y + 2, z)
	tween(ball, 0.5, { Size = Vector3.one * radius * 2, Transparency = 1 })
	Debris:AddItem(ball, 0.6)
end

-- texto grande com contorno (alerta da zona, prêmio)
local function textLabel(parent: Instance, text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = text
	label.TextScaled = true
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Parent = parent
	return label
end

-- placa de atenção (assets/ui/PlacaAtencao.png, feita do SVG do usuário)
local function alertSign(parent: Instance, studs: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(studs, studs)
	gui.StudsOffset = Vector3.new(0, studs / 2 + 2, 0) -- relativo à câmera: não encosta na contagem
	gui.AlwaysOnTop = true
	gui.Adornee = parent :: any
	gui.Parent = parent
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = ALERT_IMAGE
	image.Parent = gui
end

-- Desenhos no chão são "adornos" sempre por cima: prédios e lotes altos não os cobrem.
local UPRIGHT = CFrame.Angles(math.pi / 2, 0, 0) -- o cilindro do adorno aponta para Z

local function onTop(adorn: HandleAdornment, color: Color3, transparency: number, layer: number, parent: Instance)
	adorn.Adornee = Workspace.Terrain -- na origem: CFrame do adorno = posição no mundo
	adorn.AlwaysOnTop = true
	adorn.ZIndex = layer
	adorn.Color3 = color
	adorn.Transparency = transparency
	adorn.Parent = parent
end

local function flat(at: Vector3): CFrame
	return CFrame.new(at) * UPRIGHT
end

local function disc(radius: number, color: Color3, transparency: number, layer: number, parent: Instance)
	local a = Instance.new("CylinderHandleAdornment")
	a.Radius = radius
	a.Height = 0.2
	onTop(a, color, transparency, layer, parent)
	return a
end

local function ball(radius: number, color: Color3, layer: number, parent: Instance)
	local a = Instance.new("SphereHandleAdornment")
	a.Radius = radius
	onTop(a, color, 0, layer, parent)
	return a
end

-- ponto invisível que segura a placa e os desenhos (destruir remove tudo)
local function anchorAt(at: Vector3): Part
	local anchor = part(Vector3.one, RED)
	anchor.Transparency = 1
	anchor.Position = at
	return anchor
end

-- zona vermelha grande, tão chamativa quanto a poça do tubarão: disco piscando, borda grossa que troca
-- amarelo/vermelho, bolas brancas em volta e a placa no meio. Devolve a âncora.
local function zone(x: number, y: number, z: number, radius: number): Part
	local anchor = anchorAt(Vector3.new(x, y, z))
	local blink = TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local area = disc(radius, RED, 0.05, 1, anchor)
	area.CFrame = flat(Vector3.new(x, y + 0.4, z))
	TweenService:Create(area, blink, { Transparency = 0.55 }):Play()
	local rim = disc(radius + 5, CHARGE, 0, 6, anchor)
	rim.InnerRadius = radius - 5
	rim.CFrame = flat(Vector3.new(x, y + 0.6, z))
	TweenService:Create(rim, blink, { Color3 = RED }):Play()
	for i = 1, FOAM_DOTS do
		local angle = i / FOAM_DOTS * math.pi * 2
		local dot = ball(4, Color3.new(1, 1, 1), 7, anchor)
		dot.CFrame = CFrame.new(x + math.cos(angle) * radius, y + 1, z + math.sin(angle) * radius)
	end
	alertSign(anchor, radius * 0.5)
	return anchor
end

-- miniatura real do jogo (a mesma que orbita o tornado), ampliada. nil = o place não tem o modelo.
local function actor(id: string, size: number): Model?
	local model = WindEffects.model(id)
	if model == nil then
		return nil
	end
	model:ScaleTo(((model:GetAttribute("UnitScale") :: number?) or 1) * size)
	model.Parent = Workspace
	return model
end

-- o modelo olha para +X
local function face(at: Vector3, ahead: Vector3): CFrame
	return CFrame.lookAt(at, ahead) * CFrame.Angles(0, math.pi / 2, 0)
end

local function animate(seconds: number, step: (number) -> ())
	local started = os.clock()
	while os.clock() - started < seconds do
		step((os.clock() - started) / seconds)
		task.wait()
	end
	step(1)
end

-- queda (vaca/meteoro): ondas de choque, destroços, poeira e tremida para quem está perto
local function impact(at: Vector3, radius: number, chunks: number, shake: number, reachShake: number)
	for i = 1, 3 do
		task.delay((i - 1) * 0.12, function()
			local wave = part(Vector3.new(4 - i, 8, 8), Color3.fromRGB(255, 244, 220), Enum.Material.Neon)
			wave.Shape = Enum.PartType.Cylinder
			wave.Transparency = 0.25
			wave.CFrame = CFrame.new(at + Vector3.new(0, 1.5 + i * 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			local wide = radius * (2.6 - i * 0.4)
			tween(wave, 0.7, { Size = Vector3.new(0.4, wide, wide), Transparency = 1 })
			Debris:AddItem(wave, 0.8)
		end)
	end
	local colors = { Color3.fromRGB(120, 95, 70), Color3.fromRGB(150, 150, 150), Color3.fromRGB(85, 70, 60) }
	for i = 1, chunks do
		local chunk = part(Vector3.new(math.random(2, 7), math.random(2, 5), math.random(2, 7)), colors[i % 3 + 1])
		local angle = i / chunks * math.pi * 2 + math.random()
		local reach, height = math.random(30, 80), math.random(20, 55)
		local goal = at + Vector3.new(math.cos(angle) * reach, 1, math.sin(angle) * reach)
		task.spawn(function()
			animate(0.7 + math.random() * 0.5, function(a)
				chunk.CFrame = CFrame.new(at:Lerp(goal, a) + Vector3.new(0, math.sin(a * math.pi) * height, 0))
					* CFrame.Angles(a * 7, a * 5, 0)
			end)
			tween(chunk, 1.5, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(chunk, 1.6)
		end)
	end
	for i = 1, chunks / 2 do
		local angle = i / chunks * math.pi * 4
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local puff = part(Vector3.one * 10, Color3.fromRGB(200, 185, 160))
		puff.Shape = Enum.PartType.Ball
		puff.Transparency = 0.35
		puff.Position = at + dir * 20
		tween(puff, 1.1, { Size = Vector3.one * 28, Position = at + dir * 65 + Vector3.new(0, 8, 0), Transparency = 1 })
		Debris:AddItem(puff, 1.2)
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.Focus.Position - at).Magnitude <= reachShake then
		Feedback.shake(shake, 0.5)
	end
end

-- contagem escrita acima da placa da zona
local function countdown(anchor: Part, radius: number, seconds: number)
	local sign, height = radius * 0.5, radius * 0.4
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(radius, height)
	gui.StudsOffset = Vector3.new(0, sign + 4 + height / 2, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	gui.Parent = anchor
	local label = textLabel(gui, "", CHARGE)
	task.spawn(animate, seconds, function(a: number)
		label.Text = `STAY IN! {math.max(math.ceil(seconds * (1 - a)), 1)}`
	end)
end

-- o modelo despenca do céu durante DIVE; `spin` = voltas enquanto cai
local function dive(model: Model, to: CFrame, spin: number)
	local lean = math.random() * math.pi * 2
	local from = to.Position + Vector3.new(math.cos(lean) * 120, SKY, math.sin(lean) * 120)
	animate(DIVE, function(a)
		model:PivotTo(CFrame.new(from:Lerp(to.Position, a)) * to.Rotation * CFrame.Angles((1 - a) * spin, 0, 0))
	end)
end

local cows: { Model } = {} -- no chão, da mais antiga para a mais nova

-- zona pisca com contagem; no 1 a vaca despenca, quica e fica ali até o evento acabar
local function cow(x: number, y: number, z: number, seconds: number, stay: number)
	local mark = zone(x, y, z, drop.CowRadius)
	countdown(mark, drop.CowRadius, seconds)
	task.delay(seconds - DIVE, function()
		local model = actor("Cow", COW_SIZE)
		local rest = CFrame.new(x, y + COW_SIZE * 0.35, z) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
		if model then
			dive(model, rest, 2)
		else
			task.wait(DIVE)
		end
		mark:Destroy()
		impact(Vector3.new(x, y, z), drop.CowRadius, 24, 2.5, SHAKE_REACH)
		if model == nil then
			return
		end
		animate(0.6, function(a)
			model:PivotTo(rest + Vector3.new(0, math.abs(math.sin(a * math.pi * 2)) * (1 - a) * 18, 0))
		end)
		table.insert(cows, model)
		if #cows > MAX_COWS then
			table.remove(cows, 1):Destroy()
		end
		task.wait(math.max(stay - seconds, 3))
		local i = table.find(cows, model)
		if i then
			table.remove(cows, i)
			model:Destroy()
		end
	end)
end

-- zona pisca com contagem; no 1 o meteoro dos Objects despenca do céu e explode
local function meteor(x: number, y: number, z: number, seconds: number)
	local ground = Vector3.new(x, y, z)
	local mark = zone(x, y, z, drop.MeteorRadius)
	countdown(mark, drop.MeteorRadius, seconds)
	task.delay(seconds - DIVE, function()
		local model = actor("Meteor", METEOR_SIZE)
		if model then
			local trail = WindEffects.meteorTrail(model)
			if trail then
				WindEffects.setMeteorTrail(trail, true, true)
			end
			dive(model, CFrame.new(ground), 6)
			model:Destroy()
		else
			task.wait(DIVE)
		end
		mark:Destroy()
		boom(x, y, z, drop.MeteorRadius)
		boom(x, y, z, drop.MeteorRadius * 0.55, Color3.fromRGB(255, 70, 20))
		impact(ground, drop.MeteorRadius, 10, 1.2, drop.MeteorRadius * 3)
	end)
end

-- tubarão sai do chão em arco e cai em (x, z)
local function jump(x: number, y: number, z: number, seconds: number)
	local model = actor("Shark", SHARK_SIZE)
	if model == nil then
		return
	end
	local angle = math.random() * math.pi * 2
	local from = Vector3.new(x + math.cos(angle) * 30, y - 10, z + math.sin(angle) * 30)
	local to = Vector3.new(x * 2 - from.X, y - 10, z * 2 - from.Z)
	local function at(a: number): Vector3
		return from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * SHARK_SIZE, 0)
	end
	task.spawn(function()
		animate(seconds, function(a)
			model:PivotTo(face(at(a), at(a + 0.04)))
		end)
		boom(x, y, z, SHARK_SIZE * 0.6, SHALLOW)
		model:Destroy()
	end)
end

-- poças: água que anda pela cidade, com o tubarão nadando e pulando dentro
type Pool = { Route: { number }, Remove: () -> () }
local pools: { [number]: Pool } = {}

local function addPool(route: { number }): Pool
	local radius = drop.SharkRadius
	local anchor = anchorAt(Vector3.new(route[2], route[3] + LIFT, route[4]))
	alertSign(anchor, 40)
	local deep = disc(radius, WATER, 0.5, 1, anchor)
	local shallow = disc(radius * 0.65, SHALLOW, 0.7, 2, anchor)
	local ripples = { disc(radius, FOAM, 0.5, 3, anchor), disc(radius, FOAM, 0.5, 3, anchor) }
	local foam: { SphereHandleAdornment } = {}
	for i = 1, FOAM_DOTS do
		foam[i] = ball(3, FOAM, 4, anchor)
	end
	-- carga: borda branca fixa (a meta), amarelo enchendo do centro até ela e a contagem escrita
	local goal = disc(radius + 4, Color3.new(1, 1, 1), 0, 6, anchor)
	goal.InnerRadius = radius - 3
	local filling = disc(1, CHARGE, 0.45, 5, anchor)
	local front = disc(1, CHARGE, 0, 7, anchor)
	local timerGui = Instance.new("BillboardGui")
	timerGui.Size = UDim2.fromScale(70, 16)
	timerGui.StudsOffset = Vector3.new(0, 54, 0) -- acima da placa (vai até 42)
	timerGui.AlwaysOnTop = true
	timerGui.Adornee = anchor
	timerGui.Parent = anchor
	local timer = textLabel(timerGui, "", Color3.new(1, 1, 1))
	local model = actor("Shark", SHARK_SIZE)
	local alive = true
	local pool: Pool
	pool = {
		Route = route,
		Remove = function()
			alive = false
			anchor:Destroy()
			if model then
				model:Destroy()
			end
		end,
	}
	task.spawn(function()
		local nextJump = os.clock() + math.random(3, 9)
		while alive do
			local now = os.clock()
			local r = pool.Route
			local c = Vector3.new(r[2], r[3], r[4])
				:Lerp(Vector3.new(r[5], r[6], r[7]), AdminDrop.progress(r[8], r[9], Workspace:GetServerTimeNow())) + Vector3.new(
				0,
				LIFT,
				0
			)
			anchor.Position = c
			deep.CFrame = flat(c + Vector3.new(0, 0.5, 0))
			shallow.CFrame = flat(c + Vector3.new(0, 0.7, 0))
			for i, p in ripples do
				local a = (now * 0.35 + i / #ripples) % 1
				p.Radius = math.max(radius * a, 4)
				p.InnerRadius = p.Radius - 3
				p.Transparency = 0.5 + 0.5 * a
				p.CFrame = flat(c + Vector3.new(0, 0.9 + i * 0.05, 0))
			end
			for i, p in foam do
				local angle = i / FOAM_DOTS * math.pi * 2
				local wave = math.sin(now * 3 + i * 1.7)
				p.Radius = 3 + wave
				p.CFrame = CFrame.new(c + Vector3.new(math.cos(angle) * radius, 0.5 + wave, math.sin(angle) * radius))
			end
			local _, fill = AdminDrop.cycle(r[10], drop.Charge, Workspace:GetServerTimeNow())
			local color = if fill > 0.75 then RED else CHARGE
			goal.CFrame = flat(c + Vector3.new(0, 1.2, 0))
			filling.Radius = math.max(radius * fill, 4)
			filling.Color3 = color
			filling.CFrame = flat(c + Vector3.new(0, 1.3, 0))
			front.Radius = filling.Radius
			front.InnerRadius = math.max(filling.Radius - 5, 0)
			front.Color3 = color
			front.CFrame = flat(c + Vector3.new(0, 1.4, 0))
			timer.Text = `STAY IN! {math.ceil(drop.Charge * (1 - fill))}`
			timer.TextColor3 = color
			local function swim(a: number): Vector3
				return c + Vector3.new(math.cos(a) * radius * 0.55, 2, math.sin(a) * radius * 0.6)
			end
			if model then
				model:PivotTo(face(swim(now * 0.6), swim(now * 0.6 + 0.1)))
			end
			if now >= nextJump then
				nextJump = now + math.random(5, 11)
				jump(c.X + math.random(-45, 45), c.Y, c.Z + math.random(-45, 45), drop.Jump)
			end
			task.wait()
		end
	end)
	return pool
end

local function syncPools()
	local json = ReplicatedStorage:GetAttribute("AdminSharkPools")
	local list = if type(json) == "string" then HttpService:JSONDecode(json) else {}
	local keep: { [number]: boolean } = {}
	for _, route in list do
		local id = route[1]
		keep[id] = true
		if pools[id] then
			pools[id].Route = route
		else
			pools[id] = addPool(route)
		end
	end
	for id, pool in pools do
		if not keep[id] then
			pool.Remove()
			pools[id] = nil
		end
	end
end

-- "+150 SCRAP" subindo no meio da tela (o anterior sai para não empilhar)
local popup: ScreenGui? = nil
local function reward(text: string)
	if popup then
		popup:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "EventReward"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.36)
	holder.Size = UDim2.fromScale(0.5, 0.07)
	holder.Parent = gui
	local label = textLabel(holder, text, Color3.fromRGB(255, 226, 90))
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	popup = gui
	tween(holder, 1.4, { Position = UDim2.fromScale(0.5, 0.29) })
	tween(
		label,
		1.4,
		{ TextTransparency = 1, TextStrokeTransparency = 1 },
		Enum.EasingStyle.Quint,
		Enum.EasingDirection.In
	)
	Debris:AddItem(gui, 1.5)
end

function AdminFxClient.init()
	Remotes.event(Remotes.Names.Events.AdminFx).OnClientEvent
		:Connect(function(kind: string, x: number, z: number, y: number, stay: number, seconds: number)
			if kind == "Meteor" then
				meteor(x, y + LIFT, z, seconds)
			elseif kind == "Cow" then
				cow(x, y + LIFT, z, seconds, stay)
			elseif kind == "SharkJump" then
				jump(x, y + LIFT, z, seconds)
			end
		end)
	Remotes.event(Remotes.Names.Events.AdminReward).OnClientEvent:Connect(reward)
	ReplicatedStorage:GetAttributeChangedSignal("AdminSharkPools"):Connect(syncPools)
	syncPools()
end

return AdminFxClient
