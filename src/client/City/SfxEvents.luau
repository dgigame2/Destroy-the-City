--!strict
-- Sons dos eventos que antes eram mudos (auditoria 10/12): puxão sofrido, morte, troca de forma.
-- Só escuta remotes e atributos; não mexe nos outros sistemas. Sons em Config/SfxConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)

local Feedback = require(script.Parent.Parent.Feedback)

local SfxEvents = {}

local cfg = TornadoConfig :: Tornado.Config
local localPlayer = Players.LocalPlayer

function SfxEvents.init()
	-- o disparo (PULL) toca em PullFx (PullTap/PullCharge/PullRelease); aqui só quem é puxado
	Remotes.event(Remotes.Names.Events.Knock).OnClientEvent:Connect(function()
		Feedback.play("BurstHit", { NoNumber = true })
	end)
	Remotes.event(Remotes.Names.Events.Died).OnClientEvent:Connect(function()
		Feedback.play("Death", { NoNumber = true })
	end)

	-- forma nova = a forma do nível mudou para cima (rebirth volta ao nível 1: não conta)
	local lastForm = Tornado.form(cfg, (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1)
	local lastLevel = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local form = Tornado.form(cfg, level)
		if level > lastLevel and form ~= lastForm then
			Feedback.play("FormChange", { NoNumber = true })
		end
		lastLevel, lastForm = level, form
	end)
end

return SfxEvents
