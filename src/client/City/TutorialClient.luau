--!strict
-- Tutorial do core loop (DESTROY -> FILL -> EVOLVE) e dica de "parado". Só desenha: o servidor decide XP e nível e
-- grava a flag (atributo "TutorialDone", só sobe). Passos e contas em Logic/Tutorial; textos e números em TutorialConfig.
-- No tutorial as UIs avançadas (OBJECTS, SHOP, INDEX, SETTINGS, SKIP) somem e voltam uma a uma depois do 1º EVOLVE.
-- Atributo LOCAL "TutorialActive" no LocalPlayer (não replica): outras UIs (ex.: REWARDS) não abrem enquanto true.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tutorial = require(Shared.Logic.Tutorial)
local Tornado = require(Shared.Logic.Tornado)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)

local CityClient = require(script.Parent.CityClient)
local OrbClient = require(script.Parent.OrbClient)

local TutorialClient = {}

local C = TutorialConfig
local cfg = TornadoConfig :: Tornado.Config
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local TICK = 0.1 -- segundos entre atualizações da lógica (o desenho anda todo frame)

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
local GOLD = rgb(C.Banner.Color)
local MARK = rgb(C.Marker.Color)

local function label(parent: Instance, text: string): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = MARK
	l.FontFace = FONT
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = l
	l.Parent = parent
	return l
end

local function screenGui(playerGui: Instance, name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ScreenInsets = insets
	gui.Parent = playerGui
	return gui
end

-- Mostra/esconde um item de C.Reveal (ScreenGui inteira ou um filho achado por nome). Só escreve se mudou.
local function setShown(playerGui: Instance, item: any, shown: boolean)
	local gui = playerGui:FindFirstChild(item.Gui)
	if gui == nil then
		return
	end
	if item.Child then
		local child = gui:FindFirstChild(item.Child, true)
		if child and child:IsA("GuiObject") and child.Visible ~= shown then
			child.Visible = shown
		end
	elseif gui:IsA("ScreenGui") and gui.Enabled ~= shown then
		gui.Enabled = shown
	end
end

-- Alguma janela (SHOP, INDEX, SETTINGS, OBJECTS, REWARDS...) aberta? Todas vivem na ScreenGui "Menus".
local function menuOpen(playerGui: Instance): boolean
	local menus = playerGui:FindFirstChild("Menus")
	if menus then
		for _, child in menus:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				return true
			end
		end
	end
	return false
end

local function run(player: Player, playerGui: Instance)
	-- espera o save carregar (o servidor publica TornadoLevel junto com TutorialDone)
	while player:GetAttribute("TornadoLevel") == nil do
		task.wait(0.25)
	end
	local function progress(): (number, number, number)
		return (player:GetAttribute("TornadoLevel") :: number?) or 1,
			(player:GetAttribute("TornadoXp") :: number?) or 0,
			(player:GetAttribute("Rebirths") :: number?) or 0
	end
	local level0, _, rebirths0 = progress()
	local doneFlag = player:GetAttribute("TutorialDone") :: boolean?
	local done = if doneFlag == nil then level0 > 1 or rebirths0 > 0 else doneFlag

	local evolved, evolvedAt = false, 0
	local destroyed = false
	local still = 0
	local hinting = false
	local lastLevel, lastXp = level0, 0

	-- ===== banner (um objetivo por vez, grande, longe do analógico e do pulo)
	local bannerGui = screenGui(playerGui, "TutorialBanner", 6, Enum.ScreenInsets.CoreUISafeInsets)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.BackgroundColor3 = Color3.fromRGB(20, 22, 40)
	banner.BackgroundTransparency = 0.25
	banner.Visible = false
	banner.Parent = bannerGui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = banner
	local pop = Instance.new("UIScale")
	pop.Parent = banner
	local bannerText = Instance.new("TextLabel")
	bannerText.BackgroundTransparency = 1
	bannerText.Size = UDim2.fromScale(1, 1)
	bannerText.TextColor3 = GOLD
	bannerText.FontFace = FONT
	bannerText.Parent = banner
	local bannerStroke = Instance.new("UIStroke")
	bannerStroke.Thickness = 3
	bannerStroke.Parent = bannerText
	local shownText = ""

	local function topY(): number
		local hud = playerGui:FindFirstChild("TornadoHud")
		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local bar = hud and hud:FindFirstChild("XpBar") :: GuiObject?
		if bar == nil then
			return bannerGui.AbsoluteSize.Y * 0.3
		end
		local bottom = bar.AbsolutePosition.Y + bar.AbsoluteSize.Y
		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local evolveButton = bar:FindFirstChild("Evolve") :: GuiObject?
		if evolveButton and evolveButton.Visible then
			bottom = math.max(bottom, evolveButton.AbsolutePosition.Y + evolveButton.AbsoluteSize.Y)
		end
		return bottom - bannerGui.AbsolutePosition.Y + C.Banner.Gap
	end

	local function showBanner(text: string)
		if text == "" then
			banner.Visible = false
			shownText = ""
			return
		end
		local b = C.Banner
		local view = bannerGui.AbsoluteSize
		local cx, y, k = Tutorial.place(view.X, view.Y, topY(), b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad)
		if cx == nil then
			banner.Visible = false -- tela pequena demais: melhor sem banner que em cima do analógico
			return
		end
		banner.Position = UDim2.fromOffset(cx :: number, y)
		banner.Size = UDim2.fromOffset(b.W * k, b.H * k)
		bannerText.TextSize = math.floor(b.TextSize * k)
		banner.Visible = true
		if text ~= shownText then
			shownText = text
			bannerText.Text = text
			pop.Scale = 0.7
			TweenService:Create(pop, TweenInfo.new(b.Fade * 1.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end

	-- ===== pulso no EVOLVE: anel que cresce e some, dentro do botão (não mexe no UIScale do próprio botão)
	local ring: Frame? = nil
	local ringTween: Tween? = nil
	local function setPulse(on: boolean)
		local hud = playerGui:FindFirstChild("TornadoHud")
		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local button = hud and hud:FindFirstChild("Evolve", true) :: GuiObject?
		if on and button and ring == nil then
			local r = Instance.new("Frame")
			r.Name = "TutorialPulse"
			r.BackgroundTransparency = 1
			r.AnchorPoint = Vector2.new(0.5, 0.5)
			r.Position = UDim2.fromScale(0.5, 0.5)
			r.Size = UDim2.fromScale(1, 1)
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0.5, 0)
			rc.Parent = r
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 5
			stroke.Color = GOLD
			stroke.Parent = r
			local s = Instance.new("UIScale")
			s.Parent = r
			r.Parent = button
			local info = TweenInfo.new(C.Pulse.Seconds * 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1)
			local grow = TweenService:Create(s, info, { Scale = C.Pulse.Scale })
			grow:Play()
			TweenService:Create(stroke, info, { Transparency = 1 }):Play()
			ring, ringTween = r, grow
		elseif not on and ring then
			local old, tween = ring, ringTween
			if tween then
				tween:Cancel()
			end
			old:Destroy()
			ring, ringTween = nil, nil
		end
	end

	-- ===== dica: seta no mundo + disco (construção) ou contorno (orb) + seta presa na borda da tela
	local m = C.Marker
	local folder = Instance.new("Folder")
	folder.Name = "TutorialMarker"
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Parent = folder
	local board = Instance.new("BillboardGui")
	board.AlwaysOnTop = true
	board.Size = UDim2.fromOffset(m.ArrowSize, m.ArrowSize)
	board.Parent = anchor
	label(board, "▼")
	local disc = Instance.new("Part")
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.CastShadow = true, false, false, false, false
	disc.Material = Enum.Material.Neon
	disc.Color = MARK
	disc.Size = Vector3.new(0.3, m.Disc, m.Disc)
	local outline = Instance.new("Highlight")
	outline.FillColor = MARK
	outline.OutlineColor = MARK
	outline.FillTransparency = 0.5
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

	local edgeGui = screenGui(playerGui, "TutorialEdge", 6, Enum.ScreenInsets.None)
	local edge = Instance.new("Frame")
	edge.BackgroundTransparency = 1
	edge.AnchorPoint = Vector2.new(0.5, 0.5)
	edge.Size = UDim2.fromOffset(m.Edge, m.Edge)
	edge.Visible = false
	edge.Parent = edgeGui
	label(edge, "▲")

	local target: Vector3? = nil
	local targetKind: "orb" | "building" | "none" = "none"
	local nextSearch = 0

	local function clearHint()
		hinting = false
		target = nil
		folder.Parent = nil
		disc.Parent = nil
		outline.Parent = nil
		edge.Visible = false
	end

	local function search(x: number, z: number, level: number)
		local orbPos, orbCore = OrbClient.nearest(x, z)
		local bPos = CityClient.nearestTarget(x, z, level)
		local function dist(p: Vector3?): number?
			return p and math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)
		end
		targetKind = Tutorial.hintKind(dist(orbPos), dist(bPos), C.OrbPreferRatio)
		target = if targetKind == "orb" then orbPos elseif targetKind == "building" then bPos else nil
		if targetKind == "orb" and orbCore then
			outline.Adornee = orbCore
			outline.Parent = folder
			disc.Parent = nil
		elseif targetKind == "building" and bPos then
			disc.CFrame = CFrame.new(bPos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			disc.Parent = folder
			outline.Parent = nil
		end
		folder.Parent = if target then Workspace else nil
	end

	-- ===== eventos: destruir perto e ganhar XP contam como "andou" (some a dica)
	CityClient.onDestroyed(function(_, position)
		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - position).Magnitude < C.DestroyRadius then
			destroyed = true
			still = 0
			clearHint()
		end
	end)

	local lastPos: Vector3? = nil
	local accum, sampleAccum = 0, 0
	local stage: Tutorial.Stage = "off"

	RunService.RenderStepped:Connect(function(dt)
		accum += dt
		local t = os.clock()
		-- desenho todo frame: seta subindo/descendo e seta de borda
		if target then
			local bob = math.sin(t * m.BobSpeed) * m.Bob
			local h = if targetKind == "orb" then m.Height * 0.4 else m.Height
			anchor.CFrame = CFrame.new((target :: Vector3) + Vector3.new(0, h + bob, 0))
			local camera = Workspace.CurrentCamera
			if camera then
				local p, onScreen = camera:WorldToViewportPoint((target :: Vector3) + Vector3.new(0, h, 0))
				local view = camera.ViewportSize
				if onScreen then
					edge.Visible = false
				else
					local sx, sy = p.X, p.Y
					if p.Z < 0 then -- atrás da câmera: espelha para apontar para o lado certo
						sx, sy = view.X - sx, view.Y + math.abs(view.Y - sy)
					end
					local x, y, angle = Tutorial.edgeArrow(view.X, view.Y, sx, sy, m.EdgeMargin, view.Y * m.EdgeBottom)
					edge.Position = UDim2.fromOffset(x, y)
					edge.Rotation = angle
					edge.Visible = true
				end
			end
		end
		if accum < TICK then
			return
		end
		local step = accum
		accum = 0

		local level, xp, rebirths = progress()
		if level > lastLevel and not done and not evolved then
			evolved, evolvedAt = true, t
		end
		if level ~= lastLevel or xp > lastXp then
			still = 0
			clearHint()
		end
		lastLevel, lastXp = level, xp

		-- fwjelaa-ignore: findfirstchild-chain (guardado pelo `and`)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local playing = root ~= nil and player:GetAttribute("InMatch") == true and CityClient.isReady()
		local canEvolve = Tornado.canEvolve(cfg, level, xp, rebirths)
		stage = Tutorial.stage({
			Done = done,
			Evolved = evolved,
			RecapElapsed = t - evolvedAt,
			Destroyed = destroyed,
			CanEvolve = canEvolve,
			Level = level,
			Xp = xp,
		}, C.RecapSeconds)
		player:SetAttribute("TutorialActive", not done and stage ~= "off")

		-- UIs avançadas: escondidas até o 1º EVOLVE; depois do resumo voltam uma a uma
		local revealing = false
		if not done then
			local since = if evolved then t - evolvedAt - C.RecapSeconds else -1
			local open = {}
			for _, key in Tutorial.unlocked(C.Reveal, since) do
				open[key] = true
			end
			for _, item in C.Reveal do
				setShown(playerGui, item, open[item.Key] == true)
			end
			local last = C.Reveal[#C.Reveal]
			revealing = since >= 0 and since <= last.At + 1.5
			if since > last.At + 1.5 then
				done = true -- tudo de volta: daqui em diante não esconde mais nada
			end
		end

		setPulse(canEvolve and level <= C.HintMaxLevel and playing)

		-- parado? (amostra a cada Marker.Search segundos)
		sampleAccum += step
		if root and sampleAccum >= m.Search then
			local pos = (root :: BasePart).Position
			if lastPos and Tutorial.moved(pos.X - lastPos.X, pos.Z - lastPos.Z, C.MoveMin) then
				still = 0
			else
				still += sampleAccum
			end
			lastPos = pos
			sampleAccum = 0
			local busy = menuOpen(playerGui)
			if playing and Tutorial.shouldHint(still, C.StillSeconds, level, C.HintMaxLevel, busy, stage) then
				hinting = true
			end
			if hinting and (busy or level > C.HintMaxLevel or not (stage == "off" or stage == "fill")) then
				clearHint()
			end
			if hinting and t >= nextSearch then
				nextSearch = t + m.Search
				search(pos.X, pos.Z, level)
			end
		end

		-- banner: um objetivo por vez
		local text = ""
		if playing then
			if hinting and targetKind == "orb" then
				text = C.Text.HintOrb
			elseif hinting and targetKind == "building" then
				text = C.Text.HintBuilding
			elseif stage == "destroy" then
				text = C.Text.Destroy
			elseif stage == "fill" then
				text = C.Text.Fill
			elseif stage == "evolve" then
				text = C.Text.Evolve
			elseif stage == "recap" then
				text = C.Text.Recap
			elseif revealing then
				text = C.Text.Unlocked
			end
		end
		showBanner(text)
	end)
end

function TutorialClient.init()
	local player = Players.LocalPlayer
	task.spawn(run, player, player:WaitForChild("PlayerGui"))
end

return TutorialClient
