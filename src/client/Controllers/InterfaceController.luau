--!strict
-- Integração das telas com o jogo: avisos (toast), cartão de prêmio, combo e "Building the city...".
-- A UI antiga do Destroy the City (dinheiro, gemas, UPGRADES, LOBBY, loja de gemas, recompensas, CREATE PARTY)
-- saiu em 04/12; o HUD do tornado fica em City/TornadoClient e PvpClient.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local Place = require(Shared.Place)
local Remotes = require(Shared.Remotes)

local Screens = require(script.Parent.Parent.Ui.Screens)
local Style = require(script.Parent.Parent.Ui.Style)
local Options = require(script.Parent.Parent.Options)
local Feedback = require(script.Parent.Parent.Feedback)

local localPlayer = Players.LocalPlayer

local InterfaceController = {}

local refs: Screens.Refs
local currentScale = 1
local toastToken, comboToken, popupToken = 0, 0, 0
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
	place(refs.Toast, layout.Toast)
	refs.Toast.Size = UDim2.fromOffset((layout.Toast.X1 - layout.Toast.X0) / currentScale, C.Toast.H)
	place(refs.Popup, layout.Popup)
	place(refs.Frenzy, layout.Frenzy)
	place(refs.Celebration, layout.Celebration)
	place(refs.ContinueHolder, layout.Continue)
	refs.ContinueHolder.Size =
		UDim2.fromOffset(layout.Continue.X1 - layout.Continue.X0, layout.Continue.Y1 - layout.Continue.Y0)
	setScale(refs.Celebration, (layout.Celebration.X1 - layout.Celebration.X0) / C.Celebration.W)
end

-- silent = aviso que não é recusa (ex.: dica do guia): não toca o som de "negado"
function InterfaceController.toast(text: string, color: Color3?, silent: boolean?)
	if not silent and color == nil then
		Feedback.play("Denied", { NoNumber = true })
	end
	toastToken += 1
	local token = toastToken
	refs.Toast.Text = text
	refs.Toast.TextColor3 = color or Color3.new(1, 1, 1)
	refs.Toast.Visible = true
	InterfaceController.bump(refs.Toast)
	task.delay(2.2, function()
		if toastToken == token then
			refs.Toast.Visible = false
		end
	end)
end

-- Cartão de prêmio (compras).
function InterfaceController.popup(text: string, icon: string)
	popupToken += 1
	local token = popupToken
	refs.PopupText.Text = text
	refs.PopupIcon.Text = icon
	refs.Popup.Visible = true
	InterfaceController.bump(refs.Popup)
	-- só o cartão + som e balanço leve (sem brilho no personagem nem número extra: poluía a tela)
	Feedback.play("Reward", { Gui = refs.Popup, Text = "+1 " .. icon })
	task.delay(2.6, function()
		if popupToken == token then
			refs.Popup.Visible = false
		end
	end)
end

-- Aviso grande no lugar do combo.
function InterfaceController.bigCombo(text: string, color: Color3?)
	comboToken += 1
	local token = comboToken
	refs.Combo.Text = text
	refs.Combo.TextColor3 = color or Style.Colors.Combo
	refs.Combo.Visible = true
	refs.Combo.Rotation = math.random(-6, 6)
	InterfaceController.bump(refs.Combo)
	task.delay(1.8, function()
		if comboToken == token then
			refs.Combo.Visible = false
			refs.Combo.TextColor3 = Color3.new(1, 1, 1)
		end
	end)
end

local function onStateChanged()
	refs.Status.Visible = isRun and runState() == "Loading"
	refs.Status.Text = "Building the city..."
end

function InterfaceController.init()
	refs = Screens.build(localPlayer:WaitForChild("PlayerGui"))
	for _, obj in refs.Scaled do
		local s = Instance.new("UIScale")
		s.Parent = obj
	end
	updateScale()
	refs.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)

	Remotes.event(Remotes.Names.Events.Notice).OnClientEvent:Connect(function(text: string)
		if Options.get().Notices then
			InterfaceController.toast(text, Style.Colors.Gold)
		end
	end)
	Remotes.event(Remotes.Names.Events.RewardGranted).OnClientEvent:Connect(InterfaceController.popup)

	ReplicatedStorage:GetAttributeChangedSignal("MatchState"):Connect(onStateChanged)
	onStateChanged()
end

return InterfaceController
