--!strict
-- Monta as telas de aviso (só aparência, sem lógica). O InterfaceController liga tudo ao jogo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)

local Style = require(script.Parent.Style)
local SvgIcons = require(script.Parent.SvgIcons)

local C = UiConfig

export type Refs = {
	Gui: ScreenGui,
	Scaled: { GuiObject },
	Toast: TextLabel,
	ToastIcon: ImageLabel,
	ToastPadding: UIPadding,
	Combo: TextLabel,
	Status: TextLabel,
	Popup: Frame,
	PopupIcon: TextLabel,
	PopupImage: ImageLabel,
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

	-- Avisos, combo, status, prêmio -------------------------------------------------------
	local toast = Style.label("Toast", "")
	local toastEdge = toast:FindFirstChildOfClass("UIStroke")
	if toastEdge then
		toastEdge.Color = Color3.new(0, 0, 0)
		toastEdge.Thickness = C.Toast.OutlineThickness
	end
	sized(toast, C.Toast.W, C.Toast.H, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, C.Toast.Y))
	toast.Visible = false
	add(toast)
	local toastIcon = SvgIcons.image(toast, "Art", UDim2.fromScale(0, 0), toast.ZIndex + 1)
	toastIcon.Visible = false
	toastIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	local toastPadding = Instance.new("UIPadding")
	toastPadding.Parent = toast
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
	Style.flat(popup)
	sized(popup, C.Popup.W, C.Popup.H, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, C.Toast.Y + C.Toast.H + 20))
	popup.Visible = false
	local popupIcon = Style.label("Icon", "🎁")
	sized(popupIcon, 96, 96, Vector2.new(0, 0.5), UDim2.new(0, 18, 0.5, 0))
	popupIcon.Parent = popupFace
	local popupImage = SvgIcons.image(popupFace, "RewardArt", popupIcon.Size, popupIcon.ZIndex + 1)
	popupImage.AnchorPoint = popupIcon.AnchorPoint
	popupImage.Position = popupIcon.Position
	SvgIcons.loaded(popupImage, function(ready)
		popupImage.Visible = ready
		popupIcon.Visible = not ready
	end)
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
		ToastIcon = toastIcon,
		ToastPadding = toastPadding,
		Combo = combo,
		Status = status,
		Popup = popup,
		PopupIcon = popupIcon,
		PopupImage = popupImage,
		PopupText = popupText,
	}
end

return Screens
