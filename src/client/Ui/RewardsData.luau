--!strict
-- Dados da aba REWARDS, vindos da retenção (servidor/RetentionService): o atributo "Retention" (JSON) no jogador
-- e o RemoteFunction "Retention" (ação, arg). A UI (RewardsMenu, RewardsController) só usa snapshot(), claim(),
-- save(), stay() e onChanged(); não conhece a origem dos números.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

local localPlayer = Players.LocalPlayer
local tcfg = TornadoConfig :: Tornado.Config

export type Goal = Rewards.Goal & { Index: number, Text: string, Prize: string, Short: string, Kind: string? } -- Short: "+100" (painel QUESTS)
export type Snapshot = {
	Ready: boolean, -- false = o servidor ainda não mandou nada (perfil carregando)
	Login: {
		Day: number,
		Days: number,
		Claimable: boolean,
		Cards: { { Icon: string, Short: string } },
		TodayText: string,
		TomorrowText: string,
	},
	Gifts: { Rewards.Gift },
	GiftPrize: { string },
	GiftIcon: { [number]: string }, -- só presente com caixa (arte dela)
	GiftBand: { [number]: string }, -- "Base" | "Crate" | "Big" (cor do cartão)
	Next: Rewards.Gift?,
	Goals: { Goal },
	Bonus: { Ready: boolean, Claimed: boolean, Prize: string }?,
	StayPrize: string, -- prêmio de "fique no jogo" (ESC)
	StayLeft: number, -- segundos até poder pegar de novo (estimativa; o servidor confere)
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

function RewardsData.snapshot(): Snapshot
	local s = decode("Retention")
	local perks = decode("Perks")
	local snapshot: Snapshot = {
		Ready = s ~= nil,
		Login = { Day = 1, Days = 7, Claimable = false, Cards = {}, TodayText = "", TomorrowText = "" },
		Gifts = {},
		GiftPrize = {},
		GiftIcon = {},
		GiftBand = {},
		Next = nil,
		Goals = {},
		Bonus = nil,
		StayPrize = "",
		StayLeft = math.huge,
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
		snapshot.GiftPrize[i] = Rewards.prizeText(gift.XpBar, gift.Scrap, gift.Buff, gift.Crate)
		snapshot.GiftBand[i] = if i == #s.Gifts then "Big" elseif gift.Crate then "Crate" else "Base"
		for _, crate in WindConfig.Crates do
			if crate.Id == gift.Crate then
				snapshot.GiftIcon[i] = crate.Icon
			end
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
			Prize = Rewards.prizeText(goal.XpBar, goal.Scrap),
			Short = if type(goal.Prize) == "string" then goal.Prize else `+{goal.Scrap or 0}`, -- quests só dão Scrap
		})
	end
	if s.Bonus then
		snapshot.Bonus = {
			Ready = s.Bonus.Ready == true,
			Claimed = s.Bonus.Claimed == true,
			Prize = Rewards.prizeText(s.Bonus.XpBar, s.Bonus.Scrap),
		}
	end
	snapshot.StayPrize = Rewards.prizeText(s.StayXpBar or 0, 0)
	snapshot.StayLeft = math.max((s.StayWait or 0) - math.max(Workspace:GetServerTimeNow() - (s.At or 0), 0), 0)
	-- o login é pago sozinho ao entrar (servidor); aqui só mostra o dia e o bônus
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
		snapshot.Login = {
			Day = login.Day,
			Days = login.Max,
			Claimable = login.Claimed ~= true,
			Cards = cards,
			TodayText = todayText,
			TomorrowText = tomorrowText,
		}
	end
	snapshot.PrizeCount = Rewards.prizeCount({
		LoginClaimable = false, -- não há botão de pegar login: não acende a bolinha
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

-- Aviso "YOU GOT" com tudo que o servidor devolveu (XpBar, Scrap, Buff, Crate, Got), uma linha por item. Camada própria
-- (UiConfig.RewardToast.DisplayOrder) ACIMA das janelas: o toast do NoticesUI (DisplayOrder 0) ficava atrás da REWARDS.
local toastGui: ScreenGui? = nil
local toastText: TextLabel? = nil
local toastFit: UIScale? = nil
local toastToken = 0
local function showGot(info: any)
	local look = UiConfig.RewardToast
	local lines = {}
	if info.Crate then
		table.insert(lines, "CRATE")
	end
	if (info.XpBar or 0) > 0 then
		table.insert(lines, `+{math.floor(info.XpBar * 100 + 0.5)}% XP`)
	end
	if info.Buff then
		table.insert(lines, Rewards.buffText(info.Buff))
	end
	if (info.Scrap or 0) > 0 then
		table.insert(lines, `+{info.Scrap} SCRAP`)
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
		local box = Instance.new("Frame")
		box.Name = "Box"
		box.AnchorPoint = Vector2.new(0.5, 0)
		box.Position = UDim2.fromScale(0.5, look.Y)
		box.AutomaticSize = Enum.AutomaticSize.Y
		box.Size = UDim2.fromOffset(look.W, 0)
		box.BackgroundColor3 = Color3.fromRGB(look.Back[1], look.Back[2], look.Back[3])
		box.BackgroundTransparency = 0.08
		box.Parent = gui
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 16)
		round.Parent = box
		local edge = Instance.new("UIStroke")
		edge.Color = Color3.fromRGB(look.Edge[1], look.Edge[2], look.Edge[3])
		edge.Thickness = 3
		edge.Parent = box
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 12)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
		pad.Parent = box
		local scale = Instance.new("UIScale")
		scale.Parent = box
		toastFit = scale
		local text = Instance.new("TextLabel")
		text.Name = "Text"
		text.BackgroundTransparency = 1
		text.AutomaticSize = Enum.AutomaticSize.Y
		text.Size = UDim2.fromScale(1, 0)
		text.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		text.TextSize = look.Line
		text.TextWrapped = true
		text.RichText = true
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Parent = box
		toastText = text
		gui.Enabled = false
		gui.Parent = localPlayer:WaitForChild("PlayerGui")
		toastGui = gui
	end
	local gui = toastGui :: ScreenGui
	local view = Workspace.CurrentCamera.ViewportSize
	local gold = look.Edge
	if toastFit and toastText then
		toastFit.Scale = math.clamp(math.min(view.X, view.Y) / look.Ref, look.MinScale, look.MaxScale)
		toastText.Text = `<font color="rgb({gold[1]},{gold[2]},{gold[3]})" size="{look.Title}">YOU GOT</font>\n`
			.. table.concat(lines, "\n")
	end
	toastToken += 1
	local token = toastToken
	gui.Enabled = true
	task.delay(look.Seconds, function()
		if toastToken == token then
			gui.Enabled = false
		end
	end)
end

-- kind: "Gift" | "Goal" | "Bonus" | "Login". O servidor confere e entrega; aqui só toca o som e mostra o prêmio.
-- onPaid (opcional): chamado só quando o servidor aceitou (antes do notify), para o efeito de recompensa de quem chamou.
function RewardsData.claim(kind: string, index: number?, onPaid: ((info: any) -> ())?)
	local action = if kind == "Gift"
		then "gift"
		elseif kind == "Goal" then "goal"
		elseif kind == "Bonus" then "bonus"
		elseif kind == "Login" then "login"
		else nil
	if action == nil then
		return
	end
	task.spawn(function()
		local ok, info = invoke(action, index)
		if ok and type(info) == "table" then
			Feedback.play("Reward", { NoNumber = true })
			if onPaid then
				onPaid(info)
			end
			showGot(info)
		end
		notify()
	end)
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

-- "Fique no jogo": (pegou, texto do prêmio ou segundos de espera).
function RewardsData.stay(): (boolean, any)
	local ok, info = invoke("stay")
	if ok and type(info) == "table" then
		return true, Rewards.prizeText(info.XpBar or 0, info.Scrap or 0)
	end
	return false, if type(info) == "table" then info.Wait else nil
end

-- Muda quando o servidor publica (pegar prêmio, meta andou) ou depois de um pedido. O tempo passando a UI lê
-- sozinha a cada segundo.
function RewardsData.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

localPlayer:GetAttributeChangedSignal("Retention"):Connect(notify)

return RewardsData
