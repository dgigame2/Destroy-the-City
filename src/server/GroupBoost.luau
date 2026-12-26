--!strict
-- Bônus de XP de quem está no grupo do jogo. Atributo GroupXp (1 = não é membro), lido por TornadoService.pay e pelo selo
-- "XP Nx". Não vai para o save: vale enquanto for membro, conferido a cada entrada e depois do JOIN GROUP.

local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GroupConfig = require(Shared.Config.GroupConfig)
local Remotes = require(Shared.Remotes)

local GroupBoost = {}

local confirming: { [Player]: boolean } = {}

-- nil = a consulta falhou. GetGroupsAsync e não IsInGroupAsync: este guarda a resposta e não veria quem acabou de entrar.
local function isMember(player: Player): boolean?
	local ok, groups = pcall(function()
		return GroupService:GetGroupsAsync(player.UserId)
	end)
	if not ok then
		return nil
	end
	for _, group in groups do
		if group.Id == GroupConfig.Id then
			return true
		end
	end
	return false
end

local function onPlayer(player: Player)
	for attempt = 1, GroupConfig.LoadTries do
		local member = isMember(player)
		if player.Parent == nil then
			return
		end
		if member ~= nil then
			if player:GetAttribute("GroupXp") ~= GroupConfig.XpMult then -- o JOIN pode ter confirmado antes
				player:SetAttribute("GroupXp", if member then GroupConfig.XpMult else 1)
			end
			return
		end
		task.wait(attempt * 3)
	end
	warn("[GroupBoost] could not check group", player.UserId)
end

-- O cliente só avisa que aceitou; quem decide é a consulta ao Roblox.
local function onJoined(player: Player)
	if confirming[player] or player:GetAttribute("GroupXp") == GroupConfig.XpMult then
		return
	end
	confirming[player] = true
	for _ = 1, GroupConfig.ConfirmTries do
		if isMember(player) then
			if player.Parent then
				player:SetAttribute("GroupXp", GroupConfig.XpMult)
				Remotes.event(Remotes.Names.Events.RewardGranted)
					:FireClient(player, `{GroupConfig.XpMult}x XP FOREVER`, "★")
			end
			confirming[player] = nil
			return
		end
		task.wait(GroupConfig.ConfirmEvery)
		if player.Parent == nil then
			confirming[player] = nil
			return
		end
	end
	confirming[player] = nil
	Remotes.event(Remotes.Names.Events.Notice):FireClient(player, "GROUP REWARD: rejoin the game to get it")
end

function GroupBoost.start()
	Remotes.event(Remotes.Names.Events.GroupJoined).OnServerEvent:Connect(onJoined)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return GroupBoost
