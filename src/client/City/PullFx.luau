--!strict
-- Animação do PULL (clique do tornado): fitas de vento abraçam o funil e entram em espiral (Pull.PullSeconds) e no fim
-- sai uma onda de choque suspensa (dupla com carga). Segurando (qualquer jogador): disco no chão do tamanho do círculo
-- que o servidor usa, vento correndo da borda até o tornado e destroços das construções; no seu, também a linha da borda.
-- O dos outros vem do atributo PullHold. Só desenho: o servidor decide dano, alcance e carga.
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
local SurfaceFallback = require(script.Parent.SurfaceFallback)
local Pvp = require(Shared.Logic.Pvp)
local PvpConfig = require(Shared.Config.PvpConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)
local Tornadoes = require(Shared.Tornadoes)

local Feedback = require(script.Parent.Parent.Feedback)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local CityClient = require(script.Parent.CityClient)
local Outline = require(script.Parent.SkillRangeOutline)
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
type Lines = { Edge: Outline.State, Inflow: Outline.State, Rival: Outline.State }
type Hold = {
	Start: number, -- hora do servidor em que a carga começa
	Turned: number,
	Held: number,
	Released: number?, -- segundos desde que soltou
	NextDebris: number,
	Floor: number, -- chão mais alto dentro do disco
	NextFloor: number,
	Disc: BasePart,
	Lines: Lines?, -- só no do jogador local
}
type Pool = { Parts: { MeshPart }, Glows: { SurfaceAppearance | false }, Used: number }

local active: { Active } = {}
local pools: { [string]: Pool } = {}
local template: Model? = nil
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil
local holds: { [Player]: Hold } = {} -- quem está segurando o PULL (e quem acabou de soltar, até sumir)
local chargeSound: Sound? = nil -- loop do segurar (SfxConfig.PullCharge); só depois do tempo de toque
local nextChargeSound = 0 -- o som da sucção recomeça enquanto segura
local CHARGE_SOUND = 1.06 -- duração dele (SfxConfig.PullCharge)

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
		SurfaceFallback.watch(p)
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
	if glow and glow.Parent then
		glow.EmissiveStrength = fx.Glow * (1 + fx.FlashGlow * flash)
	end
end

-- raio do DESENHO: o maior entre o raio do jogo e a largura do modelo, vezes Grow (o alcance do golpe não muda)
local function radiusOf(player: Player): number
	local radius = Tornado.radius(tcfg, (player:GetAttribute("TornadoLevel") :: number?) or 1)
	return math.max(radius, (player:GetAttribute("TornadoHalfWidth") :: number?) or 0) * fx.Grow
end

local function rootOf(player: Player): BasePart?
	return Tornadoes.root(player)
end

local function ground(root: BasePart): number
	return root.Position.Y - TornadoConfig.RootToGround
end

-- Topo do chão mais alto dentro do círculo: terrenos em degraus (praças, aeroporto) não cortam o disco.
local floorParams: OverlapParams? = nil
local function highestFloor(at: Vector3, radius: number): number
	local city = Workspace:FindFirstChild("City")
	local floor = city and city:FindFirstChild("Ground")
	if floor == nil then
		return at.Y
	end
	local params = floorParams
	if params == nil then
		params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		floorParams = params
	end
	(params :: OverlapParams).FilterDescendantsInstances = { floor }
	local top = at.Y
	for _, part in Workspace:GetPartBoundsInBox(CFrame.new(at), Vector3.new(radius * 2, 6, radius * 2), params) do
		local y = part.Position.Y + part.Size.Y / 2
		if part.CFrame.UpVector.Y > 0.99 and part.Transparency < 1 and y < at.Y + 3 then
			top = math.max(top, y)
		end
	end
	return top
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
	local player = Tornadoes.fromId(userId)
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
	local strength = math.clamp(tonumber(charge) or 0, 0, 1)
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local real = Tornado.radius(tcfg, level)
	CityClient.pullDebris(root, level, Pvp.pullReach(pcfg, real, strength, true))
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
	local charged = strength
	local radius = radiusOf(player)
	table.insert(active, {
		Root = root,
		Radius = radius,
		Tall = TornadoConfig.Forms[Tornado.form(tcfg, level)].Height * real / radius, -- altura não engorda junto
		Reach = Pvp.pullReach(pcfg, math.max(radius, real), charged, true),
		Charge = if charged >= fx.ReleaseMinCharge then charged else 0,
		Dir = Vector3.new(x, 0, z),
		Age = 0,
		Own = own,
	})
	wake()
end

local function color(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function dropHold(player: Player)
	local h = holds[player]
	if h == nil then
		return
	end
	holds[player] = nil
	h.Disc:Destroy()
	if h.Lines then
		Outline.destroy(h.Lines.Edge)
		Outline.destroy(h.Lines.Inflow)
		Outline.destroy(h.Lines.Rival)
	end
end

local function startHold(player: Player, start: number)
	dropHold(player)
	local look = PvpConfig.PullArea
	local own = player == Players.LocalPlayer
	local disc = Instance.new("Part")
	disc.Name = "PullArea"
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Color = color((if own then look.Color else look.Rival) :: any)
	disc.Transparency = 1
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	local lines: Lines? = nil
	if own then
		local low = QualityTier.current().Name == "Low"
		lines = {
			Edge = Outline.new(color(look.Color :: any), low),
			Inflow = Outline.new(color(look.Color :: any), low),
			Rival = Outline.new(color(look.Rival :: any), low),
		}
	end
	holds[player] = {
		Start = start,
		Turned = 0,
		Held = 0,
		NextDebris = 0,
		Floor = -math.huge,
		NextFloor = 0,
		Disc = disc,
		Lines = lines,
	}
	wake()
	disc.Parent = folder
end

-- Tem outro tornado perto o bastante para a linha de alcance em jogadores importar?
local function rivalNear(at: Vector3, reach: number): boolean
	for _, other in Tornadoes.list() do
		local root = if other ~= Players.LocalPlayer then rootOf(other) else nil
		if root and (root.Position - at).Magnitude <= reach * 1.5 then
			return true
		end
	end
	return false
end

-- Um quadro de quem está segurando (ou acabou de soltar).
local function stepHold(player: Player, h: Hold, dt: number, scale: number)
	local look = PvpConfig.PullArea
	local root = rootOf(player)
	local own = h.Lines ~= nil
	local shown = 1
	if h.Released then
		h.Released += dt
		shown = 1 - h.Released / look.Fade
	else
		h.Held = Workspace:GetServerTimeNow() - h.Start
		h.Turned += PullPose.curve(poses.Charge.Spin, h.Held) * dt
		if h.Held > pcfg.Pull.MaxCharging + 1 then -- o aviso de soltar não chegou
			shown = 0
		end
	end
	if root == nil or shown <= 0 then
		dropHold(player)
		return
	end
	local holding = h.Released == nil and Pvp.pullHolding(pcfg, h.Held)
	if not own and not holding and h.Released == nil then
		return -- pode ser só um toque: o dos outros aparece quando começa a puxar
	end
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local radius = Tornado.radius(tcfg, level)
	local charge = Pvp.pullCharge(pcfg, h.Held)
	local reach = Pvp.pullReach(pcfg, radius, charge, true)
	local near = Pvp.pullReach(pcfg, radius, charge, false)
	local at = Vector3.new(root.Position.X, ground(root), root.Position.Z)
	-- disco: o seu mostra a área toda; o dos outros, até onde pega você (0,7: acima da grama e das calçadas)
	local size = 2 * (if own then reach else near)
	h.Disc.Size = Vector3.new(0.1, size, size)
	if h.Held >= h.NextFloor then
		h.NextFloor = h.Held + 0.15
		h.Floor = highestFloor(at, size / 2)
	end
	h.Disc.CFrame = CFrame.new(at.X, h.Floor + 0.7, at.Z) * CFrame.Angles(0, 0, math.pi / 2)
	h.Disc.Transparency = 1 - (1 - look.Disc) * shown
	local lines = h.Lines
	if lines then
		local opacity = look.Opacity * shown
		Outline.update(lines.Edge, at, reach, opacity, 2)
		local wave = (h.Held / look.Inflow) % 1
		Outline.update(lines.Inflow, at, reach + (radius - reach) * wave ^ 1.3, opacity * (1 - wave), 1.5)
		Outline.update(lines.Rival, at, near, if rivalNear(root.Position, reach) then opacity else 0, 1.5)
	end
	if holding and h.Held >= h.NextDebris then
		h.NextDebris = h.Held + pcfg.Pull.Hold.Debris
		CityClient.pullDebris(root, level, reach)
	end
	if holding and own and h.Held >= nextChargeSound then
		nextChargeSound = h.Held + CHARGE_SOUND
		chargeSound = Feedback.play("PullCharge", { NoNumber = true })
	end
	frame = CFrame.new(at)
	local fade = if h.Released then math.min(h.Released / fx.ReleaseFade, 1) else 0
	PullPose.charging(poses, h.Held, h.Turned, fade, radiusOf(player), reach, scale, draw)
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
	for player, h in holds do
		stepHold(player, h, dt, scale)
	end
	-- peças que sobraram do quadro anterior
	for _, pool in pools do
		for i = pool.Used + 1, #pool.Parts do
			pool.Parts[i].Transparency = 1
		end
	end
	if #active == 0 and next(holds) == nil and connection then
		connection:Disconnect()
		connection = nil
		if folder then
			folder.Parent = nil -- o pool fica guardado fora do mapa
		end
	end
end

-- Jogador local apertou / soltou o PULL (só o desenho; a carga que vale é a do servidor). wait = resto da recarga.
function PullFx.charging(on: boolean, wait: number?)
	local me = Players.LocalPlayer
	local h = holds[me]
	if on and (h == nil or h.Released) then
		nextChargeSound = 0
		startHold(me, Workspace:GetServerTimeNow() + math.max(wait or 0, 0))
	elseif not on and h and h.Released == nil then
		local charge = Pvp.pullCharge(pcfg, Workspace:GetServerTimeNow() - h.Start)
		h.Released = 0
		if chargeSound then
			chargeSound:Stop()
		end
		chargeSound = nil
		if charge > 0 then -- segurou: som de soltar, mais grave quanto mais carga
			Feedback.play("PullRelease", { NoNumber = true, Pitch = 1 - 0.1 * charge })
		end
	end
end

-- Os outros: o servidor publica em PullHold a hora em que a carga começou (nil = soltou).
local function watch(player: Player)
	if player == Players.LocalPlayer then
		return
	end
	local function changed()
		local start = player:GetAttribute("PullHold") :: number?
		local h = holds[player]
		if start and Options.get().OtherFx then
			startHold(player, start)
		elseif start == nil and h and h.Released == nil then
			if Pvp.pullHolding(pcfg, h.Held) then
				h.Released = 0
			else
				dropHold(player) -- foi só um toque
			end
		end
	end
	player:GetAttributeChangedSignal("PullHold"):Connect(changed)
	changed()
end

function PullFx.init()
	Remotes.unreliable(Remotes.Names.Unreliable.BurstFx).OnClientEvent:Connect(onFx)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(dropHold)
	-- sem a textura carregada a onda aparece como uma faixa opaca no primeiro PULL
	template = VisualModels.clone("PullFx")
	if template then
		task.spawn(function()
			ContentProvider:PreloadAsync({ template })
		end)
	end
end

return PullFx
