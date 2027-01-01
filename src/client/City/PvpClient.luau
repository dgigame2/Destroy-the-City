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
local GroupConfig = require(Shared.Config.GroupConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)
local Skills = require(Shared.Logic.Skills)
local Wind = require(Shared.Logic.Wind)
local WindConfig = require(Shared.Config.WindConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local Tornadoes = require(Shared.Tornadoes)

local PullFx = require(script.Parent.PullFx)
local CityClient = require(script.Parent.CityClient)
local RebirthGuide = require(script.Parent.RebirthGuide)
local TutorialLocalization = require(script.Parent.TutorialLocalization)
local Style = require(script.Parent.Parent.Ui.Style)
local Menu = require(script.Parent.Parent.Ui.Menu)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local ProgressBar = require(script.Parent.Parent.Ui.ProgressBar)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local Options = require(script.Parent.Parent.Options)
local ObjectArea = require(script.Parent.ObjectArea)

local PvpClient = {}

local pcfg = PvpConfig :: Pvp.Config
local tcfg = TornadoConfig :: Tornado.Config
local wcfg = WindConfig :: any
local localPlayer = Players.LocalPlayer
local KEYS_H = UiConfig.LowPoly.KeyGap + 70 -- altura das placas SKILL e PULL
local nextBurst = 0
local specialCooldown = 1 -- recarga da última skill usada (o preto da tecla)
local nextSpecial = 0 -- só para mostrar a recarga; quem confere é o servidor
local crownHolder: Frame? = nil
local crownLabel: TextLabel? = nil
local crownLevel: TextLabel? = nil
local crownLook: ((self: boolean, userId: number) -> ())? = nil -- fundo, faixa e foto do melhor do servidor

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

local function burst(direction: Vector3)
	local now = os.clock()
	if now < nextBurst or myRoot() == nil then
		return
	end
	nextBurst = now + pcfg.Burst.Cooldown
	Remotes.event(Remotes.Names.Events.Burst):FireServer(direction.X, direction.Z)
end

-- posição do mouse sem a barra do Roblox (a mesma medida do input.Position)
local function mousePoint(): Vector3
	local mouse = UserInputService:GetMouseLocation()
	return Vector3.new(mouse.X, mouse.Y - GuiService:GetGuiInset().Y, 0)
end

-- Mira da skill: direção e, para as miradas (Aim), o ponto no chão. PC = mouse; controle = câmera; celular, AUTO SKILL
-- (auto) e clique no botão SKILL = construção mais perto que o nível quebra (nenhuma por perto = câmera).
local function skillTarget(root: BasePart, auto: boolean?): (Vector3, Vector3?)
	local gamepad = Options.gamepad()
	local touch = UserInputService.TouchEnabled and not gamepad
	if auto or touch then
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local at = CityClient.nearestBuilding(root.Position.X, root.Position.Z, level)
		if at then
			local dir = Vector3.new(at.X - root.Position.X, 0, at.Z - root.Position.Z)
			if dir.Magnitude > 1e-3 then
				return dir, at
			end
		end
	elseif UserInputService.MouseEnabled and not gamepad then
		local mouse = mousePoint()
		return aimAt(mouse, root),
			groundAt((Workspace.CurrentCamera :: Camera):ScreenPointToRay(mouse.X, mouse.Y), root)
	end
	return cameraFlat(), nil
end

-- Para onde a skill sairia agora (vetor unitário no chão): a mesma mira de special(). Área da skill no tutorial.
function PvpClient.skillAim(): Vector3?
	local root = myRoot()
	if root == nil then
		return nil
	end
	local dir = skillTarget(root)
	return if dir.Magnitude > 1e-3 then dir.Unit else nil
end

-- PULL segurado: apertar avisa o servidor (ele marca a hora e já vai puxando); soltar explode. A carga que vale é a do servidor.
local chargeInput: InputObject? = nil

local function sameInput(a: InputObject, b: InputObject): boolean
	if a.UserInputType == Enum.UserInputType.Touch then
		return a == b -- cada dedo tem o próprio InputObject
	end
	return a.UserInputType == b.UserInputType and a.KeyCode == b.KeyCode
end

local holdId = 0
local releasePull: (direction: Vector3) -> ()

local function startPull(input: InputObject)
	if chargeInput ~= nil or myRoot() == nil then
		return
	end
	chargeInput = input
	localPlayer:SetAttribute("TutorialPullHolding", true)
	Remotes.event(Remotes.Names.Events.PullCharge):FireServer()
	PullFx.charging(true, nextBurst - os.clock())
	-- segurou até o fim: solta sozinho (a explosão sai e a recarga conta)
	holdId += 1
	local id = holdId
	task.delay(pcfg.Pull.Hold.Seconds, function()
		if chargeInput == input and holdId == id then
			releasePull(cameraFlat())
		end
	end)
end

function releasePull(direction: Vector3)
	chargeInput = nil
	localPlayer:SetAttribute("TutorialPullHolding", false)
	PullFx.charging(false)
	if localPlayer:GetAttribute("TutorialPullUsed") ~= true then
		localPlayer:SetAttribute("TutorialPullUsed", true) -- local: o TutorialClient para de ensinar o PULL
	end
	localPlayer:SetAttribute("PullUses", ((localPlayer:GetAttribute("PullUses") :: number?) or 0) + 1)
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

-- Skill de corrida (Dust Dash): parado, o tornado corre sozinho para a mira; quem já anda continua no comando.
local DASH = "DustDash"
local function dash(humanoid: Humanoid, dir: Vector3, seconds: number)
	local untilTime = os.clock() + seconds
	local module = localPlayer:FindFirstChild("PlayerScripts")
		and localPlayer.PlayerScripts:FindFirstChild("PlayerModule")
	local controls = if module then (require(module) :: any):GetControls() else nil
	RunService:UnbindFromRenderStep(DASH)
	-- logo depois do controle padrão, que a cada quadro manda o boneco parar
	RunService:BindToRenderStep(DASH, Enum.RenderPriority.Input.Value + 1, function()
		if os.clock() >= untilTime or humanoid.Health <= 0 or humanoid.Parent == nil then
			RunService:UnbindFromRenderStep(DASH)
			localPlayer:Move(Vector3.zero)
		elseif controls == nil or controls:GetMoveVector().Magnitude < 0.1 then
			localPlayer:Move(dir, false)
		end
	end)
end

local asking = false
-- auto: AUTO SKILL ou clique na plaquinha SKILL (o mouse está em cima dela, não num alvo). alone: saiu sozinha
local function special(auto: boolean?, alone: boolean?)
	local root = myRoot()
	local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
	if asking or root == nil or humanoid == nil then
		return
	end
	local dir, point = skillTarget(root, auto) -- o servidor só usa o ponto nas skills com Aim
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
	if def.SpeedBoost and not alone then -- AUTO SKILL (alone) não arrasta quem está parado
		dash(humanoid, if dir.Magnitude > 1e-3 then dir.Unit else root.CFrame.LookVector, Skills.duration(def))
	end
	local cooldown = def.Cooldown * ((localPlayer:GetAttribute("PerkCooldown") :: number?) or 1)
	if localPlayer:GetAttribute("NoCooldown") == true then -- /nocd (teste)
		cooldown = 0
	end
	specialCooldown = cooldown
	nextSpecial = os.clock() + cooldown
end

-- ===== skill do objeto (G) =====

local nextObject, objectCooldown = 0, 1
local askingObject = false
local objectButton: GuiObject? = nil

-- objeto equipado com skill e o buff dela (nil = nenhum)
local function skillObject(): (any, Wind.Buff?)
	local rebirths = (localPlayer:GetAttribute("ObjectRank") :: number?) or 0
	for id in string.gmatch((localPlayer:GetAttribute("WindEquipped") :: string?) or "", "[^,]+") do
		local buff = Wind.activeBuff(wcfg, id)
		if buff and Wind.usable(wcfg, id, rebirths) then
			return Wind.find(wcfg, id), buff
		end
	end
	return nil, nil
end

-- quiet: ataque automático depois da melhoria; só sai com uma construção na mira (não gasta a recarga à toa)
local function useObject(quiet: boolean?)
	local dir = PvpClient.skillAim()
	local object, buff = skillObject()
	if askingObject or dir == nil or os.clock() < nextObject or buff == nil then
		return
	end
	local root = myRoot()
	if root then
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local reach, minDot = Wind.skillRange(wcfg, buff, Tornado.radius(tcfg, level)), buff.MinDot or 0.5
		if not quiet then
			if buff.Radius == nil then -- cofre, prédio e meteoro: só o círculo onde cai (ObjectFx)
				ObjectArea.expect(object.Id)
			end
		elseif not CityClient.anyAhead(root.Position, level, dir, reach, minDot) then
			return
		end
	end
	askingObject = true
	local ok, used, extra = pcall(function()
		return Remotes.func(Remotes.Names.Functions.WindSkill):InvokeServer(dir.X, dir.Z)
	end)
	askingObject = false
	if ok and used == true and type(extra) == "number" then
		objectCooldown, nextObject = extra, os.clock() + extra
	end
end

-- melhorou o objeto com Gears: ele ataca sozinho assim que houver alvo, já mais forte
function RebirthGuide.strike(id: string)
	for _ = 1, 20 do
		local object = skillObject()
		if object == nil or object.Id ~= id then
			return
		end
		local before = nextObject
		useObject(true)
		if nextObject ~= before then
			return
		end
		task.wait(0.5)
	end
end

-- 1ª vez: aviso simples no botão quando há uma construção na mira (RebirthGuide), sem escurecer nem desenhar o alcance
function RebirthGuide.skill(): (string?, GuiObject?, string?)
	local object, buff = skillObject()
	local root, dir = myRoot(), PvpClient.skillAim()
	local button = objectButton
	local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	local rebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
	if
		localPlayer:GetAttribute("ObjectSkillUsed") ~= false
		or (rebirths == 0 and level < TutorialConfig.ObjectSkillLevel)
		or localPlayer:GetAttribute("TutorialActive") == true
		or object == nil
		or buff == nil
		or root == nil
		or dir == nil
		or button == nil
		or not (button:FindFirstAncestorOfClass("ScreenGui") :: ScreenGui).Enabled
	then
		return nil, nil, nil
	end
	local reach, minDot = Wind.skillRange(wcfg, buff, Tornado.radius(tcfg, level)), buff.MinDot or 0.5
	if not CityClient.anyAhead(root.Position, level, dir, reach, minDot) then
		return nil, nil, nil
	end
	local T = TutorialConfig.Text
	local text = T.ObjectSkill
		.. if UserInputService.PreferredInput == Enum.PreferredInput.Touch
			then T.SkillTouch
			elseif Options.gamepad() then string.format(T.SkillKey, Options.keyText("ObjectSkill"))
			else TutorialLocalization.keyboard("tutorial_press", T.SkillKey, Options.keyText("ObjectSkill"))
	return "ObjectSkill", button, text
end

-- ===== HUD =====

local function ratioOf(player: Player): number
	local hp = (player:GetAttribute("Hp") :: number?) or 0
	local maxHp = (player:GetAttribute("MaxHp") :: number?) or 1
	return math.clamp(hp / maxHp, 0, 1)
end

local HP_COLOR = ProgressBar.color("Hp")
local SHIELD_HP_COLOR = ProgressBar.color("Shield")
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

-- Selo amarelo HOLD do PULL (PC e celular): o clique curto também funciona, mas segurar puxa mais.
local function holdTag(parent: GuiObject, w: number, h: number): Frame
	local tag = Instance.new("Frame")
	tag.Name = "HoldTag"
	tag.BackgroundColor3 = Color3.fromRGB(255, 225, 49)
	tag.Size = UDim2.fromOffset(w, h)
	tag.ZIndex = 9
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = tag
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromRGB(8, 8, 22)
	edge.Thickness = 2
	edge.Parent = tag
	local text = Style.heavy("Text", "HOLD", h - 5)
	text.TextColor3 = Color3.fromRGB(8, 8, 22)
	local outline = text:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Enabled = false -- texto escuro no amarelo: sem contorno lê melhor
	end
	text.Size = UDim2.fromScale(1, 1)
	text.ZIndex = 10
	text.Parent = tag
	tag.Parent = parent
	return tag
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
	local hpBar = ProgressBar.new(hpHolder, 54, 9, 612, 72, HP_COLOR)
	local heart = Style.art("Heart", hudArt.Heart, UDim2.fromOffset(120, 112), 7)
	heart.Position = UDim2.fromOffset(-8, -14)
	heart.Parent = hpHolder
	local shieldArt = Style.art("Shield", hudArt.Shield, UDim2.fromScale(1, 1), 7)
	shieldArt.ScaleType = Enum.ScaleType.Fit
	shieldArt.Visible = false
	shieldArt.Parent = heart
	local hpText = Hud.caption(hpHolder, "HpText", "", 365, 42, 500, 44, 5)
	local leader = Instance.new("Frame") -- cartão "BEST IN SERVER"
	leader.Name = "Crown"
	leader.BackgroundTransparency = 1
	leader.Size = UDim2.fromOffset(260, 58)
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
	keysHolder.Size = UDim2.fromOffset(260, KEYS_H)
	keysHolder.Visible = not touch
	keysHolder.Parent = gui
	keysScale.Parent = keysHolder
	local touchButtons: { [string]: GuiObject } = {} -- "Pull", "Skill" e "Object" (bloco do polegar, hud.TouchPad)
	local function fitHud()
		local s = Style.hudScale(gui)
		keysScale.Scale = Style.hud(math.min(s * UiConfig.LowPoly.KeyScale, gui.AbsoluteSize.X * 0.276 / 260))
		keysHolder.Position = if touch
			then UDim2.new(1, -16 * s, 1, -10 * s) -- celular: perto da borda
			else UDim2.new(1, -20 * s, 1, -20 * s)
		local hpFull = math.min(s * (if touch then hud.TouchHp else hud.PcHp), gui.AbsoluteSize.X * 0.43 / 666)
		hpScale.Scale = Style.hud(hpFull, UiConfig.MinText / 44) -- 44 = texto da vida
		hpHolder.Position = UDim2.new(0.5, 0, 1, if touch then -6 else -10)
		-- líder: em cima da vida
		-- (toque: sai da zona do analógico, que vai até 40,6% da largura; um pouco menor para não bater nos botões)
		local vpWidth = (Workspace.CurrentCamera :: Camera).ViewportSize.X
		local crownScale = Style.hud(if touch then 0.8 else 1, UiConfig.MinText / 18) -- 18 = texto do líder
		leaderScale.Scale = crownScale
		local pad = hud.TouchPad
		local crownX = if touch
			then math.min(
				vpWidth * 0.406 + UiConfig.Gap + 130 * crownScale,
				gui.AbsoluteSize.X
					- (pad.Right + pad.PullW + pad.Gap + pad.KeyW) * hud.Touch.Max
					- UiConfig.Gap
					- 130 * crownScale
			)
			else vpWidth / 2
		leader.Position = UDim2.new(0, crownX, 1, -16 - 84 * hpScale.Scale)
		-- botões de toque: mesma proporção em todo aparelho (medidas em px de uma tela com o lado menor = Ref)
		local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
		local t = math.clamp(math.min(vp.X, vp.Y) / hud.Touch.Ref, hud.Touch.Min, hud.Touch.Max)
		local bottom = if vp.X < vp.Y then pad.PortraitBottom else pad.Bottom
		for name, button in touchButtons do
			local pull = name == "Pull"
			local right = pad.Right + (if pull then 0 else pad.PullW + pad.Gap)
			local rows = if name == "Object" then 1 else 0
			local up = bottom + rows * (pad.KeyH + pad.Gap)
			button.Size =
				UDim2.fromOffset((if pull then pad.PullW else pad.KeyW) * t, (if pull then pad.PullH else pad.KeyH) * t)
			button.Position = UDim2.new(1, -right * t, 1, -up * t)
			for _, child in button:GetChildren() do
				if child:IsA("TextLabel") and string.sub(child.Name, -4) == "Name" then -- nome dentro da tecla
					child.TextSize = (if pull then 17 else 12) * t
					child.Size = UDim2.fromOffset((if pull then pad.PullW else pad.KeyW) * t, 24 * t)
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
	-- outro na frente: cartão azul com faixa dourada; você na frente: o contrário
	local function pair(name: string, size: UDim2, z: number, radius: number, theme: string, mine: string)
		local other = Style.block(name, theme, size, z, radius, false)
		local own = Style.block(name .. "Own", mine, size, z, radius, false)
		for _, f in { other, own } do
			f.AnchorPoint = Vector2.new(0.5, 0)
			f.Position = UDim2.fromScale(0.5, 0)
		end
		return other, own
	end
	local card, ownCard = pair("Card", UDim2.fromScale(1, 1), 3, 16, "navy", "gold")
	card.Parent, ownCard.Parent = leader, leader
	local ribbon, ownRibbon = pair("Ribbon", UDim2.fromOffset(212, 28), 7, 10, "gold", "navy")
	ribbon.Position = UDim2.new(0.5, 0, 0, -16)
	ownRibbon.Position = ribbon.Position
	ribbon.Parent, ownRibbon.Parent = leader, leader
	local title = Style.heavy("Title", "", 15)
	title.Size = UDim2.fromOffset(172, 24)
	title.Position = UDim2.fromOffset(60, -14)
	title.ZIndex = 8
	title.Parent = leader
	local crownIcon = Style.art("CrownIcon", UiConfig.Icons.Crown, UDim2.fromOffset(30, 30), 9)
	crownIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	crownIcon.Position = UDim2.new(0.5, -86, 0, -4)
	crownIcon.Parent = leader
	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.Size = UDim2.fromOffset(40, 40)
	face.Position = UDim2.fromOffset(10, 11)
	face.BackgroundColor3 = Color3.fromRGB(133, 183, 235)
	face.ZIndex = 5
	local faceRound = Instance.new("UICorner")
	faceRound.CornerRadius = UDim.new(0.5, 0)
	faceRound.Parent = face
	local rim = Instance.new("UIStroke")
	rim.Thickness = 2
	rim.Color = Color3.fromRGB(255, 210, 31)
	rim.Parent = face
	face.Parent = leader
	local crown = Style.heavy("Leader", "", 18)
	crown.Position = UDim2.fromOffset(58, 9)
	crown.Size = UDim2.new(1, -154, 0, 42)
	crown.TextXAlignment = Enum.TextXAlignment.Left
	crown.TextTruncate = Enum.TextTruncate.AtEnd
	crown.ZIndex = 5
	crown.Parent = leader
	crownLook = function(self: boolean, userId: number)
		card.Visible, ribbon.Visible = not self, not self
		ownCard.Visible, ownRibbon.Visible = self, self
		title.Text = if self then "YOU'RE THE BEST!" else "BEST IN SERVER"
		face.Image = `rbxthumb://type=AvatarHeadShot&id={userId}&w=48&h=48`
	end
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
		touchButtons.Pull = blast
		local icon = Style.art("Icon", hudArt.BlastIcon, UDim2.fromScale(0.56, 0.56), 8)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = blast
		local hold = holdTag(blast, 56, 19)
		hold.AnchorPoint = Vector2.new(0.5, 0)
		hold.Position = UDim2.new(0.5, 0, 0, 3)
		local name = Style.heavy("BlastName", "PULL", 20)
		name.AnchorPoint = Vector2.new(0.5, 1) -- dentro da tecla, como OBJECTS e INDEX
		name.Position = UDim2.new(0.5, 0, 1, -1)
		name.ZIndex = 9 -- por cima do ícone (8) e do disco da recarga
		name.Size = UDim2.fromOffset(90, 24)
		name.Parent = blast
		local blastCover = cooldownCover(blast, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.15, 1.15))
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
	local keySize = UDim2.fromOffset(68, 58) -- no toque o fitHud troca (hud.TouchPad)
	-- y a partir da placa SKILL; preso embaixo: a coluna cresce para cima quando entra a placa do objeto
	local function plate(name: string, y: number, theme: string, art: string, skill: boolean): Frame
		local block = Style.block(name .. "Plate", theme, UDim2.fromOffset(260, 70), 4, 22)
		block.Position = UDim2.new(0, 0, 1, y - KEYS_H)
		block.Parent = keysHolder
		-- 94: OBJECT é mais longo; ocupa o mesmo espaço de SKILL e não encosta no ícone
		local text = Hud.caption(block, name .. "Name", "", 132, 33, if #name > 5 then 94 else 112, 29, 4)
		text.Text = name
		if skill then
			-- disco escuro atrás do ícone (tornado com raio) para ele saltar do roxo
			local disc = Instance.new("Frame")
			disc.Name = "IconDisc"
			disc.AnchorPoint = Vector2.new(0.5, 0.5)
			disc.Position = UDim2.fromOffset(220, 33)
			disc.Size = UDim2.fromOffset(62, 62)
			disc.BackgroundColor3 = Color3.fromRGB(20, 22, 40)
			disc.BorderSizePixel = 0
			disc.ZIndex = 5
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = disc
			disc.Parent = block
		end
		local iconSize = if skill then 58 else 70
		local icon = Style.art("Icon", art, UDim2.fromOffset(iconSize, iconSize), 8)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromOffset(if skill then 220 else 222, if skill then 33 else 35)
		icon.Parent = block
		return block
	end
	-- tecla de skill (Q e G): botão, letra e recarga. PC: dentro da placa `parent`; toque: solta, no lugar `slot` do bloco
	local lp = UiConfig.LowPoly
	local function skillKey(name: string, theme: string, slot: string, parent: Instance, use: () -> ())
		local key, letter = Style.artButton(name, "", "", keySize, if touch then 32 else 27)
		letter.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		key.AnchorPoint = if touch then Vector2.new(1, 1) else Vector2.new(0.5, 0.5)
		key.Position = if touch then UDim2.new(1, -130, 1, -112) else UDim2.fromOffset(41, 33)
		key.Parent = parent
		if touch then
			touchButtons[slot] = key
			Style.paint(key, theme, 15)
			fitHud()
		else
			letter.AnchorPoint = Vector2.new(0.5, 0.5)
			letter.Position = UDim2.fromScale(0.5, 0.5)
			Menu.fitText(letter, 48)
			letter.Size = UDim2.fromOffset(36, 34)
			letter.TextScaled = true
			local outline = letter:FindFirstChildOfClass("UIStroke")
			if outline then
				outline.Thickness = 3.6
			end
			-- a plaquinha inteira clica (a tecla fica por cima e continua com o próprio botão)
			local hit = Instance.new("TextButton")
			hit.Name = "SkillPlateHit"
			hit.BackgroundTransparency = 1
			hit.Text = ""
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 0
			hit.Parent = parent
			hit.Activated:Connect(use)
		end
		key.Activated:Connect(use)
		-- mesmo disco escuro e número do ATTACK; no toque o disco cobre a tecla
		local cover = cooldownCover(
			key,
			UDim2.fromScale(0.5, 0.5),
			if touch then UDim2.fromScale(1.15, 1.15) else UDim2.fromOffset(lp.AttackDisk, lp.AttackDisk),
			8
		)
		local time: TextLabel? = nil
		if not touch then
			local seconds = Style.hudText(key, "SkillCooldownSeconds", 0, 0, lp.AttackDisk, lp.AttackDiskText, 2)
			seconds.Position = UDim2.new(0.5, 0, 0.5, lp.AttackDisk / 2 - 6) -- embaixo: a letra fica à vista
			seconds.Active = false
			time = seconds
		end
		local function draw(remaining: number, total: number)
			cover(if total > 0 then remaining / total else 0)
			if time then
				time.Text = if remaining > 0 then tostring(math.ceil(remaining)) else ""
			end
		end
		return key, letter, draw
	end
	local function touchFace(key: GuiObject, art: string, name: string): ImageLabel
		local icon = Style.art("Icon", art, UDim2.fromScale(0.62, 0.72), 8)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.45)
		icon.Parent = key
		local label = Style.heavy("SkillName", name, 15)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.new(0.5, 0, 1, -1)
		label.ZIndex = 9
		label.Size = UDim2.fromOffset(90, 24)
		label.Parent = key
		return icon
	end
	local qHit, qText, qDraw = skillKey(
		"SpecialButton",
		"purple",
		"Skill",
		if touch then gui else plate("SKILL", 0, "purple", hudArt.SkillIcon, true),
		function()
			special(true)
		end
	)
	-- skill do objeto equipado (G): só existe na tela com um objeto desses equipado
	local objectPlate = if touch then nil else plate("OBJECT", -lp.KeyGap, "orange", "", true)
	local gHit, gText, gDraw = skillKey("ObjectSkillButton", "orange", "Object", objectPlate or gui, function()
		useObject()
	end)
	local objectIcon = if objectPlate
		then objectPlate:FindFirstChild("Icon") :: ImageLabel
		else touchFace(gHit, "", "OBJECT")
	local objectBox: GuiObject = objectPlate or gHit
	objectBox.Visible = false
	objectButton = objectBox
	RunService.RenderStepped:Connect(function()
		qDraw(nextSpecial - os.clock(), specialCooldown)
		gDraw(nextObject - os.clock(), objectCooldown)
	end)
	if touch then
		touchFace(qHit, hudArt.SkillIcon, "SKILL")
		fitHud()
	else
		-- também é botão: tocar na plaquinha ataca para onde a câmera olha (tela de toque sem o botão BLAST)
		local click = Style.artButton("AttackKey", "", "", keySize, 40)
		click.Activated:Connect(function()
			burst(cameraFlat())
		end)
		click.AnchorPoint = Vector2.new(0.5, 0.5)
		click.Position = UDim2.fromOffset(41, 33)
		local pullPlate = plate("PULL", lp.KeyGap, "cyan", hudArt.BlastIcon, false)
		click.Parent = pullPlate
		-- duas linhas: HOLD (selo amarelo) em cima e PULL embaixo
		local hold = holdTag(pullPlate, 88, 24)
		hold.AnchorPoint = Vector2.new(0.5, 0)
		hold.Position = UDim2.fromOffset(132, 5)
		local pullName = pullPlate:FindFirstChild("PULLName") :: GuiObject
		pullName.Position = UDim2.fromOffset(132, 45)
		local icon = mouseIcon(click)
		local attackCover =
			cooldownCover(click, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(lp.AttackDisk, lp.AttackDisk), 8)
		local attackTime = Style.hudText(click, "Time", 34, 28, 68, 27, 3)
		local diskTime = Style.hudText(click, "DiskTime", 0, 0, lp.AttackDisk, lp.AttackDiskText, 2)
		diskTime.Position = UDim2.new(0.5, 0, 0.5, lp.AttackDisk / 2 - 6)
		RunService.RenderStepped:Connect(function()
			local left = nextBurst - os.clock()
			attackCover(left / pcfg.Burst.Cooldown)
			-- Tecla personalizada aparece no mesmo centro quando o ataque está pronto.
			local mouse = Options.get().Keys.Blast == "MouseButton1" and not Options.gamepad()
			icon.Visible = mouse
			diskTime.Text = if left > 0 then string.format("%.1f", left) else ""
			attackTime.Text = if mouse then "" else Options.keyText("Blast")
		end)
	end

	return function()
		local hp = math.ceil((localPlayer:GetAttribute("Hp") :: number?) or 0)
		local serverNow = Workspace:GetServerTimeNow()
		local shieldLeft = ((localPlayer:GetAttribute("ShieldUntil") :: number?) or 0) - serverNow
		local shielded = shieldLeft > 0
		hpBar.Set(ratioOf(localPlayer), nil, if shielded then SHIELD_HP_COLOR else HP_COLOR)
		shieldArt.Visible = shielded
		heart.ImageTransparency = if shielded then 1 else 0
		local boostLeft = ((localPlayer:GetAttribute("DestroyBoostUntil") :: number?) or 0) - serverNow
		local extra = if shieldLeft > 0 then ` · SHIELD {math.ceil(shieldLeft)}s` else ""
		if boostLeft > 0 then
			extra ..= ` · KILL BONUS +{math.floor(pcfg.DestroyBoost.Share * 100 + 0.5)}% XP {math.ceil(boostLeft)}s`
		end
		hpText.Text = `HP {hp}/{math.ceil((localPlayer:GetAttribute("MaxHp") :: number?) or 0)}{extra}`
		if touch then
			local remaining = nextSpecial - os.clock()
			qText.Text = if remaining > 0 then tostring(math.ceil(remaining)) else ""
		else
			qText.Text = Options.keyText("Skill")
			qText.Position = UDim2.new(0.5, 0, 0.5, if qText.Text == "Q" then -1 else 0)
		end
		local object = skillObject()
		objectBox.Visible = object ~= nil
		keysHolder.Size = UDim2.fromOffset(260, KEYS_H + (if object then lp.KeyGap else 0))
		if object then
			objectIcon.Image = object.Icon
			local remaining = nextObject - os.clock()
			gText.Text = if not touch
				then Options.keyText("ObjectSkill")
				elseif remaining > 0 then tostring(math.ceil(remaining))
				else ""
		end
	end
end

-- nível + vida em cima do tornado dos outros
type Tag = { Gui: BillboardGui, Label: TextLabel, Bar: ProgressBar.Bar, Crown: Frame, Lock: Frame }
local tags: { [Player]: Tag } = {}

local function tagFor(player: Player): Tag
	local tag = tags[player]
	if tag then
		return tag
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PvpTag_" .. Tornadoes.id(player)
	gui.Size = UDim2.fromOffset(110, 34)
	gui.SizeOffset = Vector2.new(0, 0.55) -- a base encosta no topo do tornado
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
	local hp = ProgressBar.new(gui, 5, 21, 100, 13, HP_COLOR, 1)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	tag = { Gui = gui, Label = label, Bar = hp, Crown = crown, Lock = lock }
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
		crownHolder.Visible = leader ~= nil and localPlayer:GetAttribute("TutorialActive") ~= true
		if leader then
			crownLabel.Text = leader.DisplayName
			if crownLook then
				crownLook(leader == localPlayer, leader.UserId)
			end
			if crownLevel then
				crownLevel.Text = `LV {(leader:GetAttribute("TornadoLevel") :: number?) or 1}`
			end
		end
	end
	for _, player in Tornadoes.list() do
		if player == localPlayer then
			continue
		end
		local root = Tornadoes.root(player)
		local tag = tagFor(player)
		if root == nil then
			tag.Gui.Enabled = false
			continue
		end
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local form = tcfg.Forms[Tornado.form(tcfg, level)]
		tag.Gui.Enabled = true
		tag.Gui.Adornee = root
		local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position - root.Position
		tag.Gui.StudsOffsetWorldSpace = Vector3.new(
			0,
			Tornado.tagHeight(
				Tornado.radius(tcfg, level) * form.Height - TornadoConfig.RootToGround,
				(player:GetAttribute("TornadoHalfWidth") :: number?) or 0,
				eye.Y,
				Vector2.new(eye.X, eye.Z).Magnitude
			),
			0
		)
		local fightUntil = (localPlayer:GetAttribute(Pvp.fightKey(Tornadoes.id(player))) :: number?) or 0
		local mine = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local rebirthsMine = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		local rebirthsTheirs = (player:GetAttribute("Rebirths") :: number?) or 0
		local open =
			Pvp.canFight(pcfg, mine, level, fightUntil - Workspace:GetServerTimeNow(), rebirthsMine, rebirthsTheirs)
		tag.Crown.Visible = king == Tornadoes.id(player)
		tag.Lock.Visible = not open
		tag.Label.Text = `LV {level}`
		tag.Label.TextColor3 = if open then HP_COLOR else LOCKED_COLOR
		local shielded = ((player:GetAttribute("ShieldUntil") :: number?) or 0) > Workspace:GetServerTimeNow()
		tag.Bar.Set(ratioOf(player), nil, if shielded then SHIELD_HP_COLOR else HP_COLOR)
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
	for _, player in Tornadoes.list() do
		local left = ((player:GetAttribute("ShieldUntil") :: number?) or 0) - serverNow
		local root = Tornadoes.root(player)
		if left <= 0 or root == nil then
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
		elseif Options.matches("ObjectSkill", input) then
			task.spawn(useObject)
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
		if held.UserInputType == Enum.UserInputType.Touch or root == nil or Options.gamepad() then
			releasePull(cameraFlat()) -- botão do celular ou controle: para onde a câmera olha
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
	-- AUTO SKILL (prêmio do grupo): sai sozinha assim que recarrega; quem confere a recarga é o servidor.
	-- Evoluir zera a recarga: espera a animação (e a tela NEW TORNADO) acabar mais AutoAfterEvolve.
	task.spawn(function()
		local screenEnd = 0
		while true do
			task.wait(GroupConfig.AutoEvery)
			if localPlayer:GetAttribute("LevelUpHold") == true then
				screenEnd = os.clock() + GroupConfig.AutoEvery
			end
			local evolveEnd = math.max(screenEnd, (localPlayer:GetAttribute("EvolveUntil") :: number?) or 0)
			if
				localPlayer:GetAttribute("GroupMember") == true
				and Options.get().AutoSkill
				and localPlayer:GetAttribute("TutorialDone") == true
				and localPlayer:GetAttribute("InMatch") == true
				and ((localPlayer:GetAttribute("Hp") :: number?) or 0) > 0
				and os.clock() >= math.max(nextSpecial, evolveEnd + GroupConfig.AutoAfterEvolve)
			then
				special(true, true)
			end
		end
	end)
	RunService.RenderStepped:Connect(updateBubbles)
	local function forget(player: Player)
		if bubbles[player] then
			bubbles[player]:Destroy()
			bubbles[player] = nil
		end
		local tag = tags[player]
		if tag then
			tag.Gui:Destroy()
			tags[player] = nil
		end
	end
	Players.PlayerRemoving:Connect(forget)
	Tornadoes.watchBots(nil, forget)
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
