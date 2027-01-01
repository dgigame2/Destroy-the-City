--!strict
-- Já tem um objeto de skill equipado e pediu outro: avisa que só cabe um e pergunta, por cima da janela OBJECTS.
-- SWAP troca; KEEP (ou fechar a janela) deixa como está.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WindConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.WindConfig)
local OfferFx = require(script.Parent.OfferFx)
local Style = require(script.Parent.Style)

local SkillSwap = {}

local current: Frame? = nil

function SkillSwap.close()
	if current then
		current:Destroy()
		current = nil
	end
end

function SkillSwap.ask(window: GuiObject, old: WindConfig.Object, new: WindConfig.Object, onSwap: () -> ())
	SkillSwap.close()
	local z = 50
	local root = Instance.new("Frame")
	root.Name = "SkillSwap"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(8, 16, 40)
	root.BackgroundTransparency = 0
	root.Active = true -- segura o clique: nada da janela embaixo responde
	root.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 26)
	corner.Parent = root
	root.Parent = window
	current = root

	-- centro e tamanho em fração da janela
	local function place(object: GuiObject, x: number, y: number, w: number, h: number)
		object.AnchorPoint = Vector2.new(0.5, 0.5)
		object.Position = UDim2.fromScale(x, y)
		object.Size = UDim2.fromScale(w, h)
		object.ZIndex = z + 1
		object.Parent = root
	end
	local function words(text: string, x: number, y: number, w: number, h: number, max: number, color: Color3?)
		local label = Style.heavy("Text", text, max)
		label.TextColor3 = color or Color3.new(1, 1, 1)
		label.TextWrapped = true
		label.TextScaled = true
		Style.capText(label, max, 12)
		place(label, x, y, w, h)
	end
	local c = WindConfig.BuffColor.Skill
	local purple = Color3.fromRGB(c[1], c[2], c[3])

	words("YOU CAN'T EQUIP 2 SKILL OBJECTS!", 0.5, 0.13, 0.9, 0.13, 42, Color3.fromRGB(255, 210, 60))
	for _, side in { { X = 0.3, Top = "EQUIPPED", Object = old }, { X = 0.7, Top = "NEW", Object = new } } do
		words(side.Top, side.X, 0.265, 0.3, 0.07, 24, purple)
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Image = side.Object.Icon
		icon.ScaleType = Enum.ScaleType.Fit
		place(icon, side.X, 0.45, 0.28, 0.28)
		words(string.upper(side.Object.Name), side.X, 0.645, 0.36, 0.09, 28)
	end
	words("OR", 0.5, 0.45, 0.1, 0.09, 30)
	local function choice(name: string, art: string, x: number, run: (() -> ())?)
		local button, label = Style.artButton(name, art, string.upper(name), UDim2.new(), 34)
		place(button, x, 0.84, 0.32, 0.15)
		label.ZIndex = z + 2
		label.TextScaled = true
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.47)
		label.Size = UDim2.fromScale(0.8, 0.56)
		button.Activated:Connect(function()
			SkillSwap.close()
			if run then
				run()
			end
		end)
	end
	choice("Keep", WindConfig.Art.Other, 0.3)
	choice("Swap", WindConfig.Art.Equip, 0.7, onSwap)
	OfferFx.enter(root, 1, 0.9)
end

return SkillSwap
