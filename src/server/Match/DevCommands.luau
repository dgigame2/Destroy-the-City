--!strict
-- Comandos de chat para TESTE. Só funcionam no Studio ou para o dono do jogo (game.CreatorId).
-- Digite /help no chat para ver a lista. A resposta aparece como aviso na tela (remote Notice).
--   /lvl N        nível N (barra zerada)          /max       nível máximo dos rebirths, barra cheia
--   /xp N         ganha N de XP (com o bônus dos rebirths)
--   /rebirths N   quantidade de rebirths          /heal      vida cheia
--   /kill         morre (testa a morte)           /shield N  escudo por N segundos (padrão 5)
--   /cd           zera as recargas (rajada e Q)   /spawn     volta ao ponto de nascimento
--   /regen        a cidade inteira volta agora
--   /all          libera tudo: objetos 5★, 3 slots, Scrap, Gears, compras do Shop e rebirth 2
--   /perk X       dá uma compra do Shop (ou liga/desliga um pass)   /noperks   tira as compras
--   /spd N        velocidade do tornado x N (1 = normal, vale até sair)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tornado = require(Shared.Logic.Tornado)
local Perks = require(Shared.Logic.Perks)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)

local CityService = require(script.Parent.CityService)
local MatchService = require(script.Parent.MatchService)
local PvpService = require(script.Parent.PvpService)
local SkillService = require(script.Parent.SkillService)
local TornadoService = require(script.Parent.TornadoService)
local WindService = require(script.Parent.WindService)
local PlayerData = require(script.Parent.Parent.PlayerData)
local PerkService = require(script.Parent.Parent.PerkService)
local Grants = require(script.Parent.Parent.Grants)
local AdminEvents = require(script.Parent.Parent.AdminEvents)

local DevCommands = {}

local cfg = TornadoConfig :: Tornado.Config

-- Playtesters liberados (UserId): jvfontana
local TESTERS: { [number]: boolean } = { [509787337] = true }

local function allowed(player: Player): boolean
	return RunService:IsStudio()
		or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId)
		or TESTERS[player.UserId] == true
end

local function say(player: Player, text: string)
	Remotes.event(Remotes.Names.Events.Notice):FireClient(player, text)
end

local function number(text: string?, default: number?): number?
	local n = tonumber(text)
	if n == nil or n ~= n or math.abs(n) == math.huge then
		return default
	end
	return n
end

type Handler = (player: Player, arg: string?) -> string

local commands: { [string]: Handler } = {}
local order: { string } = {}

local function add(name: string, handler: Handler)
	commands[name] = handler
	table.insert(order, "/" .. name)
end

local function setProgress(player: Player, level: number?, xp: number?, rebirths: number?): string
	local entry = PlayerData.get(player)
	if entry == nil then
		return "Save not loaded yet"
	end
	local l, x, r = Tornado.sanitize(cfg, level or entry.Level, xp or entry.Xp, rebirths or entry.Rebirths)
	-- teste: o nível vai até o máximo do JOGO, sem depender dos rebirths (o sanitize prende em maxLevel(rebirths)).
	-- O jogo normal (XP/EVOLVE) continua preso pelos rebirths; ao reentrar, o load do save volta para o teto.
	local top = Tornado.maxLevel(cfg, Tornado.maxRebirths(cfg))
	l = math.clamp(math.floor(level or entry.Level), 1, top)
	PlayerData.setTornado(player, l, x, r)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Tornado.walkSpeed(cfg, l, r)
	end
	return `LV {l} · XP {math.floor(x)} · R{r}`
end

add("lvl", function(player, arg)
	local level = number(arg)
	if level == nil then
		return "Use: /lvl 8"
	end
	return setProgress(player, level, 0, nil)
end)

add("max", function(player)
	local entry = PlayerData.get(player)
	local level = Tornado.maxLevel(cfg, if entry then entry.Rebirths else 0)
	return setProgress(player, level, Tornado.xpToNext(cfg, level), nil)
end)

add("xp", function(player, arg)
	local amount = number(arg)
	if amount == nil or amount <= 0 then
		return "Use: /xp 100"
	end
	TornadoService.give(player, amount)
	return setProgress(player, nil, nil, nil)
end)

add("rebirths", function(player, arg)
	local count = number(arg)
	if count == nil then
		return "Use: /rebirths 2"
	end
	return setProgress(player, nil, nil, count)
end)

add("heal", function(player)
	player:SetAttribute("Hp", player:GetAttribute("MaxHp"))
	return "HP full"
end)

add("kill", function(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return "No character"
	end
	humanoid.Health = 0
	return "Dead"
end)

-- só para ver a tela de morte (sem matar de verdade): /death [nível] [níveis perdidos]
add("death", function(player, arg)
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	Remotes.event(Remotes.Names.Events.Died):FireClient(player, "Test Rival", level, 0, level + 1, 0)
	return "Death screen (test)"
end)

add("shield", function(player, arg)
	local seconds = math.clamp(number(arg, 5) :: number, 0, 600)
	player:SetAttribute("ShieldUntil", Workspace:GetServerTimeNow() + seconds)
	return `Shield {seconds}s`
end)

add("cd", function(player)
	PvpService.resetCooldowns(player)
	SkillService.resetCooldown(player)
	return "Cooldowns reset"
end)

add("nocd", function(player)
	local on = player:GetAttribute("NoCooldown") ~= true
	player:SetAttribute("NoCooldown", if on then true else nil)
	if on then
		PvpService.resetCooldowns(player)
		SkillService.resetCooldown(player)
	end
	return if on then "Sem cooldown (/nocd de novo desliga)" else "Cooldown normal"
end)

add("spawn", function(player)
	MatchService.toSpawn(player)
	return "Back to spawn"
end)

add("spd", function(player, arg)
	local factor = number(arg)
	if factor == nil then
		return "Use: /spd 3 (3x a velocidade; /spd 1 volta ao normal)"
	end
	factor = math.clamp(factor, 0.1, 20)
	player:SetAttribute("DevSpeed", if factor == 1 then nil else factor)
	TornadoService.applySpeed(player)
	return `Speed x{factor}`
end)

add("regen", function()
	return `City restored ({CityService.reviveAll()} buildings)`
end)

-- Objetos no Vento
add("obj", function(player, arg)
	if arg == nil then
		return "Use: /obj Car (Cone, Mailbox, Barrel, Hydrant, Truck, IceCreamStand, FoodCart, Plane, Cow, Shark)"
	end
	return if WindService.give(player, arg) then `+1 {arg}` else "Unknown object"
end)

-- apelido de /obj (admin)
add("give", function(player, arg)
	if arg == nil then
		return "Use: /give Shark (ou Cow, Car...)"
	end
	return if WindService.give(player, arg) then `+1 {arg}` else "Unknown object"
end)

-- dispara um evento ADMIN sem Robux: /event AdminParty (AdminCow, AdminShark, AdminMeteor, AdminXp, AdminScrap)
add("event", function(player, arg)
	if arg == nil then
		return "Use: /event AdminParty (AdminCow, AdminShark, AdminMeteor, AdminXp, AdminScrap)"
	end
	local name = AdminEvents.start(player, arg)
	return if name ~= "" then `Event: {name}` else "Unknown event"
end)

add("objmax", function(player, arg)
	if arg == nil then
		return "Use: /objmax Car"
	end
	return if WindService.give(player, arg, 5) then `{arg} 5★` else "Unknown object"
end)

add("scrap", function(player, arg)
	local w = PlayerData.wind(player)
	local amount = number(arg)
	if w == nil or amount == nil then
		return "Use: /scrap 1000"
	end
	w.Scrap = math.max(0, w.Scrap + amount)
	PlayerData.publishWind(player)
	return `Scrap {math.floor(w.Scrap)}`
end)

add("gears", function(player, arg)
	local w = PlayerData.wind(player)
	local amount = number(arg)
	if w == nil or amount == nil then
		return "Use: /gears 100"
	end
	w.Gears = math.max(0, w.Gears + math.floor(amount))
	PlayerData.publishWind(player)
	return `Gears {w.Gears}`
end)

add("slots", function(player, arg)
	local w = PlayerData.wind(player)
	local count = number(arg)
	if w == nil or count == nil then
		return "Use: /slots 3"
	end
	w.Slots = math.clamp(math.floor(count), 1, 3)
	while #w.Equipped > w.Slots do
		table.remove(w.Equipped)
	end
	PlayerData.publishWind(player)
	return `Slots {w.Slots}`
end)

add("all", function(player)
	local entry = PlayerData.get(player)
	local w = PlayerData.wind(player)
	if entry == nil or w == nil then
		return "Save not loaded yet"
	end
	for _, object in WindConfig.Objects do
		w.Owned[object.Id] = { Stars = WindConfig.MaxStars, Pieces = 0 }
	end
	w.Slots = WindConfig.MaxSlots
	w.Scrap = math.max(w.Scrap, 999999)
	w.Gears = math.max(w.Gears, 9999)
	-- Objetos e Gears só abrem depois destes rebirths
	setProgress(player, nil, nil, math.max(entry.Rebirths, WindConfig.GearsUnlock))
	PlayerData.publishWind(player)
	for _, bundle in MonetizationConfig.Bundles do
		entry.Perks.Bundles[bundle.Key] = true
	end
	entry.Perks.Starter = true
	entry.Perks.Forever = #MonetizationConfig.Forever
	for _, pass in MonetizationConfig.Passes do
		PerkService.grantPass(player, pass.Key, true)
	end
	PlayerData.publish(player)
	return "Everything unlocked"
end)

-- Compras do Shop sem Robux: /perk BundleDragon, /perk Starter, /perk Forever5, /perk VIP (pass liga/desliga)
add("perk", function(player, arg)
	for _, pass in MonetizationConfig.Passes do
		if pass.Key == arg then
			local on = not PerkService.hasPass(player, pass.Key)
			PerkService.grantPass(player, pass.Key, on)
			return `{pass.Key} {if on then "ON" else "OFF"}`
		end
	end
	for _, product in ProductConfig do
		if product.Key == arg then
			local text = Grants.give(player, product.Grant, product.Icon)
			return if text == "" then "Failed" else text
		end
	end
	return "Use: /perk BundleDragon (BundleCandy, Starter, Forever2..Forever20, VIP, DoubleScrap, ...)"
end)

add("noperks", function(player)
	local entry = PlayerData.get(player)
	if entry == nil then
		return "Save not loaded yet"
	end
	entry.Perks = Perks.new()
	for _, pass in MonetizationConfig.Passes do
		PerkService.grantPass(player, pass.Key, false)
	end
	PlayerData.publishPerks(player)
	return "Purchases cleared (test)"
end)

add("daily", function(player, arg)
	local w = PlayerData.wind(player)
	if w == nil then
		return "Save not loaded yet"
	end
	local day = math.clamp(tonumber(arg) or 1, 1, WindConfig.LoginMaxStreak)
	w.LoginDay = math.floor(os.time() / 86400) - 1 -- ontem: o próximo claim soma na sequência
	w.Streak = day - 1
	if day == 1 then
		w.LoginDay = -1
	end
	return `Daily reset: claimed day {WindService.claimLogin(player) or "?"}`
end)

if RunService:IsStudio() then
	add("resetdata", function(player, arg)
		if arg ~= nil then
			return "Use: /resetdata (your Studio save only)"
		end
		local status = PlayerData.queueStudioReset(player)
		if status == "queued" then
			return "Studio reset queued. Stop and press Play again to start the tutorial."
		elseif status == "temporary" then
			return "This Play has no save. Stop and press Play again to start fresh."
		end
		return "Profile not loaded. Try again in a moment."
	end)
end

add("help", function()
	return table.concat(order, "  ")
end)

function DevCommands.start()
	local folder = Instance.new("Folder")
	folder.Name = "DevCommands"
	folder.Parent = TextChatService
	for name, handler in commands do
		local command = Instance.new("TextChatCommand")
		command.Name = "Dev_" .. name
		command.PrimaryAlias = "/" .. name
		command.Parent = folder
		command.Triggered:Connect(function(source: TextSource, message: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if player == nil or not allowed(player) then
				return
			end
			local arg = string.match(message, "^%S+%s+(%S+)")
			local ok, result = pcall(handler, player, arg)
			say(player, if ok then result else "Error: " .. tostring(result))
		end)
	end
end

return DevCommands
