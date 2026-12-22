--!strict
-- Tutorial do core loop (DESTROY -> FILL -> EVOLVE com FOCO -> KEEP DESTROYING -> PULL -> SKILL -> em paz) e dica de
-- "parado". Só desenha: o servidor decide XP e nível e grava a flag (atributo "TutorialDone", só sobe, no RevealLevel).
-- Passos e contas em Logic/Tutorial; textos e números em TutorialConfig; FOCO em TutorialFocus.
-- No tutorial as outras UIs (menu, FREE SKIN, REWARDS, HP, SKIP...; lista em TutorialConfig.Reveal) somem e voltam uma a uma no RevealLevel.
-- No tutorial brilham TODAS as construções que o nível atual já quebra (seta na mais perto). Depois do BASICS
-- COMPLETE! só o local recomendado para o nível brilha, com setas até lá (CityClient.farm); somem ao chegar.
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
local UiLayout = require(Shared.Logic.UiLayout)
local Tornado = require(Shared.Logic.Tornado)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local Options = require(script.Parent.Parent.Options)

local CityClient = require(script.Parent.CityClient)
local QualityTier = require(script.Parent.QualityTier)
local RegionClient = require(script.Parent.RegionClient)
local StormGuide = require(script.Parent.StormGuide)
local OrbClient = require(script.Parent.OrbClient)
local TutorialFocus = require(script.Parent.TutorialFocus)
local TutorialLocalization = require(script.Parent.TutorialLocalization)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local OfferFx = require(script.Parent.Parent.Ui.OfferFx)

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

-- Mostra/esconde um item de C.Reveal (ScreenGui inteira ou um filho achado por nome). Só escreve se mudou.
local function setShown(playerGui: Instance, item: any, shown: boolean)
	local gui = playerGui:FindFirstChild(item.Gui)
	if gui == nil then
		return
	end
	if item.Child then
		local child = gui:FindFirstChild(item.Child, true)
		if child and child:IsA("GuiObject") and child.Visible ~= shown then
			child.Visible = shown
		end
	elseif gui:IsA("ScreenGui") and gui.Enabled ~= shown then
		gui.Enabled = shown
	end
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

local function controlText(key: string, keyText: string, touchText: string, fallback: string): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return touchText
	elseif preferred == Enum.PreferredInput.KeyboardAndMouse then
		return TutorialLocalization.keyboard(key, keyText, Options.keyText("Rebirth"))
	end
	return fallback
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

	local revealed = done -- todas as UIs de C.Reveal já voltaram (as últimas entram depois do fim do tutorial)

	local evolved, evolvedAt = false, 0
	local revealAt: number? = nil -- chegou ao RevealLevel nesta sessão: as UIs voltam a partir daí
	local completeLeft = 0
	local note, noteLeft = "", 0 -- aviso curto no próprio banner (toast por cima dele encostava em tela baixa)
	local rebirthReadyLeft: number? = nil
	local pullLeft = C.SkillHintSeconds
	local skillLeft = C.SkillHintSeconds
	local nextGoalLeft = C.MilestoneHintSeconds
	local newsLeft = C.RebirthNewsDelay + C.MilestoneHintSeconds
	local still = 0
	local hinting = false
	local lastLevel, lastXp = level0, xp0

	-- ===== banner (um objetivo por vez, grande, longe do analógico e do pulo)
	local bannerGui = screenGui(playerGui, "TutorialBanner", 6, Enum.ScreenInsets.CoreUISafeInsets)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.BackgroundColor3 = Color3.fromRGB(20, 22, 40)
	banner.BackgroundTransparency = 0.25
	banner.Visible = false
	banner.Parent = bannerGui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = banner
	local pop = Instance.new("UIScale")
	pop.Parent = banner
	local bannerText = Instance.new("TextLabel")
	bannerText.BackgroundTransparency = 1
	bannerText.Position = UDim2.fromScale(0.04, 0)
	bannerText.Size = UDim2.fromScale(0.92, 1)
	bannerText.TextScaled = true
	bannerText.TextColor3 = GOLD
	bannerText.FontFace = FONT
	bannerText.Parent = banner
	local bannerSize = Instance.new("UITextSizeConstraint")
	bannerSize.MinTextSize = 12
	bannerSize.Parent = bannerText
	local bannerStroke = Instance.new("UIStroke")
	bannerStroke.Thickness = 3
	bannerStroke.Parent = bannerText
	local shownText = ""
	local leaving: Tween? = nil
	OfferFx.shine(banner, UDim.new(0.5, 0)).ZIndex = 0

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

	local function showBanner(text: string)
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
		local cx, y, k = Tutorial.place(view.X, view.Y, top, b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad, hudBoxes())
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
	board.Parent = anchor
	SvgIcons.arrow(board, label("\u{25BC}"), 180)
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
	SvgIcons.arrow(edge, label("\u{25B2}"), 0)

	local target: Vector3? = nil
	local targetTop = 0 -- altura da construção alvo (studs)
	local targetKind: "orb" | "building" | "farm" | "none" = "none"
	local nextSearch = 0

	local function clearHint()
		hinting = false
		target = nil
		folder.Parent = nil
		outline.Parent = nil
		edge.Visible = false
	end

	-- aponta a seta do mundo para uma orb (contorno no núcleo) ou construção (seta em cima do telhado); nil = some
	local function pointAt(kind: "orb" | "building" | "farm" | "none", pos: Vector3?, core: BasePart?, height: number?)
		targetKind = if pos then kind else "none"
		target = pos
		targetTop = height or 0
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
		local level = progress()
		return Tutorial.orbText(
			OrbConfig.Tiers[t],
			Tornado.orbBar(cfg, level),
			(player:GetAttribute("PerkBuffTime") :: number?) or 1
		)
	end

	local hintOrbTier = 1
	local function search(x: number, z: number, level: number)
		local orbPos, orbCore, tier = OrbClient.nearest(x, z, useful)
		hintOrbTier = tier or hintOrbTier
		local bPos, bHeight = CityClient.nearestTarget(x, z, level)
		local kind = Tutorial.hintKind(dist2d(orbPos, x, z), dist2d(bPos, x, z), C.OrbPreferRatio)
		pointAt(kind, if kind == "orb" then orbPos elseif kind == "building" then bPos else nil, orbCore, bHeight)
	end

	-- micro tutorial de orb (1 vez por tipo nesta sessão): seta na orb até pegar, sumir ou acabar o tempo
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
	glow.FillColor = MARK
	glow.OutlineColor = MARK
	glow.OutlineTransparency = C.TargetCue.OutlineAlpha
	glow.Parent = Workspace
	-- depois do tutorial: local recomendado para o nível (refeito quando o nível muda)
	local farm: CityClient.Farm? = nil
	local farmLevel = 0
	local shownFarm: CityClient.Farm? = nil -- para onde a seta aponta agora
	-- brilho em todas as construções que o nível quebra: no tutorial, a cidade toda; depois, só o local recomendado
	local function targets(x: number, z: number, level: number, enabled: boolean)
		local cue = C.TargetCue
		local grid = if done and farm then farm.Grid else nil
		local radius = if not enabled
			then -1
			elseif QualityTier.current().Name == "Low" then cue.LowRadius
			else cue.Radius
		local group, count = CityClient.groupTargets(grid, x, z, radius, level)
		hasNearbyTargets = count > 0
		glow.Adornee = group
		glow.FillTransparency = if done then cue.FarmFillAlpha else cue.FillAlpha
		glow.Enabled = count > 0
	end
	local guiding = false -- seta em cima da construção mais perto que este nível já quebra (Tutorial.guides)
	local focus = TutorialFocus.new(playerGui)

	local lastPos: Vector3? = nil
	local accum, sampleAccum = 0, 0
	local stage: Tutorial.Stage = "off"

	player:GetAttributeChangedSignal("TutorialFirstDestroy"):Connect(function()
		if not done and player:GetAttribute("TutorialFirstDestroy") == true then
			note, noteLeft = C.Text.Destroyed, C.NoteSeconds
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
		orbSeen[t] = true
		if works and not orbTold[t] then
			orbTold[t] = true
			note, noteLeft = orbText(t), C.NoteSeconds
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
		-- desenho todo frame: seta subindo/descendo e seta de borda
		if target then
			local bob = if GuiService.ReducedMotionEnabled then 0 else math.sin(t * m.BobSpeed) * m.Bob
			local h = if targetKind == "orb" then m.OrbHeight else targetTop + m.RoofGap
			anchor.CFrame = CFrame.new((target :: Vector3) + Vector3.new(0, h + bob, 0))
			local camera = Workspace.CurrentCamera
			if camera then
				local p, onScreen = camera:WorldToViewportPoint((target :: Vector3) + Vector3.new(0, h, 0))
				local view = camera.ViewportSize
				if onScreen or targetKind == "farm" then -- farm: fora da tela quem guia são as setas no chão (o HUD já voltou)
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
		local playing = root ~= nil and player:GetAttribute("InMatch") == true and CityClient.isReady()
		local busy = menuOpen(playerGui)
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
			targets(pos.X, pos.Z, level, playing and not busy and (not done or farm ~= nil))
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

		-- UIs avançadas voltam ao chegar no RevealLevel (uma a uma, depois do resumo), sem roubar controle.
		local revealing = false
		if not revealed then
			local since = if revealAt then t - revealAt - C.RecapSeconds else -1
			local open = {}
			for _, key in Tutorial.unlocked(C.Reveal, since) do
				open[key] = true
			end
			for _, item in C.Reveal do
				-- janela aberta: o Menu.focus desligou o HUD; a peça volta quando ela fechar
				if not (open[item.Key] and busy) then
					setShown(playerGui, item, open[item.Key] == true)
				end
			end
			revealing = since >= 0 and since <= C.RevealDone
			if not done and since > C.RevealDone then
				done = true
				completeLeft = C.CompleteSeconds
			end
			revealed = done and not busy and since > C.Reveal[#C.Reveal].At
		end

		local active = not done
		if player:GetAttribute("TutorialActive") ~= active then
			player:SetAttribute("TutorialActive", active)
		end
		-- ataque de clique (PULL) no nível PullLevel e skill no SkillLevel: um por vez, até usar ou acabar o tempo
		local early = level <= C.SkillMaxLevel and rebirths == 0 and not inSafe
		local pullUsed = player:GetAttribute("TutorialPullUsed") == true
		local skillUsed = player:GetAttribute("TutorialSkillUsed") == true
		local skillEligible = active and player:GetAttribute("TutorialSkillContact") == true and not skillUsed
		local useSkill = early and skillEligible and skillLeft > 0
		local usePull = early and not useSkill and level >= C.PullLevel and not pullUsed and pullLeft > 0
		local nextGoal = done
			and evolved
			and (not skillEligible or skillLeft <= 0)
			and nextGoalLeft > 0
			and rebirths == 0
		-- última forma antes do 1º rebirth: conta o que ele dá, antes de a barra encher
		local cap = Tornado.maxLevel(cfg, rebirths)
		local rebirthNews = done
			and rebirths == 0
			and newsLeft > 0
			and Tornado.form(cfg, level) == Tornado.form(cfg, cap)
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
					return not orbSeen[index] and useful(index) and (OrbConfig.Tiers[index].Kind ~= nil) == buff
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
				orbSeen[tier] = true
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
			if stage == "evolve" or rebirthHint or (canEvolve and level <= C.HintMaxLevel and not coaching) then
				pulseTarget = evolveButton
			elseif useSkill then
				local pvp = playerGui:FindFirstChild("PvpHud")
				pulseTarget = pvp and pvp:FindFirstChild("SpecialButton", true)
			end
		end
		setPulse(pulseTarget)

		-- parado? (amostra a cada Marker.Search segundos)
		sampleAccum += step
		if hinting and orbTip == nil and (not playing or busy or inSafe or coaching or revealing) then
			clearHint()
		end
		if guiding and (not playing or busy) then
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
				and orbTip == nil
				and not coaching
				and not revealing
				and not inSafe
				and Tutorial.shouldHint(still, C.StillSeconds, level, C.HintMaxLevel, busy, stage)
			then
				hinting = true
			end
			if
				hinting
				and orbTip == nil
				and (level > C.HintMaxLevel or not (stage == "off" or stage == "fill" or stage == "play"))
			then
				clearHint()
			end
			-- seta grande em cima da construção (na 1ª, além das setas no chão do FirstGuide). A dica de parado tem a dela.
			if
				playing
				and not busy
				and not revealing
				and not hinting
				and orbTip == nil
				and rebirths == 0
				and Tutorial.guides(stage, level, C.HintMaxLevel)
			then
				guiding = true
				local buildingPos, buildingHeight = CityClient.nearestTarget(pos.X, pos.Z, level, stage == "destroy")
				pointAt("building", buildingPos, nil, buildingHeight)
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

		-- seta até o local recomendado: a de menor prioridade; some ao entrar na região
		local here = RegionClient.current()
		local wantedFarm = if done
				and playing
				and not busy
				and not hinting
				and not guiding
				and orbTip == nil
				and not StormGuide.busy()
				and farm
				and not (here and here.Id == farm.Region)
			then farm
			else nil
		if wantedFarm ~= shownFarm then
			shownFarm = wantedFarm
			if wantedFarm then
				pointAt("farm", wantedFarm.Position)
			elseif targetKind == "farm" then
				pointAt("none", nil)
			end
			StormGuide.farm(if wantedFarm then wantedFarm.Position else nil)
		end

		-- banner: um objetivo por vez; pedido de clique no HUD = FOCO (seta + texto no próprio foco)
		local text = ""
		local focusKey: string? = nil
		local focusTarget: Instance? = nil
		noteLeft = math.max(0, noteLeft - step)
		if playing and not busy then
			if completeLeft > 0 then
				completeLeft = math.max(0, completeLeft - step)
				text = C.Text.CoreComplete
			elseif stage == "evolve" then
				text = controlText("tutorial_controls_evolve", C.Text.Evolve, C.Text.EvolveTouch, C.Text.EvolveOther)
				focusKey, focusTarget = "evolve" .. level, evolveButton
			elseif noteLeft > 0 then
				text = note
			elseif inSafe and guiding and target then
				text = C.Text.Leave
			elseif stage == "recap" then
				text = C.Text.Recap
			elseif useSkill then
				skillLeft = math.max(0, skillLeft - step)
				local preferred = UserInputService.PreferredInput
				text = if preferred == Enum.PreferredInput.Touch
					then C.Text.SkillTouch
					elseif preferred == Enum.PreferredInput.KeyboardAndMouse then TutorialLocalization.keyboard(
						"tutorial_controls_skill",
						C.Text.SkillKey,
						Options.keyText("Skill")
					)
					else C.Text.Skill
				local pvp = playerGui:FindFirstChild("PvpHud")
				focusKey, focusTarget = "skill", pvp and pvp:FindFirstChild("SpecialButton", true)
			elseif stage == "destroy" then
				local preferred = UserInputService.PreferredInput
				if not hasNearbyTargets and target == nil then
					text = C.Text.FindBuilding
				elseif preferred == Enum.PreferredInput.Touch then
					text = C.Text.DestroyTouch
				elseif preferred == Enum.PreferredInput.KeyboardAndMouse then
					text = C.Text.DestroyKeys
				else
					text = C.Text.Destroy
				end
			elseif orbTip then
				text = orbText(orbTip.Tier)
			elseif hinting and targetKind == "orb" then
				text = orbText(hintOrbTier)
			elseif hinting and targetKind == "building" then
				text = C.Text.HintBuilding
			elseif rebirthHint then
				rebirthReadyLeft = math.max(0, (rebirthReadyLeft or 0) - step)
				text =
					controlText("tutorial_controls_rebirth", C.Text.Rebirth, C.Text.RebirthTouch, C.Text.RebirthOther)
				focusKey, focusTarget = "rebirth", evolveButton
			elseif stage == "fill" then
				text = C.Text.Fill
			elseif usePull then
				pullLeft = math.max(0, pullLeft - step)
				local pvp = playerGui:FindFirstChild("PvpHud")
				local burst = pvp and pvp:FindFirstChild("BurstButton", true)
				-- celular: botão PULL com foco; PC: clicar em qualquer lugar (não há botão)
				text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch
					then C.Text.PullTouch
					else C.Text.Pull
				if burst and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
					focusKey, focusTarget = "pull", burst
				end
			elseif nextGoal then
				nextGoalLeft = math.max(0, nextGoalLeft - step)
				text = string.format(C.Text.RebirthGoal, cap)
			elseif rebirthNews then
				newsLeft = math.max(0, newsLeft - step)
				local prize = cfg.Forms[Tornado.form(cfg, cap) + 1]
				if prize and newsLeft <= C.MilestoneHintSeconds then
					text = string.format(C.Text.RebirthNews, cap, string.upper(prize.Name))
				end
			end
		end
		local focused = focus(focusKey, if focusTarget and focusTarget:IsA("GuiObject") then focusTarget else nil, text)
		if focused then
			text = "" -- o texto já está no foco, junto da seta
		end
		showBanner(text)
	end)
end

function TutorialClient.init()
	local player = Players.LocalPlayer
	TutorialLocalization.init(player)
	task.spawn(run, player, player:WaitForChild("PlayerGui"))
end

return TutorialClient
