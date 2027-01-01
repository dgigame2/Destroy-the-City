--!strict
-- Meta do momento, em cima da faixa da orb (OrbStrip). Até o 1º rebirth: a meta única que o servidor manda (atributo
-- "Retention", campo Chain) e paga sozinho. Depois: a quest da vez, só uma conta; quando enche, é coletada
-- sozinha e entra a próxima. No último nível antes do rebirth, o que ele dá.
-- Não clica. Medidas em UiConfig.GoalStrip; o efeito da coleta é o QuestFx.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local UiConfig = require(Shared.Config.UiConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Rewards = require(Shared.Logic.Rewards)
local Tornado = require(Shared.Logic.Tornado)
local Feedback = require(script.Parent.Parent.Feedback)
local BigNotice = require(script.Parent.BigNotice)
local ObjectCoach = require(script.Parent.ObjectCoach)
local QuestFx = require(script.Parent.QuestFx)
local Ui = script.Parent.Parent.Ui
local AttributeJson = require(Ui.AttributeJson)
local Hud = require(Ui.HudStyle)
local Menu = require(Ui.Menu)
local ProgressBar = require(Ui.ProgressBar)
local RewardsData = require(Ui.RewardsData)

local C = UiConfig.GoalStrip
local cfg = TornadoConfig :: Tornado.Config
local localPlayer = Players.LocalPlayer

type View = {
	Id: string, -- muda = outra meta
	Icon: string,
	Text: string,
	Sub: string?,
	Now: number,
	Target: number,
	Prize: string?,
	Coin: string?,
	Currency: string?, -- "Scrap" | "Gears": moeda que voa para a carteira
	Count: string?, -- progresso escrito (nil = "Now/Target")
}

local GoalStrip = {}

local function number(name: string, default: number): number
	return (localPlayer:GetAttribute(name) :: number?) or default
end

-- No último nível antes do rebirth: "REBIRTH TO EARN" e a forma nova, com o maior prêmio que vem junto.
local function rebirthView(): View?
	local level, rebirths = number("TornadoLevel", 1), number("Rebirths", 0)
	local max = Tornado.tierLevel(cfg, rebirths)
	if rebirths >= Tornado.maxRebirths(cfg) or level < max then
		return nil
	end
	local next = rebirths + 1
	local extra = if next == WindConfig.GearsUnlock
		then " + GEARS"
		elseif next == WindConfig.SecondSlotRebirth then " + 1 SLOT"
		elseif table.find(WindConfig.RebirthCrates, next) then " + FREE CRATE"
		else ""
	local form = cfg.Forms[Tornado.form(cfg, max + 1)]
	return {
		Id = "Rebirth",
		Icon = UiConfig.FormIcons[form.Name] or UiConfig.Icons.Rebirth,
		Text = "REBIRTH TO EARN",
		Sub = string.upper(form.Name) .. extra,
		Now = 0,
		Target = 1,
	}
end

local function goalView(): View?
	local data = AttributeJson("Retention")
	local goal = data and data.Chain
	if goal == nil or number("Rebirths", 0) > 0 then
		return nil
	end
	return {
		Id = "Goal" .. goal.Step,
		Icon = (C.Icons :: any)[goal.Kind] or "",
		Text = goal.Text,
		Now = goal.Progress,
		Target = goal.Target,
		Prize = if goal.Seconds then `{goal.Seconds}s` else `+{goal.Scrap}`,
		Coin = if goal.Seconds then UiConfig.BuffHud.Icons.Xp else MonetizationConfig.Icons.ScrapSmall,
		Currency = if goal.Seconds then nil else "Scrap",
	}
end

-- Lição do Scrap (TutorialConfig.ScrapLevel): quanto falta para a 1ª caixa, com a foto dela no fim.
local function scrapView(): View
	local crate = WindConfig.Crates[1]
	return {
		Id = "Scrap",
		Icon = MonetizationConfig.Icons.ScrapSmall,
		Text = "SCRAP",
		Now = math.min(number("Scrap", 0), crate.Price),
		Target = crate.Price,
		Coin = crate.Icon,
	}
end

local function questView(goal: RewardsData.Goal): View
	return {
		Id = "Quest" .. goal.Text, -- o texto leva a meta junto: quest nova = outro texto
		Icon = (UiConfig.QuestHud.Icons :: any)[goal.Kind or ""] or "",
		Text = string.upper(goal.Text),
		Now = goal.Progress,
		Target = goal.Target,
		Prize = goal.Short,
		Coin = if goal.Currency == "Gears" then WindConfig.Art.GearIcon else MonetizationConfig.Icons.ScrapSmall,
		Currency = goal.Currency,
		Count = if goal.Kind == "XpBar"
			then Rewards.goalProgress(goal.Kind, goal.Progress, goal.Target)
			elseif goal.Kind == "Minutes" then `{math.floor(goal.Progress)}/{goal.Target}`
			else nil,
	}
end

-- Depois do 1º rebirth: a quest da vez (o servidor escolhe) e, se já encheu, o índice dela para coletar.
local function pickQuest(): (View?, number?)
	local goal = if number("Rebirths", 0) > 0 then RewardsData.snapshot().Goals[1] else nil
	if goal == nil then
		return nil, nil
	end
	return questView(goal), if Rewards.goalDone(goal) then goal.Index else nil
end

-- Barra cheia para o rebirth: YOU CAN REBIRTH! no meio da tela, e de novo a cada RebirthRemind segundos até fazer.
local remindAt = 0
local function remind()
	local rebirths = number("Rebirths", 0)
	local view = if Tornado.canRebirth(cfg, number("TornadoLevel", 1), number("TornadoXp", 0), rebirths)
		then rebirthView()
		else nil
	if view == nil then
		remindAt = 0
	elseif os.clock() >= remindAt then
		remindAt = os.clock() + TutorialConfig.RebirthRemind
		BigNotice.show(UiConfig.Icons.Rebirth, "YOU CAN REBIRTH!", `EARN {view.Sub}`, C.RemindColor)
	end
end

-- Devolve quem atualiza: update(livre) -> a meta está à vista?
function GoalStrip.new(parent: GuiObject, scale: number): (boolean) -> boolean
	local root = Menu.frame(parent, 0, 0, C.W, C.H)
	local size = Instance.new("UIScale")
	size.Scale = scale
	size.Parent = root
	root.Name = "Goal"
	root.Visible = false
	local content = Menu.frame(root, C.W / 2, C.H / 2, C.W, C.H)
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Parent = content
	local barX = C.Icon * 0.45
	local bar = ProgressBar.new(content, barX, 0, C.W - barX, C.H, ProgressBar.color("Quest"), 2)
	local icon = Menu.icon(content, "", C.Icon / 2, C.H / 2, C.Icon)
	icon.ZIndex = 6
	-- a foto de pessoa é quadrada: vira círculo; os outros ícones já têm recorte próprio
	local round = Instance.new("UICorner")
	round.Parent = icon
	local coinX = C.W - C.Pad - C.Coin / 2
	local coin = Menu.icon(content, "", coinX, C.H / 2, C.Coin)
	coin.ZIndex = 5
	local prizeRight = coinX - C.Coin / 2 - 3
	local prize = Hud.caption(content, "Prize", "", prizeRight - C.PrizeW / 2, C.H / 2, C.PrizeW, C.Text, 2.4)
	prize.TextXAlignment = Enum.TextXAlignment.Right
	prize.TextColor3 = Color3.fromRGB(table.unpack(UiConfig.QuestHud.Prize))
	prize.ZIndex = 5
	local nameX = C.Icon + 4
	local nameW = prizeRight - C.PrizeW - 4 - nameX
	local name = Hud.caption(content, "Name", "", nameX + nameW / 2, C.H / 2, nameW, C.Text, 2.4)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.ZIndex = 5
	local wide = C.W - C.Pad - nameX -- linhas do rebirth: sem prêmio à direita
	local title = Hud.caption(content, "Title", "", nameX + wide / 2, C.H * 0.33, wide, C.Text, 2.4)
	title.ZIndex = 5
	local sub = Hud.caption(content, "Sub", "", nameX + wide / 2, C.H * 0.7, wide, C.Sub, 2)
	sub.TextColor3 = prize.TextColor3
	sub.ZIndex = 5

	local burst = QuestFx.new()
	local shown: View? = nil
	local chain: View? = nil -- meta da vez antes do rebirth, também com outra coisa na faixa
	local saving = false -- a lição do Scrap já apareceu nesta sessão
	local doneUntil = 0
	local nextClaim = 0 -- um pedido por vez; o recusado espera também

	local function draw(view: View, fresh: boolean)
		icon.Image = view.Icon
		round.CornerRadius = UDim.new(if view.Icon == C.Icons.People then 0.5 else 0, 0)
		local two = view.Sub ~= nil
		title.Visible, sub.Visible = two, two
		name.Visible, prize.Visible, coin.Visible = not two, not two, not two
		if two then
			title.Text, sub.Text = view.Text, view.Sub :: string
		else
			name.Text = `{view.Text}  {view.Count or `{view.Now}/{view.Target}`}`
			prize.Text, coin.Image = view.Prize or "", view.Coin or ""
		end
		local color = ProgressBar.color("Quest")
		bar.Set(math.clamp(view.Now / view.Target, 0, 1), nil, color, if fresh then nil else C.FillTime)
	end

	-- coletou: barra cheia e verde, "COLLECTED!", e o prêmio sai dela
	local function celebrate(view: View)
		doneUntil = os.clock() + C.DoneSeconds
		draw(view, false)
		name.Text = if view.Prize then "COLLECTED!" else "COMPLETE!"
		bar.Set(1, nil, ProgressBar.color("QuestDone"), C.FillTime)
		Feedback.play("QuestDone", { NoNumber = true })
		BigNotice.show(
			view.Icon,
			"QUEST COMPLETE!",
			if view.Currency
				then `{view.Prize} {string.upper(view.Currency)}`
				elseif view.Prize then `XP BOOST {view.Prize}`
				else "YOU BOUGHT A CRATE",
			C.DoneColor
		)
		if not GuiService.ReducedMotionEnabled then
			pop.Scale = C.Pop
			TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		if root.Visible and view.Prize then -- com janela aberta os números passariam por cima dela
			burst(root, view.Prize, view.Currency)
		end
	end

	return function(free: boolean): boolean
		local now = os.clock()
		local questNow, ready = pickQuest()
		local goal = goalView()
		local lesson = if ObjectCoach.scrapLesson(WindConfig :: any) then scrapView() else nil
		saving = saving or lesson ~= nil
		local view = (if ready then questNow else nil) or rebirthView() or lesson or goal or questNow
		local before = shown
		-- meta de antes do rebirth que saiu da vez: o servidor já pagou
		local passed = chain ~= nil and number("Rebirths", 0) == 0 and (goal == nil or goal.Id ~= chain.Id)
		-- comprou a 1ª caixa com Scrap: festeja quando a janela fecha
		local screen = parent:FindFirstAncestorOfClass("ScreenGui") -- desligada com janela aberta (Menu.focus)
		local open = free and screen ~= nil and screen.Enabled
		local bought = saving and open and localPlayer:GetAttribute("ScrapCrate") == true
		if now < doneUntil then
			view = nil -- a coleta ainda está na tela
		elseif chain and passed then -- também com a faixa escondida (aviso ou tela de evolução): o cartão entra na fila
			celebrate(chain)
			shown, chain = nil, goal
		elseif bought then
			saving = false
			local done = scrapView()
			done.Now = done.Target
			celebrate(done)
			shown = nil
		elseif view then
			draw(view, before == nil or before.Id ~= view.Id)
			shown = view
			if ready and free and root.Visible and now >= nextClaim then
				nextClaim = now + C.ClaimEvery
				local paid = view
				RewardsData.claim("Goal", ready, function()
					celebrate(paid)
				end)
			end
		else
			shown = nil
		end
		if not passed then
			chain = goal
		end
		if free then
			remind()
		end
		root.Visible = free and (view ~= nil or now < doneUntil)
		return root.Visible
	end
end

return GoalStrip
