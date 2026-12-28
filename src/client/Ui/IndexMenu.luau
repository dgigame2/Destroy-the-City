--!strict
-- Janela INDEX: formas (vida, dano, velocidade, tamanho, skill), skins, rebirths, skills e objetos.
-- Só REBIRTHS e SKILLS rolam (pedido do usuário); as outras abas cabem inteiras no painel.
-- Todos os números saem das configs do jogo (mudou o balanceamento, o Index muda junto).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local WindConfig = require(Shared.Config.WindConfig)
local UiConfig = require(Shared.Config.UiConfig)
local IndexConfig = require(Shared.Config.IndexConfig)
local OfferPalette = require(Shared.Config.OfferPalette)
local IndexLayout = require(Shared.Logic.IndexLayout)
local Tornado = require(Shared.Logic.Tornado)
local Pvp = require(Shared.Logic.Pvp)
local Skills = require(Shared.Logic.Skills)
local Wind = require(Shared.Logic.Wind)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)

local AttributeJson = require(script.Parent.AttributeJson)
local Menu = require(script.Parent.Menu)
local NativeText = require(script.Parent.NativeText)
local ObjectGrid = require(script.Parent.ObjectGrid)
local OfferStage = require(script.Parent.OfferStage)
local ProgressBar = require(script.Parent.ProgressBar)
local SkinsMenu = require(script.Parent.SkinsMenu)
local TitlesMenu = require(script.Parent.TitlesMenu)
local Style = require(script.Parent.Style)
local WindowFx = require(script.Parent.WindowFx)

local icons = MonetizationConfig.Icons
local tcfg = TornadoConfig :: Tornado.Config
local PW = 536
local localPlayer = Players.LocalPlayer
local LIGHT = Color3.fromRGB(228, 244, 255)
local YELLOW = Color3.fromHex("#FFD36E")

-- o que cada skill faz (ordem das formas)
local DESCRIPTIONS = {
	"Gust that pushes rivals away",
	"Dashes forward and bursts at the end",
	"Pulls everything in, then explodes",
	"Two mini tornadoes orbit you and return",
	"Huge storm zone that pulls to the center",
	"Wave that drags forward and throws up",
	"Zig-zag fire that leaves flames and explodes",
	"Black hole that grows, pulls and implodes",
	"Big ash cloud follows you and eats the city",
	"Water whirlpool ahead pulls everything in a spiral",
	"Ground cracks ahead and the reef throws everything away",
	"Two funnels open to the sides, then close like pincers",
	"Five obsidian fangs spin around you and slice",
	"Titan slams the ground: lava cracks and fire trail",
}

local IndexMenu = {}

local function short(n: number): string
	return if n >= 1000 then string.format("%.1fK", n / 1000) else tostring(math.floor(n + 0.5))
end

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
		fixed.Position = tab.Position
		fixed.Size = tab.Size
		fixed.Visible = tab.Visible
	end
	for _, key in { "Position", "Size", "Visible" } do
		tab:GetPropertyChangedSignal(key):Connect(sync)
	end
	sync()
	return fixed
end

-- chama `fn` agora e sempre que a altura de desenho do painel mudar (a janela muda de tamanho com a tela)
local function onHeight(pane: Frame, fn: (number) -> ())
	local root = pane.Parent :: GuiObject
	local last = 0
	local function update()
		local h = root.Size.Y.Offset + pane.Size.Y.Offset
		if h > 0 and h ~= last then
			last = h
			fn(h)
		end
	end
	root:GetPropertyChangedSignal("Size"):Connect(update)
	pane:GetPropertyChangedSignal("Size"):Connect(update)
	update()
end

local function forms(pane: Frame)
	local stats = {}
	for index, form in TornadoConfig.Forms do
		local level = form.From
		local rebirths = Tornado.rebirthsFor(tcfg, level)
		local _, skill = Skills.forForm(SkillConfig, index)
		table.insert(stats, {
			Name = form.Name,
			Level = level,
			Rebirths = rebirths,
			Hp = Pvp.maxHp(PvpConfig :: any, level),
			Dps = Tornado.dps(tcfg, level, rebirths),
			Speed = Tornado.walkSpeed(tcfg, level),
			Size = Tornado.radius(tcfg, level),
			Skill = skill,
		})
	end
	local best = { Hp = 0, Dps = 0, Speed = 0, Size = 0 }
	for _, s in stats do
		best.Hp = math.max(best.Hp, s.Hp)
		best.Dps = math.max(best.Dps, s.Dps)
		best.Speed = math.max(best.Speed, s.Speed)
		best.Size = math.max(best.Size, s.Size)
	end

	local F = IndexConfig.Forms
	local catalog, side = IndexLayout.split(PW, 0, IndexConfig :: any)
	local grid = Menu.frame(pane, 6 + catalog.X, 0, catalog.W, 0)
	grid.Name = "FormsCatalog"
	grid.Size = UDim2.new(0, catalog.W, 1, 0)
	local detail = Menu.frame(pane, 6 + side.X, 0, side.W, 0)
	detail.Name = "FormStats"
	detail.Size = UDim2.new(0, side.W, 1, 0)
	local selected = 1
	local height = 0
	local picks: { TextButton } = {}

	local statX = F.HeroW + F.Gap
	local statW = side.W - statX

	local function drawStats()
		for _, child in detail:GetChildren() do
			child:Destroy()
		end
		local s = stats[selected]
		local at = IndexLayout.formDetail(height, F)
		local body = Menu.frame(detail, 0, at.Y, side.W, height - at.Y)

		local _, _, formName = OfferStage.hero(
			body,
			"windowIndexTile",
			0,
			0,
			F.HeroW,
			at.HeroH,
			OfferPalette.Galaxy,
			UiConfig.FormIcons[s.Name],
			string.upper(s.Name),
			Color3.new(1, 1, 1),
			F.HeroW,
			F.BadgeH
		)
		-- aqui o nome fica solto na vitrine, sem a placa em volta
		local plate = formName.Parent :: GuiObject
		formName.Position += plate.Position
		formName.ZIndex = plate.ZIndex
		formName.Parent = plate.Parent
		plate:Destroy()
		local level = Menu.label(body, F.HeroW / 2, at.HeroH + 8, "LVL " .. s.Level, F.Text, nil, YELLOW)
		Menu.fitText(level, F.HeroW + 10)
		NativeText.set(level, "hud_level", { level = s.Level }, `LVL {s.Level}`)
		local access = if s.Rebirths == 0 then "FREE" else "REBIRTH " .. s.Rebirths
		local unlock = Menu.label(body, F.HeroW / 2, at.HeroH + 24, access, F.Text, nil, LIGHT)
		Menu.fitText(unlock, F.HeroW + 10)
		if s.Rebirths > 0 then
			NativeText.set(unlock, "index_rebirth_requirement", { count = s.Rebirths }, access)
		end

		local bars = {
			{ "HP", s.Hp / best.Hp, 0.35, short(s.Hp) },
			{ "DAMAGE/S", s.Dps / best.Dps, 0.35, short(s.Dps) },
			{ "SPEED", s.Speed / best.Speed, 1, string.format("%.1f", s.Speed) },
			{ "SIZE", s.Size / best.Size, 1, short(s.Size) },
		}
		for j, bar in bars do
			local y = (j - 1) * at.Step + (at.Step - F.BarH) / 2
			local meter = ProgressBar.new(body, statX, y, statW, F.BarH, rgb(F.BarColors[j]))
			meter.Set((bar[2] :: number) ^ (bar[3] :: number))
			-- nome e valor dentro da barra, um em cada ponta
			local caption = Menu.label(meter.Root, F.BarPad, F.BarH / 2, bar[1] :: string, F.BarText, "l")
			Menu.fitText(caption, statW - F.BarPad * 2 - F.ValueW + 10)
			caption.TextXAlignment = Enum.TextXAlignment.Left
			local value = Menu.label(meter.Root, 0, F.BarH / 2, bar[4] :: string, F.BarText)
			Menu.fitText(value, F.ValueW + 12)
			value.AnchorPoint = Vector2.new(1, 0.5)
			value.Position = UDim2.fromOffset(statW - F.BarPad, F.BarH / 2)
			value.TextXAlignment = Enum.TextXAlignment.Right
		end

		-- skill: sem caixa (não é clicável): título com linha, ícone, nome e a recarga à direita
		local skill = Menu.frame(body, statX, at.SkillY, statW, F.SkillH)
		local rowY = F.SkillH - F.SkillIcon / 2
		OfferStage.heading(skill, 0, 7, statW, "SKILL", F.BarText, 44, YELLOW)
		Menu.icon(skill, icons.Damage, F.SkillIcon / 2, rowY, F.SkillIcon)
		local name = Menu.label(skill, F.SkillIcon + 6, rowY, string.upper(s.Skill.Name), F.SkillText, "l")
		Menu.fitText(name, statW - F.SkillIcon - 46)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local cooldown = Menu.label(skill, 0, rowY, s.Skill.Cooldown .. "s", F.BarText, nil, LIGHT)
		Menu.fitText(cooldown, 36)
		cooldown.AnchorPoint = Vector2.new(1, 0.5)
		cooldown.Position = UDim2.fromOffset(statW, rowY)
		cooldown.TextXAlignment = Enum.TextXAlignment.Right
	end

	onHeight(pane, function(h)
		height = h
		for _, child in grid:GetChildren() do
			child:Destroy()
		end
		table.clear(picks)
		-- as 14 formas cabem sempre (menor painel = 166; conta em tests/UiLayout.spec)
		local tiles = IndexConfig.Tiles
		local cells = IndexLayout.tiles(catalog.W, h, #stats, tiles, false)
		for i, s in stats do
			local c = cells[i]
			local theme = if i == selected then "cyan" else "windowIndexTile"
			local button = Menu.button(grid, theme, c.X, c.Y, c.W, c.H, tiles.Radius, function()
				selected = i
				for j, other in picks do
					Menu.repaint(other, if j == i then "cyan" else "windowIndexTile", tiles.Radius)
				end
				drawStats()
			end)
			button.Name = s.Name
			local art =
				Menu.icon(button, UiConfig.FormIcons[s.Name], c.W / 2, Menu.mid(c.H), math.min(c.W, c.H) - F.IconPad)
			WindowFx.card(button, i, art)
			picks[i] = button
		end
		drawStats()
	end)
end

local MAX_REBIRTH_ROWS = Tornado.maxRebirths(tcfg)

local function rebirths(pane: ScrollingFrame)
	local colors = { "gray", "cyan", "green", "orange", "purple" }
	local previousMax = 0
	for r = 0, MAX_REBIRTH_ROWS do
		local max = Tornado.tierLevel(tcfg, r)
		local new = {}
		for _, form in TornadoConfig.Forms do
			if form.From > previousMax and form.From <= max then
				table.insert(new, form.Name)
			end
		end
		previousMax = max
		local card = Menu.block(pane, colors[r % #colors + 1], 6, 6 + r * 108, PW, 100, 16, true)
		Menu.label(card, 30, 50, tostring(r), 34)
		local function chip(x: number, w: number, text: string)
			local box = Menu.block(card, "windowIndexTile", x, 8, w, 42, 9) -- a face é h - 12: com 34 o texto passava da borda
			Menu.label(box, w / 2, Menu.mid(42), text, 13)
		end
		chip(58, 142, `MAX LVL {max}`)
		chip(206, 108, `XP {Tornado.xpBonusText(tcfg, r)}x`)
		chip(320, 110, string.format("DMG %.1fx", Tornado.dps(tcfg, 1, r) / Tornado.dps(tcfg, 1, 0)))
		local gears = Wind.gearsForRebirth(WindConfig :: any, r, 1)
		if r > 0 and gears > 0 then
			local box = Menu.block(card, "windowIndexTile", 436, 8, 88, 42, 9)
			Menu.icon(box, icons.Gear, 20, Menu.mid(42), 26)
			Menu.label(box, 56, Menu.mid(42), `+{gears}`, 13)
		end
		local unlocks = {}
		if r == WindConfig.UnlockRebirths then
			table.insert(unlocks, "OBJECTS")
		end
		if r == WindConfig.GearsUnlock then
			table.insert(unlocks, "GEARS")
		end
		for _, crate in WindConfig.Crates do
			if crate.Rebirth == r then
				table.insert(unlocks, string.upper(crate.Id) .. " CRATE")
			end
		end
		local extra = if #unlocks > 0 then "  +  " .. table.concat(unlocks, " & ") else ""
		-- rebirth 0 é o começo: as formas dele são o conteúdo normal, não "NEW" (NEW = formas que ESTE rebirth
		-- acrescenta ao anterior)
		local label = if r == 0 then "FORMS: " else "NEW: "
		local news = if #new > 0 then label .. string.upper(table.concat(new, ", ")) else "BIGGER & STRONGER"
		local newsLine = Menu.label(card, 58, 74, news .. extra, 11, "l", YELLOW)
		-- quebra em 2 linhas antes da arte das formas novas
		newsLine.AutomaticSize = Enum.AutomaticSize.None
		newsLine.Size = UDim2.fromOffset(if #new > 0 then PW - 58 - 114 else PW - 70, 34)
		newsLine.TextWrapped = true
		local art: ImageLabel? = nil
		for k = 1, math.min(2, #new) do
			local name = new[#new - k + 1]
			art = Menu.icon(card, UiConfig.FormIcons[name], PW - 34 - (k - 1) * 52, 70, 52)
		end
		WindowFx.card(card, r, art)
	end
end

local function skills(pane: ScrollingFrame)
	for index, form in TornadoConfig.Forms do
		local _, skill = Skills.forForm(SkillConfig, index)
		local card = Menu.block(pane, "windowIndexTile", 6, 6 + (index - 1) * 104, PW, 96, 16)
		WindowFx.card(card, index, Menu.icon(card, UiConfig.FormIcons[form.Name], 44, 48, 64))
		Menu.label(card, 90, 20, string.upper(skill.Name), 18, "l")
		Menu.label(card, 90, 42, string.upper(form.Name), 11, "l", YELLOW)
		local text = Menu.paragraph(card, 90, 54, 330, 38, DESCRIPTIONS[index] or "", 12.5)
		text.TextColor3 = LIGHT
		local time = Menu.block(card, "purple", PW - 106, 28, 92, 40, 12)
		Menu.label(time, 46, 19, `{skill.Cooldown}s`, 18)
	end
	local y = 6 + #TornadoConfig.Forms * 104
	local card = Menu.block(pane, "purple", 6, y, PW, 96, 16)
	WindowFx.card(card, 0, Menu.icon(card, icons.Blast, 44, 48, 64))
	Menu.label(card, 90, 20, "PULL (ALL FORMS)", 18, "l")
	local text = Menu.paragraph(
		card,
		90,
		40,
		420,
		52,
		`Hold to pull people, debris, orbs and smaller tornadoes from all around you, damaging them. Lasts up to {PvpConfig.Pull.Hold.Seconds}s and you move slower. Release for a small blast. {PvpConfig.Burst.Cooldown}s cooldown.`,
		12.5
	)
	text.TextColor3 = Color3.new(1, 1, 1)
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
	local panel = Menu.block(pane, "windowIndexTile", 6 + detail.X, 0, detail.W, 0, 14)
	panel.Name = "Detail"
	panel.Size = UDim2.new(0, detail.W, 1, 0)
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
			text = ObjectDisplay.describe(object, entry.Stars, level, true)
		else
			local save = { Owned = {}, Kills = killCounts() } :: any
			local progress = Wind.progress(WindConfig :: any, save, object.Id)
			if progress then
				text ..= `\nPROGRESS {math.min(progress.Have, progress.Need)}/{progress.Need} DESTROYED`
			end
		end
		local top = D.Art + 3
		local about = fitted(text, D.TextMax, Color3.new(1, 1, 1))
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
	onHeight(pane, function(h)
		grid.Resize(catalog.W, h)
	end)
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
	local skillsHeight = (#TornadoConfig.Forms + 1) * 104 + 12
	local window = Menu.window("INDEX", icons.Index, {
		{ Name = "FORMS", Icon = UiConfig.FormIcons.Tornado, Height = 0 },
		{ Name = "COSMETICS", Icon = UiConfig.ShopArt.CandySwirl, Height = 0 },
		{ Name = "REBIRTHS", Icon = UiConfig.Icons.Rebirth, Height = (MAX_REBIRTH_ROWS + 1) * 108 + 10 },
		{ Name = "SKILLS", Icon = UiConfig.HudArt.SkillIcon, Height = skillsHeight },
		{ Name = "OBJECTS", Icon = icons.Chest, Height = 0 },
	}, 760, 584, "cyan")
	Menu.firstView(window, 1, function(pane)
		forms(fixedPane(pane, "FormsContent"))
	end)
	local skinsBody = fixedPane(window.Panes[2], "SkinsContent")
	local wardrobeOnly = false -- aberta só para as skins (tutorial): sem as outras abas
	-- COSMETICS: duas áreas, SKINS e TITLES, escolhidas pelos botões do topo
	local C = IndexConfig.Cosmetics
	local LEFT = C.Rail + C.Gap
	local function host(name: string): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromOffset(LEFT, 0)
		frame.Size = UDim2.new(0, PW - LEFT, 1, 0)
		frame.ZIndex = skinsBody.ZIndex
		frame.Parent = skinsBody
		return frame
	end
	local skinsHost = host("SkinsArea")
	local titlesHost = host("TitlesArea")
	titlesHost.Visible = false
	local refresh = SkinsMenu.build(skinsHost, function()
		return window.Root.Visible and skinsBody.Visible and skinsHost.Visible
	end, function()
		return not wardrobeOnly
	end, openBundle, openFree)
	local refreshTitles = TitlesMenu.build(titlesHost, function()
		return window.Root.Visible and skinsBody.Visible and titlesHost.Visible
	end)
	local areaTabs: { TextButton } = {}
	local function showArea(titles: boolean)
		skinsHost.Visible = not titles
		titlesHost.Visible = titles
		Menu.repaint(areaTabs[1], if titles then "windowIndexTile" else "cyan", 12)
		Menu.repaint(areaTabs[2], if titles then "cyan" else "windowIndexTile", 12)
		if titles then
			refreshTitles()
		else
			refresh(nil)
		end
	end
	-- coluna à esquerda: os dois botões dividem a altura do painel
	for n, area in { { "SKINS", UiConfig.FormIcons.Breeze }, { "TITLES", icons.NameTag } } do
		local tab = Menu.button(skinsBody, "windowIndexTile", 0, 0, C.Rail, C.Rail, 12, function()
			showArea(n == 2)
		end)
		tab.Position = UDim2.new(0, 6 + C.Rail / 2, (n - 1) / 2 + 0.25, if n == 1 then -2 else 2)
		tab.Size = UDim2.new(0, C.Rail, 0.5, -4)
		local art = Menu.icon(tab, area[2], 0, 0, 36)
		art.Position = UDim2.new(0.5, 0, 0.5, -13)
		local caption = Menu.label(tab, 0, 0, area[1], 12)
		caption.Position = UDim2.new(0.5, 0, 0.5, 17)
		areaTabs[n] = tab
	end
	showArea(false)
	local function restrict(only: boolean)
		wardrobeOnly = only
		areaTabs[1].Visible = not only
		areaTabs[2].Visible = not only
		if only then
			showArea(false)
		end
		for _, frame in { skinsHost, titlesHost } do
			frame.Position = UDim2.fromOffset(if only then LEFT / 2 else LEFT, 0) -- sem a coluna, centraliza
		end
		window.SetTabsVisible(not only)
	end
	skinsBody:GetPropertyChangedSignal("Visible"):Connect(function()
		refresh(nil)
	end)
	skinsBody:GetPropertyChangedSignal("Visible"):Connect(refreshTitles)
	window.Root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Root.Visible and wardrobeOnly then
			restrict(false)
			window.SelectTab(1)
		else
			refresh(nil)
		end
	end)
	Menu.firstView(window, 3, rebirths)
	Menu.firstView(window, 4, skills)
	Menu.firstView(window, 5, function(pane)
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
