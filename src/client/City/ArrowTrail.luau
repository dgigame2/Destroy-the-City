--!strict
-- Fila de setas (chevrons) no chão que andam do tornado até o alvo: tutorial, local de farm e Storm Orb.
-- new(nome, cor) devolve draw(goal, stop): chamar todo frame; goal nil esconde; stop = studs antes do alvo onde a fila acaba.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuidePath = require(Shared.Logic.GuidePath)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local G = require(Shared.Config.TutorialConfig).Guide

local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)

local ArrowTrail = {}

local TOP = CFrame.Angles(0, -math.pi / 2, 0) -- na face Top, o "para cima" da imagem é o -X da peça

type Arrow = { Part: Part, Art: ImageLabel, Glyph: TextLabel }

function ArrowTrail.new(name: string, color: Color3): (Vector3?, number?) -> ()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = Workspace
	local arrows: { Arrow } = {}

	local function arrow(): Arrow
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.AlwaysOnTop = true
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(256, 256)
		gui.Parent = part
		local glyph = Instance.new("TextLabel")
		glyph.BackgroundTransparency = 1
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.Text = "▲"
		glyph.TextScaled = true
		glyph.TextColor3 = color
		glyph.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		local root = SvgIcons.arrow(gui, glyph, 0, nil, "GuideChevron")
		return { Part = part, Art = root:FindFirstChildOfClass("ImageLabel") :: ImageLabel, Glyph = glyph }
	end

	return function(goal: Vector3?, stop: number?)
		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local list: { GuidePath.Arrow } = {}
		local from, reach, spacing, scale = Vector3.zero, 0, G.Spacing, 1
		if goal and root and not GuiService.MenuIsOpen then
			local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
			local radius = Tornado.radius(TornadoConfig :: Tornado.Config, level)
			scale = math.max(1, radius / G.ScaleRadius) -- tornado grande: setas maiores e mais espaçadas
			spacing *= scale
			local flat = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
			local lead = radius * G.Lead
			local length = flat.Magnitude - lead - (stop or 0)
			if length > 0 then
				from = root.Position + flat.Unit * lead
				local to = from + flat.Unit * length
				reach = math.min(length, G.MaxArrows * spacing)
				local phase = if GuiService.ReducedMotionEnabled then spacing / 2 else os.clock() * G.Speed * scale
				list = GuidePath.arrows({ { from.X, from.Z }, { to.X, to.Z } }, spacing, phase, G.MaxArrows)
			end
		end
		for i = #arrows + 1, #list do
			arrows[i] = arrow()
		end
		for i, item in arrows do
			local a = list[i]
			item.Part.Parent = if a then folder else nil
			if a then
				local at = Vector3.new(a.X, from.Y - G.Drop, a.Z)
				item.Part.Size = Vector3.new(G.Size * scale, 0.2, G.Size * scale)
				item.Part.CFrame = CFrame.lookAt(at, at + Vector3.new(a.DirX, 0, a.DirZ)) * TOP
				-- nasce e some aos poucos nas duas pontas da fila
				local walked = math.sqrt((a.X - from.X) ^ 2 + (a.Z - from.Z) ^ 2)
				local alpha = 1 - math.clamp(math.min(walked, reach - walked) / (spacing / 2), 0, 1)
				item.Art.ImageTransparency = alpha
				item.Glyph.TextTransparency = alpha
			end
		end
	end
end

return ArrowTrail
