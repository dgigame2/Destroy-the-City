--!strict
-- Dados da aba REWARDS, vindos da retenção (servidor/RetentionService): o atributo "Retention" (JSON) no jogador
-- e o RemoteFunction "Retention" (ação, arg). A UI (RewardsMenu, RewardsController) só usa snapshot(), claim(),
-- save() e onChanged(); não conhece a origem dos números.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RewardsConfig = require(Shared.Config.RewardsConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local WindConfig = require(Shared.Config.WindConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Wind = require(Shared.Logic.Wind)
local Rewards = require(Shared.Logic.Rewards)
local Tornado = require(Shared.Logic.Tornado)
local Remotes = require(Shared.Remotes)

local Feedback = require(script.Parent.Parent.Feedback)
local Style = require(script.Parent.Style)
local WindowFx = require(script.Parent.WindowFx)
local NoticeQueue = require(script.Parent.NoticeQueue)

local localPlayer = Players.LocalPlayer
local tcfg = TornadoConfig :: Tornado.Config

-- Short: "+100" (painel QUESTS); Currency: "Scrap" | "Gears" (ícone ao lado do Short)
export type Goal = Rewards.Goal & {
	Index: number,
	Text: string,
	Prize: string,
	Short: string,
	Kind: string?,
	Currency: string,
}
export type Snapshot = {
	Ready: boolean, -- false = o servidor ainda não mandou nada (perfil carregando)
	Login: {
		Day: number,
		Days: number,
		Claimable: boolean,
		CanClaim: boolean,
		Cards: { { Icon: string, Short: string } },
		TodayText: string,
		TomorrowText: string,
	},
	Gifts: { Rewards.Gift },
	GiftPrize: { string },
	GiftIcon: { [number]: string }, -- ícone do prêmio: arte da caixa, do buff de XP ou do Scrap
	GiftBand: { [number]: string }, -- "Base" | "Crate" | "Big" (cor do cartão)
	Next: Rewards.Gift?,
	Goals: { Goal },
	Bonus: { Ready: boolean, Claimed: boolean, Prize: string }?,
	Prize: boolean, -- bolinha vermelha
	PrizeCount: number, -- número do selo do REWARDS
	FirstEvolved: boolean, -- depois do 1º EVOLVE a vitrine do Starter Pack aparece
	StarterOwned: boolean,
}

local RewardsData = {}

local listeners: { () -> () } = {}

local function decode(name: string): any
	local raw = localPlayer:GetAttribute(name)
	if type(raw) ~= "string" then
		return nil
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(data) == "table" then data else nil
end

local function level(): number
	return (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
end

-- Ícone, texto do card e frase do prêmio de um dia do login.
local function loginDay(day: number, mult: number): (string, string, string)
	local prize = Wind.loginPrize(WindConfig :: any, day, mult)
	local buff = prize.Buff
	if buff then
		local icons = UiConfig.BuffHud.Icons
		local icon = if buff.Mult < 2 then icons.XpLow else icons.Xp
		return icon, `{buff.Mult}x {math.floor(buff.Seconds / 60)}MIN`, Rewards.buffText(buff)
	end
	for _, crate in WindConfig.Crates do
		if crate.Id == prize.Crate then
			local name = if prize.Count > 1 then `{prize.Count}x {crate.Name}` else crate.Name
			if prize.Scrap > 0 then
				local art = if prize.Count > 1 then MonetizationConfig.Icons.AirportCrate2 else crate.Icon
				return art, `x{prize.Count} +{prize.Scrap}`, `{name} + {prize.Scrap} SCRAP`
			end
			return crate.Icon, "CRATE", name
		end
	end
	local pile = if prize.Scrap / mult < RewardsConfig.BigScrap then "ScrapSmall" else "ScrapBig"
	return MonetizationConfig.Icons[pile], `{prize.Scrap}`, `{prize.Scrap} SCRAP`
end

-- Ícone do prêmio (presente/toast): arte da caixa, senão o ícone do buff de XP, senão o do Scrap; nil = nenhum.
local function prizeIcon(prize: any): string?
	for _, crate in WindConfig.Crates do
		if crate.Id == prize.Crate then
			return crate.Icon
		end
	end
	local buff = prize.Buff
	if type(buff) == "table" and type(buff.Mult) == "number" then
		local icons = UiConfig.BuffHud.Icons
		return if buff.Mult < 2 then icons.XpLow else icons.Xp
	end
	if (prize.Scrap or 0) > 0 then
		return MonetizationConfig.Icons.ScrapSmall
	end
	return if (prize.XpBar or 0) > 0 then UiConfig.BuffHud.Icons.Xp else nil -- XP puro: sem buff, sem caixa
end

function RewardsData.snapshot(): Snapshot
	local s = decode("Retention")
	local perks = decode("Perks")
	local snapshot: Snapshot = {
		Ready = s ~= nil,
		Login = {
			Day = 1,
			Days = 7,
			Claimable = false,
			CanClaim = false,
			Cards = {},
			TodayText = "",
			TomorrowText = "",
		},
		Gifts = {},
		GiftPrize = {},
		GiftIcon = {},
		GiftBand = {},
		Next = nil,
		Goals = {},
		Bonus = nil,
		Prize = false,
		PrizeCount = 0,
		FirstEvolved = Tornado.form(tcfg, level()) > 1,
		StarterOwned = perks ~= nil and perks.Starter == true,
	}
	if s == nil then
		return snapshot
	end
	local played = Rewards.played(s.Played or 0, s.At or 0, s.Counting == true, Workspace:GetServerTimeNow())
	local unlock, claimed = {}, {}
	for i, gift in s.Gifts or {} do
		unlock[i] = gift.Minutes * 60
		claimed[i] = gift.Claimed == true
		snapshot.GiftPrize[i] = Rewards.prizeText(gift.XpBar, gift.Scrap, gift.Buff, gift.Crate, gift.Gears)
		snapshot.GiftBand[i] = if i == #s.Gifts then "Big" elseif gift.Crate then "Crate" else "Base"
		local icon = prizeIcon(gift)
		if icon then
			snapshot.GiftIcon[i] = icon
		end
	end
	snapshot.Gifts = Rewards.gifts(unlock, played, claimed)
	snapshot.Next = Rewards.nextGift(snapshot.Gifts)
	for i, goal in s.Goals or {} do
		local text = RewardsConfig.GoalText[goal.Kind] or "%d"
		table.insert(snapshot.Goals, {
			Index = i,
			Kind = if type(goal.Kind) == "string" then goal.Kind else nil,
			Text = if type(goal.Text) == "string" then goal.Text else string.format(text, goal.Target), -- quests rotativas mandam Text
			Progress = math.min(goal.Progress, goal.Target),
			Target = goal.Target,
			Claimed = goal.Claimed == true,
			Prize = if goal.PrizeKind == "Gears"
				then `+{goal.Gears or 0} GEARS`
				else Rewards.prizeText(goal.XpBar, goal.Scrap),
			Short = if type(goal.Prize) == "string" then goal.Prize else `+{goal.Scrap or 0}`, -- "+N"; a moeda é o ícone
			Currency = if goal.PrizeKind == "Gears" then "Gears" else "Scrap", -- quest paga Scrap OU Gears
		})
	end
	if s.Bonus then
		snapshot.Bonus = {
			Ready = s.Bonus.Ready == true,
			Claimed = s.Bonus.Claimed == true,
			Prize = Rewards.prizeText(s.Bonus.XpBar, s.Bonus.Scrap),
		}
	end
	-- O dia permanece resgatável até o CLAIM manual confirmado pelo servidor.
	local login = s.Login
	if login then
		local mult = login.Mult or 1
		local cards = {}
		for d = 1, login.Max do
			local icon, short = loginDay(d, mult)
			cards[d] = { Icon = icon, Short = short }
		end
		local _, _, todayText = loginDay(login.Day, mult)
		local _, _, tomorrowText = loginDay(login.TomorrowDay, mult)
		local hp = localPlayer:GetAttribute("Hp")
		local alive = localPlayer:GetAttribute("InMatch") == true and type(hp) == "number" and hp > 0
		local hasBuff = Wind.loginPrize(WindConfig :: any, login.Day, mult).Buff ~= nil
		snapshot.Login = {
			Day = login.Day,
			Days = login.Max,
			Claimable = login.Claimed ~= true,
			CanClaim = Rewards.dailyCanClaim(login.Claimed == true, hasBuff, alive),
			Cards = cards,
			TodayText = todayText,
			TomorrowText = tomorrowText,
		}
	end
	snapshot.PrizeCount = Rewards.prizeCount({
		LoginClaimable = snapshot.Login.Claimable,
		Gifts = snapshot.Gifts,
		Goals = {}, -- quest pronta se pega no painel QUESTS, não na REWARDS
		BonusReady = snapshot.Bonus ~= nil and snapshot.Bonus.Ready,
	})
	snapshot.Prize = snapshot.PrizeCount > 0
	return snapshot
end

local function notify()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

local function invoke(action: string, arg: any?): (boolean, any)
	local ok, success, info = pcall(function()
		return Remotes.func(Remotes.Names.Functions.Retention):InvokeServer(action, arg)
	end)
	if not ok then
		return false, "error"
	end
	return success == true, info
end

-- Aviso "YOU GOT" com tudo que o servidor devolveu (XpBar, Scrap, Gears, Buff, Crate, Got), uma linha por item, sem
-- caixa: ícone da moeda (Scrap ou Gears) num disco dourado à esquerda + texto com contorno. Camada própria
-- (UiConfig.RewardToast.DisplayOrder) ACIMA das janelas: o toast do NoticesUI (DisplayOrder 0) ficava atrás da REWARDS.
local toastGui: ScreenGui? = nil
local toastRow: Frame? = nil
local toastBody: TextLabel? = nil
local toastDisc: Frame? = nil
local toastIcon: ImageLabel? = nil
local toastFit: UIScale? = nil
local currencyBurst: CanvasGroup? = nil
local currencyBurstRotation: Tween? = nil
local currencyBurstFade: Tween? = nil
local CURRENCY_BURST_ANGLE = -8

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- Uma camada decorativa dentro do disco: não entra na lista nem muda a margem do texto.
local function makeCurrencyBurst(disc: Frame): CanvasGroup
	local burst = Instance.new("CanvasGroup")
	burst.Name = "CurrencySunburst"
	burst.Size = UDim2.fromScale(1, 1)
	burst.BackgroundTransparency = 1
	burst.Visible = false
	burst.ZIndex = 1
	burst.Parent = disc

	for i = 0, 6 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(if i % 2 == 0 then 0.075 else 0.041, if i % 2 == 0 then 0.94 else 0.87)
		ray.Rotation = i * 180 / 7
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(255, 245, 182) else Color3.fromRGB(232, 147, 31)
		ray.Parent = burst

		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.16, 0.28),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.84, 0.28),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
	end

	return burst
end

local function stopCurrencyBurst()
	local rotation, fade = currencyBurstRotation, currencyBurstFade
	currencyBurstRotation, currencyBurstFade = nil, nil
	if rotation then
		rotation:Cancel()
		rotation:Destroy()
	end
	if fade then
		fade:Cancel()
		fade:Destroy()
	end
end

local function showCurrencyBurst(disc: Frame, visible: boolean, seconds: number)
	stopCurrencyBurst()
	local burst = currencyBurst
	if burst and burst.Parent ~= disc then
		burst = nil
		currencyBurst = nil
	end
	if visible and burst == nil then
		burst = makeCurrencyBurst(disc)
		currencyBurst = burst
	end
	if burst == nil then
		return
	end
	burst.Visible = visible
	burst.GroupTransparency = 0
	burst.Rotation = CURRENCY_BURST_ANGLE
	if not visible then
		return
	end

	-- O fade termina antes do ScreenGui apagar; o disco e o ícone não perdem opacidade.
	local fadeSeconds = math.min(0.55, seconds * 0.45)
	local endAt = seconds - math.min(0.08, seconds * 0.1)
	local fade = TweenService:Create(
		burst,
		TweenInfo.new(fadeSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, false, endAt - fadeSeconds),
		{ GroupTransparency = 1 }
	)
	currencyBurstFade = fade
	if not GuiService.ReducedMotionEnabled then
		burst.Rotation = CURRENCY_BURST_ANGLE - 34
		local rotation = TweenService:Create(
			burst,
			TweenInfo.new(endAt, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
			{ Rotation = CURRENCY_BURST_ANGLE }
		)
		currencyBurstRotation = rotation
		rotation:Play()
	end
	fade:Play()
end

-- texto com contorno preto (sem caixa: o contorno é que dá leitura sobre o jogo)
local function toastLabel(parent: Instance, order: number, size: number, color: Color3, thickness: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.new()
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.LayoutOrder = order
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = thickness
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	label.Parent = parent
	return label
end

-- Topo do aviso (px da ScreenGui): logo abaixo do banner de região (City/RegionBanner), que fica embaixo do EVOLVE.
-- Mesma conta do banner (âncora + altura x escala), feita mesmo com o banner fora da tela: os dois nunca se cobrem.
local function toastTop(gui: ScreenGui): number
	local band = UiConfig.RegionBanner
	local hud = gui.Parent and gui.Parent:FindFirstChild("TornadoHud")
	local found = hud and hud:FindFirstChild("Evolve", true)
	local evolve = if found and found:IsA("GuiObject") then found :: GuiObject else nil
	local top = if evolve
		then evolve.AbsolutePosition.Y + evolve.AbsoluteSize.Y - gui.AbsolutePosition.Y + band.Gap
		else gui.AbsoluteSize.Y * 0.28
	-- altura do banner: nome + 4 + linha de baixo, mais 6 da faixa escura que passa da borda de baixo
	local height = (band.Name + 4 + band.Info + 6) * math.max(Style.hudScale(gui), band.MinScale)
	return top + height + UiConfig.RewardToast.Gap
end

local function renderGot(info: any)
	if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
		return
	end
	local look = UiConfig.RewardToast
	local lines = {}
	local hasScrap = (info.Scrap or 0) > 0
	local hasGears = (info.Gears or 0) > 0
	if info.Crate then
		table.insert(lines, "CRATE")
	end
	if (info.XpBar or 0) > 0 then
		table.insert(lines, `+{math.floor(info.XpBar * 100 + 0.5)}% XP`)
	end
	if info.Buff then
		table.insert(lines, Rewards.buffText(info.Buff))
	end
	if hasScrap then
		table.insert(lines, `+{info.Scrap} SCRAP`)
	end
	if hasGears then
		table.insert(lines, `+{info.Gears} GEARS`)
	end
	if info.Offline then
		table.insert(lines, "WHILE OFFLINE")
	end
	if info.Got then
		table.insert(lines, tostring(info.Got))
	end
	if #lines == 0 then
		return
	end
	if toastGui == nil then
		local gui = Instance.new("ScreenGui")
		gui.Name = "RewardToast"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = look.DisplayOrder
		gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		-- linha: [disco com ícone] [YOU GOT / +50 SCRAP], centrada na tela, tamanho automático (sem caixa)
		local row = Instance.new("Frame")
		row.Name = "Row"
		row.AnchorPoint = Vector2.new(0.5, 0)
		row.AutomaticSize = Enum.AutomaticSize.XY
		row.Size = UDim2.new()
		row.BackgroundTransparency = 1
		row.Parent = gui
		local rowList = Instance.new("UIListLayout")
		rowList.FillDirection = Enum.FillDirection.Horizontal
		rowList.VerticalAlignment = Enum.VerticalAlignment.Center
		rowList.SortOrder = Enum.SortOrder.LayoutOrder
		rowList.Padding = UDim.new(0, look.Space)
		rowList.Parent = row
		local scale = Instance.new("UIScale")
		scale.Parent = row
		toastFit = scale
		toastRow = row
		local disc = Instance.new("Frame")
		disc.Name = "Disc"
		disc.Size = UDim2.fromOffset(look.Disc, look.Disc)
		disc.BackgroundColor3 = Color3.new(1, 1, 1)
		disc.LayoutOrder = 1
		disc.Parent = row
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = disc
		local shine = Instance.new("UIGradient")
		shine.Rotation = 90
		shine.Color = ColorSequence.new(rgb(look.DiscLight), rgb(look.DiscFill))
		shine.Parent = disc
		local rim = Instance.new("UIStroke")
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Color = rgb(look.DiscEdge)
		rim.Thickness = 4
		rim.Parent = disc
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(look.IconK, look.IconK)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ZIndex = 2
		icon.Parent = disc
		for _, spark in look.Sparkles do -- losangos brancos dentro do quadrado do disco (não aumentam o retângulo)
			local dot = Instance.new("Frame")
			dot.Name = "Sparkle"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(spark[1], spark[2])
			dot.Size = UDim2.fromScale(spark[3], spark[3])
			dot.Rotation = 45
			dot.BackgroundColor3 = Color3.new(1, 1, 1)
			dot.BorderSizePixel = 0
			dot.ZIndex = 3
			dot.Parent = disc
		end
		toastDisc = disc
		toastIcon = icon
		local column = Instance.new("Frame")
		column.Name = "Text"
		column.AutomaticSize = Enum.AutomaticSize.XY
		column.Size = UDim2.new()
		column.BackgroundTransparency = 1
		column.LayoutOrder = 2
		column.Parent = row
		local columnList = Instance.new("UIListLayout")
		columnList.SortOrder = Enum.SortOrder.LayoutOrder
		columnList.Parent = column
		local title = toastLabel(column, 1, look.Title, rgb(look.Gold), look.TitleStroke)
		title.Text = "YOU GOT"
		toastBody = toastLabel(column, 2, look.Line, Color3.new(1, 1, 1), look.LineStroke)
		gui.Enabled = false
		gui.Parent = localPlayer:WaitForChild("PlayerGui")
		toastGui = gui
		gui.Destroying:Once(function()
			if toastGui == gui then
				stopCurrencyBurst()
				toastGui, toastBody, toastRow, toastDisc, toastIcon, toastFit, currencyBurst =
					nil, nil, nil, nil, nil, nil, nil
			end
		end)
	end
	local gui = toastGui :: ScreenGui
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else gui.AbsoluteSize
	if toastFit and toastBody and toastRow and toastDisc and toastIcon then
		toastFit.Scale = math.clamp(math.min(view.X, view.Y) / look.Ref, look.MinScale, look.MaxScale)
		toastBody.Text = table.concat(lines, "\n")
		-- ícone da moeda do prêmio (Scrap primeiro); sem moeda: o da caixa ou do buff (presentes); só XP fica sem disco
		local art = if hasScrap
			then WindConfig.Art.ScrapIcon
			elseif hasGears then WindConfig.Art.GearIcon
			else prizeIcon(info)
		toastDisc.Visible = art ~= nil
		toastIcon.Image = art or ""
		showCurrencyBurst(toastDisc, hasScrap or hasGears, look.Seconds)
		toastRow.Position = UDim2.new(0.5, 0, 0, toastTop(gui))
		toastRow.Visible = true
	end
	gui.Enabled = true
	if toastRow then
		task.defer(WindowFx.burst, toastRow) -- prêmio confirmado pelo servidor
	end
	task.wait(look.Seconds)
end

local function showGot(info: any)
	if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
		return
	end
	NoticeQueue.push(function()
		renderGot(info)
	end, function()
		-- Menu.focus pode restaurar ScreenGui.Enabled; a linha expirada deve continuar invisível.
		if toastRow then
			toastRow.Visible = false
		end
		if toastGui then
			toastGui.Enabled = false
		end
		stopCurrencyBurst()
	end)
end

-- kind: "Gift" | "Goal" | "Bonus" | "Login". O servidor confere e entrega; aqui só toca o som e mostra o prêmio.
-- onPaid (opcional): chamado só quando o servidor aceitou (antes do notify), para o efeito de recompensa de quem chamou.
local loginBusy = false
function RewardsData.claim(kind: string, index: number?, onPaid: ((info: any) -> ())?)
	local action = if kind == "Gift"
		then "gift"
		elseif kind == "Goal" then "goal"
		elseif kind == "Bonus" then "bonus"
		elseif kind == "Login" then "login"
		else nil
	if action == nil or (action == "login" and loginBusy) then
		return
	end
	if action == "login" then
		loginBusy = true
	end
	task.spawn(function()
		local ok, info = invoke(action, index)
		if action == "login" then
			loginBusy = false
		end
		if ok and type(info) == "table" then
			Feedback.play("Reward", { NoNumber = true })
			if onPaid then
				onPaid(info)
			end
			showGot(info)
		else
			Feedback.play("Denied", { NoNumber = true })
		end
		notify()
	end)
end

-- Scrap ganho fora do jogo (o servidor já somou ao carregar): avisa uma vez, com o jogador já na partida.
function RewardsData.welcomeBack()
	while localPlayer:GetAttribute("Retention") == nil or localPlayer:GetAttribute("InMatch") ~= true do
		task.wait(0.5)
	end
	local scrap = localPlayer:GetAttribute("OfflineScrap")
	if type(scrap) == "number" and scrap > 0 then
		Feedback.play("Reward", { NoNumber = true })
		showGot({ Scrap = scrap, Offline = true })
	end
end

-- Dia UTC da retenção (nil = ainda sem dados).
function RewardsData.today(): number?
	local s = decode("Retention")
	return if s and type(s.Day) == "number" then s.Day else nil
end

-- "Salvar agora" (ESC). Devolve true só quando o servidor confirmou que está salvo.
function RewardsData.save(): boolean
	local ok = invoke("save")
	return ok
end

-- Muda quando o servidor publica (pegar prêmio, meta andou) ou depois de um pedido. O tempo passando a UI lê
-- sozinha a cada segundo.
function RewardsData.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

localPlayer:GetAttributeChangedSignal("Retention"):Connect(notify)

return RewardsData
