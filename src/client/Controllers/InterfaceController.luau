--!strict
-- Integração das telas com o jogo: avisos (toast), cartão de prêmio, combo e "Building the city...".
-- O HUD do tornado fica em City/TornadoClient e PvpClient.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local OfferFxConfig = require(Shared.Config.OfferFxConfig)
local WindConfig = require(Shared.Config.WindConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local Place = require(Shared.Place)
local Remotes = require(Shared.Remotes)

local OfferFx = require(script.Parent.Parent.Ui.OfferFx)
local Screens = require(script.Parent.Parent.Ui.Screens)
local Style = require(script.Parent.Parent.Ui.Style)
local Options = require(script.Parent.Parent.Options)
local Feedback = require(script.Parent.Parent.Feedback)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local BigNotice = require(script.Parent.Parent.City.BigNotice)
local PurchaseFx = require(script.Parent.Parent.Ui.PurchaseFx)
local NoticeQueue = require(script.Parent.Parent.Ui.NoticeQueue)

local localPlayer = Players.LocalPlayer

local InterfaceController = {}

local refs: Screens.Refs
local currentScale = 1
local toastHome = UDim2.fromScale(0.5, UiConfig.Toast.CenterY)
local toastTweens: { Tween } = {}
local toastText, toastGlyph, toastSuffix = "", "", false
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
	toastHome = UDim2.fromOffset(
		(layout.Toast.X0 + layout.Toast.X1) / 2,
		(layout.Toast.Y0 + layout.Toast.Y1) / 2 + C.Toast.IconSize / 2 * currentScale -- desenho + texto centrados juntos
	)
	refs.Toast.Position = toastHome
	refs.Toast.Size = UDim2.fromOffset((layout.Toast.X1 - layout.Toast.X0) / currentScale, C.Toast.H)
	place(refs.Popup, layout.Popup)
end

-- Desenho grande em cima do texto (26/12).
local function placeToastIcon()
	local size = UiConfig.Toast.IconSize
	refs.ToastIcon.AnchorPoint = Vector2.new(0.5, 1)
	refs.ToastIcon.Position = UDim2.new(0.5, 0, 0, UiConfig.Toast.IconGap)
	refs.ToastIcon.Size = UDim2.fromOffset(size, size)
end

local function configureToastArt(ready: boolean)
	refs.ToastIcon.Visible = refs.ToastIcon.Image ~= "" -- escondida a imagem nunca carrega
	if ready or toastGlyph == "" then
		refs.Toast.Text = toastText
	else
		refs.Toast.Text = if toastSuffix then toastText .. toastGlyph else toastGlyph .. " " .. toastText
	end
end

-- silent = aviso que não é recusa (ex.: dica do guia): não toca o som de "negado". No tutorial nenhum aviso aparece.
local function renderToast(
	text: string,
	color: Color3?,
	silent: boolean?,
	icon: string?,
	glyph: string?,
	suffix: boolean?,
	seconds: number?
)
	if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
		return
	end
	if not silent and color == nil then
		Feedback.play("Denied", { NoNumber = true })
	end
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
	-- recusa no celular: menor e abaixo do tornado, para não cobrir o nome
	local small = not silent and color == nil and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local size = currentScale * (if small then 0.65 else 1)
	local home = if small then UDim2.new(toastHome.X, UDim.new(0.66, 0)) else toastHome
	label.Position = home
	toastText, toastGlyph, toastSuffix = text, glyph or "", suffix == true
	refs.ToastIcon.ImageTransparency = 0
	local denied = not silent and color == nil
	if icon then
		refs.ToastIcon.Image = if string.find(icon, "rbxassetid", 1, true) then icon else SvgIcons.id(icon)
	else
		refs.ToastIcon.Image = if denied then UiConfig.Icons.LockClosed else UiConfig.Icons.Star
	end
	configureToastArt(refs.ToastIcon.Image ~= "" and refs.ToastIcon.IsLoaded)
	label.TextColor3 = color or Style.rgb(if denied then look.Warn.Color else look.Color)
	label.TextTransparency = 0
	if outline then
		outline.Transparency = 0
	end
	if scale then
		scale.Scale = if reduced then size else size * 0.55
	end
	label.Visible = true
	if scale and not reduced then
		play(scale, TweenInfo.new(look.Enter, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = size })
	end
	-- dica do guia (silent) é frase: fica o tempo de ler
	local hold = seconds or if silent then math.max(look.Hold, #text * look.ReadPerChar) else look.Hold
	task.wait(hold)
	local info = TweenInfo.new(look.Exit, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	play(label, info, {
		TextTransparency = 1,
		Position = if reduced then home else home - UDim2.fromOffset(0, look.Lift * size),
	})
	play(refs.ToastIcon, info, { ImageTransparency = 1 })
	if scale and not reduced then
		play(scale, info, { Scale = size * 0.7 })
	end
	if outline then
		play(outline, info, { Transparency = 1 })
	end
	task.wait(look.Exit)
end

function InterfaceController.toast(
	text: string,
	color: Color3?,
	silent: boolean?,
	icon: string?,
	glyph: string?,
	suffix: boolean?,
	seconds: number? -- tempo na tela (nil = pelo tamanho do texto)
)
	if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
		return
	end
	NoticeQueue.push(function()
		renderToast(text, color, silent, icon, glyph, suffix, seconds)
	end, function()
		refs.Toast.Visible = false
		for _, tween in toastTweens do
			tween:Cancel()
		end
		table.clear(toastTweens)
	end, "toast:" .. text)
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

local function hideNotice(target: GuiObject)
	-- A limpeza acontece no próprio job, não num callback que pode atrasar e esconder a próxima mensagem.
	leaving[target] = OfferFx.exit(target, function() end, currentScale)
end

-- Final também usa prazo fixo, mesmo que o tween seja cancelado ao esconder a janela.
local function finishNotice(target: GuiObject)
	target.Visible = false
	local old = leaving[target]
	if old then
		old:Cancel()
		leaving[target] = nil
	end
	setScale(target, currentScale)
end

-- Cartão de prêmio (compras).
function InterfaceController.popup(text: string, icon: string)
	NoticeQueue.push(function()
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
		Feedback.play("Reward", { Gui = refs.Popup, NoNumber = true })
		task.wait(2.6)
		hideNotice(refs.Popup)
		task.wait(OfferFxConfig.Exit)
	end, function()
		finishNotice(refs.Popup)
	end)
end

-- Aviso grande no lugar do combo.
function InterfaceController.bigCombo(text: string, color: Color3?)
	NoticeQueue.push(function()
		refs.Combo.Text = text
		refs.Combo.TextColor3 = color or Style.Colors.Combo
		refs.Combo.Rotation = math.random(-6, 6)
		showNotice(refs.Combo)
		task.wait(1.8)
		hideNotice(refs.Combo)
		task.wait(OfferFxConfig.Exit)
	end, function()
		finishNotice(refs.Combo)
		refs.Combo.TextColor3 = Color3.new(1, 1, 1)
	end, "combo:" .. text)
end

local function onStateChanged()
	refs.Status.Visible = isRun and runState() == "Loading"
	refs.Status.Text = "Building the city..."
end

function InterfaceController.init()
	refs = Screens.build(localPlayer:WaitForChild("PlayerGui"))
	SvgIcons.loaded(refs.ToastIcon, configureToastArt)
	placeToastIcon()
	task.spawn(function() -- desenhos dos avisos e do tutorial prontos antes do primeiro aviso
		local ids = { MonetizationConfig.Icons.Blast, UiConfig.HudArt.SkillIcon }
		for _, id in UiConfig.Icons do
			table.insert(ids, id)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, ids)
	end)
	for _, obj in refs.Scaled do
		local s = Instance.new("UIScale")
		s.Parent = obj
	end
	updateScale()
	OfferFx.shine(refs.Popup, UDim.new(0, 22))
	refs.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)

	Remotes.event(Remotes.Names.Events.Notice).OnClientEvent:Connect(function(text: string, icon: string?)
		if Options.get().Notices then
			-- evento ADMIN comprado: cartão grande, que espera a loja fechar (o toast passava atrás da janela)
			local who, what = string.match(text, "^(.-) BOUGHT (.+) FOR EVERYONE!$")
			if who then
				for _, event in MonetizationConfig.Admin do
					if string.upper(event.Name) == string.upper(what) then
						BigNotice.show(
							event.Icon,
							`{who} BOUGHT`,
							`{string.upper(what)} FOR EVERYONE`,
							{ 255, 216, 0 },
							5
						)
						return
					end
				end
			end
			-- objeto novo: cartão grande com a imagem dele
			local found = string.match(text, "^NEW OBJECT: (.+)!$")
			if found then
				for _, object in WindConfig.Objects do
					if string.upper(object.Name) == found then
						local look = OrbConfig.Notice
						local sub = if object.Skill then `{found}: {object.Skill}` else found
						BigNotice.show(object.Icon, "NEW OBJECT!", sub, look.ObjectColor, look.ObjectSeconds)
						return
					end
				end
			end
			if string.sub(text, 1, 16) == "You can't attack" then
				local warn = UiConfig.Toast.Warn
				InterfaceController.toast(
					text,
					Style.rgb(warn.Color),
					nil,
					UiConfig.Icons.LockClosed,
					nil,
					nil,
					warn.Seconds
				)
				return
			end
			if icon == "StarFull" then
				InterfaceController.toast(text, Style.Colors.Gold, nil, icon, "\u{2605}", true)
			else
				InterfaceController.toast(text, Style.Colors.Gold)
			end
		end
	end)
	-- compra/prêmio: cartão grande "YOU BOUGHT X" que espera a loja fechar (sem o cartão com presentinho)
	Remotes.event(Remotes.Names.Events.RewardGranted).OnClientEvent
		:Connect(function(text: string, _, bought: boolean?, key: string?, how: string?)
			if PurchaseFx.show(key, text, how) then
				return
			end
			for _, event in MonetizationConfig.Admin do
				if text == "+ " .. event.Name then
					return -- o servidor já anuncia para todos: "X BOUGHT Y FOR EVERYONE!"
				end
			end
			local name = string.upper((string.gsub((string.gsub(text, "^%+ ", "")), "^You got ", "")))
			local icon = SvgIcons.id("StarFull")
			for _, pass in MonetizationConfig.Passes do
				if string.upper(pass.Name) == name then
					icon = (MonetizationConfig.Icons :: any)[pass.Key] or icon
				end
			end
			if string.find(name, "XP", 1, true) then
				icon = UiConfig.BuffHud.Icons.Xp
			end
			BigNotice.show(icon, if bought then "YOU BOUGHT" else "YOU GOT", name, { 255, 216, 0 }, 5)
		end)

	ReplicatedStorage:GetAttributeChangedSignal("MatchState"):Connect(onStateChanged)
	onStateChanged()
end

return InterfaceController
