--!strict
-- Comandos de chat para TESTE. Só funcionam no Studio ou para os donos do jogo (usuário, ou rank 254+ no grupo).
-- Digite /help no chat para ver a lista. A resposta aparece como aviso na tela (remote Notice).
-- Quem pode usar ganha o atributo DevCommands; sem ele, o cliente (NameTags) não sugere comando nenhum ao digitar "/".
--   /lvl N        nível N (barra zerada)          /max       TUDO no máximo (igual /all)
--   /xp N         ganha N de XP (com o bônus dos rebirths)
--   /rebirths N   quantidade de rebirths          /heal      vida cheia
--   /kill         morre (testa a morte)           /shield N  escudo por N segundos (padrão 5)
--   /cd           zera as recargas (rajada e Q)   /spawn     volta ao ponto de nascimento
--   /regen        a cidade inteira volta agora
--   /max /all     tudo: rebirth e nível máximos, objetos 5★ (o último de cada caixa em 4★ para o AUTO OPEN abrir), 3 slots, Scrap, Gears, skins e compras do Shop
--   /skiptutorial termina o tutorial na hora
--   /resetdata    zera o SEU save (vale ao sair e entrar de novo)
--   /perk X       dá uma compra do Shop (ou liga/desliga um pass)   /noperks   tira as compras
--   /group        faz de conta que você não está no grupo (o pop-up aparece parado por 10 s; volta ao reentrar)
--   /restricted   liga/desliga: faz de conta que o Roblox bloqueia caixa paga para você (e que nunca comprou Scrap)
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
local FreeReward = require(Shared.Config.FreeSkinRewardConfig).Paintball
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
local PaidRandom = require(script.Parent.Parent.PaidRandom)
local AdminEvents = require(script.Parent.Parent.AdminEvents)
local Leaderboards = require(script.Parent.Parent.Leaderboards)

local DevCommands = {}

local cfg = TornadoConfig :: Tornado.Config

-- Liberados sempre (UserId): jvfontana (playtester), dgigame (dono)
local TESTERS: { [number]: boolean } = { [509787337] = true, [468632439] = true }

-- Jogo de grupo: os DOIS donos = cargo de rank 254 ou mais (255 é o Owner do Roblox; 254 é o cargo do sócio).
local OWNER_RANK = 254

local function allowed(player: Player): boolean
	if RunService:IsStudio() or TESTERS[player.UserId] == true then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroupAsync(game.CreatorId)
	end)
	return ok and rank >= OWNER_RANK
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

add("group", function(player)
	player:SetAttribute("GroupMember", not player:GetAttribute("GroupMember")) -- fora: parado, vê o pop-up; dentro: AUTO SKILL
	return `Group member: {player:GetAttribute("GroupMember")}`
end)

add("restricted", function(player)
	local on = not PaidRandom.confirmed(player)
	local entry = PlayerData.get(player)
	if entry and on then
		entry.Perks.PaidScrap = false -- conta bloqueada que nunca comprou Scrap
	end
	PaidRandom.simulate(player, on)
	return if on then "Paid random items: RESTRICTED" else "Paid random items: allowed"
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

-- dispara um evento ADMIN sem Robux: /eventcow, /eventshark, /eventparty, /eventmeteor, /eventxp, /eventscrap
for _, def in MonetizationConfig.Admin do
	add("event" .. string.lower((string.gsub(def.Key, "^Admin", ""))), function(player)
		local name = AdminEvents.start(player, def.Key)
		return if name ~= "" then `Event: {name}` else "Unknown event"
	end)
end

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
	w.Third = false
	while #w.Equipped > w.Slots do
		table.remove(w.Equipped)
	end
	PlayerData.publishWind(player)
	return `Slots {w.Slots}`
end)

local function everything(player: Player): string
	local entry = PlayerData.get(player)
	local w = PlayerData.wind(player)
	if entry == nil or w == nil then
		return "Save not loaded yet"
	end
	for _, object in WindConfig.Objects do
		w.Owned[object.Id] = { Stars = WindConfig.MaxStars, Pieces = 0 }
	end
	-- deixa o último de cada caixa 1 estrela abaixo: a abertura ainda tem o que dar de novo para testar
	for _, crate in WindConfig.Crates do
		local last = crate.Items[#crate.Items]
		if last and w.Owned[last.Id] then
			w.Owned[last.Id] = { Stars = WindConfig.MaxStars - 1, Pieces = 0 }
		end
	end
	w.Slots = WindConfig.MaxSlots
	w.Scrap = math.max(w.Scrap, 999999999)
	w.Gears = math.max(w.Gears, 999999999)
	local rebirths = Tornado.maxRebirths(cfg)
	local level = Tornado.tierLevel(cfg, rebirths)
	setProgress(player, level, Tornado.xpToNext(cfg, level), rebirths)
	entry.Perks.FreeSkins.Paintball = true
	entry.Perks.FreeSkinSeconds = FreeReward.Seconds
	player:SetAttribute(FreeReward.OwnedAttribute, true)
	for _, bundle in MonetizationConfig.Bundles do
		entry.Perks.Bundles[bundle.Key] = true
	end
	entry.Perks.Starter = true
	entry.Perks.Forever = #MonetizationConfig.Forever
	entry.NoPasses = false -- desfaz o /resetdata
	for _, pass in MonetizationConfig.Passes do
		PerkService.grantPass(player, pass.Key, true)
	end
	PlayerData.publish(player)
	return "Everything unlocked"
end
add("max", everything)
add("all", everything)

-- Compras do Shop sem Robux: /perk BundleDragon, /perk Starter, /perk Forever5, /perk VIP (pass liga/desliga)
-- ver o banner social sozinho: /social VIP, /social Starter, /social SkipEvolve2
add("social", function(player, arg)
	Remotes.event(Remotes.Names.Events.SocialBuy):FireClient(player, player.UserId, player.DisplayName, arg or "VIP")
	return "sent"
end)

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
			local text = Grants.give(player, product.Grant, product.Icon, nil, product.Key)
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

add("sprinttrial", function(player)
	PerkService.resetSprintTrial(player)
	return "Free sprint offer is ready. Press ESC."
end)

add("skiptutorial", function(player)
	return if PlayerData.skipTutorial(player) then "Tutorial skipped" else "Save not loaded yet"
end)

add("resetdata", function(player, arg)
	if arg ~= nil then
		return "Use: /resetdata (your own save only)"
	end
	local status = PlayerData.queueReset(player)
	if status == "queued" then
		Leaderboards.queueReset(player)
		return "Reset queued. Leave and join again to start the tutorial."
	elseif status == "temporary" then
		return "This session has no save. Rejoin and try again."
	end
	return "Profile not loaded. Try again in a moment."
end)

add("help", function()
	return table.concat(order, "  ")
end)

local function mark(player: Player)
	player:SetAttribute("DevCommands", allowed(player))
end

function DevCommands.start()
	Players.PlayerAdded:Connect(mark)
	for _, player in Players:GetPlayers() do
		task.spawn(mark, player)
	end
	local folder = Instance.new("Folder")
	folder.Name = "DevCommands"
	folder.Parent = TextChatService
	for name, handler in commands do
		local command = Instance.new("TextChatCommand")
		command.Name = "Dev_" .. name
		command.PrimaryAlias = "/" .. name
		command.AutocompleteVisible = false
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
