--!strict
-- Janela INDEX: TORNADOES (caminho das formas e rebirths, com o que cada uma dá), SKINS, TITLES e OBJECTS.
-- Visual limpo como a prévia dos bundles: desenhos sem caixa, setas brancas e só o escolhido com um fundo claro.
-- Todos os números saem das configs do jogo (mudou o balanceamento, o Index muda junto).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local WindConfig = require(Shared.Config.WindConfig)
local UiConfig = require(Shared.Config.UiConfig)
local IndexConfig = require(Shared.Config.IndexConfig)
local OnboardingConfig = require(Shared.Config.OnboardingConfig)
local IndexLayout = require(Shared.Logic.IndexLayout)
local Tornado = require(Shared.Logic.Tornado)
local Skills = require(Shared.Logic.Skills)
local Wind = require(Shared.Logic.Wind)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)

local AttributeJson = require(script.Parent.AttributeJson)
local Menu = require(script.Parent.Menu)
local NativeText = require(script.Parent.NativeText)
local ObjectGrid = require(script.Parent.ObjectGrid)
local OfferStage = require(script.Parent.OfferStage)
local SkinsMenu = require(script.Parent.SkinsMenu)
local TitlesMenu = require(script.Parent.TitlesMenu)
local Style = require(script.Parent.Style)
local WindowFx = require(script.Parent.WindowFx)

local icons = MonetizationConfig.Icons
local tcfg = TornadoConfig :: Tornado.Config
local PW, PH = IndexConfig.Width, IndexConfig.Height
local localPlayer = Players.LocalPlayer
local YELLOW = Color3.fromHex("#FFD36E")
local GREEN = Color3.fromHex("#7CF25A") -- a forma de agora
local WHITE = Color3.new(1, 1, 1)

local IndexMenu = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Aba sem rolagem: desliga a rolagem do painel e devolve um Frame no mesmo lugar, que aparece junto com ele.
local function fixedPane(tab: ScrollingFrame, name: string): Frame
	tab.ScrollingEnabled = false
	tab.ScrollBarThickness = 0
	tab.CanvasSize = UDim2.new()
	tab.Active = false
	local fixed = Instance.new("Frame")
	fixed.Name = name
	fixed.BackgroundTransparency = 1
	fixed.ClipsDescendants = true
	fixed.ZIndex = tab.ZIndex
	fixed.Parent = tab.Parent
	local function sync()
		fixed.AnchorPoint = tab.AnchorPoint
		fixed.Position = tab.Position
		fixed.Size = tab.Size
		fixed.Visible = tab.Visible
	end
	for _, key in { "AnchorPoint", "Position", "Size", "Visible" } do
		tab:GetPropertyChangedSignal(key):Connect(sync)
	end
	sync()
	return fixed
end

-- TORNADOES: as formas em fileira, sem caixa, com o rebirth que cada uma pede embaixo; no fim, o que a escolhida dá.
local function tornadoes(pane: Frame)
	local T = IndexConfig.Path
	local tiers = {}
	for i, form in TornadoConfig.Forms do
		tiers[i] = Tornado.rebirthsFor(tcfg, form.From)
	end
	local opens = IndexLayout.opens(tiers)
	local count = #TornadoConfig.Forms
	local viewW = PW - 2 * T.ArrowW

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Path"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(6 + T.ArrowW, 0)
	scroll.Size = UDim2.fromOffset(viewW, T.RowH)
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.ScrollBarImageTransparency = 1
	scroll.ScrollBarThickness = 0 -- arrasta com o dedo ou usa as setas
	scroll.CanvasSize = UDim2.fromOffset(count * (T.NodeW + T.Gap) - T.Gap, 0)
	scroll.ZIndex = 2
	scroll.Parent = pane
	local info = Menu.soft(pane, 6, PH - T.InfoH, PW, T.InfoH, T.Radius)

	local function current(): (number, number)
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		return Tornado.form(tcfg, level), (localPlayer:GetAttribute("Rebirths") :: number?) or 0
	end
	local selected = current()
	local nodes: { { Button: TextButton, Art: ImageLabel, Lock: ImageLabel, Level: TextLabel } } = {}

	local function drawInfo()
		info:ClearAllChildren()
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, T.Radius)
		corner.Parent = info
		local middle = T.InfoH / 2
		local form, tier = TornadoConfig.Forms[selected], tiers[selected]
		Menu.icon(info, UiConfig.FormIcons[form.Name], T.InfoArt / 2 + 12, middle, T.InfoArt)
		local x = T.InfoArt + 24
		local prizes: { { string } } = {}
		local _, skill = Skills.forForm(SkillConfig, selected)
		table.insert(prizes, { UiConfig.HudArt.SkillIcon, string.upper(skill.Name) })
		if tier > 0 then
			table.insert(prizes, { UiConfig.Icons.XpBoost, `{Tornado.xpBonusText(tcfg, tier)}x XP` })
			local gears = Wind.gearsForRebirth(WindConfig :: any, tier, 1)
			if tier == 1 then
				gears = math.max(gears, OnboardingConfig.FirstRebirthGears)
			end
			if gears > 0 then
				table.insert(prizes, { icons.Gear, `+{gears} GEARS` })
			end
			for i, crate in WindConfig.Crates do
				if i > 1 and crate.Rebirth == tier then -- a 1ª abre no nível 5 (WindConfig.Gift)
					table.insert(prizes, { crate.Icon, "NEW CRATE" })
				end
			end
		end
		local nameW = PW - x - #prizes * T.PrizeW - 14
		local name = Menu.label(info, x, middle - 12, string.upper(form.Name), 17, "l")
		Menu.scaleText(name, nameW, 24)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local need = if tier == 0 then `LVL {form.From}` else `REBIRTH {tier}`
		local unlock = Menu.label(info, x, middle + 14, need, 12, "l", YELLOW)
		Menu.scaleText(unlock, nameW, 17)
		unlock.TextXAlignment = Enum.TextXAlignment.Left
		if tier == 0 then
			NativeText.set(unlock, "hud_level", { level = form.From }, need)
		else
			NativeText.set(unlock, "index_rebirth_requirement", { count = tier }, need)
		end
		for i, prize in prizes do
			local px = PW - 10 - (#prizes - i + 0.5) * T.PrizeW
			Menu.icon(info, prize[1], px, middle - 12, T.PrizeArt)
			local text = Menu.label(info, px, middle + 21, prize[2], 9)
			Menu.scaleText(text, T.PrizeW - 6, 24)
			text.TextWrapped = true
			Style.capText(text, 13, 8)
		end
	end

	local function refresh()
		local here, rebirths = current()
		for i, node in nodes do
			local locked = tiers[i] > rebirths
			node.Button.BackgroundTransparency = if i == selected then IndexConfig.SelectAlpha else 1
			node.Art.ImageTransparency = if locked then T.LockedFade else 0
			node.Lock.Visible = locked
			node.Level.TextColor3 = if i == here then GREEN else WHITE
		end
		drawInfo()
	end

	-- deixa a forma escolhida no meio da fileira
	local root = pane.Parent :: GuiObject
	local function slide(animate: boolean)
		local x = IndexLayout.center(selected, count, T.NodeW, T.Gap, viewW)
		local at = Vector2.new(x * scroll.AbsoluteSize.X / viewW, 0)
		if animate and not GuiService.ReducedMotionEnabled then
			TweenService:Create(scroll, TweenInfo.new(T.Slide), { CanvasPosition = at }):Play()
		else
			scroll.CanvasPosition = at
		end
	end
	-- a janela cresce ao abrir: a posição em px muda junto com a escala
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		slide(false)
	end)
	local function pick(i: number)
		selected = i
		refresh()
		slide(true)
	end
	for i, form in TornadoConfig.Forms do
		local button = Menu.clean(scroll, (i - 1) * (T.NodeW + T.Gap), 0, T.NodeW, T.RowH, T.Radius, function()
			pick(i)
		end)
		button.Name = form.Name
		local art = Menu.icon(button, UiConfig.FormIcons[form.Name], T.NodeW / 2, T.ArtY, T.Art)
		local lock = Menu.icon(button, UiConfig.Icons.LockClosed, T.NodeW - 18, T.ArtY + T.Art / 2 - 14, 24)
		lock.ZIndex = 4
		local caption = Menu.label(button, T.NodeW / 2, T.LevelY, `LVL {form.From}`, 13)
		Menu.scaleText(caption, T.NodeW - 8, 19)
		NativeText.set(caption, "hud_level", { level = form.From }, `LVL {form.From}`)
		if opens[i] then
			Menu.icon(button, UiConfig.Icons.Rebirth, 14, T.RebirthY, 18)
			local rebirth = Menu.label(button, (T.NodeW + 20) / 2, T.RebirthY, `REBIRTH {tiers[i]}`, 9, nil, YELLOW)
			Menu.scaleText(rebirth, T.NodeW - 28, 13)
		end
		nodes[i] = { Button = button, Art = art, Lock = lock, Level = caption }
	end
	for _, dir in { -1, 1 } do
		local x = if dir < 0 then 6 + T.ArrowW / 2 else 6 + PW - T.ArrowW / 2
		OfferStage.arrow(pane, x, T.ArtY, dir < 0).Activated:Connect(function()
			pick((selected - 1 + dir) % count + 1)
		end)
	end

	-- ao abrir: escolhe a forma de agora e deixa ela no meio
	local function focus()
		if root.Visible and pane.Visible then
			selected = current()
			refresh()
			slide(false)
		end
	end
	root:GetPropertyChangedSignal("Visible"):Connect(focus)
	pane:GetPropertyChangedSignal("Visible"):Connect(focus)
	for _, name in { "TornadoLevel", "Rebirths" } do
		localPlayer:GetAttributeChangedSignal(name):Connect(function()
			if root.Visible and pane.Visible then
				refresh()
			end
		end)
	end
	focus()
end

local function crateOf(object: WindConfig.Object): WindConfig.Crate?
	for _, crate in WindConfig.Crates do
		for _, item in crate.Items do
			if item.Id == object.Id then
				return crate
			end
		end
	end
	return nil
end

local function sourceText(object: WindConfig.Object): string
	local crate = crateOf(object)
	local from = if object.Unlock then ` (Rebirth {object.Unlock}+)` else ""
	return if object.Source == "City"
		then `City drop{from}` .. (if crate then ` or {crate.Name}` else "")
		elseif
			object.Source == "Crate"
		then `{if crate then crate.Name else "Crate"} (Rebirth {object.Unlock or 1}+) or destroy big buildings`
		elseif object.Source == "Robux" then "Robux"
		elseif object.Source == "Bundle" then "Galaxy Dragon bundle"
		elseif object.Source == "Event" then (if object.Id == "Shark"
			then "SHARK ATTACK and SHARK & COW PARTY events"
			elseif object.Id == "Cow" then "COW PARTY and SHARK & COW PARTY events"
			else "Only from ADMIN events")
		else object.Source
end

-- objetos que o jogador já tem (atributo "Wind" do save); o resto aparece em silhueta
local function ownedObjects(): { [string]: any }
	local data = AttributeJson("Wind")
	return if data and type(data.Owned) == "table" then data.Owned else {}
end

-- destruições até a 1ª cópia (garantia da cidade ou mérito), publicadas junto com o save
local function killCounts(): { [string]: number }
	local data = AttributeJson("Wind")
	return if data and type(data.Kills) == "table" then data.Kills else {}
end

-- INDEX > OBJECTS: grade (páginas) + detalhe ao lado, os dois inteiros na tela.
local function objects(tab: ScrollingFrame, root: GuiObject)
	local lc = IndexConfig :: any
	local D = IndexConfig.Detail
	local pane = fixedPane(tab, "ObjectsContent")
	local catalog, detail = IndexLayout.split(PW, 0, lc)
	local holder = Menu.frame(pane, 6 + catalog.X, 0, catalog.W, 0)
	holder.Name = "Catalog"
	holder.Size = UDim2.new(0, catalog.W, 1, 0)
	local panel = Menu.soft(pane, 6 + detail.X, 0, detail.W, PH, 14)
	panel.Name = "Detail"
	WindowFx.card(panel, 1)
	local body = Menu.frame(panel, D.Pad, D.Pad, 0, 0)
	body.Size = UDim2.new(1, -2 * D.Pad, 1, -D.Pad - D.Bottom)
	local selected = ObjectGrid.List[1]

	-- texto que ocupa a caixa: cresce até `max` e encolhe para nunca cortar
	local function fitted(text: string, max: number, color: Color3): TextLabel
		local label = Menu.paragraph(body, 0, 0, 0, 0, text, max)
		label.TextColor3 = color
		label.TextScaled = true
		Style.capText(label, max, D.TextMin)
		return label
	end

	local function showDetail()
		for _, child in body:GetChildren() do
			child:Destroy()
		end
		local object = selected
		local entry: Wind.Owned? = ownedObjects()[object.Id]
		local w = detail.W - 2 * D.Pad
		local frame = Menu.block(body, lc.Rarity[object.Rarity] or "gray", 0, 0, D.Art, D.Art, 10)
		local icon = Menu.icon(frame, object.Icon, D.Art / 2, Menu.mid(D.Art), D.Art - 10)
		if not entry then
			icon.ImageColor3 = rgb(lc.Silhouette)
		end
		local x = D.Art + 6
		local name = Menu.label(body, x, 11, if entry then string.upper(object.Name) else "???", 13, "l")
		Menu.fitText(name, w - x)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local rank = if entry
			then "  " .. string.rep("★", entry.Stars) .. string.rep("☆", WindConfig.MaxStars - entry.Stars)
			else ""
		local rarityColor = rgb(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
		local rarity = Menu.label(body, x, 32, string.upper(object.Rarity) .. rank, 11, "l", rarityColor)
		Menu.fitText(rarity, w - x)
		rarity.TextXAlignment = Enum.TextXAlignment.Left

		local text = "Not found yet"
		if entry then
			local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
			text = ObjectDisplay.rich(ObjectDisplay.lines(object, entry.Stars, level))
		else
			local save = { Owned = {}, Kills = killCounts() } :: any
			local progress = Wind.progress(WindConfig :: any, save, object.Id)
			if progress then
				text ..= `\nPROGRESS {math.min(progress.Have, progress.Need)}/{progress.Need} DESTROYED`
			end
		end
		local top = D.Art + 3
		local about = fitted(text, D.TextMax, Color3.new(1, 1, 1))
		about.RichText = true
		about.Position = UDim2.fromOffset(0, top)
		about.Size = UDim2.new(1, 0, 1, -top - D.Source)
		local source = fitted(sourceText(object), D.Text, YELLOW)
		source.AnchorPoint = Vector2.new(0, 1)
		source.Position = UDim2.fromScale(0, 1)
		source.Size = UDim2.new(1, 0, 0, D.Source)
		source.TextYAlignment = Enum.TextYAlignment.Bottom
	end

	local grid = ObjectGrid.build(holder, IndexConfig.Tiles, true, function(id)
		selected = Wind.find(WindConfig :: any, id) :: any
		showDetail()
	end)
	grid.Resize(catalog.W, PH)
	-- fora da tela não redesenha: ao aparecer (janela ou aba) monta com os dados do momento
	local function onScreen(): boolean
		return root.Visible and pane.Visible
	end
	local function render()
		if onScreen() then
			grid.Update(ownedObjects(), {})
			showDetail()
		end
	end
	root:GetPropertyChangedSignal("Visible"):Connect(render)
	pane:GetPropertyChangedSignal("Visible"):Connect(render)
	localPlayer:GetAttributeChangedSignal("Wind"):Connect(render)
	render()
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		if onScreen() then
			showDetail()
		end
	end)
end

function IndexMenu.build(
	openBundle: (string) -> (),
	openFree: (string?) -> ()
): (Menu.Window, (string?, boolean?) -> ())
	local window = Menu.window("INDEX", icons.Index, {
		{ Name = "TORNADOES", Icon = "", Height = 0, Width = 98 },
		{ Name = "SKINS", Icon = "", Height = 0, Width = 66 },
		{ Name = "TITLES", Icon = "", Height = 0, Width = 68 },
		{ Name = "OBJECTS", Icon = "", Height = 0, Width = 82 },
	}, PW + 44, PH + Menu.ShopTop + 20, "shopHeader")
	Menu.firstView(window, 1, function(pane)
		tornadoes(fixedPane(pane, "TornadoesContent"))
	end)
	local wardrobeOnly = false -- aberta só para as skins (tutorial): sem as outras abas
	local skinsBody = fixedPane(window.Panes[2], "SkinsContent")
	local titlesBody = fixedPane(window.Panes[3], "TitlesContent")
	local refresh = SkinsMenu.build(skinsBody, function()
		return window.Root.Visible and skinsBody.Visible
	end, function()
		return not wardrobeOnly
	end, openBundle, openFree)
	local refreshTitles = TitlesMenu.build(titlesBody, function()
		return window.Root.Visible and titlesBody.Visible
	end)
	local function restrict(only: boolean)
		wardrobeOnly = only
		window.SetTabsVisible(not only)
	end
	skinsBody:GetPropertyChangedSignal("Visible"):Connect(function()
		refresh(nil)
	end)
	titlesBody:GetPropertyChangedSignal("Visible"):Connect(refreshTitles)
	window.Root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Root.Visible and wardrobeOnly then
			restrict(false)
			window.SelectTab(1)
		else
			refresh(nil)
			refreshTitles()
		end
	end)
	Menu.firstView(window, 4, function(pane)
		objects(pane, window.Root)
	end)
	return window,
		function(prefer: string?, early: boolean?)
			restrict(early == true)
			window.SelectTab(2)
			refresh(prefer)
			window.Open()
		end
end

return IndexMenu
