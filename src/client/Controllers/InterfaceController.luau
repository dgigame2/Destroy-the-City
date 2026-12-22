--!strict
-- Integração das telas com o jogo: avisos (toast), cartão de prêmio, combo e "Building the city...".
-- O HUD do tornado fica em City/TornadoClient e PvpClient.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local Place = require(Shared.Place)
local Remotes = require(Shared.Remotes)

local OfferFx = require(script.Parent.Parent.Ui.OfferFx)
local Screens = require(script.Parent.Parent.Ui.Screens)
local Style = require(script.Parent.Parent.Ui.Style)
local Options = require(script.Parent.Parent.Options)
local Feedback = require(script.Parent.Parent.Feedback)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)

local localPlayer = Players.LocalPlayer

local InterfaceController = {}

local refs: Screens.Refs
local currentScale = 1
local toastToken, comboToken, popupToken = 0, 0, 0
local toastHome = UDim2.fromScale(0.5, UiConfig.Toast.CenterY)
local toastTweens: { Tween } = {}
local toastText, toastGlyph, toastSuffix = "", "", false
local toastHasArt = false
local isRun = Place.isRun()

function InterfaceController.refs(): Screens.Refs
	return refs
end

function InterfaceController.scale(): number
	return currentScale
end

-- Pulinho num elemento escalado (feedback de ganho/compra).
function InterfaceController.bump(target: GuiObject)
	local s = target:FindFirstChildOfClass("UIScale")
	if s == nil then
		return
	end
	s.Scale = currentScale * 1.1
	TweenService
		:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = currentScale })
		:Play()
end

local function runState(): string
	return (ReplicatedStorage:GetAttribute("MatchState") :: string?) or "Loading"
end

local function place(obj: GuiObject, r: UiLayout.Rect)
	obj.AnchorPoint = Vector2.zero
	obj.Position = UDim2.fromOffset(r.X0, r.Y0)
end

local function setScale(obj: GuiObject, value: number)
	local s = obj:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = value
	end
end

-- Posiciona tudo pelo Logic/UiLayout (o mesmo cálculo que os testes verificam em vários aparelhos).
local function updateScale()
	local area = refs.Gui.AbsoluteSize
	if area.X <= 0 or area.Y <= 0 then
		return
	end
	local C = UiConfig
	local layout = UiLayout.place(
		area.X,
		area.Y,
		C,
		UiLayout.isDesktop(UserInputService.TouchEnabled, UserInputService.KeyboardEnabled)
	)
	currentScale = layout.Scale
	for _, obj in refs.Scaled do
		setScale(obj, currentScale)
	end
	refs.Toast.AnchorPoint = Vector2.new(0.5, 0.5)
	toastHome = UDim2.fromOffset((layout.Toast.X0 + layout.Toast.X1) / 2, (layout.Toast.Y0 + layout.Toast.Y1) / 2)
	refs.Toast.Position = toastHome
	refs.Toast.Size = UDim2.fromOffset((layout.Toast.X1 - layout.Toast.X0) / currentScale, C.Toast.H)
	place(refs.Popup, layout.Popup)
end

-- Keep the text and optional icon centered as a group, including at narrow sizes.
local function placeToastIcon()
	if not toastHasArt then
		return
	end
	local label = refs.Toast
	local area = label.AbsoluteSize
	if area.X <= 0 or area.Y <= 0 then
		return
	end
	local c = UiConfig.Toast
	local side = if toastSuffix then 1 else -1
	local unit = area.Y / c.H
	local artW = c.IconSize * unit
	local gap = c.IconGap * unit
	local center = (label.TextBounds.X + gap) / 2
	refs.ToastIcon.Position =
		UDim2.fromScale(0.5 + side * math.min(center / area.X, math.max(0, (area.X - artW) / (2 * area.X))), 0.5)
	refs.ToastIcon.Size = UDim2.fromOffset(c.IconSize, c.IconSize)
	-- Positive padding reserves room for the icon and moves the label center by half its width.
	refs.ToastPadding.PaddingLeft = UDim.new(0, if toastSuffix then 0 else c.IconSize + c.IconGap)
	refs.ToastPadding.PaddingRight = UDim.new(0, if toastSuffix then c.IconSize + c.IconGap else 0)
end

local function configureToastArt(ready: boolean)
	toastHasArt = ready
	refs.ToastIcon.Visible = ready
	if ready or toastGlyph == "" then
		refs.Toast.Text = toastText
	else
		refs.Toast.Text = if toastSuffix then toastText .. toastGlyph else toastGlyph .. " " .. toastText
	end
	if not ready then
		refs.ToastPadding.PaddingLeft = UDim.new()
		refs.ToastPadding.PaddingRight = UDim.new()
	end
	placeToastIcon()
end

-- silent = aviso que não é recusa (ex.: dica do guia): não toca o som de "negado". No tutorial nenhum aviso aparece.
function InterfaceController.toast(
	text: string,
	color: Color3?,
	silent: boolean?,
	icon: string?,
	glyph: string?,
	suffix: boolean?
)
	if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
		return
	end
	if not silent and color == nil then
		Feedback.play("Denied", { NoNumber = true })
	end
	toastToken += 1
	local token = toastToken
	for _, tween in toastTweens do
		tween:Cancel()
	end
	table.clear(toastTweens)
	local label = refs.Toast
	local scale = label:FindFirstChildOfClass("UIScale")
	local outline = label:FindFirstChildOfClass("UIStroke")
	local look = UiConfig.Toast
	local reduced = GuiService.ReducedMotionEnabled
	local function play(part: Instance, info: TweenInfo, props: { [string]: any }): Tween
		local tween = TweenService:Create(part, info, props)
		table.insert(toastTweens, tween)
		tween:Play()
		return tween
	end
	label.Position = toastHome
	toastText, toastGlyph, toastSuffix = text, glyph or "", suffix == true
	refs.ToastIcon.ImageTransparency = 0
	if icon then
		refs.ToastIcon.Image = SvgIcons.id(icon)
	else
		refs.ToastIcon.Image = ""
	end
	configureToastArt(refs.ToastIcon.Image ~= "" and refs.ToastIcon.IsLoaded)
	label.TextColor3 = color or Style.rgb(look.Color)
	label.TextTransparency = 0
	if outline then
		outline.Transparency = 0
	end
	if scale then
		scale.Scale = if reduced then currentScale else currentScale * 0.55
	end
	label.Visible = true
	if scale and not reduced then
		play(
			scale,
			TweenInfo.new(look.Enter, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = currentScale }
		)
	end
	-- dica do guia (silent) é frase: fica o tempo de ler
	local hold = if silent then math.max(look.Hold, #text * look.ReadPerChar) else look.Hold
	task.delay(hold, function()
		if token ~= toastToken then
			return
		end
		local info = TweenInfo.new(look.Exit, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local fade = play(label, info, {
			TextTransparency = 1,
			Position = if reduced then toastHome else toastHome - UDim2.fromOffset(0, look.Lift * currentScale),
		})
		play(refs.ToastIcon, info, { ImageTransparency = 1 })
		if scale and not reduced then
			play(scale, info, { Scale = currentScale * 0.7 })
		end
		if outline then
			play(outline, info, { Transparency = 1 })
		end
		fade.Completed:Once(function(state)
			if token == toastToken and state == Enum.PlaybackState.Completed then
				label.Visible = false
			end
		end)
	end)
end

local leaving: { [GuiObject]: Tween? } = {}

-- entra com mola (cancela a saída em curso); a saída encolhe e esconde
local function showNotice(target: GuiObject)
	local old = leaving[target]
	if old then
		old:Cancel()
		leaving[target] = nil
	end
	target.Visible = true
	OfferFx.enter(target, currentScale)
end

local function hideNotice(target: GuiObject, done: (() -> ())?)
	leaving[target] = OfferFx.exit(target, function()
		target.Visible = false
		setScale(target, currentScale)
		if done then
			done()
		end
	end, currentScale)
end

-- Cartão de prêmio (compras).
function InterfaceController.popup(text: string, icon: string)
	popupToken += 1
	local token = popupToken
	refs.PopupText.Text = text
	refs.PopupIcon.Text = icon
	local key = if icon == "\u{1F988}"
		then "Shark"
		elseif icon == "\u{1F42E}" then "Cow"
		elseif icon == "\u{2605}" then "StarFull"
		else "Reward"
	refs.PopupImage.Image = SvgIcons.id(key)
	showNotice(refs.Popup)
	OfferFx.burst(refs.Popup, UDim2.new(0, 66, 0.5, 0))
	-- só o cartão + som e balanço leve (sem brilho no personagem nem número extra: poluía a tela)
	Feedback.play("Reward", { Gui = refs.Popup, Text = "+1 " .. icon })
	task.delay(2.6, function()
		if popupToken == token then
			hideNotice(refs.Popup)
		end
	end)
end

-- Aviso grande no lugar do combo.
function InterfaceController.bigCombo(text: string, color: Color3?)
	comboToken += 1
	local token = comboToken
	refs.Combo.Text = text
	refs.Combo.TextColor3 = color or Style.Colors.Combo
	refs.Combo.Rotation = math.random(-6, 6)
	showNotice(refs.Combo)
	task.delay(1.8, function()
		if comboToken == token then
			hideNotice(refs.Combo, function()
				refs.Combo.TextColor3 = Color3.new(1, 1, 1)
			end)
		end
	end)
end

local function onStateChanged()
	refs.Status.Visible = isRun and runState() == "Loading"
	refs.Status.Text = "Building the city..."
end

function InterfaceController.init()
	refs = Screens.build(localPlayer:WaitForChild("PlayerGui"))
	SvgIcons.loaded(refs.ToastIcon, configureToastArt)
	refs.Toast:GetPropertyChangedSignal("TextBounds"):Connect(placeToastIcon)
	refs.Toast:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeToastIcon)
	for _, obj in refs.Scaled do
		local s = Instance.new("UIScale")
		s.Parent = obj
	end
	updateScale()
	OfferFx.shine(refs.Popup, UDim.new(0, 22))
	refs.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)

	Remotes.event(Remotes.Names.Events.Notice).OnClientEvent:Connect(function(text: string, icon: string?)
		if Options.get().Notices then
			if icon == "StarFull" then
				InterfaceController.toast(text, Style.Colors.Gold, nil, icon, "\u{2605}", true)
			else
				InterfaceController.toast(text, Style.Colors.Gold)
			end
		end
	end)
	Remotes.event(Remotes.Names.Events.RewardGranted).OnClientEvent:Connect(InterfaceController.popup)

	ReplicatedStorage:GetAttributeChangedSignal("MatchState"):Connect(onStateChanged)
	onStateChanged()
end

return InterfaceController
