--!strict
-- Lista única de tornados em jogo: jogadores e bots. Bot = Model em Workspace.TornadoBots com HumanoidRootPart e os MESMOS
-- atributos do jogador (TornadoLevel, Rebirths, Hp, MaxHp, ShieldUntil, InMatch...), feito só pelo server/Match/BotService.
-- Para o tipo, bot passa por Player; quem precisa de Character, UserId, DisplayName ou de mandar remote usa as funções daqui.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Tornadoes = {}

Tornadoes.Folder = "TornadoBots"

local function folder(): Instance?
	return Workspace:FindFirstChild(Tornadoes.Folder)
end

function Tornadoes.isBot(who: Player): boolean
	return not (who :: Instance):IsA("Player")
end

function Tornadoes.list(): { Player }
	local all = Players:GetPlayers()
	local bots = folder()
	if bots then
		for _, bot in bots:GetChildren() do
			table.insert(all, bot :: any)
		end
	end
	return all
end

function Tornadoes.character(who: Player): Model?
	return if Tornadoes.isBot(who) then who :: any else who.Character
end

function Tornadoes.root(who: Player): BasePart?
	local character = Tornadoes.character(who)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Tornadoes.id(who: Player): number
	return if Tornadoes.isBot(who) then ((who :: Instance):GetAttribute("BotId") :: number?) or 0 else who.UserId
end

function Tornadoes.name(who: Player): string
	return if Tornadoes.isBot(who) then (who :: Instance).Name else who.DisplayName
end

function Tornadoes.fromId(id: number): Player?
	local player = Players:GetPlayerByUserId(id)
	local bots = folder()
	if player or bots == nil then
		return player
	end
	for _, bot in bots:GetChildren() do
		if bot:GetAttribute("BotId") == id then
			return bot :: any
		end
	end
	return nil
end

-- Cliente: chama `added` para cada bot que já existe e que entrar, `removed` para cada um que sair.
function Tornadoes.watchBots(added: ((Player) -> ())?, removed: ((Player) -> ())?)
	task.spawn(function()
		local bots = Workspace:WaitForChild(Tornadoes.Folder, 60)
		if bots == nil then
			return
		end
		if removed then
			bots.ChildRemoved:Connect(removed :: any)
		end
		if added then
			bots.ChildAdded:Connect(added :: any)
			for _, bot in bots:GetChildren() do
				task.spawn(added :: any, bot)
			end
		end
	end)
end

-- Skill rodando (o servidor marca SkillUntil): nada voa para este tornado.
function Tornadoes.skilling(tornado: Instance): boolean
	return Workspace:GetServerTimeNow() < ((tornado:GetAttribute("SkillUntil") :: number?) or 0)
end

return Tornadoes
