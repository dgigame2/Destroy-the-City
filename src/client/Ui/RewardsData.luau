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
local Rewards = require(Shared.Logic.Rewards)
local Tornado = require(Shared.Logic.Tornado)
local Remotes = require(Shared.Remotes)

local Feedback = require(script.Parent.Parent.Feedback)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local localPlayer = Players.LocalPlayer
local tcfg = TornadoConfig :: Tornado.Config

export type Goal = Rewards.Goal & { Index: number, Text: string, Prize: string }
export type Snapshot = {
	Ready: boolean, -- false = o servidor ainda não mandou nada (perfil carregando)
	Login: { Day: number, Days: number, Claimable: boolean, Pct: number, TodayText: string, TomorrowText: string },
	Gifts: { Rewards.Gift },
	GiftPrize: { string },
	Next: Rewards.Gift?,
	Goals: { Goal },
	Bonus: { Ready: boolean, Claimed: boolean, Prize: string }?,
	StayPrize: string, -- prêmio de "fique no jogo" (ESC)
	StayLeft: number, -- segundos até poder pegar de novo (estimativa; o servidor confere)
	Prize: boolean, -- bolinha vermelha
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

function RewardsData.snapshot(): Snapshot
	local s = decode("Retention")
	local perks = decode("Perks")
	local snapshot: Snapshot = {
		Ready = s ~= nil,
		Login = { Day = 1, Days = 7, Claimable = false, Pct = 0, TodayText = "", TomorrowText = "" },
		Gifts = {},
		GiftPrize = {},
		Next = nil,
		Goals = {},
		Bonus = nil,
		StayPrize = "",
		StayLeft = math.huge,
		Prize = false,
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
		snapshot.GiftPrize[i] = Rewards.prizeText(gift.XpBar, gift.Scrap)
	end
	snapshot.Gifts = Rewards.gifts(unlock, played, claimed)
	snapshot.Next = Rewards.nextGift(snapshot.Gifts)
	for i, goal in s.Goals or {} do
		local text = RewardsConfig.GoalText[goal.Kind] or "%d"
		table.insert(snapshot.Goals, {
			Index = i,
			Text = string.format(text, goal.Target),
			Progress = math.min(goal.Progress, goal.Target),
			Target = goal.Target,
			Claimed = goal.Claimed == true,
			Prize = Rewards.prizeText(goal.XpBar, goal.Scrap),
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
		snapshot.Login = {
			Day = login.Day,
			Days = login.Max,
			Claimable = login.Claimed ~= true,
			Pct = login.Pct,
			TodayText = `+{login.Pct}% XP`,
			TomorrowText = `+{login.TomorrowPct}% XP`,
		}
	end
	snapshot.Prize = Rewards.hasPrize({
		LoginClaimable = false, -- não há botão de pegar login: não acende a bolinha
		Gifts = snapshot.Gifts,
		Goals = snapshot.Goals,
		BonusReady = snapshot.Bonus ~= nil and snapshot.Bonus.Ready,
	})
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

-- kind: "Gift" | "Goal" | "Bonus". O servidor confere e entrega; aqui só toca o som e mostra o prêmio.
function RewardsData.claim(kind: string, index: number?)
	local action = if kind == "Gift"
		then "gift"
		elseif kind == "Goal" then "goal"
		elseif kind == "Bonus" then "bonus"
		else nil
	if action == nil then
		return
	end
	task.spawn(function()
		local ok, info = invoke(action, index)
		if ok and type(info) == "table" then
			Feedback.play("Reward", { NoNumber = true })
			InterfaceController.toast(Rewards.prizeText(info.XpBar or 0, info.Scrap or 0))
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
