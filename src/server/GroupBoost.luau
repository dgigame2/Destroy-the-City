--!strict
-- AUTO SKILL de quem está no grupo do jogo. Atributo GroupMember (nil = ainda não sei), lido pelo AutoSkillSwitch (o botão) e
-- pelo PvpClient (usa a skill). Não vai para o save: vale enquanto for membro, conferido a cada entrada e depois do JOIN GROUP.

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
			if not player:GetAttribute("GroupMember") then -- o JOIN pode ter confirmado antes
				player:SetAttribute("GroupMember", member)
			end
			return
		end
		task.wait(attempt * 3)
	end
	warn("[GroupBoost] could not check group", player.UserId)
end

-- O cliente só avisa que aceitou; quem decide é a consulta ao Roblox.
local function onJoined(player: Player)
	if confirming[player] or player:GetAttribute("GroupMember") then
		return
	end
	confirming[player] = true
	for _ = 1, GroupConfig.ConfirmTries do
		if isMember(player) then
			if player.Parent then
				player:SetAttribute("GroupMember", true)
				Remotes.event(Remotes.Names.Events.RewardGranted):FireClient(player, "AUTO SKILL", "★")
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
