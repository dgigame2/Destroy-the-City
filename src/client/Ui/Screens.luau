--!strict
-- Monta as telas de aviso (só aparência, sem lógica). O InterfaceController liga tudo ao jogo.
-- A UI antiga do Destroy the City (dinheiro, gemas, atalhos SHOP/GIFT, UPGRADES/LOBBY, loja de gemas,
-- recompensas, CREATE PARTY, vitória) saiu em 04/12.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)

local Style = require(script.Parent.Style)

local C = UiConfig

export type Refs = {
	Gui: ScreenGui,
	Scaled: { GuiObject },
	-- Áreas da cidade
	Frenzy: Frame,
	FrenzyText: TextLabel,
	Celebration: Frame,
	CelebrationTitle: TextLabel,
	CelebrationSub: TextLabel,
	Chips: { TextLabel },
	Rays: Frame,
	Continue: TextButton,
	ContinueHolder: Frame,
	Toast: TextLabel,
	Combo: TextLabel,
	Status: TextLabel,
	Popup: Frame,
	PopupIcon: TextLabel,
	PopupText: TextLabel,
}

local function sized(obj: GuiObject, w: number, h: number, anchor: Vector2, position: UDim2)
	obj.Size = UDim2.fromOffset(w, h)
	obj.AnchorPoint = anchor
	obj.Position = position
end

local Screens = {}

function Screens.build(parent: Instance): Refs
	local gui = Instance.new("ScreenGui")
	gui.Name = "NoticesUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false -- começa abaixo da barra do Roblox (menu/chat)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- e longe de entalhes/cantos arredondados do celular
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local scaled: { GuiObject } = {}
	local function add(obj: GuiObject)
		table.insert(scaled, obj)
		obj.Parent = gui
	end

	-- FRENZY: embaixo do progresso da área (posição real vem do UiLayout) ------------------------
	local frenzyHolder, frenzyFace = Style.panel("Frenzy", Style.Themes.Orange, 14)
	sized(frenzyHolder, C.Frenzy.W, C.Frenzy.H, Vector2.zero, UDim2.fromOffset(0, 0))
	local frenzyText = Style.label("Text", "⚡ FRENZY 20s")
	frenzyText.AnchorPoint = Vector2.new(0.5, 0.5)
	frenzyText.Position = UDim2.fromScale(0.5, 0.5)
	frenzyText.Size = UDim2.fromScale(0.86, 0.6)
	frenzyText.Parent = frenzyFace
	frenzyHolder.Visible = false
	add(frenzyHolder)

	-- Comemoração de área limpa: raios girando atrás, painel com título, próxima área e três prêmios ------
	local CW, CH = C.Celebration.W, C.Celebration.H
	local celebration = Instance.new("Frame")
	celebration.Name = "Celebration"
	celebration.BackgroundTransparency = 1
	sized(celebration, CW, CH, Vector2.zero, UDim2.fromOffset(0, 0))
	celebration.Visible = false
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromOffset(0, 0)
	for k = 0, 7 do
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Size = UDim2.fromOffset(CW * 2.4, 70)
		ray.Rotation = k * 22.5
		ray.BackgroundColor3 = Style.Colors.Ray
		ray.BackgroundTransparency = 0.72
		ray.BorderSizePixel = 0
		ray.ZIndex = 0
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
		ray.Parent = rays
	end
	rays.Parent = celebration
	local celebPanel, celebFace = Style.panel("Panel", Style.Themes.Yellow, 26)
	Style.stripes(celebFace)
	celebPanel.Size = UDim2.fromScale(1, 1)
	celebPanel.Parent = celebration
	local celebTitle = Style.label("Title", "AREA CLEARED!")
	sized(celebTitle, CW - 60, 90, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 22))
	celebTitle.Parent = celebFace
	local celebSub = Style.label("Sub", "")
	sized(celebSub, CW - 40, 40, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 120))
	celebSub.Parent = celebFace
	local chips: { TextLabel } = {}
	local chipW, chipH, chipGap = C.RewardChip.W, C.RewardChip.H, 24
	local chipsX = (CW - (3 * chipW + 2 * chipGap)) / 2
	for i, theme in { Style.Themes.LightBlue, Style.Themes.Green, Style.Themes.Pink } do
		local chip, chipFace = Style.panel("Chip" .. i, theme, 14)
		sized(chip, chipW, chipH, Vector2.zero, UDim2.fromOffset(chipsX + (i - 1) * (chipW + chipGap), CH - 24 - chipH))
		local text = Style.label("Text", "")
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.Position = UDim2.fromScale(0.5, 0.5)
		text.Size = UDim2.fromScale(0.9, 0.6)
		text.Parent = chipFace
		chip.Parent = celebFace
		chips[i] = text
	end
	add(celebration)
	-- CONTINUE: embaixo do painel (fecha antes do tempo). Tamanho em pixels vem do UiLayout (nunca menor que
	-- o polegar), por isso fica fora da escala geral.
	local continueHolder, continueButton = Style.button("Continue", Style.Themes.Green, "CONTINUE ▶")
	continueHolder.Size = UDim2.fromOffset(C.ContinueButton.W, C.ContinueButton.H)
	continueHolder.Visible = false
	continueHolder.Parent = gui

	-- Avisos, combo, status, prêmio -------------------------------------------------------
	local toast = Style.label("Toast", "")
	sized(toast, C.Toast.W, C.Toast.H, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, C.Toast.Y))
	toast.Visible = false
	add(toast)
	local combo = Style.label("Combo", "")
	combo.TextColor3 = Style.Colors.Gold
	sized(combo, C.Combo.W, C.Combo.H, Vector2.new(0.5, 0.5), UDim2.fromScale(0.72, 0.6))
	combo.Visible = false
	add(combo)
	local status = Style.label("Status", "")
	sized(status, 800, 60, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5))
	status.Visible = false
	add(status)
	local popup, popupFace = Style.panel("Popup", Style.Themes.Yellow, 22)
	Style.stripes(popupFace)
	sized(popup, C.Popup.W, C.Popup.H, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, C.Toast.Y + C.Toast.H + 20))
	popup.Visible = false
	local popupIcon = Style.label("Icon", "🎁")
	sized(popupIcon, 96, 96, Vector2.new(0, 0.5), UDim2.new(0, 18, 0.5, 0))
	popupIcon.Parent = popupFace
	local popupText = Style.label("Text", "")
	popupText.TextXAlignment = Enum.TextXAlignment.Left
	sized(popupText, C.Popup.W - 140, 70, Vector2.new(0, 0.5), UDim2.new(0, 124, 0.5, 0))
	popupText.Parent = popupFace
	add(popup)

	gui.Parent = parent

	return {
		Gui = gui,
		Scaled = scaled,
		Toast = toast,
		Combo = combo,
		Status = status,
		Frenzy = frenzyHolder,
		FrenzyText = frenzyText,
		Celebration = celebration,
		CelebrationTitle = celebTitle,
		CelebrationSub = celebSub,
		Chips = chips,
		Rays = rays,
		Continue = continueButton,
		ContinueHolder = continueHolder,
		Popup = popup,
		PopupIcon = popupIcon,
		PopupText = popupText,
	}
end

return Screens
