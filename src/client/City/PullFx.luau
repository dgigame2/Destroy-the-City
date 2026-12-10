--!strict
-- Animação do PULL (clique do tornado): fios de vento vêm da frente espiralando para dentro do tornado
-- (Pull.PullSeconds) e no fim um pop (micro explosão). Só desenho: o servidor decide dano, alcance e carga.
-- Também mostra, para o jogador local, o anel no chão crescendo enquanto ele segura o botão.
-- Custo: poucas Parts por uso, x QualityTier.Particles x Effects (Options); OtherFx desligado esconde a dos outros.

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
	Ring: BasePart?,
}

local active: { Active } = {}
local folder: Folder? = nil
local chargeRing: BasePart? = nil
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

local function onFx(userId: any, dx: any, dz: any, charge: any)
	if userId ~= Players.LocalPlayer.UserId and not Options.get().OtherFx then
		return
	end
	local player = Players:GetPlayerByUserId(userId)
	local root = player and rootOf(player)
	local x, z = Pvp.direction(dx, dz)
	if player == nil or root == nil or x == nil or z == nil then
		return
	end
	-- som do puxão: o seu cheio; o dos outros mais baixo quanto mais longe (SfxConfig, sessão sfx)
	if player == Players.LocalPlayer then
		Feedback.play("PullTap", { NoNumber = true })
	else
		local mine = rootOf(Players.LocalPlayer)
		local volume = if mine then math.clamp(1 - (mine.Position - root.Position).Magnitude / 200, 0, 1) * 0.6 else 0
		if volume > 0 then
			Feedback.play("PullTap", { NoNumber = true, Volume = volume })
		end
	end
	local reachMult = Pvp.pullPower(pcfg, math.clamp(tonumber(charge) or 0, 0, 1))
	local radius = radiusOf(player)
	local reach = (radius * pcfg.Burst.Reach + pcfg.Burst.ReachExtra) * reachMult
	local count = math.max(
		fx.MinStreaks,
		math.floor(fx.Streaks * QualityTier.current().Particles * (Options.get().Effects / 100) + 0.5)
	)
	local streaks = {}
	local aim = math.atan2(z, x)
	local cone = math.acos(pcfg.Burst.MinDot)
	for i = 1, count do
		local p = part(Enum.PartType.Block, color)
		p.Size = Vector3.new(radius * fx.Thickness, radius * fx.Thickness, radius * fx.Length)
		p.Transparency = 1
		table.insert(streaks, {
			Part = p,
			Angle = aim + cone * (2 * (i - 0.5) / count - 1), -- espalhados pelo cone da frente
			Dist = reach * (0.75 + 0.25 * math.random()),
			Height = radius * (0.2 + 0.8 * math.random()),
		})
	end
	table.insert(active, {
		Root = root,
		Radius = radius,
		Reach = reach,
		ReachMult = reachMult,
		Dir = Vector3.new(x, 0, z),
		Age = 0,
		Streaks = streaks,
	})
end

local function clear(a: Active)
	for _, s in a.Streaks do
		s.Part:Destroy()
	end
	if a.Pop then
		a.Pop:Destroy()
	end
	if a.Ring then
		a.Ring:Destroy()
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
				local angle = s.Angle + fx.Spin * eased
				local dist = s.Dist + (a.Radius * 0.3 - s.Dist) * eased
				local pos =
					Vector3.new(center.X + math.cos(angle) * dist, floor + s.Height, center.Z + math.sin(angle) * dist)
				local ahead = Vector3.new(center.X, floor + s.Height, center.Z)
				s.Part.CFrame = CFrame.lookAt(pos, if (ahead - pos).Magnitude > 1e-3 then ahead else pos + a.Dir)
				s.Part.Transparency = 0.7 - 0.5 * t
			end
		else
			-- fase 2: pop (micro explosão) na frente do tornado
			if a.Pop == nil then
				for _, s in a.Streaks do
					s.Part.Transparency = 1
				end
				a.Pop = part(Enum.PartType.Ball, popColor)
				a.Ring = part(Enum.PartType.Cylinder, color)
			end
			local t = math.clamp((a.Age - pullTime) / fx.PopSeconds, 0, 1)
			local spot = center + a.Dir * a.Radius
			local size = a.Radius * fx.PopSize * (0.4 + 0.6 * t) * a.ReachMult
			local pop = a.Pop :: BasePart
			pop.Size = Vector3.one * size
			pop.CFrame = CFrame.new(spot.X, floor + a.Radius * 0.5, spot.Z)
			pop.Transparency = 0.35 + 0.65 * t
			local ring = a.Ring :: BasePart
			ring.Size = Vector3.new(0.3, size * 1.6, size * 1.6)
			ring.CFrame = CFrame.new(spot.X, floor + 0.3, spot.Z) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Transparency = 0.5 + 0.5 * t
		end
	end
	-- anel de carga do jogador local (segurando o PULL)
	local ring = chargeRing
	if ring then
		local root = rootOf(Players.LocalPlayer)
		if root == nil then
			ring.Transparency = 1
			return
		end
		local held = Workspace:GetServerTimeNow() - chargeStart
		local charge = Pvp.pullCharge(pcfg, held)
		if not chargeSounded and held > pcfg.Pull.TapSeconds then
			chargeSounded = true
			chargeSound = Feedback.play("PullCharge", { NoNumber = true })
		end
		local reach = (radiusOf(Players.LocalPlayer) * pcfg.Burst.Reach + pcfg.Burst.ReachExtra)
			* (Pvp.pullPower(pcfg, charge))
		ring.Size = Vector3.new(0.2, reach * 2, reach * 2)
		ring.CFrame = CFrame.new(root.Position.X, ground(root) + 0.2, root.Position.Z)
			* CFrame.Angles(0, 0, math.pi / 2)
		ring.Transparency = if charge >= 1
			then fx.ChargeAlpha - 0.2 * (math.sin(os.clock() * 20) + 1) / 2 -- carga cheia: pisca
			else fx.ChargeAlpha + (1 - fx.ChargeAlpha) * (1 - charge)
	end
end

-- Jogador local apertou / soltou o PULL (só o anel de carga; a carga que vale é a do servidor).
function PullFx.charging(on: boolean)
	if on and chargeRing == nil then
		chargeStart = Workspace:GetServerTimeNow()
		local ring = part(Enum.PartType.Cylinder, color)
		ring.Transparency = 1
		chargeRing = ring
	elseif not on and chargeRing then
		local charge = Pvp.pullCharge(pcfg, Workspace:GetServerTimeNow() - chargeStart)
		chargeRing:Destroy()
		chargeRing = nil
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
