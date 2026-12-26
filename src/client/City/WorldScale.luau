--!strict
-- Fator de tamanho de pessoas e orbs conforme o tornado do jogador local (só visual, muda devagar).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Tornado = require(Shared.Logic.Tornado)

local cfg = TornadoConfig.WorldScale
local current: number? = nil
local last = 0

local WorldScale = {}

function WorldScale.get(): number
	local level = Players.LocalPlayer:GetAttribute("TornadoLevel") :: number?
	if level == nil then
		return current or 1
	end
	local target = Tornado.worldScale(TornadoConfig, Tornado.radius(TornadoConfig, level))
	local now = os.clock()
	current = if current then Tornado.approach(current, target, (now - last) * cfg.PerSecond) else target
	last = now
	return math.round((current :: number) / cfg.Step) * cfg.Step
end

return WorldScale
