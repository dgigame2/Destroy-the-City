--!strict
-- Tutorial do core loop (DESTROY -> FILL -> EVOLVE com FOCO -> KEEP DESTROYING -> PULL -> SKILL -> em paz) e dica de
-- "parado". Só desenha: o servidor decide XP e nível e grava a flag (atributo "TutorialDone", só sobe, no RevealLevel).
-- Passos e contas em Logic/Tutorial; textos e números em TutorialConfig; FOCO em TutorialFocus.
-- No tutorial as UIs avançadas (OBJECTS, SHOP, INDEX, SETTINGS, SKIP...) somem e voltam uma a uma no RevealLevel.
-- Micro tutorial de orb (1 por tipo), REBIRTH! com foco e apresentações curtas depois dos rebirths (TutorialConfig.Intros).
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
local Tornado = require(Shared.Logic.Tornado)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local WindConfig = require(Shared.Config.WindConfig)
local HttpService = game:GetService("HttpService")
local Options = require(script.Parent.Parent.Options)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local CityClient = require(script.Parent.CityClient)
local OrbClient = require(script.Parent.OrbClient)
local TutorialFocus = require(script.Parent.TutorialFocus)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)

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

	local evolved, evolvedAt = false, 0
	local revealAt: number? = nil -- chegou ao RevealLevel nesta sessão: as UIs voltam a partir daí
	local lastRebirth = rebirths0
	local intros: { { Index: number, Left: number } } = {}
	local windBlob: string? = nil
	local windOwned: any = nil
	local function upgradeReady(rebirths: number): boolean
		local raw = player:GetAttribute("Wind")
		local blob = if type(raw) == "string" then raw else nil
		if blob ~= windBlob then
			windBlob, windOwned = blob, nil
			if blob then
				local ok, data = pcall(HttpService.JSONDecode, HttpService, blob)
				if ok and type(data) == "table" then
					windOwned = data.Owned
				end
			end
		end
		return Tutorial.gearUpgradeReady(
			WindConfig :: any,
			rebirths,
			(player:GetAttribute("Gears") :: number?) or 0,
			windOwned
		)
	end
	local rebirthReadyLeft: number? = nil
	local pullLeft = C.SkillHintSeconds
	local skillLeft = C.SkillHintSeconds
	local nextGoalLeft = C.MilestoneHintSeconds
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

	local function showBanner(text: string)
		if text == "" then
			banner.Visible = false
			shownText = ""
			return
		end
		local b = C.Banner
		local view = bannerGui.AbsoluteSize
		local cx, y, k = Tutorial.place(view.X, view.Y, topY(), b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad)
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
			pop.Scale = if GuiService.ReducedMotionEnabled then 1 else 0.9
			if not GuiService.ReducedMotionEnabled then
				TweenService:Create(pop, TweenInfo.new(b.Fade), { Scale = 1 }):Play()
			end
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

	-- ===== dica: seta no mundo + disco (construção) ou contorno (orb) + seta presa na borda da tela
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
	local disc = Instance.new("Part")
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.CastShadow = true, false, false, false, false
	disc.Material = Enum.Material.Neon
	disc.Color = MARK
	disc.Size = Vector3.new(m.DiscThick, m.Disc, m.Disc)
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
	local targetKind: "orb" | "building" | "none" = "none"
	local nextSearch = 0

	local function clearHint()
		hinting = false
		target = nil
		folder.Parent = nil
		disc.Parent = nil
		outline.Parent = nil
		edge.Visible = false
	end

	-- aponta a seta do mundo para uma orb (contorno no núcleo) ou construção (disco no chão); nil = some
	local function pointAt(kind: "orb" | "building" | "none", pos: Vector3?, core: BasePart?)
		targetKind = if pos then kind else "none"
		target = pos
		if kind == "orb" and core then
			outline.Adornee = core
			outline.Parent = folder
			disc.Parent = nil
		elseif kind == "building" and pos then
			disc.CFrame = CFrame.new(pos + Vector3.new(0, m.DiscTop - m.DiscThick / 2, 0))
				* CFrame.Angles(0, 0, math.pi / 2)
			disc.Parent = folder
			outline.Parent = nil
		end
		folder.Parent = if target then Workspace else nil
	end

	local function dist2d(p: Vector3?, x: number, z: number): number?
		return p and math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)
	end

	local hintOrbBuff = false
	local function search(x: number, z: number, level: number)
		local orbPos, orbCore, tier = OrbClient.nearest(x, z)
		local orbDef = tier and OrbConfig.Tiers[tier]
		hintOrbBuff = orbDef ~= nil and orbDef.Kind ~= nil
		local bPos = CityClient.nearestTarget(x, z, level)
		local kind = Tutorial.hintKind(dist2d(orbPos, x, z), dist2d(bPos, x, z), C.OrbPreferRatio)
		pointAt(kind, if kind == "orb" then orbPos elseif kind == "building" then bPos else nil, orbCore)
	end

	-- micro tutorial de orb (1 vez por tipo nesta sessão): seta na orb até pegar, sumir ou acabar o tempo
	local orbSeen: { [string]: boolean } = {}
	local orbTip: { Core: BasePart, Pos: Vector3, Kind: string, Left: number }? = nil
	local nextOrbLook = 0
	local guiding = false -- seta em cima da 1ª construção (passo "destroy")
	local focus = TutorialFocus.new(playerGui)

	local lastPos: Vector3? = nil
	local accum, sampleAccum = 0, 0
	local stage: Tutorial.Stage = "off"

	RunService.RenderStepped:Connect(function(dt)
		accum += dt
		local t = os.clock()
		-- desenho todo frame: seta subindo/descendo e seta de borda
		if target then
			local bob = if GuiService.ReducedMotionEnabled then 0 else math.sin(t * m.BobSpeed) * m.Bob
			local h = if targetKind == "orb" then m.Height * 0.4 else m.Height
			anchor.CFrame = CFrame.new((target :: Vector3) + Vector3.new(0, h + bob, 0))
			local camera = Workspace.CurrentCamera
			if camera then
				local p, onScreen = camera:WorldToViewportPoint((target :: Vector3) + Vector3.new(0, h, 0))
				local view = camera.ViewportSize
				if onScreen then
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
			if orbTip == nil then
				clearHint()
				guiding = false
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
		-- rebirth agora: entra na fila a apresentação de cada sistema que ele abriu (uma por vez)
		if rebirths > lastRebirth then
			for _, i in Tutorial.intros(C.Intros, lastRebirth, rebirths) do
				table.insert(intros, { Index = i, Left = C.IntroSeconds })
			end
		end
		lastRebirth = rebirths
		-- 1º rebirth disponível: REBIRTH! com foco no botão (o mesmo botão do EVOLVE)
		if rebirths == 0 and Tornado.canRebirth(cfg, level, xp, rebirths) then
			rebirthReadyLeft = rebirthReadyLeft or C.RebirthHintSeconds
		else
			rebirthReadyLeft = nil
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
		if not done then
			local since = if revealAt then t - revealAt - C.RecapSeconds else -1
			local open = {}
			for _, key in Tutorial.unlocked(C.Reveal, since) do
				open[key] = true
			end
			for _, item in C.Reveal do
				setShown(playerGui, item, open[item.Key] == true)
			end
			local last = C.Reveal[#C.Reveal]
			revealing = since >= 0 and since <= last.At + 1.5
			if since > last.At + 1.5 then
				done = true
			end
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
		local nextForm = cfg.Forms[Tornado.form(cfg, level) + 1]
		local nextGoal = done
			and evolved
			and (not skillEligible or skillLeft <= 0)
			and nextGoalLeft > 0
			and nextForm ~= nil
			and rebirths == 0
		-- So a acao do sistema conclui a respectiva dica; menus alheios apenas a pausam.
		local openedObjects = player:GetAttribute("TutorialObjectsOpened") == true
		local openedQuests = player:GetAttribute("TutorialQuestsOpened") == true
		local upgradedGears = player:GetAttribute("TutorialGearsUpgraded") == true
		for i = #intros, 1, -1 do
			local entry = intros[i]
			local key = C.Intros[entry.Index].Key
			if Tutorial.introDone(key, openedObjects, openedQuests, upgradedGears) or entry.Left <= 0 then
				table.remove(intros, i)
			end
		end
		local intro, introItem, introTarget = nil, nil, nil
		local rebirthHint = (rebirthReadyLeft or 0) > 0
		for _, entry in intros do
			local item = C.Intros[entry.Index]
			if item.Key == "Gears" and not upgradeReady(rebirths) then
				continue
			end
			local host = playerGui:FindFirstChild(item.Gui)
			local targetGui = host and host:FindFirstChild(item.Child, true)
			local panelGui = if item.Key == "Quests" and host then host:FindFirstChild("Panel") else nil
			if
				host
				and host:IsA("ScreenGui")
				and host.Enabled
				and targetGui
				and targetGui:IsA("GuiObject")
				and targetGui.Visible
				and (item.Key ~= "Quests" or (panelGui and panelGui:IsA("GuiObject") and panelGui.Visible))
			then
				intro, introItem, introTarget = entry, item, targetGui
				break
			end
		end
		local coaching = usePull or useSkill or nextGoal or intro ~= nil or rebirthHint

		-- micro tutorial de orb: orb perto, tipo ainda não ensinado, primeiros níveis
		if orbTip then
			local tip = orbTip
			if not OrbClient.alive(tip.Core) then
				local reach = Tornado.radius(cfg, level) + C.OrbTip.Reach
				if root and (dist2d(tip.Pos, root.Position.X, root.Position.Z) or math.huge) <= reach then
					InterfaceController.toast(
						if tip.Kind == "buff" then C.Text.BuffBonus else C.Text.OrbBonus,
						GOLD,
						true
					)
				end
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
		elseif root and playing and not busy and not coaching and t >= nextOrbLook then
			nextOrbLook = t + m.Search
			local x, z = root.Position.X, root.Position.Z
			local pos, core, tier = OrbClient.nearest(x, z)
			local def = tier and OrbConfig.Tiers[tier]
			local kind = if def and def.Kind then "buff" else "xp"
			if
				pos
				and core
				and Tutorial.orbTip(
					level,
					C.OrbTip.MaxLevel,
					dist2d(pos, x, z),
					C.OrbTip.Radius,
					orbSeen[kind] == true,
					stage
				)
			then
				orbSeen[kind] = true
				clearHint()
				orbTip = { Core = core, Pos = pos, Kind = kind, Left = C.OrbTip.Seconds }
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
			-- 1ª construção: seta grande em cima dela também (além das setas no chão do FirstGuide)
			if stage == "destroy" and orbTip == nil and not inSafe and playing and not busy then
				guiding = true
				pointAt("building", CityClient.nearestTarget(pos.X, pos.Z, level, true), nil)
			elseif guiding then
				guiding = false
				clearHint()
			end
			if hinting and orbTip == nil and t >= nextSearch then
				nextSearch = t + m.Search
				search(pos.X, pos.Z, level)
			end
		end

		-- banner: um objetivo por vez; pedido de clique no HUD = FOCO (seta + texto no próprio foco)
		local text = ""
		local focusKey: string? = nil
		local focusTarget: Instance? = nil
		if playing and not busy then
			if stage == "evolve" then
				text = C.Text.Evolve
				focusKey, focusTarget = "evolve" .. level, evolveButton
			elseif stage == "recap" then
				text = C.Text.Recap
			elseif useSkill then
				skillLeft = math.max(0, skillLeft - step)
				local preferred = UserInputService.PreferredInput
				text = if preferred == Enum.PreferredInput.Touch
					then C.Text.SkillTouch
					elseif preferred == Enum.PreferredInput.KeyboardAndMouse then string.format(
						C.Text.SkillKey,
						Options.keyText("Skill")
					)
					else C.Text.Skill
				local pvp = playerGui:FindFirstChild("PvpHud")
				focusKey, focusTarget = "skill", pvp and pvp:FindFirstChild("SpecialButton", true)
			elseif stage == "destroy" then
				text = if inSafe then C.Text.Leave else C.Text.Destroy
			elseif orbTip then
				text = if orbTip.Kind == "buff" then C.Text.GrabBuffOrb else C.Text.GrabOrb
			elseif hinting and targetKind == "orb" then
				text = if hintOrbBuff then C.Text.GrabBuffOrb else C.Text.HintOrb
			elseif hinting and targetKind == "building" then
				text = C.Text.HintBuilding
			elseif rebirthHint then
				rebirthReadyLeft = math.max(0, (rebirthReadyLeft or 0) - step)
				text = C.Text.Rebirth
				focusKey, focusTarget = "rebirth", evolveButton
			elseif intro and introItem then
				if introItem.Key == "Objects" then
					intro.Left -= step -- mantém a apresentação antiga curta; metas reais não se completam por tempo
				end
				text = introItem.Text
				focusKey, focusTarget = "intro" .. introItem.Key, introTarget
			elseif stage == "fill" then
				text = C.Text.Fill
			elseif usePull then
				pullLeft = math.max(0, pullLeft - step)
				local pvp = playerGui:FindFirstChild("PvpHud")
				local burst = pvp and pvp:FindFirstChild("BurstButton", true)
				-- celular: botão PULL com foco; PC: clicar em qualquer lugar (não há botão)
				text = if burst then C.Text.PullTouch else C.Text.Pull
				if burst then
					focusKey, focusTarget = "pull", burst
				end
			elseif nextGoal and nextForm then
				nextGoalLeft = math.max(0, nextGoalLeft - step)
				text = "LEVEL " .. tostring(nextForm.From) .. " UNLOCKS " .. string.upper(nextForm.Name) .. "!"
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
	task.spawn(run, player, player:WaitForChild("PlayerGui"))
end

return TutorialClient
