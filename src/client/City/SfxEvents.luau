--!strict
-- Sons dos eventos que antes eram mudos (auditoria 10/12): puxão sofrido e morte (troca de forma: LevelUpFx).
-- Só escuta remotes; não mexe nos outros sistemas. Sons em Config/SfxConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Feedback = require(script.Parent.Parent.Feedback)

local SfxEvents = {}

function SfxEvents.init()
	-- o disparo (PULL) toca em PullFx (PullTap/PullCharge/PullRelease); aqui só quem é puxado
	Remotes.event(Remotes.Names.Events.Knock).OnClientEvent:Connect(function()
		Feedback.play("BurstHit", { NoNumber = true })
	end)
	Remotes.event(Remotes.Names.Events.Died).OnClientEvent:Connect(function()
		Feedback.play("Death", { NoNumber = true })
	end)
end

return SfxEvents
