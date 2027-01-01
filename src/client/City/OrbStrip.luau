--!strict
-- Faixa que leva até a orb de buff mais perto (2x/3x XP, 2x dano, Storm): ícone, nome, seta que gira com a câmera e
-- distância. Só mostra o caminho, não clica: a compra da paga aparece ao encostar nela. A paga leva o preço em Robux na
-- borda de cima. Quando o EVOLVE entra, a faixa desliza para baixo dele; quando ele some, ela sobe.
-- Em cima dela, na mesma peça (Strip), fica a meta do momento (GoalStrip): quem desvia da faixa desvia das duas.
-- Quem escolhe a orb é o StormGuide. Medidas em OrbConfig.Strip.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbConfig = require(Shared.Config.OrbConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Prices = require(Shared.Logic.Prices)
local GoalStrip = require(script.Parent.GoalStrip)
local Ui = script.Parent.Parent.Ui
local Hud = require(Ui.HudStyle)
local HudFx = require(Ui.HudFx)
local Menu = require(Ui.Menu)
local NoticeQueue = require(Ui.NoticeQueue)
local Style = require(Ui.Style)
local SvgIcons = require(Ui.SvgIcons)

local C = OrbConfig.Strip
local TOUCH = UserInputService.TouchEnabled
local localPlayer = Players.LocalPlayer

export type Target = {
	X: number,
	Z: number,
	Tier: number, -- índice em OrbConfig.Tiers
}

local OrbStrip = {}

-- pick(x, z) devolve a orb a mostrar para quem está ali (nil = esconde a faixa).
function OrbStrip.init(pick: (number, number) -> Target?)
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "OrbStrip"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 0 -- atrás do TornadoHud: na descida ela sai de trás do EVOLVE
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local goalK = if TOUCH then 1 else UiConfig.GoalStrip.MouseScale
	local goalW, goalH = UiConfig.GoalStrip.W * goalK, UiConfig.GoalStrip.H * goalK
	local holder = Menu.frame(gui, 0, 0, goalW, goalH)
	holder.Name = "Strip"
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Visible = false
	local showGoal = GoalStrip.new(holder, goalK)
	local goalUp = false -- a meta está à vista: a orb fica embaixo dela
	local strip = Menu.frame(holder, goalW / 2, 0, C.W, C.H)
	strip.Name = "Orb"
	strip.AnchorPoint = Vector2.new(0.5, 0)
	strip.BackgroundColor3 = Color3.fromHex(UiConfig.LowPoly.Ink)
	strip.BackgroundTransparency = C.Alpha
	strip.Visible = false
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = strip
	local fit = Instance.new("UIScale")
	fit.Parent = holder

	local icon = Menu.icon(strip, "", C.IconX, C.H / 2, C.Icon)
	icon.ZIndex = 5
	local title = Hud.caption(strip, "Title", "", C.TextX + C.TextW / 2, C.H / 2, C.TextW, C.Text, 3)
	local disc = Menu.frame(strip, C.ArrowX - C.Arrow / 2, (C.H - C.Arrow) / 2, C.Arrow, C.Arrow)
	disc.Name = "Arrow"
	disc.ZIndex = 5
	local glyph = Style.heavy("Pointer", "\u{25B2}", 24)
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.TextColor3 = Color3.fromRGB(255, 226, 90)
	glyph.ZIndex = 6
	local pointer = SvgIcons.arrow(disc, glyph, 0, nil, "GuideArrow")
	local distance = Hud.caption(strip, "Distance", "", C.DistanceX, C.H / 2, C.DistanceW, C.Small, 3)

	local pill = Hud.block(strip, "Price", "robux", C.Price.X, C.Price.Y, C.Price.W, C.Price.H, -1, 7)
	pill.Visible = false
	local cost = Menu.label(pill, C.Price.W / 2, C.Price.H / 2 - 1, "", C.Price.Text)
	Menu.fitText(cost, C.Price.W - 10)
	cost.ZIndex = 8
	local function price(tier: OrbConfig.Tier) -- a cada volta: o preço real pode chegar depois
		pill.Visible = tier.Paid == true
		for _, product in ProductConfig do
			if tier.Paid and product.Key == tier.Name then
				local quote = ReplicatedStorage:GetAttribute(Prices.attr(product.Key))
				cost.Text = `{Style.Robux} {Prices.label(quote, product.PriceLabel)}`
			end
		end
	end

	local function draw(index: number)
		local tier = OrbConfig.Tiers[index]
		local build = tier.Kind == "Build"
		local icons = UiConfig.BuffHud.Icons
		icon.Image = if tier.Storm then icons.Storm elseif build then icons.Build else icons.Xp
		title.Text = if tier.Storm then "STORM ORB" else `{tier.Mult}x {if build then "DAMAGE" else "XP"}`
	end

	local goal = UDim2.new()
	-- embaixo da barra de XP (e do EVOLVE/REBIRTH, se à vista)
	local function place()
		fit.Scale = if TOUCH then C.TouchFit else math.max(Style.hudScale(gui) * C.Scale, C.MinScale)
		local top = 8
		local hud = playerGui:FindFirstChild("TornadoHud")
		local bar = hud and hud:FindFirstChild("XpBar")
		local evolve = bar and bar:FindFirstChild("Evolve")
		local x = gui.AbsoluteSize.X / 2
		if bar and bar:IsA("GuiObject") then
			top = bar.AbsolutePosition.Y + bar.AbsoluteSize.Y
			x = bar.AbsolutePosition.X + bar.AbsoluteSize.X / 2 - gui.AbsolutePosition.X
			if evolve and evolve:IsA("GuiObject") and evolve.Visible then
				local at, size = HudFx.rest(evolve) -- sem a batida do botão
				top = math.max(top, at.Y + size.Y)
			end
			-- celular: a meta é larga e o SKIP LVL fica do lado; se encostar, ela desce para baixo dele
			local box = hud and hud:FindFirstChild("SkipEvolveBox")
			local skip = box and box:FindFirstChild("SkipEvolve")
			if goalUp and skip and skip:IsA("GuiObject") and skip.Visible then
				local right = gui.AbsolutePosition.X + x + goalW / 2 * fit.Scale
				local bottom = skip.AbsolutePosition.Y + skip.AbsoluteSize.Y
				if right + UiConfig.Gap > skip.AbsolutePosition.X and top < bottom then
					top = bottom
				end
			end
			top -= gui.AbsolutePosition.Y
		end
		local drop = if strip.Visible and pill.Visible then C.Price.Drop else 0
		local orbY = if goalUp then goalH + C.Gap + drop else 0
		strip.Position = UDim2.fromOffset(goalW / 2, orbY)
		holder.Size = UDim2.fromOffset(goalW, if strip.Visible then orbY + C.H else goalH)
		local spot =
			UDim2.fromOffset(math.round(x), math.round(top + (C.Gap + (if goalUp then 0 else drop)) * fit.Scale))
		-- 1 px de folga: a batida do EVOLVE não faz a faixa tremer
		if math.abs(spot.X.Offset - goal.X.Offset) <= 1 and math.abs(spot.Y.Offset - goal.Y.Offset) <= 1 then
			return
		end
		goal = spot
		if holder.Visible and not GuiService.ReducedMotionEnabled then
			TweenService:Create(holder, TweenInfo.new(C.Slide, Enum.EasingStyle.Back), { Position = spot }):Play()
		else
			holder.Position = spot
		end
	end

	local target: Target? = nil
	local drawn = 0
	-- a seta e os metros a cada frame (só com a faixa à vista); escolher a orb e o lugar, a cada C.Every
	RunService.RenderStepped:Connect(function()
		local at = target
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
		local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local camera = Workspace.CurrentCamera
		if at == nil or root == nil or camera == nil or not strip.Visible then
			return
		end
		local to = Vector3.new(at.X - root.Position.X, 0, at.Z - root.Position.Z)
		local side = camera.CFrame.RightVector
		pointer.Rotation = math.deg(math.atan2(to:Dot(side), to:Dot(side:Cross(-Vector3.yAxis))))
		distance.Text = `{math.floor(to.Magnitude + 0.5)}m`
	end)
	task.spawn(function() -- o EVOLVE entrou ou saiu: desliza na hora, sem esperar a próxima volta
		local bar = playerGui:WaitForChild("TornadoHud"):WaitForChild("XpBar")
		bar:WaitForChild("Evolve"):GetPropertyChangedSignal("Visible"):Connect(function()
			if holder.Visible then
				place()
			end
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(C.Every)
			local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			-- aviso ou tela de evolução: a faixa sai da frente
			local free = localPlayer:GetAttribute("InMatch") == true
				and not localPlayer:GetAttribute("TutorialActive")
				and not localPlayer:GetAttribute("LevelUpHold")
				and not localPlayer:GetAttribute("TutorialRebirth")
				and not NoticeQueue.busy()
			target = if root and free then pick(root.Position.X, root.Position.Z) else nil
			local at = target
			if at then
				if at.Tier ~= drawn then
					drawn = at.Tier
					draw(at.Tier)
				end
				price(OrbConfig.Tiers[at.Tier])
			end
			strip.Visible = at ~= nil
			goalUp = showGoal(free == true)
			if at or goalUp then
				place()
			end
			holder.Visible = at ~= nil or goalUp
		end
	end)
end

return OrbStrip
