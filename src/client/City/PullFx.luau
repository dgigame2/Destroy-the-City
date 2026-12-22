--!strict
-- Animação do PULL (clique do tornado): fitas de vento abraçam o funil e entram em espiral (Pull.PullSeconds) e no fim
-- sai uma onda de choque suspensa (dupla com carga). Segurando (jogador local): anéis de vento em volta do pé do
-- tornado apertam até a carga cheia. Só desenho: o servidor decide dano, alcance e carga. Nada encosta no chão.
-- Malhas: SkillAssets/PullFx (assets/blender/PullFx). Poses: Logic/PullPose. Números: PvpConfig.PullFx.
-- Custo: as malhas são reaproveitadas de um quadro para o outro (pool por malha); sem PULL na tela não há peça no mapa
-- nem conexão ligada. Quantidade x QualityTier.Particles x Effects (Options), teto MaxOwn/MaxOthers por nível de
-- gráfico; OtherFx desligado esconde a dos outros.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PullPose = require(Shared.Logic.PullPose)
local Pvp = require(Shared.Logic.Pvp)
local PvpConfig = require(Shared.Config.PvpConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local Feedback = require(script.Parent.Parent.Feedback)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local VisualModels = require(script.Parent.VisualModels)

local PullFx = {}

local pcfg = PvpConfig :: Pvp.Config
local tcfg = TornadoConfig :: Tornado.Config
local fx = PvpConfig.PullFx
local poses = (fx :: any) :: PullPose.Config

type Active = {
	Root: BasePart,
	Radius: number,
	Tall: number, -- altura da forma / raio
	Reach: number,
	Charge: number, -- 0 = toque
	Dir: Vector3,
	Age: number,
	Own: boolean,
}
type Hold = { Turned: number, Held: number, Released: number? } -- Released = segundos desde que soltou
type Pool = { Parts: { MeshPart }, Glows: { SurfaceAppearance | false }, Used: number }

local active: { Active } = {}
local pools: { [string]: Pool } = {}
local template: Model? = nil
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil
local hold: Hold? = nil -- vento do segurar (jogador local)
local chargeStart = 0
local chargeSound: Sound? = nil -- loop do segurar (SfxConfig.PullCharge); só depois do tempo de toque
local chargeSounded = false

-- Próxima malha livre do pool neste quadro (cria se faltar). Sem o modelo no place: nil (só não desenha).
local function take(mesh: string): (MeshPart?, SurfaceAppearance | false)
	local pool = pools[mesh]
	if pool == nil then
		pool = { Parts = {}, Glows = {}, Used = 0 }
		pools[mesh] = pool
	end
	local index = pool.Used + 1
	if pool.Parts[index] == nil then
		template = template or VisualModels.clone("PullFx")
		local source = template and template:FindFirstChild(mesh)
		if source == nil or not source:IsA("MeshPart") then
			return nil, false
		end
		local p = source:Clone()
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = folder
		pool.Parts[index] = p
		pool.Glows[index] = p:FindFirstChildOfClass("SurfaceAppearance") or false
	end
	pool.Used = index
	return pool.Parts[index], pool.Glows[index]
end

-- Desenha uma peça da PullPose. `frame` = pé do funil virado para o golpe (RightVector = direção do ataque).
local frame = CFrame.identity
local function draw(
	mesh: string,
	forward: number,
	height: number,
	theta: number,
	tilt: number,
	inner: number,
	sx: number,
	sy: number,
	sz: number,
	alpha: number,
	flash: number
)
	local p, glow = take(mesh)
	if p == nil then
		return
	end
	local piece = (fx.Pieces :: any)[mesh]
	local size, center = piece.Size, piece.Center
	p.Size = Vector3.new(size[1] * sx, size[2] * sy, size[3] * sz)
	p.CFrame = frame
		* CFrame.new(forward, height, 0)
		* CFrame.Angles(0, theta, 0)
		* CFrame.Angles(0, 0, math.rad(tilt))
		* CFrame.Angles(0, inner, 0)
		* CFrame.new(center[1] * sx, center[2] * sy, center[3] * sz)
	p.Transparency = math.clamp(1 - alpha, 0.02, 1) -- 0 exato troca o modo de mistura e serrilha a borda da textura
	if glow then
		glow.EmissiveStrength = fx.Glow * (1 + fx.FlashGlow * flash)
	end
end

-- raio do DESENHO: o maior entre o raio do jogo e a largura do modelo, vezes Grow (o alcance do golpe não muda)
local function radiusOf(player: Player): number
	local radius = Tornado.radius(tcfg, (player:GetAttribute("TornadoLevel") :: number?) or 1)
	return math.max(radius, (player:GetAttribute("TornadoHalfWidth") :: number?) or 0) * fx.Grow
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function ground(root: BasePart): number
	return root.Position.Y - TornadoConfig.RootToGround
end

local function qualityScale(): number
	return QualityTier.current().Particles * (Options.get().Effects / 100)
end

local step: (dt: number) -> ()

-- Liga o desenho; `step` desliga sozinho quando não sobra nada.
local function wake()
	if connection then
		return
	end
	local f = folder or Instance.new("Folder")
	f.Name = "PullFx"
	f.Parent = Workspace
	folder = f
	connection = RunService.RenderStepped:Connect(step)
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
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local real = Tornado.radius(tcfg, level)
	table.insert(active, {
		Root = root,
		Radius = radius,
		Tall = TornadoConfig.Forms[Tornado.form(tcfg, level)].Height * real / radius, -- altura não engorda junto
		Reach = (math.max(radius, real) * pcfg.Burst.Reach + pcfg.Burst.ReachExtra) * reachMult,
		Charge = if charged >= fx.ReleaseMinCharge then charged else 0,
		Dir = Vector3.new(x, 0, z),
		Age = 0,
		Own = own,
	})
	wake()
end

function step(dt: number)
	for _, pool in pools do
		pool.Used = 0
	end
	local pullTime = pcfg.Pull.PullSeconds
	local scale = qualityScale()
	for i = #active, 1, -1 do
		local a = active[i]
		a.Age += dt
		if a.Root.Parent == nil or a.Age >= pullTime + fx.Shock.Seconds then
			table.remove(active, i)
			continue
		end
		local at = a.Root.Position
		frame = CFrame.fromMatrix(Vector3.new(at.X, ground(a.Root), at.Z), a.Dir, Vector3.yAxis)
		PullPose.strike(poses, a.Age, pullTime, a.Radius, a.Tall, a.Reach, a.Charge, scale, draw)
	end
	-- vento em volta do pé do tornado (jogador local segurando o PULL)
	local h = hold
	if h then
		local fade = 0
		if h.Released then
			h.Released += dt
			fade = h.Released / fx.ReleaseFade
		else
			h.Held = Workspace:GetServerTimeNow() - chargeStart
			h.Turned += PullPose.curve(poses.Charge.Spin, h.Held) * dt
			if h.Held > pcfg.Pull.TapSeconds and not chargeSounded then
				chargeSounded = true
				chargeSound = Feedback.play("PullCharge", { NoNumber = true })
			end
		end
		local root = rootOf(Players.LocalPlayer)
		if fade >= 1 then
			hold = nil
		elseif root then
			local at = root.Position
			frame = CFrame.new(at.X, ground(root), at.Z)
			PullPose.charging(poses, h.Held, h.Turned, fade, radiusOf(Players.LocalPlayer), scale, draw)
		end
	end
	-- peças que sobraram do quadro anterior
	for _, pool in pools do
		for i = pool.Used + 1, #pool.Parts do
			pool.Parts[i].Transparency = 1
		end
	end
	if #active == 0 and hold == nil and connection then
		connection:Disconnect()
		connection = nil
		if folder then
			folder.Parent = nil -- o pool fica guardado fora do mapa
		end
	end
end

-- Jogador local apertou / soltou o PULL (só o vento do segurar; a carga que vale é a do servidor).
function PullFx.charging(on: boolean)
	if on and (hold == nil or hold.Released) then
		chargeStart = Workspace:GetServerTimeNow()
		hold = { Turned = 0, Held = 0 }
		wake()
	elseif not on and hold and hold.Released == nil then
		local charge = Pvp.pullCharge(pcfg, Workspace:GetServerTimeNow() - chargeStart)
		hold.Released = 0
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
	-- sem a textura carregada a onda aparece como uma faixa opaca no primeiro PULL
	template = VisualModels.clone("PullFx")
	if template then
		task.spawn(function()
			ContentProvider:PreloadAsync({ template })
		end)
	end
end

return PullFx
