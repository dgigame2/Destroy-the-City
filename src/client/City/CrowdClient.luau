--!strict
-- Pessoas da cidade: SÓ visual, no cliente (cada jogador vê os próprios amigos; o servidor não sabe delas).
-- Andam pelas calçadas da grade da cidade e às vezes falam num balão. Tornado perto: correm fugindo,
-- com os braços pra cima, e o grito toca 2D "no fone" com volume pela distância câmera -> quem grita.
-- Pegas pelo tornado: são engolidas (espiral até o eixo, sobem, encolhem e somem dentro dele).
-- Avatares: o servidor monta (Match/CrowdAvatars: amigos ou Bacon Hair R15); nada chegou = Bacon Hair R6 local.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crowd = require(Shared.Logic.Crowd)
local ViewCone = require(Shared.Logic.ViewCone)
local CityGen = require(Shared.Logic.CityGen)
local Tornado = require(Shared.Logic.Tornado)
local Skills = require(Shared.Logic.Skills)
local Pvp = require(Shared.Logic.Pvp)
local Remotes = require(Shared.Remotes)
local CrowdConfig = require(Shared.Config.CrowdConfig)
local CityConfig = require(Shared.Config.CityConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local PvpConfig = require(Shared.Config.PvpConfig)

local CityClient = require(script.Parent.CityClient)
local SurfaceFallback = require(script.Parent.SurfaceFallback)
local QualityTier = require(script.Parent.QualityTier)
local QualityConfig = require(Shared.Config.QualityConfig)
local Tornadoes = require(Shared.Tornadoes)
local Options = require(script.Parent.Parent.Options)

local CrowdClient = {}

local cfg = CrowdConfig
local localPlayer = Players.LocalPlayer
local WorldScale = require(script.Parent.WorldScale)
local CELL = CityConfig.CellSize

-- atingida por skill: tomba para (Dx, Dz), fica deitada e some (pé em Feet, olhando para Look; Alpha = transparência aplicada)
type FallState = {
	Start: number,
	Dx: number,
	Dz: number,
	Feet: Vector3,
	Look: Vector3,
	Parts: { BasePart },
	Decals: { { Decal: Decal, Alpha: number } },
	Joints: { { Joint: Motor6D, Kind: string, Phase: number, Side: number } }, -- membros moles (vazio no Low)
	Fade: boolean,
	Alpha: number,
}

type Person = {
	Model: Model,
	Root: BasePart,
	Head: BasePart?,
	Animator: Animator,
	HipY: number,
	World: number, -- fator do WorldScale aplicado (HipY já inclui)
	Walk: AnimationTrack,
	Run: AnimationTrack,
	Shoulders: { { Joint: any, Offset: CFrame } },
	X: number, -- célula para onde está indo
	Z: number,
	Dx: number,
	Dz: number,
	Pos: Vector3,
	Target: Vector3,
	PanicUntil: number,
	Running: boolean,
	Visible: boolean,
	BackAt: number, -- pego pelo tornado: volta neste instante (0 = está na rua)
	NextTalk: number,
	Scale: number, -- escala aplicada (ScaleTo só quando muda um degrau)
	Small: { BasePart }, -- mãos e enfeites pequenos: somem de longe (setDetail)
	Bare: boolean, -- true = sem as peças de Small
	Idle: number, -- dt acumulado nos frames pulados (longe/fora da tela)
	-- sendo engolida: começo, de onde (ângulo/raio em volta do eixo), centro (tornado ou zona de skill; nil = acabou)
	-- e altura do chão
	Swallow: {
		Start: number,
		Drag: number,
		From: number,
		Angle: number,
		Radius: number,
		Center: () -> Vector3?,
		GroundY: number,
		Rise: number,
	}?,
	Fall: FallState?,
	Hp: number?, -- vida que resta (nil = cheia, Fall.Health); cada acerto de skill tira 1
}

-- skill (Q) rodando: o mesmo SkillFx que o servidor manda pro SkillFx.luau; aqui só pra pegar gente nas zonas
type Skill = {
	Def: any,
	UserId: number,
	Start: number,
	OX: number,
	OY: number,
	OZ: number,
	DX: number,
	DZ: number,
	Radius: number,
	Checked: number, -- até que segundo da skill as zonas já foram conferidas (amostragem do trajeto)
}

local people: { Person } = {}
local folder: Folder
local grid: any
local walkKind = { Walk = true } -- onde a pessoa aparece (calçada)
local screamPlayer: AudioPlayer
local screamLevel = 0
local lastBubble = 0
local frame = 0
local swallowing = 0 -- animações de engolir rodando agora (limite: Swallow.MaxAtOnce da qualidade)
local maxSwallow = cfg.Swallow.MaxAtOnce.Low
local falling = 0 -- quedas por skill rodando agora (limite: Fall.MaxAtOnce da qualidade)
local maxFall = cfg.Fall.MaxAtOnce.Low
local detailDist = cfg.DetailDist.Low
local skills: { Skill } = {}

local function rand(a: number, b: number): number
	return a + math.random() * (b - a)
end

-- célula -> centro no mundo (com a altura do chão + quadril)
local function cellCenter(x: number, z: number, hipY: number): Vector3
	local wx, wz = CityGen.cellToWorld(grid, CELL, x + 0.5, z + 0.5)
	return Vector3.new(wx, grid.Height[z * grid.Width + x + 1] + hipY, wz)
end

---------------------------------------------------------------- avatares

-- Bacon Hair R6 feito só de Parts (sem chamada Async: nunca falha; malha/texturas carregam sozinhas).
local function r6Motor(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame)
	local m = Instance.new("Motor6D")
	m.Name, m.Part0, m.Part1, m.C0, m.C1 = name, p0, p1, c0, c1
	m.Parent = p0
end

local function r6Bacon(): Model
	local b = cfg.Bacon
	local skin = Color3.fromRGB(b.Skin[1], b.Skin[2], b.Skin[3])
	local model = Instance.new("Model")
	model.Name = "Bacon"
	local function part(name: string, size: Vector3): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color = name, size, skin
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1))
	root.Transparency = 1
	local torso = part("Torso", Vector3.new(2, 2, 1))
	local head = part("Head", Vector3.new(2, 1, 1))
	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Head
	headMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	headMesh.Parent = head
	local face = Instance.new("Decal")
	face.Name, face.Texture, face.Face = "face", "rbxasset://textures/face.png", Enum.NormalId.Front
	face.Parent = head
	local rightArm, leftArm = part("Right Arm", Vector3.new(1, 2, 1)), part("Left Arm", Vector3.new(1, 2, 1))
	local rightLeg, leftLeg = part("Right Leg", Vector3.new(1, 2, 1)), part("Left Leg", Vector3.new(1, 2, 1))
	-- juntas padrão do R6 do Roblox
	local R, L =
		CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.yAxis, Vector3.xAxis),
		CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.yAxis, -Vector3.xAxis)
	local N = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, Vector3.zAxis, Vector3.yAxis)
	r6Motor("RootJoint", root, torso, N, N)
	r6Motor("Neck", torso, head, CFrame.new(0, 1, 0) * N, CFrame.new(0, -0.5, 0) * N)
	r6Motor("Right Shoulder", torso, rightArm, CFrame.new(1, 0.5, 0) * R, CFrame.new(-0.5, 0.5, 0) * R)
	r6Motor("Left Shoulder", torso, leftArm, CFrame.new(-1, 0.5, 0) * L, CFrame.new(0.5, 0.5, 0) * L)
	r6Motor("Right Hip", torso, rightLeg, CFrame.new(1, -1, 0) * R, CFrame.new(0.5, 1, 0) * R)
	r6Motor("Left Hip", torso, leftLeg, CFrame.new(-1, -1, 0) * L, CFrame.new(-0.5, 1, 0) * L)
	local hair = part("Hair", Vector3.new(1, 1, 2))
	hair.Color = Color3.new(1, 1, 1)
	local hairMesh = Instance.new("SpecialMesh")
	hairMesh.MeshType = Enum.MeshType.FileMesh
	hairMesh.MeshId, hairMesh.TextureId = b.R6HairMesh, b.R6HairTexture
	hairMesh.Scale = Vector3.new(1, 1.1, 1)
	hairMesh.Parent = hair
	local o = b.R6HairOffset
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = head, hair, CFrame.new(o[1], o[2], o[3])
	weld.Parent = hair
	local shirt = Instance.new("Shirt")
	shirt.ShirtTemplate = b.R6ShirtTemplate
	shirt.Parent = model
	local pants = Instance.new("Pants")
	pants.PantsTemplate = b.R6PantsTemplate
	pants.Parent = model
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

-- Avatares que o servidor montou (ScreenGui só nossa no PlayerGui). Nada chegou = Bacon R6 local.
-- Tira do boneco o que ninguém vê (juntas de boneco de pano e valores de escala do Roblox): metade das instâncias.
-- O motor recria as juntas e arruma os acessórios quando o R15 entra no mapa, então cada um entra uma vez (longe da
-- vista), fica pronto e só depois é limpo. Com AutomaticScalingEnabled desligado o motor não recria nada.
local EXTRAS = { "BallSocketConstraint", "NoCollisionConstraint", "ValueBase", "HumanoidDescription" }
-- Encaixes que nenhuma junta usa, molde do corpo sem roupa 3D por cima e controle de rosto (nada anima o rosto).
-- Com eles, cada pessoa que voltava para o mapa custava 4x mais.
local function stripRig(model: Model)
	local used: { [Instance]: boolean } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Constraint") then
			if d.Attachment0 then
				used[d.Attachment0] = true
			end
			if d.Attachment1 then
				used[d.Attachment1] = true
			end
		end
	end
	local dressed = model:FindFirstChildWhichIsA("WrapLayer", true) ~= nil
	for _, d in model:GetDescendants() do
		if (d:IsA("Attachment") and not used[d]) or (d:IsA("WrapTarget") and not dressed) or d:IsA("FaceControls") then
			d:Destroy()
		end
	end
end

local function lighten(templates: { Model })
	local rigs: { { Model: Model, Hum: Humanoid, Home: Instance? } } = {}
	for _, m in templates do
		local hum = m:FindFirstChildOfClass("Humanoid")
		local root = m:FindFirstChild("HumanoidRootPart")
		if hum and hum.RigType == Enum.HumanoidRigType.R15 and root and root:IsA("BasePart") then
			root.Anchored = true
			m:PivotTo(CFrame.new(0, 5000, 0))
			table.insert(rigs, { Model = m, Hum = hum, Home = m.Parent })
			m.Parent = Workspace
		end
	end
	if #rigs == 0 then
		return
	end
	task.wait(0.2)
	for _, rig in rigs do
		rig.Model.Parent = rig.Home
		rig.Hum.AutomaticScalingEnabled = false
		for _, d in rig.Model:GetDescendants() do
			for _, class in EXTRAS do
				if d:IsA(class) then
					d:Destroy()
					break
				end
			end
		end
		stripRig(rig.Model)
	end
end

-- genéricos (Looks) e amigos do jogador, em listas separadas
local function loadTemplates(): ({ Model }, { Model })
	local templates: { Model }, friends: { Model } = {}, {}
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = playerGui:WaitForChild("CrowdAvatars", cfg.AvatarWait)
	local deadline = os.clock() + cfg.AvatarWait
	while gui and not gui:GetAttribute("Done") and os.clock() < deadline do
		task.wait(0.5)
	end
	if gui then
		for _, m in gui:GetChildren() do
			if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart") then
				table.insert(if m.Name == "Friend" then friends else templates, m)
			end
		end
	end
	if #templates == 0 then
		table.insert(templates, r6Bacon())
	end
	local all = table.move(friends, 1, #friends, #templates + 1, table.clone(templates))
	for _, m in all do
		local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.EvaluateStateMachine = false
		-- pessoa pequena: sombra quase não aparece e cada parte custava na passada de sombra
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CastShadow = false
			end
		end
	end
	lighten(all)
	return templates, friends
end

---------------------------------------------------------------- pessoas

local function setGait(p: Person, running: boolean)
	p.Running = running
	local on, off = if running then p.Run else p.Walk, if running then p.Walk else p.Run
	off:Stop(0.2)
	if not on.IsPlaying then
		on:Play(0.2)
	end
end

-- Centro da multidão = o tornado do jogador (a câmera dos níveis altos fica além de ActiveRadius e todo mundo
-- reaparecia a cada frame). Sem personagem: a câmera. O 2º valor é o raio do tornado.
local function crowdCenter(): (Vector3, number)
	local player = Players.LocalPlayer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		return root.Position, Tornado.radius(TornadoConfig, level)
	end
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero, 0
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Põe numa calçada aleatória perto do tornado (fora do raio dele, até ActiveRadius), FORA da tela
-- (ou bem longe): ninguém "brota" na frente do jogador. Longe das outras pessoas (cfg.Apart). false = não achou (tenta no próximo frame).
local function isolation(p: Person, pos: Vector3): number
	local nearest = math.huge
	for _, other in people do
		if other ~= p and other.Visible and other.BackAt == 0 then
			nearest = math.min(nearest, flatDist(other.Pos, pos))
		end
	end
	return nearest
end

-- Calçadas entre `near` e `far` do tornado (índices da grade). A lista vale enquanto ele não anda RingStep studs.
local walks: { number }? = nil
local ringCells: { number } = {}
local ringAt, ringNear = Vector3.new(math.huge, 0, 0), 0
local function sidewalks(center: Vector3, near: number, far: number): { number }
	if flatDist(center, ringAt) < cfg.RingStep and near == ringNear then
		return ringCells
	end
	local all = walks
	if all == nil then
		all = {}
		for z = 0, grid.Depth - 1 do
			for x = 0, grid.Width - 1 do
				if Crowd.walkable(grid, walkKind, x, z) then
					table.insert(all, z * grid.Width + x)
				end
			end
		end
		walks = all
	end
	ringCells, ringAt, ringNear = {}, center, near
	for _, cell in all :: { number } do
		local dx = (cell % grid.Width + 0.5 - grid.Width / 2) * CELL - center.X
		local dz = (cell // grid.Width + 0.5 - grid.Depth / 2) * CELL - center.Z
		local d = dx * dx + dz * dz
		if d >= near * near and d <= far * far then
			table.insert(ringCells, cell)
		end
	end
	return ringCells
end

local function placeNear(p: Person, allowSeen: boolean?): boolean
	local camera = Workspace.CurrentCamera
	local center, radius = crowdCenter()
	local far = cfg.ActiveRadius * 0.9
	local near = math.min(math.max(cfg.SpawnMinDist, radius * 1.2), far) -- dentro do raio seria engolida na hora
	local best, bestX, bestZ, bestGap = nil :: Vector3?, 0, 0, -1
	-- sorteia só entre as calçadas que existem na faixa (24 células acertadas, não 24 chutes no mapa: quase todos caíam
	-- fora da calçada e a pessoa ia para a única achada, colada nas outras)
	local ring = sidewalks(center, near, far)
	for _ = 1, math.min(cfg.SpawnTries, #ring) do
		local cell = ring[math.random(#ring)]
		local x, z = cell % grid.Width, cell // grid.Width
		local pos = cellCenter(x, z, p.HipY)
		local dist = flatDist(pos, center)
		local seen = false
		if pos and camera and not allowSeen and dist < cfg.SpawnVisibleDist then
			local _, onScreen = camera:WorldToViewportPoint(pos)
			seen = onScreen
		end
		if pos and not seen then
			local gap = isolation(p, pos)
			if gap > bestGap then
				best, bestX, bestZ, bestGap = pos, x, z, gap
			end
			if gap >= cfg.Apart then
				break
			end
		end
	end
	if best == nil then
		return false
	end
	p.X, p.Z = bestX, bestZ
	p.Dx, p.Dz = 0, 0
	p.Pos = best
	p.Target = best
	p.Root.CFrame = CFrame.new(best)
	return true
end

local function cameraPos(): Vector3
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

local function animation(id: string): Animation
	local a = Instance.new("Animation")
	a.AnimationId = id
	return a
end

-- mãos e enfeites pequenos (roupa 3D fica: sem ela a pessoa muda de cor)
local function smallParts(model: Model): { BasePart }
	local list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local accessory = d:FindFirstAncestorOfClass("Accessory")
			local small = d.Name == "LeftHand" or d.Name == "RightHand"
			if accessory then
				small = not (cfg.KeepAccessories :: any)[accessory.AccessoryType.Name]
					and d:FindFirstChildOfClass("WrapLayer") == nil
			end
			if small and d.Transparency == 0 then
				table.insert(list, d)
			end
		end
	end
	return list
end

local function spawnPerson(template: Model): Person?
	local model = template:Clone()
	SurfaceFallback.watch(model:FindFirstChild("Head"))
	-- fwjelaa-ignore: findfirstchild-chain (makeTemplate já garantiu root e Humanoid)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	-- fwjelaa-ignore: findfirstchild-chain (idem)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	root.Anchored = true
	local hipY = if hum.RigType == Enum.HumanoidRigType.R6 then 3 else hum.HipHeight + root.Size.Y / 2 -- R6: perna de 2 + metade do tronco
	model:ScaleTo(cfg.Size)
	model.Parent = folder -- Animator precisa estar no jogo pra carregar
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local r6 = hum.RigType == Enum.HumanoidRigType.R6
	local anims = if r6 then cfg.Animations.R6 else cfg.Animations.R15
	local walk = animator:LoadAnimation(animation(anims.Walk))
	local run = animator:LoadAnimation(animation(anims.Run))
	walk.Looped, run.Looped = true, true
	run:AdjustSpeed(cfg.RunSpeed / 16) -- a animação de corrida padrão é feita pra 16 studs/s
	walk:AdjustSpeed(cfg.WalkSpeed / 8)
	local shoulders = {}
	-- R15 (RightShoulder): levanta girando no X; R6 ("Right Shoulder"): a junta é virada, gira no Z
	for name, side in { Right = 1, Left = -1 } do
		local joint = model:FindFirstChild(if r6 then name .. " Shoulder" else name .. "Shoulder", true)
		if joint then
			table.insert(shoulders, {
				Joint = joint,
				Offset = if r6
					then CFrame.Angles(cfg.ArmsSpread, 0, side * cfg.ArmsUpAngle) -- juntas espelhadas: abrir é +X nas duas
					else CFrame.Angles(cfg.ArmsUpAngle, 0, side * cfg.ArmsSpread),
			})
		end
	end
	local p: Person = {
		Model = model,
		Root = root,
		-- fwjelaa-ignore: findfirstchild-chain (opcional; talk() checa nil)
		Head = model:FindFirstChild("Head") :: BasePart?,
		Animator = animator,
		HipY = hipY * cfg.Size,
		World = 1,
		Walk = walk,
		Run = run,
		Shoulders = shoulders,
		X = 0,
		Z = 0,
		Dx = 0,
		Dz = 0,
		Pos = Vector3.zero,
		Target = Vector3.zero,
		PanicUntil = 0,
		Running = false,
		Visible = true,
		BackAt = 0,
		NextTalk = os.clock() + rand(0, cfg.Bubble.GapMax),
		Scale = 1,
		Idle = 0,
		Small = smallParts(model),
		Bare = false,
	}
	p.Visible = placeNear(p, true) -- primeira leva pode aparecer à vista (já aparece a cidade cheia)
	if not p.Visible then
		p.BackAt = os.clock() + cfg.RetryDelay -- sem calçada ainda: não anda a partir de Pos = (0,0,0)
	end
	model.Parent = if p.Visible then folder else nil
	setGait(p, false)
	return p
end

-- longe da câmera: sem as peças pequenas. A folga de 10% evita ligar e desligar na beirada.
local function setDetail(p: Person, distance: number)
	local limit = detailDist * p.World
	local bare = distance > (if p.Bare then limit * 0.9 else limit)
	if bare ~= p.Bare then
		p.Bare = bare
		for _, part in p.Small do
			part.Transparency = if bare then 1 else 0
		end
	end
end

-- acompanha o WorldScale mantendo os pés no chão
local function rescale(p: Person, world: number)
	local lift = p.HipY * (world / p.World - 1)
	p.HipY += lift
	p.Pos += Vector3.new(0, lift, 0)
	p.Target += Vector3.new(0, lift, 0)
	p.World = world
	p.Model:ScaleTo(cfg.Size * world)
end

-- altura visível do funil neste nível (a mesma conta do TornadoClient)
local function funnelHeight(level: number): number
	return Tornado.radius(TornadoConfig, level) * TornadoConfig.Forms[Tornado.form(TornadoConfig, level)].Height
end

-- tornados vivos: posição no chão (XZ), raio e até onde o PULL segurado puxa agora (0 = não está segurando)
local function tornadoes(): { { Pos: Vector3, Radius: number, Pull: number, Height: number, Root: BasePart } }
	local pcfg = PvpConfig :: Pvp.Config
	local list = {}
	for _, player in Tornadoes.list() do
		local root = Tornadoes.root(player)
		if root and ((player:GetAttribute("Hp") :: number?) or 1) > 0 then
			local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
			local radius = Tornado.radius(TornadoConfig, level)
			local start = player:GetAttribute("PullHold") :: number?
			local held = if start then Workspace:GetServerTimeNow() - start else 0
			table.insert(list, {
				Pos = root.Position,
				Radius = radius,
				Pull = if Pvp.pullHolding(pcfg, held)
					then Pvp.pullReach(pcfg, radius, Pvp.pullCharge(pcfg, held))
					else 0,
				Height = funnelHeight(level),
				Root = root,
			})
		end
	end
	return list
end

-- chegou na célula: escolhe a próxima (fugindo ou passeando)
local function nextStep(p: Person, threat: Vector3?)
	local others = {}
	for _, other in people do
		if other ~= p and other.Visible and other.BackAt == 0 then
			table.insert(others, { other.X, other.Z })
		end
	end
	local tx = if threat then threat.X / CELL + grid.Width / 2 else nil
	local tz = if threat then threat.Z / CELL + grid.Depth / 2 else nil
	-- gente perto na frente: vai para o lado mais vazio, para não juntar todo mundo no mesmo quarteirão
	local dx, dz =
		Crowd.part(grid, cfg.WalkKinds, p.X, p.Z, p.Dx, p.Dz, others, cfg.Apart / CELL, cfg.ApartMargin / CELL, tx, tz)
	if not dx and tx and tz then
		local last = { p.Dx, p.Dz }
		dx, dz =
			Crowd.flee(grid, cfg.WalkKinds, p.X, p.Z, tx, tz, last, cfg.StraightChance, math.random(), math.random())
	end
	if not dx then
		dx, dz =
			Crowd.wander(grid, cfg.WalkKinds, p.X, p.Z, p.Dx, p.Dz, cfg.StraightChance, math.random(), math.random())
	end
	if not dx or not dz then
		return -- preso (célula isolada): fica parado
	end
	p.Dx, p.Dz = dx, dz
	p.X += dx
	p.Z += dz
	p.Target = cellCenter(p.X, p.Z, p.HipY)
end

local function talk(p: Person, now: number, panic: boolean)
	local b = cfg.Bubble
	p.NextTalk = now + rand(b.GapMin, b.GapMax)
	if not p.Head or now - lastBubble < b.GlobalGap then
		return
	end
	lastBubble = now
	local lines = if panic then b.Panic else b.Calm
	pcall(TextChatService.DisplayBubble, TextChatService, p.Head, lines[math.random(#lines)])
end

-- zonas de uma skill no instante `elapsed` (segundos desde o começo; a mesma conta do servidor e do SkillFx);
-- caster = onde o tornado está agora. Depois da duração vale a explosão final: um círculo de Burst.Size raios.
local function skillZonesAt(s: Skill, elapsed: number): { Skills.Zone }
	local player = Players:GetPlayerByUserId(s.UserId)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local cx, cz = s.OX, s.OZ
	if root and root:IsA("BasePart") then
		cx, cz = root.Position.X, root.Position.Z
	end
	if elapsed > Skills.duration(s.Def) and s.Def.Burst then
		local x, z = Skills.burstAt(s.Def, cx, cz, s.OX, s.OZ, s.DX, s.DZ, s.Radius)
		return { { X = x, Z = z, R = s.Def.Burst.Size * s.Radius } }
	end
	return Skills.zones(s.Def, math.max(elapsed, 0), cx, cz, s.OX, s.OZ, s.DX, s.DZ, s.Radius)
end

-- pega a pessoa: espiral em volta de (cx, cz) até o centro; muitas ao mesmo tempo (celular): só some
local function startSwallow(
	p: Person,
	now: number,
	cx: number,
	cz: number,
	dist: number,
	funnel: number, -- altura do funil (a pessoa termina no meio dele)
	center: () -> Vector3?,
	edge: number? -- PULL: primeiro é arrastada pelo chão até tantos studs do eixo
)
	if swallowing < maxSwallow then
		local drag = if edge and dist > edge then math.min((dist - edge) / cfg.Drag.Speed, cfg.Drag.MaxSeconds) else 0
		swallowing += 1
		p.Swallow = {
			Start = now + drag, -- a espiral só começa depois do arrasto
			Drag = drag,
			From = dist,
			Angle = math.atan2(p.Pos.Z - cz, p.Pos.X - cx),
			Radius = if drag > 0 then edge :: number else dist,
			Center = center,
			GroundY = p.Pos.Y - p.HipY,
			Rise = funnel * cfg.Swallow.RiseHeight,
		}
		p.PanicUntil = now + cfg.PanicHold
		setGait(p, true)
	else
		p.BackAt = now + cfg.RespawnDelay
		p.Visible = false
		p.Model.Parent = nil
	end
end

-- pessoas que o MEU tornado pegou desde o último envio (XP)
local eaten, nextEaten = 0, 0

-- atingida por uma zona de skill: tomba para longe do centro, fica imóvel e some (o XP vem da contagem em eaten).
-- Muitas ao mesmo tempo (celular): só some.
local function startFall(p: Person, now: number, cx: number, cz: number)
	if falling >= maxFall then
		p.BackAt = now + cfg.RespawnDelay
		p.Visible = false
		p.Model.Parent = nil
		return
	end
	falling += 1
	local dx, dz = Crowd.fallDirection(p.Pos.X, p.Pos.Z, cx, cz, math.random())
	local parts: { BasePart } = {}
	local decals: { { Decal: Decal, Alpha: number } } = {}
	for _, d in p.Model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		elseif d:IsA("Decal") then
			table.insert(decals, { Decal = d, Alpha = d.Transparency })
		end
	end
	local low = QualityTier.current().Name == "Low"
	local joints: { { Joint: Motor6D, Kind: string, Phase: number, Side: number } } = {}
	if not low then -- celular: queda simples, sem membros soltos
		for _, d in p.Model:GetDescendants() do
			local kind = if d:IsA("Motor6D") then (cfg.Fall.Limp.Joints :: any)[d.Name] else nil
			if kind then
				table.insert(joints, {
					Joint = d :: Motor6D,
					Kind = kind,
					Phase = math.random(),
					Side = if string.find(d.Name, "Left") then 1 else -1,
				})
			end
		end
	end
	local look = p.Root.CFrame.LookVector
	p.Fall = {
		Start = now,
		Dx = dx,
		Dz = dz,
		Feet = p.Pos - Vector3.new(0, p.HipY, 0),
		Look = Vector3.new(look.X, 0, look.Z),
		Parts = parts,
		Decals = decals,
		Joints = joints,
		Fade = not low, -- celular: sem fade, só some no fim
		Alpha = 0,
	}
	p.PanicUntil = 0
	p.Running = false
	p.Walk:Stop(0) -- na hora: a animação não briga com os membros soltos
	p.Run:Stop(0)
end

-- um tipo de junta (Head/Arm/Leg) -> config do Crowd.limp
local limpKinds: { [string]: Crowd.LimpConfig } = {}
for kind, rest in cfg.Fall.Limp.Rest do
	limpKinds[kind] = {
		Damp = cfg.Fall.Limp.Damp,
		Freq = cfg.Fall.Limp.Freq,
		Swing = cfg.Fall.Limp.Swing,
		Rest = rest,
	}
end

local function setFade(fall: FallState, alpha: number)
	fall.Alpha = alpha
	for _, part in fall.Parts do
		part.LocalTransparencyModifier = alpha
	end
	for _, entry in fall.Decals do
		entry.Decal.Transparency = entry.Alpha + (1 - entry.Alpha) * alpha
	end
end

-- Alguma skill está em cima deste ponto?
local function underSkill(
	fields: { { Zones: { { X: number, Z: number, R: number } }, Mine: boolean } },
	at: Vector3
): boolean
	for _, f in fields do
		if Crowd.inZone(f.Zones, at.X, at.Z) then
			return true
		end
	end
	return false
end

local function update(dt: number)
	local now = os.clock()
	-- zonas das skills ativas neste frame (lista vazia quando ninguém usou Q: custo zero). O trajeto desde o último
	-- frame é AMOSTRADO (zona rápida, frame longo ou evento atrasado não pulam ninguém) e, depois da duração, vale a
	-- explosão final (Burst) por BurstSeconds: a área que a skill mostra e que dá dano.
	local fields = {}
	if #skills > 0 then
		local serverNow = Workspace:GetServerTimeNow()
		local fc = cfg.Fall
		for i = #skills, 1, -1 do
			local s = skills[i]
			local last = Skills.duration(s.Def) + (if s.Def.Burst then fc.BurstSeconds else 0)
			local to = math.min(serverNow - s.Start, last)
			for _, e in Crowd.sampleTimes(s.Checked, to, fc.SampleStep, fc.MaxSamples) do
				table.insert(fields, { Zones = skillZonesAt(s, e), Mine = s.UserId == localPlayer.UserId })
			end
			s.Checked = math.max(s.Checked, to)
			if serverNow - s.Start >= last then
				table.remove(skills, i)
			end
		end
	end
	local camPos = cameraPos()
	local crowdPos = crowdCenter()
	local threats = tornadoes()
	local screamDists = {}

	frame += 1
	local camera = Workspace.CurrentCamera
	local camLook = if camera then camera.CFrame.LookVector else Vector3.zAxis
	local view = if camera then camera.ViewportSize else Vector2.one
	local cone = if camera then ViewCone.cos(camera.FieldOfView, view.X, view.Y, 10) else 0
	-- perf: quem anda vai para o lugar novo de uma vez só (BulkMoveTo), em vez de um CFrame por pessoa
	local movedRoots: { BasePart } = {}
	local movedFrames: { CFrame } = {}
	local world = WorldScale.get()
	local rescales = 3 -- ScaleTo é caro: poucas pessoas por frame
	local shrinks = 1 -- o PULL engole várias juntas: uma encolhe por frame, as outras no frame seguinte
	for index, p in people do
		-- pego pelo tornado: escondido até a hora de voltar
		if p.BackAt > 0 then
			if now < p.BackAt then
				continue
			end
			if not placeNear(p) then
				p.BackAt = now + 0.5
				continue
			end
			p.BackAt = 0
		end

		if p.World ~= world and rescales > 0 and p.Swallow == nil and p.Fall == nil then
			rescales -= 1
			rescale(p, world)
		end

		-- atingida por skill: tomba, fica deitada e imóvel e some (sem colisão: a pessoa é só visual)
		local fall = p.Fall
		if fall then
			local reduced = GuiService.ReducedMotionEnabled
			local pitch, alpha, done = Crowd.fall(cfg.Fall, now - fall.Start, reduced)
			if done then
				setFade(fall, 0)
				for _, j in fall.Joints do
					j.Joint.Transform = CFrame.identity
				end
				p.Fall = nil
				falling -= 1
				p.BackAt = now + cfg.RespawnDelay
				p.Visible = false
				p.Model.Parent = nil
				continue
			end
			local dir = Vector3.new(fall.Dx, 0, fall.Dz)
			local tilt = CFrame.fromAxisAngle(Vector3.new(0, 1, 0):Cross(dir), pitch)
			local up = tilt * Vector3.yAxis
			local center = fall.Feet + up * p.HipY
			p.Pos = Vector3.new(center.X, math.max(center.Y, fall.Feet.Y + cfg.Fall.LieHeight), center.Z)
			local base = if fall.Look.Magnitude > 0.01 then CFrame.lookAt(Vector3.zero, fall.Look) else CFrame.identity
			p.Root.CFrame = CFrame.new(p.Pos) * tilt.Rotation * base.Rotation
			-- membros moles: balançam, amortecem e acomodam (Motor6D.Transform; a animação já parou)
			local since = now - fall.Start
			for _, j in fall.Joints do
				local x, y, z = Crowd.limp(limpKinds[j.Kind], since, j.Phase, j.Side, reduced)
				j.Joint.Transform = CFrame.Angles(x, y, z)
			end
			if fall.Fade and alpha ~= fall.Alpha then
				setFade(fall, alpha)
			end
			continue
		end

		-- sendo engolida: resiste, deita, se debate em espiral, encolhe e some no meio do funil
		local sw = p.Swallow
		if sw then
			local S = cfg.Swallow
			local t = (now - sw.Start) / S.Duration
			local c = sw.Center()
			if t >= 1 or not c then
				p.Swallow = nil
				swallowing -= 1
				if p.Scale ~= 1 then
					p.Scale = 1
					p.Model:ScaleTo(cfg.Size * p.World)
				end
				p.BackAt = now + cfg.RespawnDelay
				p.Visible = false
				p.Model.Parent = nil
				continue
			end
			local a, r, lift, scale, tilt = Crowd.swallow(S, t, sw.Angle, sw.Radius)
			if sw.Drag > 0 then
				local u = math.clamp((now - sw.Start) / sw.Drag + 1, 0, 1)
				r = if u < 1 then sw.From + (sw.Radius - sw.From) * u * u else r
				tilt = math.max(tilt, cfg.Drag.Tilt * math.min(u * 3, 1)) -- cai logo e vai deitada, sem levantar
			end
			local h = lift / S.Rise * sw.Rise
			-- ScaleTo num R15 com acessórios é caro: só troca de tamanho a cada degrau (ScaleStep)
			local stepped = math.max(math.round(scale / S.ScaleStep) * S.ScaleStep, S.EndScale)
			if stepped ~= p.Scale and shrinks > 0 then
				shrinks -= 1
				p.Scale = stepped
				p.Model:ScaleTo(stepped * cfg.Size * p.World)
			end
			p.Pos = Vector3.new(c.X + math.cos(a) * r, sw.GroundY + p.HipY * scale + h, c.Z + math.sin(a) * r)
			-- de costas para o eixo, deitada para fora: os pés vão primeiro e os braços ficam estendidos
			local away = Vector3.new(math.cos(a), 0, math.sin(a))
			local wobble = math.sin(now * 12 + sw.Angle) * 0.3 * (1 - t)
			table.insert(movedRoots, p.Root)
			table.insert(movedFrames, CFrame.lookAt(p.Pos, p.Pos + away) * CFrame.Angles(-tilt, 0, wobble))
			p.PanicUntil = now + cfg.PanicHold -- braços pra cima; o grito é só de quem está sendo engolida
			table.insert(screamDists, (p.Pos - camPos).Magnitude)
			continue
		end

		-- longe do tornado: reaparece numa calçada perto dele (densidade fica em volta do jogador)
		local visible = flatDist(p.Pos, crowdPos) <= cfg.ActiveRadius
		if not visible then
			visible = placeNear(p)
		end
		if visible ~= p.Visible then
			p.Visible = visible
			p.Model.Parent = if visible then folder else nil
			if visible then
				setGait(p, p.Running)
			end
		end
		if not visible then
			p.BackAt = now + cfg.RetryDelay -- não achou calçada: tenta de novo daqui a pouco, não todo frame
			continue
		end

		-- longe ou fora da tela: anda só 1 a cada FarEvery frames (com o tempo acumulado)
		local toPerson = p.Pos - camPos
		local distance = toPerson.Magnitude
		setDetail(p, distance)
		local dtp = dt + p.Idle
		if
			not p.Running
			and (frame + index) % cfg.FarEvery ~= 0
			and (distance > cfg.FarDist or ViewCone.outside(cone, toPerson:Dot(camLook), distance, 10 * world))
			and not underSkill(fields, p.Pos) -- a zona é conferida todo frame: ninguém escapa dela
		then
			p.Idle = dtp
			continue
		end
		p.Idle = 0

		-- tornado mais perto (no plano)
		local nearest, nearestDist, caught, caughtDist = nil, math.huge, nil, 0
		for _, t in threats do
			local d = Vector2.new(t.Pos.X - p.Pos.X, t.Pos.Z - p.Pos.Z).Magnitude
			if d < math.max(t.Radius, t.Pull) and (caught == nil or d < caughtDist) then
				caught, caughtDist = t, d
			end
			if d - t.Radius < nearestDist then
				nearest, nearestDist = t.Pos, d - t.Radius
			end
		end
		if caught then
			local root = caught.Root
			if root.Parent == localPlayer.Character then
				eaten += 1
			end
			startSwallow(p, now, caught.Pos.X, caught.Pos.Z, caughtDist, caught.Height, function()
				return if root.Parent then root.Position else nil
			end, caught.Radius)
			continue
		end
		-- zona de skill (Q) em cima dela
		local hitField, hitK = nil, nil
		for _, f in fields do
			local k = Crowd.inZone(f.Zones, p.Pos.X, p.Pos.Z)
			if k then
				hitField, hitK = f, k
				break
			end
		end
		if hitField and hitK then
			local zone = hitField.Zones[hitK]
			local hp = (p.Hp or cfg.Fall.Health) - 1 -- Health = 1: qualquer acerto derruba na hora
			if hp <= 0 then
				p.Hp = nil
				startFall(p, now, zone.X, zone.Z) -- skill não engole: a pessoa cai, fica imóvel e some
				if hitField.Mine then
					eaten += 1
				end
			else
				p.Hp = hp
			end
			continue
		end
		if nearestDist <= cfg.PanicRadius then
			p.PanicUntil = now + cfg.PanicHold
		end
		local panic = now < p.PanicUntil
		if panic ~= p.Running then
			setGait(p, panic)
		end

		-- anda até o centro da próxima célula
		local speed = if panic then cfg.RunSpeed else cfg.WalkSpeed
		local step = speed * dtp
		local delta = p.Target - p.Pos
		if delta.Magnitude <= step then
			p.Pos = p.Target
			nextStep(p, if panic then nearest else nil)
		else
			p.Pos += delta.Unit * step
		end
		local flat = Vector3.new(p.Target.X - p.Pos.X, 0, p.Target.Z - p.Pos.Z)
		table.insert(movedRoots, p.Root)
		table.insert(
			movedFrames,
			if flat.Magnitude > 0.01
				then CFrame.lookAt(p.Pos, p.Pos + flat)
				else CFrame.new(p.Pos) * p.Root.CFrame.Rotation
		)

		if now >= p.NextTalk and (p.Pos - camPos).Magnitude <= cfg.Bubble.Radius then
			talk(p, now, panic)
		end
	end

	Workspace:BulkMoveTo(movedRoots, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)

	if eaten > 0 and now >= nextEaten then
		Remotes.event(Remotes.Names.Events.PeopleEaten):FireServer(eaten)
		eaten, nextEaten = 0, now + 1
	end

	-- grito 2D: volume da pessoa gritando mais perta da câmera (+ um pouco por outras), suavizado
	local s = cfg.Scream
	local goal = Crowd.crowdVolume(s, screamDists)
	screamLevel += (goal - screamLevel) * math.min(1, s.Smooth * dt)
	screamPlayer.Volume = screamLevel * Options.volume("Sfx")
	local pitch = s.Pitch
	screamPlayer.PlaybackSpeed = pitch.Base + pitch.Wobble * math.sin(now * pitch.Rate * math.pi * 2)
	if screamLevel > 0.01 and not screamPlayer.IsPlaying then
		screamPlayer:Play()
	elseif screamLevel <= 0.01 and goal == 0 and screamPlayer.IsPlaying then
		screamPlayer:Stop()
	end
end

-- braços pra cima: por cima da animação de corrida (jeito atual: Transform no PreSimulation)
local function armsUp()
	local now = os.clock()
	for _, p in people do
		if p.Visible and p.BackAt == 0 and now < p.PanicUntil and not p.Animator.EvaluationThrottled then
			for i, s in p.Shoulders do
				local offset = s.Offset
				if p.Swallow then -- desespero: os braços se debatem, um fora do tempo do outro
					local wave = math.sin(now * 16 + i * 2.4)
					offset *= CFrame.Angles(wave * 0.5, 0, wave * 0.5)
				end
				s.Joint.Transform = offset * s.Joint.Transform
			end
		end
	end
end

local function makeScream()
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "CrowdScream"
	output.Parent = SoundService
	screamPlayer = Instance.new("AudioPlayer")
	screamPlayer.Asset = cfg.Scream.Asset
	screamPlayer.Looping = true
	screamPlayer.Volume = 0
	screamPlayer.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance = screamPlayer
	wire.TargetInstance = output
	wire.Parent = screamPlayer
end

-- skill (Q) de qualquer jogador começou (mesmo evento do SkillFx): a partir de agora as zonas pegam gente
local function onSkill(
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
	local def = if type(index) == "number" then (SkillConfig :: any)[index] else nil
	if def and aimed == true then
		def = Skills.aimed(def) -- mirada: a zona fica parada no ponto (ox, oz), como no servidor
	end
	for _, v in { userId, start, ox, oy, oz, dx, dz, radius } do
		if type(v) ~= "number" then
			return
		end
	end
	if def == nil or folder == nil then
		return
	end
	table.insert(skills, {
		Def = def,
		UserId = userId,
		Start = start,
		OX = ox,
		OY = oy,
		OZ = oz,
		DX = dx,
		DZ = dz,
		Radius = radius,
		Checked = 0,
	})
end

-- PULL solto de qualquer jogador (mesmo evento do PullFx): quem está no círculo é puxado e engolido.
-- Enquanto segura, quem puxa é o laço das pessoas (tornadoes().Pull).
local function onPull(userId: any, _: any, _: any, charge: any)
	local player = if type(userId) == "number" then Tornadoes.fromId(userId) else nil
	local root = player and Tornadoes.root(player)
	if player == nil or folder == nil or root == nil then
		return
	end
	local pcfg = PvpConfig :: Pvp.Config
	local radius = Tornado.radius(TornadoConfig, (player:GetAttribute("TornadoLevel") :: number?) or 1)
	local reach = Pvp.pullReach(pcfg, radius, math.clamp(tonumber(charge) or 0, 0, 1))
	local now = os.clock()
	local c = root.Position
	local height = funnelHeight((player:GetAttribute("TornadoLevel") :: number?) or 1)
	for _, p in people do
		if p.Visible and p.BackAt == 0 and p.Swallow == nil and p.Fall == nil then
			local d = Vector2.new(p.Pos.X - c.X, p.Pos.Z - c.Z).Magnitude
			if d <= reach then
				if player == localPlayer then
					eaten += 1
				end
				startSwallow(p, now, c.X, c.Z, d, height, function()
					return if root.Parent then root.Position else nil
				end, radius)
			end
		end
	end
end

function CrowdClient.init()
	task.spawn(function()
		while not (CityClient.isReady() and CityClient.layout()) do
			task.wait(0.5)
		end
		grid = CityClient.layout().Grid
		local templates, friends = loadTemplates()
		if #templates == 0 then
			warn("[CrowdClient] nenhum avatar carregou: sem pessoas")
			return
		end
		folder = Instance.new("Folder")
		folder.Name = "Crowd"
		folder.Parent = Workspace
		makeScream()
		-- Espalha a criação dos avatares e atualiza os tetos quando o Auto muda.
		local target = 0
		local function setBudget()
			local name = QualityTier.current().Name
			target = (cfg.Count :: any)[name] or cfg.Count.Low
			maxSwallow = (cfg.Swallow.MaxAtOnce :: any)[name] or cfg.Swallow.MaxAtOnce.Low
			detailDist = (cfg.DetailDist :: any)[name] or cfg.DetailDist.Low
			maxFall = (cfg.Fall.MaxAtOnce :: any)[name] or cfg.Fall.MaxAtOnce.Low
		end
		setBudget()
		QualityTier.onChanged(setBudget)
		RunService.Heartbeat:Connect(function()
			if #people == target then
				return
			end
			for _ = 1, QualityConfig.CrowdBatch do
				if #people < target then
					local p = spawnPerson(Crowd.template(templates, friends, #people))
					if p then
						table.insert(people, p)
					end
				elseif #people > target then
					-- Deixa a animação e a contagem de XP terminarem.
					local p = people[#people]
					if p.Swallow or p.Fall then
						break
					end
					table.remove(people)
					p.Walk:Destroy()
					p.Run:Destroy()
					p.Model:Destroy()
				else
					break
				end
			end
		end)
		Remotes.unreliable(Remotes.Names.Unreliable.SkillFx).OnClientEvent:Connect(onSkill)
		Remotes.unreliable(Remotes.Names.Unreliable.BurstFx).OnClientEvent:Connect(onPull)
		RunService.Heartbeat:Connect(update)
		RunService.PreSimulation:Connect(armsUp)
	end)
end

return CrowdClient
