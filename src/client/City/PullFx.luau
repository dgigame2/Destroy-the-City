--!strict
-- Animação do PULL (clique do tornado): fios de vento vêm da frente espiralando para dentro do tornado
-- (Pull.PullSeconds) e no fim um pop (micro explosão). Só desenho: o servidor decide dano, alcance e carga.
-- Soltar com carga: os fios vêm de TODOS os lados. Segurando (jogador local): vento girando no pé do tornado,
-- no mesmo sentido dele, entrando para dentro. NUNCA desenha disco/anel Neon no chão (virava mancha branca).
-- Custo: poucas Parts por uso, x QualityTier.Particles x Effects (Options), teto MaxOwn/MaxOthers por nível de
-- gráfico; OtherFx desligado esconde a dos outros.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pvp = require(Shared.Logic.Pvp)
local PvpConfig = require(Shared.Config.PvpConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local Feedback = require(script.Parent.Parent.Feedback)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local PullFx = {}

local pcfg = PvpConfig :: Pvp.Config
local tcfg = TornadoConfig :: Tornado.Config
local fx = PvpConfig.PullFx
local color = Color3.fromRGB(table.unpack(fx.Color))
local popColor = Color3.fromRGB(table.unpack(fx.PopColor))

type Streak = { Part: BasePart, Angle: number, Dist: number, Height: number }
type Active = {
	Root: BasePart,
	Radius: number,
	Reach: number,
	ReachMult: number,
	Dir: Vector3,
	Age: number,
	Streaks: { Streak },
	Pop: BasePart?,
	Own: boolean,
	Spin: number, -- radianos girados até entrar (já com o sentido do tornado)
}

local active: { Active } = {}
local folder: Folder? = nil
local swirl: { Streak }? = nil -- vento do pé do tornado enquanto o jogador local segura
local chargeStart = 0
local chargeSound: Sound? = nil -- loop do segurar (SfxConfig.PullCharge); só depois do tempo de toque
local chargeSounded = false

local function holder(): Folder
	if folder == nil or folder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "PullFx"
		f.Parent = Workspace
		folder = f
	end
	return folder :: Folder
end

local function part(shape: Enum.PartType, tint: Color3): BasePart
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = tint
	p.Parent = holder()
	return p
end

local function radiusOf(player: Player): number
	return Tornado.radius(tcfg, (player:GetAttribute("TornadoLevel") :: number?) or 1)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function ground(root: BasePart): number
	return root.Position.Y - TornadoConfig.RootToGround
end

-- Põe um fio a `dist` do centro, no `angle` (plano X/Z), sempre acima do chão, apontado para onde ele gira
-- (sentido do tornado) e um pouco para dentro.
local function place(p: BasePart, center: Vector3, floor: number, angle: number, dist: number, height: number)
	local c, s = math.cos(angle), math.sin(angle)
	local pos = Vector3.new(center.X + c * dist, floor + math.max(height, fx.MinHeight), center.Z + s * dist)
	local along = Vector3.new(-s * fx.SpinDir - c * 0.4, 0, c * fx.SpinDir - s * 0.4)
	p.CFrame = CFrame.lookAt(pos, pos + along)
end

local function streakCount(base: number): number
	local scale = QualityTier.current().Particles * (Options.get().Effects / 100)
	return math.max(fx.MinStreaks, math.floor(base * scale + 0.5))
end

local function newStreak(radius: number, angle: number, dist: number, height: number): Streak
	local p = part(Enum.PartType.Block, color)
	p.Size = Vector3.new(radius * fx.Thickness, radius * fx.Thickness, radius * fx.Length)
	p.Transparency = 1
	return { Part = p, Angle = angle, Dist = dist, Height = height }
end

local function onFx(userId: any, dx: any, dz: any, charge: any)
	local own = userId == Players.LocalPlayer.UserId
	if not own and not Options.get().OtherFx then
		return
	end
	local player = Players:GetPlayerByUserId(userId)
	local root = player and rootOf(player)
	local x, z = Pvp.direction(dx, dz)
	if player == nil or root == nil or x == nil or z == nil then
		return
	end
	-- som do puxão: o seu cheio; o dos outros mais baixo quanto mais longe (SfxConfig, sessão sfx)
	if own then
		Feedback.play("PullTap", { NoNumber = true })
	else
		local mine = rootOf(Players.LocalPlayer)
		local volume = if mine then math.clamp(1 - (mine.Position - root.Position).Magnitude / 200, 0, 1) * 0.6 else 0
		if volume > 0 then
			Feedback.play("PullTap", { NoNumber = true, Volume = volume })
		end
	end
	-- teto de efeitos ao mesmo tempo (meus x dos outros) por nível de gráfico
	local tier = QualityTier.current()
	local running = 0
	for _, a in active do
		if a.Own == own then
			running += 1
		end
	end
	if running >= (if own then tier.MaxOwn else tier.MaxOthers) then
		return
	end
	local charged = math.clamp(tonumber(charge) or 0, 0, 1)
	local reachMult = Pvp.pullPower(pcfg, charged)
	local radius = radiusOf(player)
	local reach = (radius * pcfg.Burst.Reach + pcfg.Burst.ReachExtra) * reachMult
	local full = charged >= fx.ReleaseMinCharge -- soltou depois de carregar: em volta do tornado inteiro
	local count = streakCount(if full then fx.ReleaseStreaks else fx.Streaks)
	local streaks = {}
	local aim = math.atan2(z, x)
	local cone = math.acos(pcfg.Burst.MinDot)
	for i = 1, count do
		-- toque: espalhados pelo cone da frente; carregado: volta inteira
		local angle = if full then aim + 2 * math.pi * (i - 0.5) / count else aim + cone * (2 * (i - 0.5) / count - 1)
		table.insert(
			streaks,
			newStreak(radius, angle, reach * (0.75 + 0.25 * math.random()), radius * (0.2 + 0.8 * math.random()))
		)
	end
	table.insert(active, {
		Root = root,
		Radius = radius,
		Reach = reach,
		ReachMult = reachMult,
		Dir = Vector3.new(x, 0, z),
		Age = 0,
		Streaks = streaks,
		Own = own,
		Spin = fx.SpinDir * (if full then fx.ReleaseSpin else fx.Spin),
	})
end

local function clear(a: Active)
	for _, s in a.Streaks do
		s.Part:Destroy()
	end
	if a.Pop then
		a.Pop:Destroy()
	end
end

local function step(dt: number)
	local pullTime = pcfg.Pull.PullSeconds
	for i = #active, 1, -1 do
		local a = active[i]
		a.Age += dt
		if a.Root.Parent == nil or a.Age > pullTime + fx.PopSeconds then
			clear(a)
			table.remove(active, i)
			continue
		end
		local center = a.Root.Position
		local floor = ground(a.Root)
		if a.Age < pullTime then
			-- fase 1: fios entram em espiral (acelerando) até o funil
			local t = a.Age / pullTime
			local eased = t * t
			for _, s in a.Streaks do
				local dist = s.Dist + (a.Radius * 0.3 - s.Dist) * eased
				place(s.Part, center, floor, s.Angle + a.Spin * eased, dist, s.Height)
				s.Part.Transparency = 0.7 - 0.5 * t
			end
		else
			-- fase 2: pop (micro explosão) na frente do tornado, sempre acima do chão
			if a.Pop == nil then
				for _, s in a.Streaks do
					s.Part.Transparency = 1
				end
				a.Pop = part(Enum.PartType.Ball, popColor)
			end
			local t = math.clamp((a.Age - pullTime) / fx.PopSeconds, 0, 1)
			local spot = center + a.Dir * a.Radius
			local size = a.Radius * fx.PopSize * (0.4 + 0.6 * t) * a.ReachMult
			local pop = a.Pop :: BasePart
			pop.Size = Vector3.one * size
			pop.CFrame = CFrame.new(spot.X, floor + size * 0.5 + 0.5, spot.Z)
			pop.Transparency = 0.5 + 0.5 * t
		end
	end
	-- vento girando no pé do tornado (jogador local segurando o PULL)
	local ring = swirl
	if ring then
		local root = rootOf(Players.LocalPlayer)
		local held = Workspace:GetServerTimeNow() - chargeStart
		local charge = Pvp.pullCharge(pcfg, held)
		local show = root ~= nil and held > pcfg.Pull.TapSeconds -- toque rápido não mostra nada
		if show and not chargeSounded then
			chargeSounded = true
			chargeSound = Feedback.play("PullCharge", { NoNumber = true })
		end
		local center = if root then root.Position else Vector3.zero
		local floor = if root then ground(root) else 0
		local radius = radiusOf(Players.LocalPlayer)
		local clock = os.clock()
		for i, s in ring do
			if not show then
				s.Part.Transparency = 1
				continue
			end
			local phase = (clock / fx.SwirlLoop + (i - 1) / #ring) % 1 -- 0 = fora, 1 = chegou no tornado
			local angle = s.Angle + fx.SpinDir * fx.SwirlSpeed * clock
			local dist = radius * (fx.SwirlOut + (fx.SwirlIn - fx.SwirlOut) * phase)
			place(s.Part, center, floor, angle, dist, s.Height)
			s.Part.Transparency = 1 - math.sin(math.pi * phase) * (0.45 + 0.35 * charge) -- aparece e some nas pontas
		end
	end
end

-- Jogador local apertou / soltou o PULL (só o vento do segurar; a carga que vale é a do servidor).
function PullFx.charging(on: boolean)
	if on and swirl == nil then
		chargeStart = Workspace:GetServerTimeNow()
		local radius = radiusOf(Players.LocalPlayer)
		local list: { Streak } = {}
		local count = streakCount(fx.Swirl)
		for i = 1, count do
			table.insert(list, newStreak(radius, 2 * math.pi * (i - 1) / count, 0, radius * 0.4))
		end
		swirl = list
	elseif not on and swirl then
		local charge = Pvp.pullCharge(pcfg, Workspace:GetServerTimeNow() - chargeStart)
		for _, s in swirl do
			s.Part:Destroy()
		end
		swirl = nil
		if chargeSound then
			chargeSound:Stop()
		end
		chargeSound = nil
		chargeSounded = false
		if charge > 0 then -- segurou: som de soltar, mais grave quanto mais carga
			Feedback.play("PullRelease", { NoNumber = true, Pitch = 1 - 0.1 * charge })
		end
	end
end

function PullFx.init()
	Remotes.unreliable(Remotes.Names.Unreliable.BurstFx).OnClientEvent:Connect(onFx)
	RunService.RenderStepped:Connect(step)
end

return PullFx
