--!strict
-- Tela de morte que motiva (estudo GMTK/Cuphead: mostrar o quão perto você estava) e comemoração de quem matou.
--   Died (servidor -> vítima): "DESTROYED BY X (LV N)" + "você estava a 82% do LV 9" (ou "já dava para EVOLVE!").
--   Killed (servidor -> quem matou): som forte + tremida + "+N XP".

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProductConfig = require(Shared.Config.ProductConfig)
local Pvp = require(Shared.Logic.Pvp)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local Feedback = require(script.Parent.Parent.Feedback)
local UiConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.UiConfig)
local Style = require(script.Parent.Parent.Ui.Style)
local Menu = require(script.Parent.Parent.Ui.Menu)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local DeathScreen = {}

local SECONDS = 5 -- tempo na tela (o renascimento leva mais ou menos isso)
local tcfg = TornadoConfig :: Tornado.Config
local localPlayer = Players.LocalPlayer

local holder: Frame
local title: TextLabel
local line: TextLabel
local progressFill: Frame? = nil
local token = 0

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DeathScreen"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	holder = Style.block("Death", "navy", UDim2.fromOffset(420, 206), 2, 22)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.4)
	holder.Visible = false
	holder.Parent = gui
	local banner = Style.block("Banner", "red", UDim2.new(1, -32, 0, 52), 3, 14)
	banner.Position = UDim2.fromOffset(16, 14)
	banner.Parent = holder
	title = Style.label("Title", "", 21)
	title.Position = UDim2.fromOffset(34, 2)
	title.Size = UDim2.new(1, -44, 1, -10)
	title.TextScaled = true
	title.ZIndex = 5
	local titleSize = Instance.new("UITextSizeConstraint")
	titleSize.MaxTextSize = 21
	titleSize.Parent = title
	title.Parent = banner
	local track = Style.block("Progress", "dark", UDim2.new(1, -90, 0, 22), 3, -1, false)
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 0, 106)
	track.Parent = holder
	progressFill = Style.block("Fill", "orange", UDim2.fromScale(0, 1), 4, -1, false)
	progressFill.Parent = track
	local skull = Style.art("Skull", UiConfig.Icons.Skull, UDim2.fromOffset(72, 72), 8)
	skull.AnchorPoint = Vector2.new(0.5, 0.5)
	skull.Position = UDim2.fromOffset(12, 6)
	skull.Parent = holder
	line = Style.label("Line", "", 18)
	line.Position = UDim2.fromOffset(10, 70)
	line.Size = UDim2.new(1, -20, 0, 32)
	line.ZIndex = 5
	line.TextWrapped = true
	line.Parent = holder
	-- REVIVE HERE: paga Robux e renasce onde morreu, com o XP de volta (o servidor entrega em Grants)
	local product = nil
	for _, candidate in ProductConfig do
		if candidate.Key == "Revive" then
			product = candidate
		end
	end
	local revive = Menu.button(holder, "purple", 60, 140, 300, 56, 14, function()
		if product and product.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
		else
			InterfaceController.toast("COMING SOON")
		end
	end)
	Menu.label(revive, 150, 16, "REVIVE HERE", 15)
	Menu.label(revive, 150, 38, `{Style.Robux} {if product then product.PriceLabel else "?"}`, 14)
end

-- Caveira + REVENGE em cima de quem te matou, até você acertar de volta, ele morrer/sair ou passar REVENGE_SECONDS.
local REVENGE_SECONDS = 60
local revenge: BillboardGui? = nil

local function clearRevenge()
	if revenge then
		revenge:Destroy()
		revenge = nil
	end
end

local function markRevenge(userId: number)
	clearRevenge()
	local target = Players:GetPlayerByUserId(userId)
	local root = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if target == nil or root == nil then
		return
	end
	local mark = Instance.new("BillboardGui")
	mark.Name = "Revenge"
	mark.Adornee = root
	mark.AlwaysOnTop = true
	mark.Size = UDim2.fromOffset(120, 90)
	mark.StudsOffsetWorldSpace = Vector3.new(0, 14, 0)
	mark.MaxDistance = 1000
	local skull = Style.art("Skull", UiConfig.Icons.Skull, UDim2.fromOffset(60, 60), 2)
	skull.AnchorPoint = Vector2.new(0.5, 0)
	skull.Position = UDim2.fromScale(0.5, 0)
	skull.Parent = mark
	local text = Style.label("Text", "REVENGE", 22)
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.new(0.5, 0, 0, 62)
	text.Size = UDim2.new(1, 0, 0, 26)
	text.TextColor3 = Color3.fromRGB(255, 90, 90)
	text.Parent = mark
	mark.Parent = localPlayer:WaitForChild("PlayerGui")
	revenge = mark
	local mine = mark
	task.delay(REVENGE_SECONDS, function()
		if revenge == mine then
			clearRevenge()
		end
	end)
	target.CharacterRemoving:Once(function()
		if revenge == mine then
			clearRevenge()
		end
	end)
end

local function onDied(killer: any, level: any, lost: any, killerLevel: any, killerId: any)
	if type(killer) ~= "string" or type(level) ~= "number" or type(lost) ~= "number" then
		return
	end
	local pct, could = Pvp.deathProgress(tcfg, level, lost)
	local nextLevel = Pvp.levelAfterDeath(level, lost)
	title.Text = if type(killerLevel) == "number"
		then `DESTROYED BY {string.upper(killer)} (LV {killerLevel})`
		else `DESTROYED BY {string.upper(killer)}`
	line.Text = if nextLevel < level
		then `XP bar was empty. LV {level} → LV {nextLevel}`
		elseif could then "You already had enough XP to EVOLVE! Press R sooner."
		else `You were {pct}% of the way to LV {level + 1}!`
	if progressFill then
		progressFill.Size = UDim2.fromScale(math.clamp(pct / 100, 0.05, 1), 1)
	end
	if type(killerId) == "number" then
		markRevenge(killerId)
	end
	token += 1
	local mine = token
	holder.Visible = true
	holder.Size = UDim2.fromOffset(360, 170)
	TweenService:Create(holder, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(420, 206) }):Play()
	Feedback.shake(0.8, 0.4)
	task.delay(SECONDS, function()
		if token == mine then
			holder.Visible = false
		end
	end)
end

local function onKilled(victim: any, gain: any)
	if type(victim) ~= "string" or type(gain) ~= "number" then
		return
	end
	clearRevenge() -- vingança feita (ou morreu outro): some a caveira
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	Feedback.play("Kill", { World = if root then root.Position else nil, Amount = gain })
end

function DeathScreen.init()
	build()
	Remotes.event(Remotes.Names.Events.Died).OnClientEvent:Connect(onDied)
	Remotes.event(Remotes.Names.Events.Killed).OnClientEvent:Connect(onKilled)
end

return DeathScreen
