--!strict
-- PvP do jogador local (o servidor decide dano, recarga e morte; ver server/Match/PvpService).
--   * Clique (fora da UI) = PULL na direção do mouse (apertar = começa a carga no servidor; soltar = puxa + micro
--     explosão; segurar = mais alcance/dano e anda mais devagar; animação em client/City/PullFx); Q = skill da forma atual (Config/SkillConfig),
--     na direção do mouse (PC) ou da câmera (celular). Efeitos das skills: client/City/SkillFx.
--     No celular: botões RAJADA e Q junto do pulo (embaixo à direita, acima do botão de pulo).
--   * Investida: o servidor aceita (forma + recarga) e o cliente empurra o próprio personagem.
--     Sucção: o servidor manda Knock e o cliente da vítima puxa o próprio tornado (o cliente é dono da física).
--   * Escudo: bolha de ForceField em volta do tornado (todos veem); pisca no último segundo.
--   * Vida própria embaixo no centro (onde era o botão UPGRADES): "HP atual/máx"; nos outros, nível + vida em cima do tornado
--     (vermelho = dá para atacar; cinza com cadeado = diferença de nível grande demais).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)
local hud = UiConfig.Hud
local hudArt = UiConfig.HudArt
local Pvp = require(Shared.Logic.Pvp)
local PvpConfig = require(Shared.Config.PvpConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)
local Skills = require(Shared.Logic.Skills)
local SkillConfig = require(Shared.Config.SkillConfig)

local PullFx = require(script.Parent.PullFx)
local Style = require(script.Parent.Parent.Ui.Style)
local Menu = require(script.Parent.Parent.Ui.Menu)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local Options = require(script.Parent.Parent.Options)

local PvpClient = {}

local pcfg = PvpConfig :: Pvp.Config
local tcfg = TornadoConfig :: Tornado.Config
local localPlayer = Players.LocalPlayer
local nextBurst = 0
local specialCooldown = 1 -- recarga da última skill usada (o preto da tecla)
local nextSpecial = 0 -- só para mostrar a recarga; quem confere é o servidor
local crownHolder: Frame? = nil
local crownLabel: TextLabel? = nil
local crownLevel: TextLabel? = nil

local function myRoot(): BasePart?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function cameraFlat(): Vector3
	local look = (Workspace.CurrentCamera :: Camera).CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z)
end

-- Direção do tornado até o ponto do chão embaixo do cursor (plano na altura do tornado).
local function aimAt(screen: Vector3, root: BasePart): Vector3
	local ray = (Workspace.CurrentCamera :: Camera):ScreenPointToRay(screen.X, screen.Y)
	if math.abs(ray.Direction.Y) > 1e-3 then
		local t = (root.Position.Y - ray.Origin.Y) / ray.Direction.Y
		if t > 0 then
			local point = ray.Origin + ray.Direction * t
			return Vector3.new(point.X - root.Position.X, 0, point.Z - root.Position.Z)
		end
	end
	return cameraFlat()
end

-- Ponto do chão (na altura do pé do tornado) onde o raio bate; nil se não bate.
local function groundAt(ray: Ray, root: BasePart): Vector3?
	if math.abs(ray.Direction.Y) > 1e-3 then
		local t = (root.Position.Y - TornadoConfig.RootToGround - ray.Origin.Y) / ray.Direction.Y
		if t > 0 then
			return ray.Origin + ray.Direction * t
		end
	end
	return nil
end

local tapPoint: Vector3? = nil -- celular: último toque no chão (mira da skill)
local tapTime = 0

local function burst(direction: Vector3)
	local now = os.clock()
	if now < nextBurst or myRoot() == nil then
		return
	end
	nextBurst = now + pcfg.Burst.Cooldown
	Remotes.event(Remotes.Names.Events.Burst):FireServer(direction.X, direction.Z)
end

-- PULL segurado: apertar avisa o servidor (ele marca a hora); soltar manda a direção. A carga que vale é a do servidor.
local chargeInput: InputObject? = nil

local function sameInput(a: InputObject, b: InputObject): boolean
	if a.UserInputType == Enum.UserInputType.Touch then
		return a == b -- cada dedo tem o próprio InputObject
	end
	return a.UserInputType == b.UserInputType and a.KeyCode == b.KeyCode
end

local function startPull(input: InputObject)
	if chargeInput ~= nil or myRoot() == nil then
		return
	end
	chargeInput = input
	Remotes.event(Remotes.Names.Events.PullCharge):FireServer()
	PullFx.charging(true)
end

local function releasePull(direction: Vector3)
	chargeInput = nil
	PullFx.charging(false)
	if localPlayer:GetAttribute("TutorialPullUsed") ~= true then
		localPlayer:SetAttribute("TutorialPullUsed", true) -- local: o TutorialClient para de ensinar o PULL
	end
	-- sempre avisa o servidor (mesmo na recarga): ele solta a carga e a lentidão
	if myRoot() then
		local now = os.clock()
		if now >= nextBurst then
			nextBurst = now + pcfg.Burst.Cooldown
		end
		Remotes.event(Remotes.Names.Events.Burst):FireServer(direction.X, direction.Z)
	end
end

-- Empurra o próprio tornado por alguns segundos (velocidade horizontal; a vertical continua).
local function push(vx: number, vz: number, seconds: number)
	local root = myRoot()
	if root == nil then
		return
	end
	local stopAt = os.clock() + seconds
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		if os.clock() > stopAt or root.Parent == nil then
			connection:Disconnect()
			return
		end
		root.AssemblyLinearVelocity = Vector3.new(vx, root.AssemblyLinearVelocity.Y, vz)
	end)
end

local function onKnock(vx: any, vz: any, seconds: any)
	if type(vx) == "number" and type(vz) == "number" and type(seconds) == "number" then
		push(vx, vz, math.clamp(seconds, 0, 1))
	end
end

-- posição do mouse sem a barra do Roblox (a mesma medida do input.Position)
local function mousePoint(): Vector3
	local mouse = UserInputService:GetMouseLocation()
	return Vector3.new(mouse.X, mouse.Y - GuiService:GetGuiInset().Y, 0)
end

local asking = false
-- fromButton: clicou na plaquinha SKILL (o mouse está em cima dela, não num alvo)
local function special(fromButton: boolean?)
	local root = myRoot()
	local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
	if asking or root == nil or humanoid == nil then
		return
	end
	-- PC: para onde o mouse aponta; celular: para onde a câmera olha
	local mouseAim = UserInputService.MouseEnabled and not UserInputService.TouchEnabled
	local dir = if mouseAim then aimAt(mousePoint(), root) else cameraFlat()
	-- skill mirada (Aim): PC = chão embaixo do cursor; celular = último toque no chão, se recente
	local current = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	local _, skill = Skills.forForm(SkillConfig, Tornado.form(tcfg, current))
	local point: Vector3? = nil
	if skill.Aim then
		if mouseAim then
			if not fromButton then
				local mouse = mousePoint()
				point = groundAt((Workspace.CurrentCamera :: Camera):ScreenPointToRay(mouse.X, mouse.Y), root)
			end
		elseif os.clock() - tapTime <= skill.Aim.TapSeconds then
			point = tapPoint
		end
		tapPoint = nil
	end
	asking = true
	local ok, name = pcall(function()
		return Remotes.func(Remotes.Names.Functions.Special)
			:InvokeServer(dir.X, dir.Z, point and point.X, point and point.Z)
	end)
	asking = false
	if not ok or type(name) ~= "string" then
		return
	end
	if localPlayer:GetAttribute("TutorialSkillUsed") ~= true then
		localPlayer:SetAttribute("TutorialSkillUsed", true)
	end
	local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	local _, def = Skills.forForm(SkillConfig, Tornado.form(tcfg, level))
	local cooldown = def.Cooldown * ((localPlayer:GetAttribute("PerkCooldown") :: number?) or 1)
	if localPlayer:GetAttribute("NoCooldown") == true then -- /nocd (teste)
		cooldown = 0
	end
	specialCooldown = cooldown
	nextSpecial = os.clock() + cooldown
end

-- ===== HUD =====

local function bar(parent: Instance, name: string, color: Color3): (Frame, Frame)
	local back = Instance.new("Frame")
	back.Name = name
	back.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	back.BorderSizePixel = 0
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(1, 0)
	fc.Parent = fill
	fill.Parent = back
	back.Parent = parent
	return back, fill
end

local function ratioOf(player: Player): number
	local hp = (player:GetAttribute("Hp") :: number?) or 0
	local maxHp = (player:GetAttribute("MaxHp") :: number?) or 1
	return math.clamp(hp / maxHp, 0, 1)
end

local HP_COLOR = Color3.fromRGB(235, 70, 70)
local LOCKED_COLOR = Color3.fromRGB(170, 175, 185)
local SHIELD_COLOR = Color3.fromRGB(120, 200, 255)

-- Mouse e recarga ocupam o mesmo centro na tecla ATTACK.
local function mouseIcon(parent: GuiObject): ImageLabel
	local lp = UiConfig.LowPoly
	local icon = Style.art("Mouse", UiConfig.Icons.AttackMouse, UDim2.fromOffset(lp.AttackMouse, lp.AttackMouse), 7)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Parent = parent
	return icon
end

-- Recarga: disco preto (redondo, centro `center`, caixa `size`) que esvazia de cima para baixo.
-- Retorna quem atualiza (fração que falta, 0 a 1).
local function cooldownCover(key: GuiObject, center: UDim2, size: UDim2, layer: number?): (number) -> ()
	local holder = Instance.new("Frame")
	holder.Name = "Cooldown"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = center
	holder.Size = size
	holder.BackgroundTransparency = 1
	holder.ZIndex = layer or 6
	holder.Visible = false
	local square = Instance.new("UIAspectRatioConstraint") -- celular: tecla retangular, disco no lado menor
	square.Parent = holder
	-- o recorte baixa com a fração; o disco dentro dele fica sempre do tamanho da caixa, preso embaixo
	local clip = Instance.new("Frame")
	clip.Name = "Clip"
	clip.AnchorPoint = Vector2.new(0, 1)
	clip.Position = UDim2.fromScale(0, 1)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.ZIndex = holder.ZIndex
	clip.Parent = holder
	local disk = Instance.new("Frame")
	disk.Name = "Disk"
	disk.AnchorPoint = Vector2.new(0, 1)
	disk.Position = UDim2.fromScale(0, 1)
	disk.BackgroundColor3 = Color3.new(0, 0, 0)
	disk.BackgroundTransparency = 0.35
	disk.BorderSizePixel = 0
	disk.ZIndex = holder.ZIndex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = disk
	disk.Parent = clip
	holder.Parent = key
	return function(fraction: number)
		local f = math.clamp(fraction, 0, 1)
		holder.Visible = f > 0
		if f > 0 then
			clip.Size = UDim2.fromScale(1, f)
			disk.Size = UDim2.fromScale(1, 1 / f)
		end
	end
end

-- SKILL: recarga no botão INTEIRO (retângulo de cantos `radius`, igual ao do botão): a sombra esvazia de cima para baixo.
local function fullCover(target: GuiObject, radius: number, layer: number): (number) -> ()
	local clip = Instance.new("Frame")
	clip.Name = "Cooldown"
	clip.AnchorPoint = Vector2.new(0, 1)
	clip.Position = UDim2.fromScale(0, 1)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.ZIndex = layer
	clip.Visible = false
	local shade = Instance.new("Frame") -- sempre do tamanho do botão, preso embaixo: o recorte só tira o topo
	shade.Name = "Shade"
	shade.AnchorPoint = Vector2.new(0, 1)
	shade.Position = UDim2.fromScale(0, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.3 -- ~70% preto: aparece mesmo sobre o roxo escuro (e sob o escurecimento do tutorial)
	shade.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = shade
	shade.Parent = clip
	-- linha clara na frente da sombra (a "varredura"): acompanha o topo do recorte; recuada dos cantos arredondados
	local front = Instance.new("Frame")
	front.Name = "Front"
	front.AnchorPoint = Vector2.new(0.5, 0)
	front.Position = UDim2.fromScale(0.5, 0)
	front.Size = UDim2.new(1, -16, 0, 3)
	front.BackgroundColor3 = Color3.new(1, 1, 1)
	front.BackgroundTransparency = 0.15
	front.BorderSizePixel = 0
	front.ZIndex = layer
	front.Parent = clip
	clip.Parent = target
	return function(fraction: number)
		local f = math.clamp(fraction, 0, 1)
		clip.Visible = f > 0
		if f > 0 then
			clip.Size = UDim2.fromScale(1, f)
			shade.Size = UDim2.fromScale(1, 1 / f)
		end
	end
end

local function buildHud(): () -> ()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PvpHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local touch = UserInputService.TouchEnabled
	-- vida própria: embaixo no centro
	local hpHolder = Instance.new("Frame")
	hpHolder.Name = "Hp"
	hpHolder.BackgroundTransparency = 1
	hpHolder.AnchorPoint = Vector2.new(0.5, 1)
	hpHolder.Size = UDim2.fromOffset(666, 84)
	hpHolder.Parent = gui
	Hud.block(hpHolder, "Track", "track", 54, 9, 612, 72, -1, 2)
	local clip = Instance.new("Frame")
	clip.Name = "Fill"
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Position = UDim2.fromOffset(60, 15)
	clip.ZIndex = 3
	clip.Parent = hpHolder
	local fill = Menu.frame(clip, 0, 0, 600, 56)
	fill.Name = "FillArt"
	fill.ZIndex = 3
	Hud.paint(fill, "health", -1, 3, true)
	local heart = Style.art("Heart", hudArt.Heart, UDim2.fromOffset(120, 112), 7)
	heart.Position = UDim2.fromOffset(-8, -14)
	heart.Parent = hpHolder
	local hpText = Hud.caption(hpHolder, "HpText", "", 365, 42, 500, 44, 5)
	local leader = Style.block("Crown", "navy", UDim2.fromOffset(260, 46), 3, 16)
	leader.AnchorPoint = Vector2.new(0.5, 1)
	leader.Visible = false
	local leaderScale = Instance.new("UIScale")
	leaderScale.Parent = leader
	local hpScale = Instance.new("UIScale")
	hpScale.Parent = hpHolder
	local keysScale = Instance.new("UIScale")
	local keysHolder = Instance.new("Frame")
	keysHolder.Name = "Keys"
	keysHolder.BackgroundTransparency = 1
	keysHolder.AnchorPoint = Vector2.new(1, 1)
	keysHolder.Size = UDim2.fromOffset(260, UiConfig.LowPoly.KeyGap + 70)
	keysHolder.Visible = not touch
	keysHolder.Parent = gui
	keysScale.Parent = keysHolder
	local touchButtons: { { GuiObject } } = {} -- botão de toque, tamanho e distância do canto (px na tela de referência)
	local function fitHud()
		local s = Style.hudScale(gui)
		keysScale.Scale = math.min(s * UiConfig.LowPoly.KeyScale, gui.AbsoluteSize.X * 0.23 / 260)
		keysHolder.Position = if touch
			then UDim2.new(1, -16 * s, 1, -10 * s) -- celular: perto da borda
			else UDim2.new(1, -20 * s, 1, -20 * s)
		hpScale.Scale = math.min(s * (if touch then hud.TouchHp else hud.PcHp), gui.AbsoluteSize.X * 0.43 / 666)
		hpHolder.Position = UDim2.new(0.5, 0, 1, if touch then -6 else -10)
		-- líder: em cima da vida
		-- (toque: sai da zona do analógico, que vai até 40,6% da largura; um pouco menor para não bater nos botões)
		local vpWidth = (Workspace.CurrentCamera :: Camera).ViewportSize.X
		local crownScale = if touch then 0.8 else 1
		leaderScale.Scale = crownScale
		local crownX = if touch then vpWidth * 0.406 + UiConfig.Gap + 130 * crownScale else vpWidth / 2
		leader.Position = UDim2.new(0, crownX, 1, -16 - 84 * hpScale.Scale)
		-- botões de toque: mesma proporção em todo aparelho (medidas em px de uma tela com o lado menor = Ref)
		local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
		local t = math.clamp(math.min(vp.X, vp.Y) / hud.Touch.Ref, hud.Touch.Min, hud.Touch.Max)
		for _, entry in touchButtons do
			local button, size, corner = entry[1], entry[2] :: any, entry[3] :: any
			local grow = hud.TouchKeyK
			button.Size = UDim2.fromOffset(size.X * t * grow, size.Y * t * grow)
			local portrait = vp.X < vp.Y
			-- celular deitado: rente ao canto de baixo à direita (PULL no canto, SKILL ao lado); o nome cabe embaixo
			local slot = (corner.X - 112) / 84
			local edge = hud.TouchKeyEdge
			local right = if portrait then 18 * t else (edge.Right + slot * (size.X * grow + edge.Gap)) * t
			local bottom = if portrait then 130 * t + (corner.X - 112) * t else edge.Bottom * t
			button.Position = UDim2.new(1, -right, 1, -bottom)
			for _, child in button:GetChildren() do
				if child:IsA("TextLabel") and string.sub(child.Name, -4) == "Name" then -- nome embaixo da tecla
					child.TextSize = 15 * t
					child.Size = UDim2.fromOffset(90 * t, 24 * t)
				end
			end
		end
	end
	Style.onResize(gui, fitHud)
	-- a tela do aparelho (lado menor) pode mudar depois da ScreenGui (rotação, simulador, janela)
	local camera = Workspace.CurrentCamera :: Camera
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitHud)
	fitHud()
	leader.Parent = gui
	local crown = Style.heavy("Leader", "", 18)
	crown.Position = UDim2.fromOffset(52, 0)
	crown.Size = UDim2.new(1, -146, 1, -6)
	crown.TextXAlignment = Enum.TextXAlignment.Left
	crown.TextTruncate = Enum.TextTruncate.AtEnd
	crown.ZIndex = 5
	crown.Parent = leader
	local crownIcon = Style.art("CrownIcon", UiConfig.Icons.Crown, UDim2.fromOffset(50, 50), 6)
	crownIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	crownIcon.Position = UDim2.new(0, 24, 0.5, -4)
	crownIcon.Parent = leader
	local pill = Style.block("Level", "orange", UDim2.fromOffset(84, 30), 5, 10, false)
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -9, 0.5, -3)
	pill.Parent = leader
	local pillText = Style.heavy("Text", "", 14)
	pillText.Size = UDim2.new(1, 0, 1, -5)
	pillText.ZIndex = 6
	pillText.Parent = pill
	crownLevel = pillText
	crownHolder = leader
	crownLabel = crown

	-- sem pulo no jogo: PULL (antes BLAST) no canto de baixo à direita e SKILL ao lado. Tecla turquesa com vento
	if touch then
		local blast = Style.artButton("BurstButton", "", "", UDim2.new(), 40)
		Style.paint(blast, "cyan", 15)
		blast.AnchorPoint = Vector2.new(1, 1)
		blast.Parent = gui
		table.insert(
			touchButtons,
			{ blast, Vector2.new(hud.TouchKey.W, hud.TouchKey.H), Vector2.new(112, UiConfig.LowPoly.TouchBottom) } :: any
		)
		local icon = Style.art("Icon", hudArt.BlastIcon, UDim2.fromScale(0.62, 0.72), 8)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.45)
		icon.Parent = blast
		local name = Style.heavy("BlastName", "PULL", 15)
		name.AnchorPoint = Vector2.new(0.5, 0)
		name.Position = UDim2.new(0.5, 0, 1, 2)
		name.Size = UDim2.fromOffset(90, 24)
		name.Parent = blast
		local blastCover = cooldownCover(blast, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1))
		RunService.RenderStepped:Connect(function()
			blastCover((nextBurst - os.clock()) / pcfg.Burst.Cooldown)
		end)
		-- apertar começa a carga; soltar (em qualquer lugar da tela) puxa na direção da câmera
		blast.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
				startPull(input)
			end
		end)
	end
	-- PC: plaquinhas SKILL e ATTACK com a tecla roxa; toque: só o botão da skill, perto do pulo
	local keySize = if touch then UDim2.fromOffset(hud.TouchKey.W, hud.TouchKey.H) else UDim2.fromOffset(68, 58)
	local function plate(name: string, y: number): Frame
		local skill = name == "SKILL"
		local block = Style.block(name .. "Plate", if skill then "purple" else "cyan", UDim2.fromOffset(260, 70), 4, 22)
		block.Position = UDim2.fromOffset(0, y)
		block.Parent = keysHolder
		local text = Hud.caption(block, name .. "Name", "", 132, 33, 112, 29, 4)
		text.Text = name
		local iconSize = if skill then 61 else 70
		local icon = Style.art(
			"Icon",
			if skill then hudArt.SkillIcon else hudArt.BlastIcon,
			UDim2.fromOffset(iconSize, iconSize),
			8
		)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromOffset(if skill then 220 else 222, if skill then 33 else 35)
		icon.Parent = block
		return block
	end
	local qHit, qText = Style.artButton("SpecialButton", "", "", keySize, if touch then 32 else 27)
	qText.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	qHit.AnchorPoint = if touch then Vector2.new(1, 1) else Vector2.new(0.5, 0.5)
	qHit.Position = if touch then UDim2.new(1, -130, 1, -112) else UDim2.fromOffset(41, 33)
	qHit.Parent = if touch then gui else plate("SKILL", 0)
	if touch then
		table.insert(
			touchButtons,
			{ qHit, Vector2.new(hud.TouchKey.W, hud.TouchKey.H), Vector2.new(196, UiConfig.LowPoly.TouchBottom) } :: any
		)
		Style.paint(qHit, "purple", 15)
		fitHud()
	else
		qText.AnchorPoint = Vector2.new(0.5, 0.5)
		Menu.fitText(qText, 48)
		qText.Size = UDim2.fromOffset(36, 34)
		qText.TextScaled = true
		local outline = qText:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Thickness = 3.6
		end
	end
	qHit.Activated:Connect(function()
		special(true)
	end)
	-- recarga no botão inteiro (PC: a plaquinha SKILL toda; toque: o botão), tempo por cima da sombra
	local whole = if touch then qHit :: GuiObject else qHit.Parent :: GuiObject
	local skillCover = fullCover(whole, if touch then 15 else 22, 10)
	-- PC: embaixo da tecla Q (como antes), sem encostar no texto SKILL; toque: no meio do botão (o ícone some)
	local skillTime = Style.hudText(whole, "SkillCooldownSeconds", 41, 58, 46, if touch then 22 else 15, 2)
	if touch then
		skillTime.Position = UDim2.fromScale(0.5, 0.5)
	end
	skillTime.ZIndex = 11
	skillTime.Active = false
	skillTime.Visible = false
	RunService.RenderStepped:Connect(function()
		local remaining = nextSpecial - os.clock()
		skillCover(if specialCooldown > 0 then remaining / specialCooldown else 0)
		local text = if remaining > 0 then `{math.ceil(remaining)}s` else ""
		if skillTime.Text ~= text then
			skillTime.Text = text
			skillTime.Visible = text ~= ""
		end
	end)
	if touch then
		local skillIcon = Style.art("Icon", hudArt.SkillIcon, UDim2.fromScale(0.62, 0.72), 8)
		skillIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		skillIcon.Position = UDim2.fromScale(0.5, 0.45)
		skillIcon.Parent = qHit
		-- o número da recarga substitui o ícone (sugestão do GPT: lê melhor no celular)
		RunService.RenderStepped:Connect(function()
			skillIcon.Visible = nextSpecial <= os.clock()
		end)
		local qName = Style.heavy("SkillName", "SKILL", 15)
		qName.AnchorPoint = Vector2.new(0.5, 0)
		qName.Position = UDim2.new(0.5, 0, 1, 2)
		qName.Size = UDim2.fromOffset(90, 24)
		qName.Parent = qHit
	else
		-- também é botão: tocar na plaquinha ataca para onde a câmera olha (tela de toque sem o botão BLAST)
		local click = Style.artButton("AttackKey", "", "", keySize, 40)
		click.Activated:Connect(function()
			burst(cameraFlat())
		end)
		click.AnchorPoint = Vector2.new(0.5, 0.5)
		click.Position = UDim2.fromOffset(41, 33)
		click.Parent = plate("ATTACK", UiConfig.LowPoly.KeyGap)
		local icon = mouseIcon(click)
		local lp = UiConfig.LowPoly
		local attackCover =
			cooldownCover(click, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(lp.AttackDisk, lp.AttackDisk), 8)
		local attackTime = Style.hudText(click, "Time", 34, 28, 68, 27, 3)
		local diskTime = Style.hudText(click, "DiskTime", 0, 0, lp.AttackDisk, lp.AttackDiskText, 2)
		diskTime.Position = UDim2.fromScale(0.5, 0.5)
		RunService.RenderStepped:Connect(function()
			local left = nextBurst - os.clock()
			attackCover(left / pcfg.Burst.Cooldown)
			-- Tecla personalizada aparece no mesmo centro quando o ataque está pronto.
			local mouse = Options.get().Keys.Blast == "MouseButton1"
			icon.Visible = mouse
			diskTime.Text = if left > 0 then string.format("%.1f", left) else ""
			attackTime.Text = if left > 0 or mouse then "" else Options.keyText("Blast")
		end)
	end

	return function()
		local ratio = ratioOf(localPlayer)
		clip.Size = UDim2.fromOffset(600 * ratio, 56)
		local hp = math.ceil((localPlayer:GetAttribute("Hp") :: number?) or 0)
		local serverNow = Workspace:GetServerTimeNow()
		local shieldLeft = ((localPlayer:GetAttribute("ShieldUntil") :: number?) or 0) - serverNow
		local boostLeft = ((localPlayer:GetAttribute("DestroyBoostUntil") :: number?) or 0) - serverNow
		local extra = if shieldLeft > 0 then ` · SHIELD {math.ceil(shieldLeft)}s` else ""
		if boostLeft > 0 then
			extra ..= ` · +{math.floor(pcfg.DestroyBoost.Share * 100 + 0.5)}% XP {math.ceil(boostLeft)}s`
		end
		hpText.Text = `HP {hp}/{math.ceil((localPlayer:GetAttribute("MaxHp") :: number?) or 0)}{extra}`
		if touch then
			local remaining = nextSpecial - os.clock()
			qText.Text = if remaining > 0 then tostring(math.ceil(remaining)) else ""
		else
			qText.Text = Options.keyText("Skill")
			qText.Position = UDim2.new(0.5, 0, 0.5, if qText.Text == "Q" then -1 else 0)
		end
	end
end

-- nível + vida em cima do tornado dos outros
type Tag = { Gui: BillboardGui, Label: TextLabel, Fill: Frame, Crown: Frame, Lock: Frame }
local tags: { [Player]: Tag } = {}

local function tagFor(player: Player): Tag
	local tag = tags[player]
	if tag then
		return tag
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PvpTag_" .. player.UserId
	gui.Size = UDim2.fromOffset(110, 34)
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false
	local header = Instance.new("Frame")
	header.Name = "TagHeader"
	header.BackgroundTransparency = 1
	header.Size = UDim2.new(1, 0, 0, 20)
	header.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = header
	local lock = SvgIcons.badge(header, "Lock", Style.label("Fallback", "\u{1F512}", 16), UiConfig.EmojiArt.NameTag)
	local crown = SvgIcons.badge(header, "Crown", Style.label("Fallback", "\u{1F451}", 16), UiConfig.EmojiArt.NameTag)
	crown.LayoutOrder = 1
	local label = Style.label("Level", "", 16)
	label.LayoutOrder = 2
	label.Size = UDim2.fromOffset(0, 20)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Parent = header
	local back, fill = bar(gui, "Hp", HP_COLOR)
	back.Position = UDim2.fromOffset(5, 22)
	back.Size = UDim2.new(1, -10, 0, 8)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	tag = { Gui = gui, Label = label, Fill = fill, Crown = crown, Lock = lock }
	tags[player] = tag
	return tag
end

local function updateTags()
	local entries = {}
	for _, player in Players:GetPlayers() do
		table.insert(entries, {
			Id = player.UserId,
			Level = (player:GetAttribute("TornadoLevel") :: number?) or 1,
			Rebirths = (player:GetAttribute("Rebirths") :: number?) or 0,
		})
	end
	local king = Tornado.biggest(entries)
	if crownHolder and crownLabel then
		local leader = if king then Players:GetPlayerByUserId(king) else nil
		crownHolder.Visible = leader ~= nil
		if leader then
			crownLabel.Text = leader.DisplayName
			if crownLevel then
				crownLevel.Text = `LV {(leader:GetAttribute("TornadoLevel") :: number?) or 1}`
			end
		end
	end
	for _, player in Players:GetPlayers() do
		if player == localPlayer then
			continue
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local tag = tagFor(player)
		if root == nil or not root:IsA("BasePart") then
			tag.Gui.Enabled = false
			continue
		end
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local form = tcfg.Forms[Tornado.form(tcfg, level)]
		tag.Gui.Enabled = true
		tag.Gui.Adornee = root
		tag.Gui.StudsOffsetWorldSpace =
			Vector3.new(0, Tornado.radius(tcfg, level) * (form.Height + form.Crown / 2) + TornadoConfig.RootToGround, 0)
		local fightUntil = (localPlayer:GetAttribute(Pvp.fightKey(player.UserId)) :: number?) or 0
		local mine = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local rebirthsMine = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		local rebirthsTheirs = (player:GetAttribute("Rebirths") :: number?) or 0
		local open =
			Pvp.canFight(pcfg, mine, level, fightUntil - Workspace:GetServerTimeNow(), rebirthsMine, rebirthsTheirs)
		tag.Crown.Visible = king == player.UserId
		tag.Lock.Visible = not open
		tag.Label.Text = `LV {level}`
		tag.Label.TextColor3 = if open then HP_COLOR else LOCKED_COLOR
		tag.Fill.Size = UDim2.fromScale(ratioOf(player), 1)
	end
end

-- ===== escudo: bolha em volta do tornado =====

local bubbles: { [Player]: BasePart } = {}

local function bubbleFor(player: Player): BasePart
	local bubble = bubbles[player]
	if bubble then
		return bubble
	end
	bubble = Instance.new("Part")
	bubble.Name = "ShieldBubble"
	bubble.Shape = Enum.PartType.Ball
	bubble.Material = Enum.Material.ForceField
	bubble.Color = SHIELD_COLOR
	bubble.Anchored = true
	bubble.CanCollide = false
	bubble.CanQuery = false
	bubble.CanTouch = false
	bubble.CastShadow = false
	bubbles[player] = bubble
	return bubble
end

local function updateBubbles()
	local serverNow = Workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local left = ((player:GetAttribute("ShieldUntil") :: number?) or 0) - serverNow
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if left <= 0 or root == nil or not root:IsA("BasePart") then
			if bubbles[player] then
				bubbles[player].Parent = nil
			end
			continue
		end
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local r = Tornado.radius(tcfg, level)
		local form = tcfg.Forms[Tornado.form(tcfg, level)]
		local h = r * form.Height
		local bubble = bubbleFor(player)
		local size = math.max(h, r * 2) * 1.1 -- cobre o funil inteiro
		bubble.Size = Vector3.new(size, size, size)
		-- pé do tornado = root - 3 (igual ao TornadoClient); centro da bolha no meio da altura
		bubble.CFrame = CFrame.new(root.Position + Vector3.new(0, h * 0.5 - TornadoConfig.RootToGround, 0))
		-- pisca no último segundo (avisa que vai acabar)
		bubble.Transparency = if left < 1 and math.floor(left * 8) % 2 == 0 then 0.7 else 0
		bubble.Parent = Workspace
	end
end

-- Celular: tocar na tela (processed = false: não é botão, janela nem analógico) faz o PULL, o mesmo caminho do botão.
-- Tap rápido e parado = puxão na direção da câmera; parado além de TapSeconds = começa a carregar; mexeu mais que
-- SlopPx = câmera, ignora. O servidor continua conferindo recarga/dano.
local pendingTouch: { [InputObject]: { Pos: Vector2, At: number } } = {}

local function beginTouch(input: InputObject)
	if chargeInput ~= nil then
		return
	end
	pendingTouch[input] = { Pos = Vector2.new(input.Position.X, input.Position.Y), At = os.clock() }
	task.delay(pcfg.TouchTap.TapSeconds, function()
		local p = pendingTouch[input]
		if p and chargeInput == nil then -- ainda parado: é segurar, não tap
			pendingTouch[input] = nil
			startPull(input) -- solta no InputEnded
		end
	end)
end

local function touchMoved(input: InputObject)
	local p = pendingTouch[input]
	if p and (Vector2.new(input.Position.X, input.Position.Y) - p.Pos).Magnitude > pcfg.TouchTap.SlopPx then
		pendingTouch[input] = nil -- arrasto de câmera
	end
end

local function endTouch(input: InputObject)
	local p = pendingTouch[input]
	pendingTouch[input] = nil
	if p and Pvp.isTap(pcfg, 0, os.clock() - p.At) and chargeInput == nil then
		startPull(input)
		releasePull(cameraFlat())
	end
end

function PvpClient.init()
	if UserInputService.MouseEnabled then
		UserInputService.MouseIcon = hudArt.Crosshair
	end
	UserInputService.TouchTapInWorld:Connect(function(position, processed)
		local root = myRoot()
		if not processed and root then
			local ray = (Workspace.CurrentCamera :: Camera):ViewportPointToRay(position.X, position.Y)
			tapPoint, tapTime = groundAt(ray, root), os.clock()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if Options.matches("Blast", input) then
			startPull(input) -- solta no InputEnded abaixo
		elseif input.UserInputType == Enum.UserInputType.Touch then
			beginTouch(input) -- celular: tocar na tela (fora de UI) = PULL
		elseif Options.matches("Skill", input) then
			task.spawn(special)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			touchMoved(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		endTouch(input)
		local held = chargeInput
		if held == nil or not sameInput(held, input) then
			return
		end
		local root = myRoot()
		if held.UserInputType == Enum.UserInputType.Touch or root == nil then
			releasePull(cameraFlat()) -- botão do celular: para onde a câmera olha
		else
			-- mouse/tecla: mira no mouse (tecla não tem posição)
			releasePull(aimAt(mousePoint(), root))
		end
	end)
	-- InputEnded perdido (alt-tab, menu, renascer): solta a carga para o PULL não travar
	local function dropCharge()
		if chargeInput then
			releasePull(cameraFlat())
		end
	end
	UserInputService.WindowFocusReleased:Connect(dropCharge)
	localPlayer.CharacterAdded:Connect(dropCharge)
	Remotes.event(Remotes.Names.Events.Knock).OnClientEvent:Connect(onKnock)
	-- evoluiu / rebirth: o servidor zerou a recarga (Q e PULL); limpa os contadores do HUD
	localPlayer:GetAttributeChangedSignal("CooldownReset"):Connect(function()
		nextBurst = 0
		nextSpecial = 0
	end)
	RunService.RenderStepped:Connect(updateBubbles)
	Players.PlayerRemoving:Connect(function(player)
		if bubbles[player] then
			bubbles[player]:Destroy()
			bubbles[player] = nil
		end
		local tag = tags[player]
		if tag then
			tag.Gui:Destroy()
			tags[player] = nil
		end
	end)
	task.spawn(function()
		local refresh = buildHud()
		while true do
			refresh()
			updateTags()
			task.wait(0.1)
		end
	end)
end

return PvpClient
