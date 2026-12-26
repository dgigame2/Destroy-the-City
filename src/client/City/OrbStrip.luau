--!strict
-- Faixa pequena embaixo da barra de XP que leva até uma orb especial: ícone, nome, seta que gira para o lado dela e
-- distância. Orb paga: pílula com o preço em Robux, e o clique abre a janela de compra (BuffHud.offer).
-- Quem chama é o StormGuide. Medidas em OrbConfig.Strip.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbConfig = require(Shared.Config.OrbConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Prices = require(Shared.Logic.Prices)

local Ui = script.Parent.Parent.Ui
local HudFx = require(Ui.HudFx)
local Hud = require(Ui.HudStyle)
local Menu = require(Ui.Menu)
local OfferFx = require(Ui.OfferFx)
local Style = require(Ui.Style)
local SvgIcons = require(Ui.SvgIcons)
local BuffHud = require(script.Parent.BuffHud)
local OrbClient = require(script.Parent.OrbClient)

local C = OrbConfig.Strip
local localPlayer = Players.LocalPlayer

export type Target = {
	X: number,
	Z: number,
	Tier: number, -- índice em OrbConfig.Tiers
	Since: number, -- os.clock() do aviso
}

local OrbStrip = {}

-- A orb do aviso ainda está no chão? Logo depois do aviso ela pode nem ter chegado ao cliente (Grace).
local function alive(target: Target): boolean
	if os.clock() - target.Since < C.Grace then
		return true
	end
	local at = OrbClient.nearest(target.X, target.Z, function(tier)
		return tier == target.Tier
	end)
	return at ~= nil and (at.X - target.X) ^ 2 + (at.Z - target.Z) ^ 2 < 1
end

-- pick() devolve o alvo do momento (nil = esconde a faixa).
function OrbStrip.init(pick: () -> Target?)
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "OrbStrip"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local current: Target? = nil
	local strip = Instance.new("TextButton")
	strip.Name = "Strip"
	strip.Text = ""
	strip.AutoButtonColor = false
	strip.BackgroundTransparency = 1
	strip.AnchorPoint = Vector2.new(0.5, 0)
	strip.Size = UDim2.fromOffset(C.W, C.H)
	strip.Visible = false
	strip.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = strip
	strip.Activated:Connect(function()
		local tier = current and OrbConfig.Tiers[current.Tier]
		if tier and tier.Paid then
			BuffHud.offer(tier.Name)
		end
	end)

	local face: Frame? = nil
	local arrow: Frame? = nil
	local distance: TextLabel? = nil
	local function draw(target: Target)
		if face then
			face:Destroy()
		end
		local tier = OrbConfig.Tiers[target.Tier]
		local build = tier.Kind == "Build"
		local icons = UiConfig.BuffHud.Icons
		local theme = if tier.Storm then "cyan" elseif build then "red" else "orange"
		local holder = Hud.block(strip, "Face", theme, 0, 0, C.W, C.H, C.Radius, 1)
		local mid = (C.H - UiConfig.LowPoly.Lift) / 2
		local icon = Menu.icon(
			holder,
			if tier.Storm then icons.Storm elseif build then icons.Build else icons.Xp,
			C.IconX,
			mid,
			C.Icon
		)
		icon.ZIndex = 5
		local name = if tier.Storm then "STORM ORB" else `{tier.Mult}x {if build then "DAMAGE" else "XP"} ORB`
		Hud.caption(holder, "Title", name, C.TextX + C.TextW / 2, mid, C.TextW, C.Text, 3)
		local disc = Menu.frame(holder, C.ArrowX - C.Arrow / 2, mid - C.Arrow / 2, C.Arrow, C.Arrow)
		disc.Name = "Arrow"
		disc.BackgroundColor3 = Color3.fromHex(UiConfig.LowPoly.Ink)
		disc.BackgroundTransparency = 0
		disc.ZIndex = 5
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = disc
		local glyph = Style.heavy("Pointer", "\u{25B2}", 20)
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Size = UDim2.fromScale(0.9, 0.9)
		glyph.TextColor3 = Color3.fromRGB(255, 226, 90)
		glyph.ZIndex = 6
		arrow = SvgIcons.arrow(disc, glyph, 0, nil, "GuideArrow")
		distance = Hud.caption(holder, "Distance", "", C.DistanceX, mid, C.DistanceW, C.Small, 3)
		if tier.Paid then
			for _, product in ProductConfig do
				if product.Key == tier.Name then
					local quote = ReplicatedStorage:GetAttribute(Prices.attr(product.Key))
					local pill =
						Hud.block(holder, "Price", "robux", C.W - C.PillW + 10, -C.PillH / 2, C.PillW, C.PillH, -1, 7)
					local text = `{Style.Robux} {Prices.label(quote, product.PriceLabel)}`
					Hud.caption(pill, "Text", text, C.PillW / 2, C.PillH / 2 - 2, C.PillW - 8, C.Small, 3)
				end
			end
		end
		face = holder
	end

	-- embaixo da barra de XP; com o EVOLVE/REBIRTH à vista, embaixo dele
	local function place()
		fit.Scale = math.max(Style.hudScale(gui) * C.Scale, C.MinScale)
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
			top -= gui.AbsolutePosition.Y
		end
		strip.Position = UDim2.fromOffset(x, top + C.Gap * fit.Scale)
	end

	task.spawn(function()
		while true do
			task.wait(C.Every)
			local target = pick()
			-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
			local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local camera = Workspace.CurrentCamera
			if
				target == nil
				or root == nil
				or camera == nil
				or localPlayer:GetAttribute("TutorialActive")
				or not localPlayer:GetAttribute("InMatch")
				or not alive(target)
			then
				strip.Visible = false
				current = nil
				continue
			end
			local appeared = current ~= target
			if appeared then
				current = target
				draw(target)
				strip.Interactable = OrbConfig.Tiers[target.Tier].Paid == true
			end
			place()
			local to = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
			local pointer, label = arrow, distance
			if pointer and label then
				pointer.Rotation = math.deg(
					math.atan2(
						to:Dot(camera.CFrame.RightVector),
						to:Dot(camera.CFrame.RightVector:Cross(-Vector3.yAxis))
					)
				)
				label.Text = `{math.floor(to.Magnitude + 0.5)}m`
			end
			strip.Visible = true
			if appeared and face then
				OfferFx.enter(face)
			end
		end
	end)
end

return OrbStrip
