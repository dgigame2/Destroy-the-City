--!strict
-- AUTO SKILL: botão igual ao SPRINT, em cima dele (PC e celular).
-- É o prêmio do grupo (GroupBoost): fora dele mostra FREE e o clique abre o pop-up do grupo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)

local Options = require(script.Parent.Parent.Options)
local Ui = script.Parent.Parent.Ui
local GroupMenu = require(Ui.GroupMenu)
local Hud = require(Ui.HudStyle)
local Menu = require(Ui.Menu)
local SprintButton = require(script.Parent.SprintButton)
local Style = require(Ui.Style)

local C = UiConfig.AutoSkill
local localPlayer = Players.LocalPlayer

local AutoSkillSwitch = {}

local function click()
	if localPlayer:GetAttribute("GroupMember") then
		Options.set("AutoSkill", not Options.get().AutoSkill)
	else
		GroupMenu.open()
	end
end

-- draw(membro, ligado) agora e a cada mudança; some no tutorial.
local function follow(root: GuiObject, draw: (member: boolean, on: boolean) -> ())
	local function sync()
		local member = localPlayer:GetAttribute("GroupMember") == true
		root.Visible = localPlayer:GetAttribute("TutorialDone") == true
			and localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= true
		draw(member, member and Options.get().AutoSkill)
	end
	Options.onChanged(sync)
	for _, name in { "GroupMember", "TutorialDone", RewardsConfig.TutorialFlag } do
		localPlayer:GetAttributeChangedSignal(name):Connect(sync)
	end
	sync()
end

-- Igual ao SPRINT e em cima dele, na mesma tela (some junto com ele).
function AutoSkillSwitch.init()
	local touch = UserInputService.TouchEnabled
	local gui = localPlayer:WaitForChild("PlayerGui"):WaitForChild("SprintHud")
	local sprint = gui:WaitForChild("Sprint") :: Frame
	local face = SprintButton.face(gui, "AutoSkill", UiConfig.HudArt.SkillIcon, "AUTO\nSKILL")
	local root, title = face.Root, face.Title
	Style.capText(title, if touch then C.TouchText else C.TextSize, 9)
	local free = Hud.block(root, "Free", "green", 0, 0, C.FreeW, C.FreeH, -1, 6)
	free.AnchorPoint = Vector2.new(1, 0.5)
	free.Position = if touch then UDim2.fromScale(1, 0) else UDim2.new(1, -7, 0.5, -2) -- celular: selo no canto
	Menu.label(free, C.FreeW / 2, C.FreeH / 2 - 2, "FREE", 13).ZIndex = 8
	local function place()
		local w = sprint.Size.X.Offset
		root.Size = UDim2.fromOffset(w, root.Size.Y.Offset)
		title.Size = UDim2.fromOffset(w - title.Position.X.Offset - (if touch then 6 else C.FreeW + 10), C.TextH)
		local up = if sprint.Visible then sprint.Size.Y.Offset + (if touch then C.TouchGap else C.Gap) else 0
		root.Position = sprint.Position - UDim2.fromOffset(0, up)
	end
	for _, property in { "Position", "Size", "Visible" } do
		sprint:GetPropertyChangedSignal(property):Connect(place)
	end
	place()
	face.Click.Activated:Connect(click)
	follow(root, function(member, on)
		face.Set(on)
		face.Track.Visible, free.Visible = member and not touch, not member -- celular: ligado pela cor, como o SPRINT
	end)
end

return AutoSkillSwitch
