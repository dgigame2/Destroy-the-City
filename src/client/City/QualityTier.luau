--!strict
-- Tier de qualidade DESTE cliente (Low / Medium / High; Config/QualityConfig, Logic/Quality.pick).
-- O Auto adapta a cena durante a partida. A escolha manual do jogador vence.
-- Quem usa: LodManager (distâncias), WreckPresenter (desabamentos e pedaços), ElementFx (partículas e tetos).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QualityConfig = require(Shared.Config.QualityConfig)
local Quality = require(Shared.Logic.Quality)

local QualityTier = {}

local localPlayer = Players.LocalPlayer
local currentName: string = QualityConfig.StartTier
local autoName = currentName
local streak = 0
local listeners: { (QualityConfig.Tier) -> () } = {}
local started = false

local function choose()
	local chosen = localPlayer:GetAttribute("QualityChoice")
	local name = if type(chosen) == "string" and QualityConfig.Tiers[chosen] then chosen else autoName
	if name ~= currentName then
		currentName = name
		local tier = QualityConfig.Tiers[name]
		for _, callback in listeners do
			task.spawn(callback, tier)
		end
	end
end

function QualityTier.current(): QualityConfig.Tier
	return QualityConfig.Tiers[currentName]
end

function QualityTier.onChanged(callback: (QualityConfig.Tier) -> ())
	table.insert(listeners, callback)
end

local function automatic(fps: number?): string
	return Quality.auto(
		UserInputService.TouchEnabled,
		UserInputService.KeyboardEnabled,
		UserInputService.PreferredInput == Enum.PreferredInput.Touch,
		fps,
		QualityConfig
	)
end

function QualityTier.init()
	if started then
		return
	end
	started = true
	autoName = automatic(nil)
	choose()
	localPlayer:GetAttributeChangedSignal("QualityChoice"):Connect(choose)
end

-- Mede quadros exibidos. Heartbeat pode rodar mais vezes que a renderização.
local measuring = false
function QualityTier.measure()
	if measuring then
		return
	end
	measuring = true
	task.wait(QualityConfig.SampleDelay)
	local frames, start = 0, os.clock()
	RunService.PreRender:Connect(function()
		frames += 1
		local now = os.clock()
		local elapsed = now - start
		if elapsed >= QualityConfig.SampleSeconds then
			local fps = frames / elapsed
			frames, start = 0, now
			autoName, streak = Quality.adapt(autoName, automatic(fps), fps, streak, QualityConfig)
			choose()
		end
	end)
end

return QualityTier
