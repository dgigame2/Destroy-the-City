--!strict
-- Bônus de amigo: cada amigo no mesmo servidor soma XP (Tornado.friendXp). Guarda o multiplicador no atributo FriendXp,
-- lido por TornadoService.pay. IsFriendsWith consulta a web (pode falhar/demorar): o resultado fica em cache por par.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local FriendBoost = {}

local cache: { [string]: boolean } = {} -- "a:b" (a < b) -> são amigos

local function areFriends(a: Player, b: Player): boolean
	local key = if a.UserId < b.UserId then `{a.UserId}:{b.UserId}` else `{b.UserId}:{a.UserId}`
	local known = cache[key]
	if known == nil then
		local ok, result = pcall(function()
			return a:IsFriendsWith(b.UserId)
		end)
		known = ok and result == true
		if ok then
			cache[key] = known -- falha de rede não fica guardada: tenta de novo na próxima atualização
		end
	end
	return known
end

local version: { [Player]: number } = {} -- só a atualização mais recente de cada jogador grava

local function refresh(player: Player)
	local mine = (version[player] or 0) + 1
	version[player] = mine
	local friends = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and areFriends(player, other) then
			friends += 1
		end
	end
	if player.Parent == nil or version[player] ~= mine then
		return
	end
	local mult = Tornado.friendXp(TornadoConfig :: Tornado.Config, friends)
	local before = player:GetAttribute("FriendXp")
	player:SetAttribute("FriendXp", mult)
	if before ~= nil and before ~= mult and mult > 1 then
		Remotes.event(Remotes.Names.Events.Notice)
			:FireClient(player, `FRIEND BOOST: +{math.floor((mult - 1) * 100 + 0.5)}% XP`)
	end
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		task.spawn(refresh, player)
	end
end

function FriendBoost.start()
	Players.PlayerAdded:Connect(refreshAll)
	Players.PlayerRemoving:Connect(function(leaving)
		version[leaving] = nil
		task.defer(refreshAll)
	end)
	refreshAll()
end

return FriendBoost
