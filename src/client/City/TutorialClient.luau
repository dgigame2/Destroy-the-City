--!strict
-- Tutorial do core loop (DESTROY -> FILL -> EVOLVE com FOCO -> KEEP DESTROYING -> PULL -> SKILL -> em paz) e dica de
-- "parado". Só desenha: o servidor decide XP e nível e grava a flag (atributo "TutorialDone", só sobe, no RevealLevel).
-- Passos e contas em Logic/Tutorial; textos e números em TutorialConfig; FOCO em TutorialFocus.
-- No tutorial as outras UIs (TutorialConfig.Reveal) somem: SETTINGS, REWARDS, SHOP e FREE SKIN voltam no RevealLevel; o
-- resto, no 1º rebirth.
-- As construções que o nível atual quebra brilham o jogo todo (depois do tutorial, as de perto). O jogador anda livre: a seta
-- só aparece após UntouchedSeconds sem encostar em nada, no objeto mais perto; depois
-- do BASICS COMPLETE!, até o local recomendado para o nível (CityClient.farm), em etapas curtas (`leg`).
-- Micro tutorial de orb (1 por tipo, com o efeito real) e REBIRTH com foco. WindClient cuida do pós-rebirth.
-- Atributo LOCAL "TutorialActive" no LocalPlayer (não replica): outras UIs (ex.: REWARDS) não abrem enquanto true.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityGen = require(Shared.Logic.CityGen)
local Tutorial = require(Shared.Logic.Tutorial)
local HighlightTrail = require(Shared.Logic.HighlightTrail)
local UiLayout = require(Shared.Logic.UiLayout)
local Tornado = require(Shared.Logic.Tornado)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local Remotes = require(Shared.Remotes)
local Options = require(script.Parent.Parent.Options)
local Track = require(script.Parent.Parent.Track)

local CityClient = require(script.Parent.CityClient)
local QualityTier = require(script.Parent.QualityTier)
local RegionClient = require(script.Parent.RegionClient)
local AreaBorder = require(script.Parent.AreaBorder)
local ArrowTrail = require(script.Parent.ArrowTrail)
local RebirthGuide = require(script.Parent.RebirthGuide)
local StormGuide = require(script.Parent.StormGuide)
local OrbClient = require(script.Parent.OrbClient)
local TutorialFocus = require(script.Parent.TutorialFocus)
local TutorialLocalization = require(script.Parent.TutorialLocalization)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local OfferFx = require(script.Parent.Parent.Ui.OfferFx)
local GroupMenu = require(script.Parent.Parent.Ui.GroupMenu)

local TutorialClient = {}

local C = TutorialConfig
local cfg = TornadoConfig :: Tornado.Config
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local TICK = 0.1 -- segundos entre atualizações da lógica (o desenho anda todo frame)

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
local GOLD = rgb(C.Banner.Color)
local MARK = rgb(C.Marker.Color)
local ARROW = Color3.fromRGB(C.Marker.ArrowColor[1], C.Marker.ArrowColor[2], C.Marker.ArrowColor[3])

local function label(text: string): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = MARK
	l.FontFace = FONT
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = l
	return l
end

local function screenGui(playerGui: Instance, name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ScreenInsets = insets
	gui.Parent = playerGui
	return gui
end

-- Mostra/esconde um item de C.Reveal (ScreenGui inteira ou um filho achado por nome). Escondido fica trancado: o dono
-- da peça não a traz de volta antes da hora. Devolve se achou a peça.
local locks: { [Instance]: RBXScriptConnection } = {}
local function setShown(playerGui: Instance, item: any, shown: boolean): boolean
	local gui = playerGui:FindFirstChild(item.Gui)
	-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
	local piece: any = if item.Child then gui and gui:FindFirstChild(item.Child, true) else gui
	if piece == nil then
		return false
	end
	local property = if item.Child then "Visible" else "Enabled"
	if shown then
		if locks[piece] then
			locks[piece]:Disconnect()
			locks[piece] = nil
		end
		if not item.Own then -- Own: quem decide quando mostrar é o dono
			piece[property] = true
		end
	elseif locks[piece] == nil then
		piece[property] = false
		locks[piece] = piece:GetPropertyChangedSignal(property):Connect(function()
			if piece[property] then
				piece[property] = false
			end
		end)
	end
	return true
end

-- Não sobrepor a orientação a uma janela da cidade nem ao menu nativo.
local function menuOpen(playerGui: Instance): boolean
	if GuiService.MenuIsOpen then
		return true
	end
	local wind = playerGui:FindFirstChild("WindObjects")
	local objects = wind and wind:FindFirstChild("Objects")
	if objects and objects:IsA("GuiObject") and objects.Visible then
		return true
	end
	-- janela do REBIRTH aberta (fica no TornadoHud): o foco não escurece por cima dela
	local hud = playerGui:FindFirstChild("TornadoHud")
	local rebirthWindow = hud and hud:FindFirstChild("RebirthWindow")
	if rebirthWindow and rebirthWindow:IsA("GuiObject") and rebirthWindow.Visible then
		return true
	end
	local menus = playerGui:FindFirstChild("Menus")
	if menus then
		for _, child in menus:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				return true
			end
		end
	end
	return false
end

-- O comando com a tecla do aparelho em uso agora (toque, controle ou teclado).
local function controlText(action: string, key: string, keyText: string, padText: string, touchText: string): string
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		return touchText
	elseif Options.gamepad() then
		return string.format(padText, Options.keyText(action))
	end
	return TutorialLocalization.keyboard(key, keyText, Options.keyText(action))
end

local function pullText(): string
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		return C.Text.PullTouch
	elseif Options.gamepad() or Options.get().Keys.Blast ~= "MouseButton1" then
		return string.format(C.Text.PullKey, Options.keyText("Blast"))
	end
	return C.Text.Pull
end

-- Depois do 1º EVOLVE: a próxima forma que este rebirth já alcança; nos outros, o que o brilho quer dizer.
local function recapText(level: number, rebirths: number): string
	local upcoming = cfg.Forms[Tornado.form(cfg, level) + 1]
	if level <= 2 and upcoming and Tornado.rebirthsFor(cfg, upcoming.From) <= rebirths then
		return string.format(C.Text.NextForm, upcoming.From, string.upper(upcoming.Name))
	end
	return C.Text.Recap
end

local function run(player: Player, playerGui: Instance)
	-- espera o save carregar (o servidor publica TornadoLevel e TutorialDone juntos; 5 s de folga para o 2º chegar)
	while player:GetAttribute("TornadoLevel") == nil do
		task.wait(0.25)
	end
	local waitUntil = os.clock() + 5
	while player:GetAttribute("TutorialDone") == nil and os.clock() < waitUntil do
		task.wait(0.25)
	end
	local function progress(): (number, number, number)
		return (player:GetAttribute("TornadoLevel") :: number?) or 1,
			(player:GetAttribute("TornadoXp") :: number?) or 0,
			(player:GetAttribute("Rebirths") :: number?) or 0
	end
	local level0, xp0, rebirths0 = progress()
	local doneFlag = player:GetAttribute("TutorialDone") :: boolean?
	local done = Tutorial.doneAtLoad(doneFlag, level0, rebirths0, C.RevealLevel)

	local revealed = rebirths0 > 0 -- todas as UIs de C.Reveal à vista (as últimas entram no 1º rebirth)
	local opened: { [string]: boolean } = {} -- as que já voltaram

	local evolved, evolvedAt = false, 0
	-- quando chegou ao RevealLevel (as UIs voltam a partir daí); já entrou com o tutorial feito = desde sempre
	local revealAt: number? = if done then -math.huge else nil
	local evolveTold: { number } = {} -- níveis em que já mandou clicar no EVOLVE
	local completeLeft = 0
	local note, noteLeft = "", 0 -- aviso curto no próprio banner (toast por cima dele encostava em tela baixa)
	local firstXp = false -- aviso da 1ª destruição na tela: a barra de XP pulsa junto
	local skillShown = false -- a dica de skill começou: vai até o uso ou o tempo acabar, nada entra no meio nem a repete
	local pulling = false -- dica do ATTACK na tela: a da skill espera ela acabar
	local skillTarget = false -- há alvo ao alcance da skill: dá para ver o efeito
	local hintSent = false
	local rebirthReadyLeft: number? = nil
	local pullLeft = C.SkillHintSeconds
	local pullShown = false -- só para a métrica da lição
	local skillLeft = C.SkillHintSeconds
	local nextGoalLeft = C.MilestoneHintSeconds
	local still = 0
	local untouched = 0 -- segundos sem encostar em nada que o nível quebra
	local hinting = false
	local lastLevel, lastXp = level0, xp0

	-- ===== banner (um objetivo por vez, grande, longe do analógico e do pulo)
	local bannerGui = screenGui(playerGui, "TutorialBanner", 6, Enum.ScreenInsets.CoreUISafeInsets)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.BackgroundTransparency = 1
	banner.Visible = false
	banner.Parent = bannerGui
	local pop = Instance.new("UIScale")
	pop.Parent = banner
	local bannerText = Instance.new("TextLabel")
	bannerText.BackgroundTransparency = 1
	local iconShare = C.Banner.Icon / C.Banner.H
	bannerText.Position = UDim2.fromScale(0, iconShare - 0.06) -- o texto encosta no desenho
	bannerText.Size = UDim2.fromScale(1, 1.06 - iconShare)
	bannerText.ZIndex = 2
	bannerText.TextScaled = true
	bannerText.TextColor3 = GOLD
	bannerText.FontFace = FONT
	bannerText.Parent = banner
	local bannerSize = Instance.new("UITextSizeConstraint")
	bannerSize.MinTextSize = 12
	bannerSize.Parent = bannerText
	local bannerStroke = Instance.new("UIStroke")
	bannerStroke.Thickness = 4
	bannerStroke.LineJoinMode = Enum.LineJoinMode.Round
	bannerStroke.Parent = bannerText
	local bannerIcon = SvgIcons.image(banner, "Icon", UDim2.fromScale(1, iconShare), 1)
	local shownText = ""
	local leaving: Tween? = nil

	local function topY(): number
		local hud = playerGui:FindFirstChild("TornadoHud")
		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local bar = hud and hud:FindFirstChild("XpBar") :: GuiObject?
		if bar == nil then
			return bannerGui.AbsoluteSize.Y * 0.3
		end
		local bottom = bar.AbsolutePosition.Y + bar.AbsoluteSize.Y
		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local evolveButton = bar:FindFirstChild("Evolve") :: GuiObject?
		if evolveButton and evolveButton.Visible then
			bottom = math.max(bottom, evolveButton.AbsolutePosition.Y + evolveButton.AbsoluteSize.Y)
		end
		return bottom - bannerGui.AbsolutePosition.Y + C.Banner.Gap
	end

	-- botões do HUD que o banner não pode cobrir (C.Banner.Avoid), em px da bannerGui
	local function hudBoxes(): { UiLayout.Rect }
		local boxes = {}
		local origin = bannerGui.AbsolutePosition
		for _, item in C.Banner.Avoid do
			local hud = playerGui:FindFirstChild(item.Gui)
			local box = hud and hud:FindFirstChild(item.Child, true)
			if box and box:IsA("GuiObject") and box.Visible and (hud :: ScreenGui).Enabled then
				local p, s = box.AbsolutePosition - origin, box.AbsoluteSize
				table.insert(boxes, UiLayout.rect(p.X, p.Y, s.X, s.Y))
			end
		end
		return boxes
	end

	local function showBanner(text: string, art: string)
		if text == "" then
			if shownText ~= "" then
				shownText = ""
				leaving = OfferFx.exit(banner, function()
					banner.Visible = false
				end)
			end
			return
		end
		if leaving then
			leaving:Cancel()
			leaving = nil
			pop.Scale = 1
		end
		local b = C.Banner
		local view = bannerGui.AbsoluteSize
		local top = topY()
		local boxes = hudBoxes()
		local cx, y, k = Tutorial.place(view.X, view.Y, top, b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad, boxes)
		if cx == nil then -- celular: sem vão na linha do FREE SKIN, desce para baixo do botão mais alto
			for _, box in boxes do
				if cx == nil and box.Y1 > top and box.Y1 < view.Y / 2 then
					local below = box.Y1 + b.Gap
					cx, y, k =
						Tutorial.place(view.X, view.Y, below, b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad, boxes)
				end
			end
		end
		if cx == nil then -- sem vão entre os botões: menor tamanho, só longe do analógico
			cx, y, k = Tutorial.place(view.X, view.Y, top, b.W, b.H, b.MinScale, b.MinScale, b.Gap, b.Pad)
		end
		if cx == nil then
			banner.Visible = false -- tela pequena demais: melhor sem banner que em cima do analógico
			return
		end
		banner.Position = UDim2.fromOffset(cx :: number, y)
		banner.Size = UDim2.fromOffset(b.W * k, b.H * k)
		bannerSize.MaxTextSize = math.floor(b.TextSize * k)
		banner.Visible = true
		bannerIcon.Image = art
		if text ~= shownText then
			shownText = text
			bannerText.Text = text
			OfferFx.enter(banner, 1, 0.75)
		end
	end

	-- ===== pulso no EVOLVE: anel que cresce e some, dentro do botão (não mexe no UIScale do próprio botão)
	local ring: Frame? = nil
	local ringTween: Tween? = nil
	local function setPulse(button: Instance?)
		if ring and ring.Parent ~= button then
			if ringTween then
				ringTween:Cancel()
			end
			ring:Destroy()
			ring, ringTween = nil, nil
		end
		if button and button:IsA("GuiObject") and button.Visible and ring == nil then
			local r = Instance.new("Frame")
			r.Name = "TutorialPulse"
			r.BackgroundTransparency = 1
			r.ZIndex = button.ZIndex + 10
			r.AnchorPoint = Vector2.new(0.5, 0.5)
			r.Position = UDim2.fromScale(0.5, 0.5)
			r.Size = UDim2.fromScale(1, 1)
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0.5, 0)
			rc.Parent = r
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 5
			stroke.Color = GOLD
			stroke.Parent = r
			local s = Instance.new("UIScale")
			s.Parent = r
			r.Parent = button
			ring = r
			if not GuiService.ReducedMotionEnabled then
				local info = TweenInfo.new(C.Pulse.Seconds * 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1)
				local grow = TweenService:Create(s, info, { Scale = C.Pulse.Scale })
				grow:Play()
				TweenService:Create(stroke, info, { Transparency = 1 }):Play()
				ringTween = grow
			end
		end
	end

	-- ===== dica: seta no mundo + contorno (orb) + seta presa na borda da tela
	local m = C.Marker
	local folder = Instance.new("Folder")
	folder.Name = "TutorialMarker"
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Parent = folder
	local board = Instance.new("BillboardGui")
	board.AlwaysOnTop = true
	board.Size = UDim2.fromOffset(m.ArrowSize, m.ArrowSize)
	board.SizeOffset = Vector2.new(0, 0.5) -- a ponta de baixo fica no ponto
	board.Parent = anchor
	local function guideArrow(parent: Instance, glyph: TextLabel, rotation: number)
		glyph.TextColor3 = ARROW
		SvgIcons.arrow(parent, glyph, rotation, nil, "GuideArrow")
	end
	guideArrow(board, label("\u{25BC}"), 180)
	local border = AreaBorder.new(ARROW)
	local area: { number }? = nil -- área cercada pelo tracejado; vale até o alvo sair dela ou o nível mudar
	local areaLevel = 0
	local trail = ArrowTrail.new("TutorialTrail", ARROW)
	local outline = Instance.new("Highlight")
	outline.FillColor = MARK
	outline.OutlineColor = MARK
	outline.FillTransparency = 0.5
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

	local edgeGui = screenGui(playerGui, "TutorialEdge", 6, Enum.ScreenInsets.None)
	local edge = Instance.new("Frame")
	edge.BackgroundTransparency = 1
	edge.AnchorPoint = Vector2.new(0.5, 0.5)
	edge.Size = UDim2.fromOffset(m.Edge, m.Edge)
	edge.Visible = false
	edge.Parent = edgeGui
	guideArrow(edge, label("\u{25B2}"), 0)

	local target: Vector3? = nil
	local targetTop = 0 -- altura da construção alvo (studs)
	local targetSide = 0 -- maior lado da construção alvo (0 = orb ou ponto no chão): a fila de setas para antes dela
	local targetKind: "orb" | "building" | "idle" | "none" = "none"
	local nextSearch = 0

	local function clearHint()
		hinting = false
		target = nil
		area = nil
		folder.Parent = nil
		outline.Parent = nil
		edge.Visible = false
	end

	-- aponta a seta do mundo para uma orb (contorno no núcleo) ou construção (seta em cima do telhado); nil = some
	local function pointAt(
		kind: "orb" | "building" | "idle" | "none",
		pos: Vector3?,
		core: BasePart?,
		height: number?,
		side: number?
	)
		targetKind = if pos then kind else "none"
		target = pos
		targetTop = height or 0
		targetSide = side or 0
		if pos and side then
			local level = progress()
			local a = area
			if a == nil or level ~= areaLevel or pos.X < a[1] or pos.X > a[3] or pos.Z < a[2] or pos.Z > a[4] then
				area = RegionClient.rect(pos.X, pos.Z) or CityClient.area(pos.X, pos.Z, level, C.Area.Radius)
				areaLevel = level
			end
		else
			area = nil
		end
		if kind == "orb" and core then
			outline.Adornee = core
			outline.Parent = folder
		else
			outline.Parent = nil
			outline.Adornee = nil
		end
		folder.Parent = if target then Workspace else nil
	end

	local function dist2d(p: Vector3?, x: number, z: number): number?
		return p and math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)
	end

	-- a 1ª orb de buff e a 1ª Storm da sessão são amostra grátis; depois pegar não dá o buff, então a dica não promete mais
	local sampled = { Buff = false, Storm = false }
	local function sampleGroup(tier: OrbConfig.Tier): "Buff" | "Storm"
		return if tier.Storm then "Storm" else "Buff"
	end
	local function useful(t: number): boolean
		local tier = OrbConfig.Tiers[t]
		return tier.Kind == nil or (not tier.Paid and not sampled[sampleGroup(tier)])
	end
	local function orbText(t: number): string
		return Tutorial.orbText(OrbConfig.Tiers[t], (player:GetAttribute("PerkBuffTime") :: number?) or 1)
	end

	local hintOrbTier = 1
	local nextLeg = 0
	local legPoint: Vector3? = nil -- trecho sem nada para quebrar: ponto no chão até o jogador chegar nele
	-- Destino longe nunca ganha seta direta: aponta a próxima construção quebrável no caminho, uma por vez.
	local function leg(
		pos: Vector3,
		level: number,
		goal: Vector3?,
		height: number?,
		side: number?
	): (Vector3?, number?, number?)
		local reach = math.max(C.Farm.Step, Tornado.radius(cfg, level) * C.Farm.StepRadii)
		local far = dist2d(goal, pos.X, pos.Z)
		if goal == nil or far == nil or far <= reach then
			legPoint = nil
			return goal, height, side
		end
		local at, h, s = CityClient.step(pos.X, pos.Z, goal, level, reach)
		if at then
			legPoint = nil
			return at, h, s
		end
		local held = legPoint
		if
			held == nil
			or (dist2d(held, pos.X, pos.Z) or 0) < C.Farm.Arrive
			or not Tutorial.forward(pos.X, pos.Z, held.X, held.Z, goal.X, goal.Z)
		then
			local k = reach / far
			held = Vector3.new(pos.X + (goal.X - pos.X) * k, goal.Y, pos.Z + (goal.Z - pos.Z) * k)
			legPoint = held
		end
		return held, nil, nil
	end
	local function search(x: number, z: number, level: number)
		local orbPos, orbCore, tier = OrbClient.nearest(x, z, useful)
		hintOrbTier = tier or hintOrbTier
		local bPos, bHeight, bSide = CityClient.nearestTarget(x, z, level)
		local kind = Tutorial.hintKind(dist2d(orbPos, x, z), dist2d(bPos, x, z), C.OrbPreferRatio)
		if kind == "building" then
			local to, h, s = leg(Vector3.new(x, 0, z), level, bPos, bHeight, bSide)
			pointAt(kind, to, nil, h, s)
		else
			pointAt(kind, if kind == "orb" then orbPos else nil, orbCore)
		end
	end

	-- micro tutorial de orb (1 vez por tipo nesta sessão): seta na orb até pegar, sumir ou acabar o tempo
	-- as orbs de XP ensinam a mesma coisa: contam como um tipo só (0)
	local function lesson(t: number): number
		return if OrbConfig.Tiers[t].Kind then t else 0
	end
	local orbSeen: { [number]: boolean } = {}
	local orbTold: { [number]: boolean } = {} -- tipos cujo efeito já apareceu ao pegar
	local orbTip: { Core: BasePart, Tier: number, Left: number }? = nil
	local nextOrbLook = 0
	local nextTargetLook = 0
	local hasNearbyTargets = false
	local glow = Instance.new("Highlight")
	glow.Name = "TutorialDestructible"
	glow.Enabled = false
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.FillColor = ARROW
	glow.OutlineColor = MARK
	glow.OutlineTransparency = C.TargetCue.OutlineAlpha
	glow.Parent = Workspace
	-- depois do tutorial: local recomendado para o nível (refeito quando o nível muda)
	local farm: CityClient.Farm? = nil
	local farmLevel = 0
	-- brilho em tudo que o nível quebra (até cerca e placa), o jogo todo: no tutorial até longe; depois, as de perto
	local function targets(x: number, z: number, level: number, enabled: boolean)
		local cue = C.TargetCue
		local radius = if not enabled
			then -1
			elseif done then cue.DoneRadius
			elseif QualityTier.current().Name == "Low" then cue.LowRadius
			else cue.Radius
		-- depois do tutorial: fora do local recomendado o brilho puxa para lá (Logic/HighlightTrail, sem marcar o
		-- local); dentro dele, só o que é da região
		local keep: ((number, number, number) -> boolean)? = nil
		local f = farm
		if enabled and done and f then
			local here = RegionClient.current()
			if here and here.Id == f.Region then
				keep = function(_, ox, oz)
					return RegionClient.at(ox, oz) == f.Region
				end
			else
				local goal = CityClient.farmGoal(f)
				if goal then
					radius = if QualityTier.current().Name == "Low" then cue.LowRadius else cue.Radius
					keep = function(id, ox, oz)
						return HighlightTrail.lit(cue.Trail, x, z, ox, oz, goal.X, goal.Z, id)
					end
				end
			end
		end
		local group, count, small = CityClient.groupTargets(CityClient.levelGrid(level), x, z, radius, level, keep)
		hasNearbyTargets = count > 0
		glow.Adornee = group
		glow.Enabled = count + small > 0
	end
	-- a tela já pede um botão ou um ataque: seta, setas no chão, tracejado e seta de borda somem (um pedido por vez)
	local focusing = false
	local guiding = false -- seta em cima da construção mais perto que este nível já quebra (Tutorial.guides)
	local focus = TutorialFocus.new(playerGui)

	local lastPos: Vector3? = nil
	local accum, sampleAccum = 0, 0
	local stage: Tutorial.Stage = "off"

	player:GetAttributeChangedSignal("TutorialFirstDestroy"):Connect(function()
		if not done and player:GetAttribute("TutorialFirstDestroy") == true then
			note, noteLeft, firstXp = C.Text.Destroyed, C.NoteSeconds, true
		end
	end)

	-- A despawn is not a pickup: only orbs the server confirmed as collected reach this listener.
	OrbClient.onCollected(function(core, t)
		local works = useful(t)
		local tier = OrbConfig.Tiers[t]
		if tier.Kind and not tier.Paid then
			sampled[sampleGroup(tier)] = true
		end
		if done then
			return
		end
		orbSeen[lesson(t)] = true
		if works and not tier.Kind and not orbTold[lesson(t)] then -- o buff tem aviso próprio (BigNotice)
			orbTold[lesson(t)] = true
			note, noteLeft, firstXp = orbText(t), C.NoteSeconds, false
		end
		local tip = orbTip
		if tip and (tip.Core == core or not useful(tip.Tier)) then
			orbTip = nil
			clearHint()
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		accum += dt
		local t = os.clock()
		-- desenho todo frame: fila de setas no chão, brilho, seta subindo/descendo e seta de borda
		trail(if focusing or targetKind == "idle" then nil else target, targetSide / 2)
		border(if focusing or target == nil then nil else area, if target then target.Y else 0)
		board.Enabled = not focusing
		outline.Enabled = not focusing
		if glow.Enabled then
			local cue = C.TargetCue
			local breath = if GuiService.ReducedMotionEnabled then 0 else math.sin(t * m.BobSpeed / 2) * cue.FillPulse
			glow.FillTransparency = (if done then cue.DoneFillAlpha else cue.FillAlpha) + breath
			glow.OutlineTransparency = if done then cue.DoneOutlineAlpha else cue.OutlineAlpha
		end
		if target then
			local bob = if GuiService.ReducedMotionEnabled then 0 else math.sin(t * m.BobSpeed) * m.Bob
			local h = if targetKind == "orb" then m.OrbHeight else targetTop + m.RoofGap
			anchor.CFrame = CFrame.new((target :: Vector3) + Vector3.new(0, h + bob, 0))
			local camera = Workspace.CurrentCamera
			if camera then
				local p, onScreen = camera:WorldToViewportPoint((target :: Vector3) + Vector3.new(0, h, 0))
				local view = camera.ViewportSize
				if focusing or onScreen or targetKind == "idle" then -- idle: só a seta em cima do alvo
					edge.Visible = false
				else
					local sx, sy = p.X, p.Y
					if p.Z < 0 then -- atrás da câmera: espelha para apontar para o lado certo
						sx, sy = view.X - sx, view.Y + math.abs(view.Y - sy)
					end
					local x, y, angle = Tutorial.edgeArrow(view.X, view.Y, sx, sy, m.EdgeMargin, view.Y * m.EdgeBottom)
					edge.Position = UDim2.fromOffset(x, y)
					edge.Rotation = angle
					edge.Visible = true
				end
			end
		end
		if accum < TICK then
			return
		end
		local step = accum
		accum = 0

		local level, xp, rebirths = progress()
		local skipped = player:GetAttribute("TutorialSkipped") == true
		if skipped and not done then
			done, revealAt = true, -math.huge
		end
		if level > lastLevel and not done then
			evolved, evolvedAt = true, t
		end
		if not done and revealAt == nil and (level >= C.RevealLevel or rebirths > 0) then
			revealAt = t
		end
		if level ~= lastLevel or xp > lastXp then
			still = 0
			if hinting and orbTip == nil then
				clearHint()
			end
		end
		lastLevel, lastXp = level, xp

		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local playing = root ~= nil and player:GetAttribute("InMatch") == true and CityClient.hasEntered()
		local busy = RebirthGuide.active or menuOpen(playerGui)
		local layout = CityClient.layout()
		local inSafe = root ~= nil
			and layout ~= nil
			and CityGen.inSafeZone(layout.SafeZone, root.Position.X, root.Position.Z)
		-- 1º rebirth disponível: REBIRTH! com foco no botão (o mesmo botão do EVOLVE)
		if rebirths == 0 and Tornado.canRebirth(cfg, level, xp, rebirths) then
			rebirthReadyLeft = rebirthReadyLeft or C.RebirthHintSeconds
		else
			rebirthReadyLeft = nil
		end
		if t >= nextTargetLook then
			nextTargetLook = t + C.TargetCue.Every
			local pos = root and root.Position or Vector3.zero
			if done and playing and farmLevel ~= level and RegionClient.at(0, 0) then
				farm, farmLevel = CityClient.farm(level, RegionClient.at), level
			end
			-- tela de evolução aberta: o Highlight fica nítido por cima do desfoque, então apaga
			targets(pos.X, pos.Z, level, playing and not busy and player:GetAttribute("LevelUpHold") ~= true)
			if not done and not skillShown then
				local at = CityClient.nearestTarget(pos.X, pos.Z, level)
				local near = dist2d(at, pos.X, pos.Z)
				local camera = Workspace.CurrentCamera
				local _, visible = camera:WorldToViewportPoint(at or pos)
				skillTarget = near ~= nil and near <= Tornado.radius(cfg, level) * C.SkillReach and visible
			end
		end
		local canEvolve = Tornado.canEvolve(cfg, level, xp, rebirths)
		stage = Tutorial.stage({
			Done = done,
			Evolved = evolved,
			RecapElapsed = t - evolvedAt,
			Destroyed = player:GetAttribute("TutorialFirstDestroy") == true,
			CanEvolve = canEvolve,
			Level = level,
			Xp = xp,
		}, C.RecapSeconds)

		-- UIs avançadas voltam a partir do RevealLevel (uma por evolução, depois do resumo), sem roubar controle.
		local revealing = false
		if not revealed then
			local since = if revealAt then t - revealAt - C.RecapSeconds else -1
			local open = {}
			for _, key in Tutorial.unlocked(C.Reveal, since, if rebirths > 0 or skipped then math.huge else level) do
				open[key] = true
			end
			local missing = false
			for _, item in C.Reveal do
				if not open[item.Key] then
					setShown(playerGui, item, false)
				elseif not opened[item.Key] and not busy then
					-- janela aberta: o Menu.focus desligou o HUD; a peça volta quando ela fechar
					opened[item.Key] = setShown(playerGui, item, true)
				end
				missing = missing or not opened[item.Key]
			end
			revealing = since >= 0 and since <= C.RevealDone
			if not done and since > C.RevealDone then
				done = true
				completeLeft = C.CompleteSeconds
			end
			revealed = done and not missing
		end

		local active = not done
		if player:GetAttribute("TutorialActive") ~= active then
			player:SetAttribute("TutorialActive", active)
		end
		-- ataque de clique (PULL) no nível PullLevel e skill no SkillLevel: um por vez, até usar ou acabar o tempo
		local early = level <= C.SkillMaxLevel and rebirths == 0 and not inSafe
		local pullUsed = player:GetAttribute("TutorialPullUsed") == true
		local skillUsed = player:GetAttribute("TutorialSkillUsed") == true
		-- só depois da 1ª destruição: uma mecânica por vez
		local skillEligible = active
			and player:GetAttribute("TutorialFirstDestroy") == true
			and player:GetAttribute("TutorialSkillContact") == true
			and not skillUsed
		local useSkill = early
			and skillEligible
			and skillLeft > 0
			and (
				skillShown
				or (
					skillTarget
					and noteLeft <= 0
					and (stage == "fill" or stage == "play")
					and not pulling
					and orbTip == nil
				)
			)
		local usePull = early
			and not useSkill
			and orbTip == nil -- a dica da orb termina antes
			and level >= C.PullLevel
			and not pullUsed
			and pullLeft > 0
		pulling = usePull
		local nextGoal = done
			and evolved
			and (not skillEligible or skillLeft <= 0)
			and nextGoalLeft > 0
			and rebirths == 0
		local rebirthHint = (rebirthReadyLeft or 0) > 0
		local coaching = usePull or useSkill or nextGoal or rebirthHint

		-- micro tutorial de orb: orb perto, tipo ainda não ensinado, primeiros níveis
		if orbTip then
			local tip = orbTip
			if not OrbClient.alive(tip.Core) then
				orbTip = nil
			else
				tip.Left -= step
				if tip.Left <= 0 or not playing or busy or stage == "evolve" or stage == "recap" then
					orbTip = nil
				end
			end
			if orbTip == nil then
				clearHint()
			end
		elseif root and playing and not done and not busy and not inSafe and not coaching and t >= nextOrbLook then
			nextOrbLook = t + m.Search
			local x, z = root.Position.X, root.Position.Z
			local function find(buff: boolean): (Vector3?, BasePart?, number?)
				return OrbClient.nearest(x, z, function(index)
					return not orbSeen[lesson(index)] and useful(index) and (OrbConfig.Tiers[index].Kind ~= nil) == buff
				end)
			end
			-- buff é raro: ganha da orb de XP quando está perto
			local pos, core, tier = find(true)
			if not pos or (dist2d(pos, x, z) or math.huge) > C.OrbTip.Radius then
				pos, core, tier = find(false)
			end
			if
				pos
				and core
				and tier
				and Tutorial.orbTip(level, C.OrbTip.MaxLevel, dist2d(pos, x, z), C.OrbTip.Radius, false, stage)
			then
				orbSeen[lesson(tier)] = true
				clearHint()
				orbTip = { Core = core, Tier = tier, Left = C.OrbTip.Seconds }
				hinting = true
				guiding = false
				pointAt("orb", pos, core)
			end
		end

		local hud = playerGui:FindFirstChild("TornadoHud")
		local evolveButton = hud and hud:FindFirstChild("Evolve", true)
		local pulseTarget: Instance? = nil
		if playing and not busy then
			if useSkill then
				pulseTarget = nil -- o anel do foco já marca o botão
			elseif stage == "evolve" or rebirthHint or (canEvolve and level <= C.HintMaxLevel and not coaching) then
				pulseTarget = evolveButton
			elseif firstXp and noteLeft > 0 then
				pulseTarget = hud and hud:FindFirstChild("XpMeter", true)
			end
		end
		setPulse(pulseTarget)

		if
			root
			and playing
			and not CityClient.touching(root.Position.X, root.Position.Z, level, Tornado.radius(cfg, level))
		then
			untouched += step
		else
			untouched = 0
		end
		-- parado? (amostra a cada Marker.Search segundos)
		sampleAccum += step
		if hinting and orbTip == nil and (done or not playing or busy or inSafe or coaching or revealing) then
			clearHint()
		end
		if guiding and (not playing or busy or untouched == 0) then
			guiding = false
			clearHint()
		end
		if root and sampleAccum >= m.Search then
			local pos = (root :: BasePart).Position
			if lastPos and Tutorial.moved(pos.X - lastPos.X, pos.Z - lastPos.Z, C.MoveMin) then
				still = 0
			else
				still += sampleAccum
			end
			lastPos = pos
			sampleAccum = 0
			if
				playing
				and not done
				and orbTip == nil
				and not coaching
				and not revealing
				and not inSafe
				and Tutorial.shouldHint(still, C.StillSeconds, level, C.HintMaxLevel, busy, stage)
			then
				hinting = true
				if not hintSent then
					hintSent = true
					Remotes.event(Remotes.Names.Events.TutorialHint):FireServer() -- só métrica: novato travado
				end
			end
			if
				hinting
				and orbTip == nil
				and (level > C.HintMaxLevel or not (stage == "off" or stage == "fill" or stage == "play"))
			then
				clearHint()
			end
			-- alvo = construção mais perto que este nível quebra. A dica de parado tem o dela.
			if
				playing
				and not busy
				and not revealing
				and not hinting
				and orbTip == nil
				and rebirths == 0
				and untouched >= C.UntouchedSeconds
				and Tutorial.guides(stage, level, C.HintMaxLevel)
			then
				guiding = true
				local at, height, side = CityClient.nearestTarget(pos.X, pos.Z, level)
				local to, h, s = leg(pos, level, at, height, side)
				pointAt("building", to, nil, h, s)
			elseif guiding then
				guiding = false
				if not hinting then
					clearHint()
				end
			end
			if hinting and orbTip == nil and t >= nextSearch then
				nextSearch = t + m.Search
				search(pos.X, pos.Z, level)
			end
		end

		GroupMenu.tick(
			still,
			done
				and playing
				and not busy
				and not coaching
				and not revealing
				and orbTip == nil
				and player:GetAttribute("LevelUpHold") ~= true
		)
		-- depois do tutorial: seta grande só para quem está parado há muito tempo
		if root and done and playing and not busy and not inSafe and orbTip == nil and still >= C.IdleSeconds then
			if t >= nextLeg then
				nextLeg = t + m.Search
				local pos = (root :: BasePart).Position
				local camera = Workspace.CurrentCamera
				local function seen(at: Vector3): boolean
					local p, onScreen = camera:WorldToViewportPoint(at)
					return onScreen and p.Y > m.ArrowSize -- a seta inteira cabe acima do ponto
				end
				local storm = StormGuide.where()
				if storm and seen(storm + Vector3.new(0, m.OrbHeight, 0)) then
					pointAt("idle", storm, nil, m.OrbHeight)
				else
					local here = RegionClient.current()
					local goal = if farm and not (here and here.Id == farm.Region)
						then CityClient.farmGoal(farm)
						else nil
					local reach = math.max(C.Farm.Step, Tornado.radius(cfg, level) * C.Farm.StepRadii)
					local at, height = CityClient.idleTarget(pos.X, pos.Z, level, reach, goal, seen)
					pointAt("idle", at, nil, height)
				end
			end
		elseif targetKind == "idle" then
			pointAt("none", nil)
		end

		-- banner: um objetivo por vez; pedido de clique no HUD = FOCO (seta + texto no próprio foco)
		local text = ""
		local art = MonetizationConfig.Icons.Blast -- desenho grande do passo; o padrão é o de destruir
		local upcoming = cfg.Forms[Tornado.form(cfg, level) + 1]
		local nextForm = upcoming and UiConfig.FormIcons[upcoming.Name] or art
		local focusKey: string? = nil
		local focusTarget: Instance? = nil
		noteLeft = math.max(0, noteLeft - step)
		if playing and not busy then
			if completeLeft > 0 then
				completeLeft = math.max(0, completeLeft - step)
				text, art = C.Text.CoreComplete, UiConfig.Icons.Star
			elseif useSkill then
				skillLeft = math.max(0, skillLeft - step)
				if not skillShown then
					Track.send("Guide", "SKILL shown")
				end
				skillShown = true
				art = UiConfig.HudArt.SkillIcon
				local T = C.Text
				local mouse = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
				text = controlText("Skill", "tutorial_press", T.SkillKey, T.SkillKey, T.SkillTouch)
					.. "\n"
					.. (if mouse then T.SkillAim else T.SkillAhead)
				local pvp = playerGui:FindFirstChild("PvpHud")
				local key = pvp and pvp:FindFirstChild("SpecialButton", true)
				local plate = key and key.Parent -- PC: a placa SKILL inteira; toque: o próprio botão
				focusKey, focusTarget = "skill", if plate and plate:IsA("GuiObject") then plate else key
			elseif stage == "evolve" and (table.find(evolveTold, level) or #evolveTold < C.EvolveHints) then
				if not table.find(evolveTold, level) then
					table.insert(evolveTold, level)
				end
				local T = C.Text
				text = controlText("Rebirth", "tutorial_press", T.Evolve, T.EvolvePad, T.EvolveTouch)
				art = nextForm
				focusKey, focusTarget = "evolve" .. level, evolveButton
			elseif noteLeft > 0 then
				text, art = note, UiConfig.Icons.XpBoost
			elseif inSafe and guiding and target then
				text = C.Text.Leave
			elseif stage == "recap" then
				text = recapText(level, rebirths)
				art = if text == C.Text.Recap then art else nextForm
			elseif stage == "destroy" then
				text = if not hasNearbyTargets and target == nil then C.Text.FindBuilding else C.Text.Destroy
			elseif orbTip then
				text, art = orbText(orbTip.Tier), UiConfig.Icons.XpBoost
			elseif hinting and targetKind == "orb" then
				text, art = orbText(hintOrbTier), UiConfig.Icons.XpBoost
			elseif hinting and targetKind == "building" then
				text = C.Text.HintBuilding
			elseif rebirthHint then
				rebirthReadyLeft = math.max(0, (rebirthReadyLeft or 0) - step)
				local T = C.Text
				text = controlText("Rebirth", "tutorial_press", T.Rebirth, T.RebirthPad, T.RebirthTouch)
				art = UiConfig.Icons.Rebirth
				focusKey, focusTarget = "rebirth", evolveButton
			elseif stage == "fill" then
				text, art = C.Text.Fill, nextForm
			elseif usePull then
				pullLeft = math.max(0, pullLeft - step)
				if not pullShown then
					pullShown = true
					Track.send("Guide", "PULL shown")
				end
				local pvp = playerGui:FindFirstChild("PvpHud")
				local burst = pvp and pvp:FindFirstChild("BurstButton", true)
				-- celular: botão PULL com foco; PC: clicar em qualquer lugar (não há botão)
				text = pullText()
				art = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
						and text == C.Text.Pull
					then UiConfig.Icons.AttackMouse
					else art
				if burst and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
					focusKey, focusTarget = "pull", burst
				end
			elseif nextGoal then
				nextGoalLeft = math.max(0, nextGoalLeft - step)
				text, art = string.format(C.Text.RebirthGoal, Tornado.maxLevel(cfg, rebirths)), UiConfig.Icons.Rebirth
			end
		end
		local focused = focus(focusKey, if focusTarget and focusTarget:IsA("GuiObject") then focusTarget else nil, text)
		focusing = focused or (coaching and playing and not busy)
		if focused then
			text = "" -- o texto já está no foco, junto da seta
		end
		showBanner(text, art)
	end)
end

function TutorialClient.init()
	GroupMenu.init()
	local player = Players.LocalPlayer
	TutorialLocalization.init(player)
	task.spawn(run, player, player:WaitForChild("PlayerGui"))
end

return TutorialClient
