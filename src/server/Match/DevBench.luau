--!strict
-- Ferramentas de medição da cidade (SÓ no Studio; não existe no jogo publicado). Os casters do Cast antigo
-- (DevBench/DevLevel) saíram com o Cast (27/11).
-- Uso (barra de comandos do servidor, no Play):
--   game.ServerStorage.DevWreck:Invoke(90, 40)  -- derruba a cidade até 90%, 40 construções/s (pior caso
--                                               -- do cliente: muito destroço e desabamentos seguidos)
--   game.ServerStorage.DevTall:Invoke(3)        -- derruba os 3 prédios mais altos perto do jogador

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityState = require(Shared.Logic.CityState)

local CityService = require(script.Parent.CityService)

local DevBench = {}

-- Derruba construções vivas (ordem embaralhada, semente fixa) até o progresso chegar em `pct`%.
local function wreckTo(pct: number, perSecond: number): { [string]: any }
	local state = CityService.state()
	local layout = CityService.layout()
	if state == nil or layout == nil then
		return { Error = "partida ainda não começou" }
	end
	local order = {}
	for id = 1, #layout.Placements do
		table.insert(order, id)
	end
	local rng = Random.new(1)
	for i = #order, 2, -1 do
		local j = rng:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local started, count = os.clock(), 0
	for _, id in order do
		if CityState.progress(state) * 100 >= pct then
			break
		end
		if not state.Dead[id] then
			local info = CityService.info(id)
			CityService.hit(id, if info then info.MaxHp else 1e9)
			count += 1
			if count % perSecond == 0 then
				task.wait(1)
			end
		end
	end
	return {
		Destroyed = count,
		Progress = math.floor(CityState.progress(state) * 1000) / 10,
		Seconds = math.floor((os.clock() - started) * 10) / 10,
	}
end

function DevBench.start()
	local wreck = Instance.new("BindableFunction")
	wreck.Name = "DevWreck"
	wreck.OnInvoke = function(pct: number?, perSecond: number?)
		return wreckTo(math.clamp(pct or 90, 1, 98), math.clamp(perSecond or 40, 1, 500))
	end
	wreck.Parent = ServerStorage
	-- derruba as `count` construções mais altas a até 300 studs do 1º jogador (medir prédio grande caindo)
	local tall = Instance.new("BindableFunction")
	tall.Name = "DevTall"
	tall.OnInvoke = function(count: number?)
		local state = CityService.state()
		local root = Players:GetPlayers()[1] and Players:GetPlayers()[1].Character
		local part = root and root:FindFirstChild("HumanoidRootPart")
		if state == nil or part == nil or not part:IsA("BasePart") then
			return { Error = "partida ainda não começou" }
		end
		local alive = {}
		for _, id in CityService.query(part.Position.X, part.Position.Z, 300, 2000) do
			local info = CityService.info(id)
			if info and not state.Dead[id] then
				table.insert(alive, { Id = id, Height = info.Height, Hp = info.MaxHp })
			end
		end
		table.sort(alive, function(a, b)
			return a.Height > b.Height
		end)
		local heights = {}
		for i = 1, math.min(count or 1, #alive) do
			CityService.hit(alive[i].Id, alive[i].Hp)
			table.insert(heights, alive[i].Height)
		end
		return heights
	end
	tall.Parent = ServerStorage
end

return DevBench
