--!strict
-- Janela INDEX: formas (vida, dano, velocidade, tamanho, skill), rebirths, skills e objetos.
-- Todos os números saem das configs do jogo (mudou o balanceamento, o Index muda junto).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local WindConfig = require(Shared.Config.WindConfig)
local UiConfig = require(Shared.Config.UiConfig)
local IndexConfig = require(Shared.Config.IndexConfig)
local IndexLayout = require(Shared.Logic.IndexLayout)
local UiLayout = require(Shared.Logic.UiLayout)
local Tornado = require(Shared.Logic.Tornado)
local Pvp = require(Shared.Logic.Pvp)
local Skills = require(Shared.Logic.Skills)
local Wind = require(Shared.Logic.Wind)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)

local Menu = require(script.Parent.Menu)
local SkinsMenu = require(script.Parent.SkinsMenu)

local icons = MonetizationConfig.Icons
local tcfg = TornadoConfig :: Tornado.Config
local PW = 536
local localPlayer = Players.LocalPlayer
local LIGHT = Color3.fromRGB(228, 244, 255)
local YELLOW = Color3.fromRGB(255, 228, 90)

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

-- nomes que não cabem no botão (palavra única longa): quebra em 2 linhas
local BUTTON_NAMES: { [string]: string } = { Supertornado = "Super\nTornado" }

local IndexMenu = {}

local function short(n: number): string
	return if n >= 1000 then string.format("%.1fK", n / 1000) else tostring(math.floor(n + 0.5))
end

-- The Menu tab remains the selection/layout marker. The fixed host is a sibling,
-- so the inner ScrollingFrames never have a disabled scrolling ancestor.
local function anchoredPane(tab: ScrollingFrame, name: string, inset: number): (Frame, (boolean) -> ())
	local fixed = Instance.new("Frame")
	fixed.Name = name
	fixed.BackgroundTransparency = 1
	fixed.ClipsDescendants = true
	fixed.ZIndex = tab.ZIndex
	fixed.Parent = tab.Parent
	local showing = true
	local function sync()
		fixed.Position = tab.Position + UDim2.fromOffset(0, inset)
		fixed.Size = tab.Size - UDim2.fromOffset(0, inset)
		fixed.Visible = tab.Visible and showing
	end
	for _, key in { "Position", "Size", "Visible" } do
		tab:GetPropertyChangedSignal(key):Connect(sync)
	end
	sync()
	return fixed, function(value: boolean)
		showing = value
		sync()
	end
end

local function verticalPane(parent: Instance, name: string): ScrollingFrame
	local box = Instance.new("ScrollingFrame")
	box.Name = name
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Active = true
	box.ScrollingEnabled = true
	box.ScrollingDirection = Enum.ScrollingDirection.Y
	box.ScrollBarThickness = 8
	box.ScrollBarImageColor3 = Color3.fromRGB(143, 196, 255)
	box.VerticalScrollBarInset = Enum.ScrollBarInset.Always
	box.AutomaticCanvasSize = Enum.AutomaticSize.None
	box.ClipsDescendants = true
	box.ZIndex = 2
	box.Parent = parent
	return box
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

	local grid = verticalPane(pane, "FormsCatalog")
	local detail = verticalPane(pane, "FormStats")
	local selected = 1
	local compact: boolean? = nil
	local detailsOpen = false
	local picks: { TextButton } = {}
	local back = Menu.button(pane, "purple", 6, 5, 126, 36, 10)
	back.Name = "Back"
	back.Activated:Connect(function()
		detailsOpen = false
		grid.Visible = true
		detail.Visible = false
		back.Visible = false
	end)
	back.Visible = false
	Menu.label(back, 63, Menu.mid(36), "BACK", 13)

	local function drawStats()
		Menu.clear(detail)
		detail.CanvasPosition = Vector2.zero
		local s = stats[selected]
		local wide = not compact
		local width = if wide then 208 else PW - 16
		local artSize = if wide then 66 else 82
		local card = Menu.block(detail, "navy", 3, 4, width, if wide then 290 else 264, 16, true)
		local art = Menu.block(card, "purple", 12, 12, artSize, artSize, 14)
		Menu.icon(art, UiConfig.FormIcons[s.Name], artSize / 2, Menu.mid(artSize), artSize - 10)
		local titleX = artSize + 22
		local title = Menu.label(card, titleX, 23, string.upper(s.Name), if wide then 12 else 23, "l")
		Menu.fitText(title, width - titleX)
		title.TextXAlignment = Enum.TextXAlignment.Left
		local level = Menu.label(card, titleX, 49, "LVL " .. s.Level, if wide then 13 else 18, "l", YELLOW)
		Menu.fitText(level, width - titleX)
		local access = if s.Rebirths == 0 then "FREE" else "REBIRTH " .. s.Rebirths
		local unlock = Menu.label(card, titleX, 70, access, if wide then 10 else 13, "l", LIGHT)
		Menu.fitText(unlock, width - titleX)

		local bars = {
			{ "HP", s.Hp / best.Hp, 0.35, "red", short(s.Hp) },
			{ "DAMAGE/S", s.Dps / best.Dps, 0.35, "orange", short(s.Dps) },
			{ "SPEED", s.Speed / best.Speed, 1, "green", string.format("%.1f", s.Speed) },
			{ "SIZE", s.Size / best.Size, 1, "purple", short(s.Size) },
		}
		for j, bar in bars do
			local y = (if wide then 88 else 97) + (j - 1) * (if wide then 34 else 29)
			local trackStart = if wide then 0 else 108
			local caption = Menu.label(card, 12, y + 8, bar[1] :: string, if wide then 10 else 14, "l")
			Menu.fitText(caption, if wide then 111 else 103)
			local value = Menu.label(card, width - 12, y + 8, bar[5] :: string, if wide then 12 else 14)
			value.AnchorPoint = Vector2.new(1, 0.5)
			local wy = if wide then y + 17 else y + 2
			local ww = if wide then width - 24 else width - 188
			local track = Menu.block(card, "dark", 12 + trackStart, wy, ww, if wide then 7 else 15, -1)
			local part = math.max(0.1, (bar[2] :: number) ^ (bar[3] :: number))
			Menu.block(track, bar[4] :: string, 0, 0, math.floor(ww * part), if wide then 7 else 15, -1)
		end
		local skillText = string.upper(s.Skill.Name) .. " · " .. s.Skill.Cooldown .. "s"
		local insetY = if wide then 231 else 216
		local skill = Menu.block(card, "purple", 10, insetY, width - 20, 36, 9)
		Menu.icon(skill, icons.Damage, 17, Menu.mid(36), 24)
		local skillLabel = Menu.label(skill, 34, Menu.mid(36), skillText, if wide then 10 else 14, "l")
		Menu.fitText(skillLabel, width - 50)
		skillLabel.TextScaled = true
		local hint = Menu.label(card, width / 2, if wide then 278 else 257, "Stats at unlock level", 10, nil, LIGHT)
		Menu.fitText(hint, width - 12)
		detail.CanvasSize = UDim2.fromOffset(0, insetY + (if wide then 69 else 59))
	end

	local function visibility()
		local staged = compact == true and detailsOpen
		grid.Visible = not staged
		detail.Visible = compact ~= true or staged
		back.Visible = staged
	end

	local function pick(index: number)
		selected = index
		for i, button in picks do
			Menu.repaint(button, if i == index then "purple" else "navy", 14)
		end
		if compact then
			detailsOpen = true
		end
		visibility()
		drawStats()
	end

	local function layout()
		local cam = Workspace.CurrentCamera
		local width = if cam then cam.ViewportSize.X else 0
		local narrow = IndexLayout.isNarrow(width, IndexConfig)
		if compact == narrow then
			return
		end
		compact = narrow
		detailsOpen = false
		local saved = grid.CanvasPosition
		Menu.clear(grid)
		table.clear(picks)
		local gridWidth = if narrow then PW + 4 else 314
		grid.Position = UDim2.fromOffset(6, 0)
		grid.Size = UDim2.new(0, gridWidth, 1, 0)
		detail.Position = if narrow then UDim2.fromOffset(6, 46) else UDim2.fromOffset(326, 0)
		detail.Size = UDim2.new(0, if narrow then PW + 4 else 219, 1, if narrow then -46 else 0)
		local cells, height = IndexLayout.grid(gridWidth - 16, #stats, if narrow then 4 else 3, 96, 6)
		for i, s in stats do
			local c = cells[i]
			local button = Menu.button(
				grid,
				if i == selected then "purple" else "navy",
				c.X,
				c.Y,
				c.W,
				c.H,
				14,
				function()
					pick(i)
				end
			)
			Menu.icon(button, UiConfig.FormIcons[s.Name], c.W / 2, 34, if narrow then 59 else 51)
			local name = Menu.label(button, c.W / 2, 73, string.upper(BUTTON_NAMES[s.Name] or s.Name), 11)
			name.AutomaticSize = Enum.AutomaticSize.None
			name.Size = UDim2.fromOffset(c.W - 8, 32)
			name.TextWrapped = true
			name.TextScaled = true
			local limit = name:FindFirstChildOfClass("UITextSizeConstraint")
			if limit then
				limit.MinTextSize = 9
				limit.MaxTextSize = 14
			end
			picks[i] = button
		end
		grid.CanvasSize = UDim2.fromOffset(0, height + 8)
		grid.CanvasPosition = saved
		visibility()
		drawStats()
	end

	layout()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
end

local MAX_REBIRTH_ROWS = Tornado.maxRebirths(tcfg)

local function rebirths(pane: ScrollingFrame)
	local colors = { "gray", "cyan", "green", "orange", "purple" }
	local previousMax = 0
	for r = 0, MAX_REBIRTH_ROWS do
		local max = Tornado.maxLevel(tcfg, r)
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
			local box = Menu.block(card, "navy", x, 8, w, 34, 9)
			Menu.label(box, w / 2, 16, text, 13)
		end
		chip(58, 142, `MAX LVL {max}`)
		chip(206, 108, `XP {Tornado.xpBonusText(tcfg, r)}x`)
		chip(320, 110, string.format("DMG %.1fx", Tornado.dps(tcfg, 1, r) / Tornado.dps(tcfg, 1, 0)))
		local gears = Wind.gearsForRebirth(WindConfig :: any, r, 1)
		if r > 0 and gears > 0 then
			local box = Menu.block(card, "navy", 436, 8, 88, 34, 9)
			Menu.icon(box, icons.Gear, 20, 16, 26)
			Menu.label(box, 56, 16, `+{gears}`, 13)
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
		Menu.label(card, 58, 74, news .. extra, 11, "l", YELLOW)
		for k = 1, math.min(2, #new) do
			local name = new[#new - k + 1]
			Menu.icon(card, UiConfig.FormIcons[name], PW - 34 - (k - 1) * 52, 70, 52)
		end
	end
end

local function skills(pane: ScrollingFrame)
	for index, form in TornadoConfig.Forms do
		local _, skill = Skills.forForm(SkillConfig, index)
		local card = Menu.block(pane, "navy", 6, 6 + (index - 1) * 104, PW, 96, 16)
		Menu.icon(card, UiConfig.FormIcons[form.Name], 44, 48, 64)
		Menu.label(card, 90, 20, string.upper(skill.Name), 18, "l")
		Menu.label(card, 90, 42, string.upper(form.Name), 11, "l", YELLOW)
		local text = Menu.paragraph(card, 90, 54, 330, 38, DESCRIPTIONS[index] or "", 12.5)
		text.TextColor3 = LIGHT
		local time = Menu.block(card, "purple", PW - 106, 28, 92, 40, 12)
		Menu.label(time, 46, 19, `{skill.Cooldown}s`, 18)
	end
	local y = 6 + #TornadoConfig.Forms * 104
	local card = Menu.block(pane, "purple", 6, y, PW, 96, 16)
	Menu.icon(card, icons.Blast, 44, 48, 64)
	Menu.label(card, 90, 20, "PULL (ALL FORMS)", 18, "l")
	local text = Menu.paragraph(
		card,
		90,
		40,
		420,
		52,
		`Pulls objects and people in front of you into your tornado, then blasts them. Hold up to {PvpConfig.Pull.MaxHold}s for {PvpConfig.Pull.HoldReach}x range and damage, but you move slower. {PvpConfig.Burst.Cooldown}s cooldown.`,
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
		then `Drops in the city{from}` .. (if crate then `, or from the {crate.Name}` else "")
		elseif
			object.Source == "Crate"
		then `From the {if crate then crate.Name else "crate"} (Rebirth {object.Unlock or 1}+), or earn it by destroying big buildings`
		elseif object.Source == "Robux" then "Robux"
		elseif object.Source == "Bundle" then "Galaxy Dragon bundle"
		elseif object.Source == "Event" then (if object.Id == "Shark"
			then "Only from the SHARK ATTACK and SHARK & COW PARTY events"
			elseif object.Id == "Cow" then "Only from the COW PARTY and SHARK & COW PARTY events"
			else "Only from ADMIN events")
		else object.Source
end

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- objetos que o jogador já tem (atributo "Wind" do save); o resto aparece em silhueta
local function ownedObjects(): { [string]: any }
	local raw = localPlayer:GetAttribute("Wind")
	if type(raw) ~= "string" then
		return {}
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(data) == "table" and type(data.Owned) == "table" then data.Owned else {}
end

-- destruições até a 1ª cópia (garantia da cidade ou mérito), publicadas junto com o save
local function killCounts(): { [string]: number }
	local raw = localPlayer:GetAttribute("Wind")
	if type(raw) ~= "string" then
		return {}
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(data) == "table" and type(data.Kills) == "table" then data.Kills else {}
end

-- texto que quebra linha: altura estimada pela largura do texto (o painel rola se passar)
local function paragraph(parent: Instance, y: number, w: number, text: string, size: number, color: Color3): number
	local px = math.floor(size * 1.3 + 0.5)
	local lines = math.max(1, math.ceil(UiLayout.textWidth(text, px) / (w * 0.88)))
	local h = lines * (px + 4)
	Menu.paragraph(parent, 0, y, w, h, text, size).TextColor3 = color
	return y + h
end

-- INDEX > OBJECTS: catálogo (72%) + detalhe persistente (28%); no celular estreito, lista e detalhe em etapas.
local function objects(tab: ScrollingFrame)
	local lc = IndexConfig :: any
	tab.ScrollingEnabled = false
	tab.ScrollBarThickness = 0
	tab.CanvasSize = UDim2.new()
	tab.Active = false
	local pane = anchoredPane(tab, "ObjectsContent", 0)
	local list = ObjectDisplay.sorted(WindConfig.Objects, WindConfig.RarityRank)
	local ids = {}
	for _, object in list do
		table.insert(ids, object.Id)
	end
	local selected = 1
	local detailStage = false -- só no estreito: true = mostrando o detalhe
	local scroll = Vector2.zero -- posição da lista, para voltar ao mesmo ponto
	local render: () -> ()

	-- conteúdo do detalhe de um objeto dentro de `body` (largura w); `big` = texto grande do celular
	local function fill(body: GuiObject, w: number, object: WindConfig.Object, entry: Wind.Owned?, big: boolean): number
		local found = entry ~= nil
		local theme = (lc.Rarity :: any)[object.Rarity] or "gray"
		local art = if big then 140 else 96
		local frame = Menu.block(body, theme, (w - art) / 2, 0, art, art, 18)
		local icon = Menu.icon(frame, object.Icon, art / 2, Menu.mid(art), art - 16)
		if not found then
			icon.ImageColor3 = rgb(lc.Silhouette)
		end
		local y = art + 12
		local nameSize = if big then lc.Narrow.Text else 12
		local name = Menu.label(body, w / 2, y + 12, if found then string.upper(object.Name) else "???", nameSize)
		Menu.fitText(name, w)
		y += (if big then 36 else 26)
		local chipH = if big then 40 else 28
		local chip = Menu.block(body, theme, 0, y, w, chipH, 10)
		local chipText = Menu.label(chip, w / 2, Menu.mid(chipH), string.upper(object.Rarity), if big then 15 else 10.5)
		Menu.fitText(chipText, w)
		y += chipH + 8
		local size = if big then lc.Narrow.Text else 11
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local text = if entry then ObjectDisplay.describe(object, entry.Stars, level, true) else "Not found yet"
		y = paragraph(body, y, w, text, size, Color3.new(1, 1, 1)) + 6
		y = paragraph(body, y, w, string.upper(sourceText(object)), size - 1, YELLOW)
		local progress =
			Wind.progress(WindConfig :: any, { Owned = ownedObjects(), Kills = killCounts() } :: any, object.Id)
		if progress and not found then
			y = paragraph(
				body,
				y + 4,
				w,
				`PROGRESS {math.min(progress.Have, progress.Need)}/{progress.Need} DESTROYED`,
				size - 1,
				Color3.new(1, 1, 1)
			)
		end
		return y + 8
	end

	render = function()
		-- guarda a rolagem atual e refaz tudo (mudou o save, a tela ou a etapa)
		local old = pane:FindFirstChild("Catalog")
		if old and old:IsA("ScrollingFrame") then
			scroll = old.CanvasPosition
		end
		for _, child in pane:GetChildren() do
			child:Destroy()
		end
		local owned = ownedObjects()
		local viewport = (Workspace.CurrentCamera :: Camera).ViewportSize
		local narrow = IndexLayout.isNarrow(viewport.X, lc)
		local mode = if narrow then lc.Narrow else lc.Wide
		local progressH = mode.ProgressH
		-- progresso fixo no alto: continua visível enquanto o catálogo rola
		local found = IndexLayout.found(ids, owned)
		local strip = Menu.block(pane, "dark", 6, 0, PW, progressH - 6, 12)
		local stripSize = if narrow then lc.Narrow.Text else 12
		Menu.label(strip, 14, Menu.mid(progressH - 6), `COLLECTED {found}/{#ids}`, stripSize, "l")
		local barW = if narrow then 150 else 130
		local barH = if narrow then 22 else 16
		local track = Menu.block(strip, "navy", PW - barW - 14, (progressH - 6 - barH) / 2, barW, barH, 8)
		if found > 0 then
			Menu.block(track, "green", 0, 0, math.max(barH, math.floor(barW * found / #ids)), barH, 8)
		end
		-- etapa 2 (detalhe no estreito): sem faixa de progresso, o detalhe ganha a altura toda
		local detailOnly = narrow and detailStage
		strip.Visible = not detailOnly
		local top = if detailOnly then 0 else progressH + 4
		local rings: { Frame } = {}

		local function ring(parent: GuiObject): Frame
			local r = Instance.new("Frame")
			r.Name = "Ring"
			r.BackgroundTransparency = 1
			r.Size = UDim2.fromScale(1, 1)
			r.ZIndex = 6
			r.Visible = false
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 14)
			corner.Parent = r
			local stroke = Instance.new("UIStroke")
			stroke.Color = rgb(lc.Select)
			stroke.Thickness = 4
			stroke.Parent = r
			r.Parent = parent
			return r
		end

		local function scrollBox(x: number, w: number, canvasH: number): ScrollingFrame
			local box = verticalPane(pane, "Catalog")
			box.Position = UDim2.fromOffset(x, top)
			box.Size = UDim2.new(0, w, 1, -top)
			box.CanvasSize = UDim2.fromOffset(0, canvasH)
			return box
		end

		if narrow and detailStage then
			-- etapa 2: detalhe sozinho, VOLTAR leva à lista na mesma posição
			local back = Menu.button(pane, "purple", 6, top, 200, mode.BackH, 14, function()
				detailStage = false
				render()
			end)
			Menu.label(back, 100, Menu.mid(mode.BackH), "BACK", mode.Text)
			-- VOLTAR fica numa coluna à esquerda e o detalhe usa a altura toda ao lado (celular deitado é baixo)
			local sideW = 216
			local box = scrollBox(6 + sideW, PW + 6 - sideW, 0)
			box.Name = "Detail"
			local body = Menu.frame(box, 14, 6, PW - sideW - 32, 10)
			local used = fill(body, PW - sideW - 32, list[selected], owned[list[selected].Id], true)
			box.CanvasSize = UDim2.fromOffset(0, used + 12)
			return
		end

		local function pick(i: number)
			selected = i
			for j, r in rings do
				r.Visible = j == i
			end
		end

		if narrow then
			local cells, height = IndexLayout.list(PW - mode.Scroll, #list, mode.RowH, mode.Gap)
			local box = scrollBox(6, PW + 6, height + 4)
			for i, object in list do
				local c = cells[i]
				local have = owned[object.Id] ~= nil
				local row = Menu.button(box, "navy", c.X, c.Y, c.W, c.H, 14, function()
					scroll = box.CanvasPosition
					pick(i)
					detailStage = true
					render()
				end)
				local icon = Menu.icon(row, object.Icon, 46, Menu.mid(c.H), 64)
				if not have then
					icon.ImageColor3 = rgb(lc.Silhouette)
				end
				local name = Menu.label(row, 90, 28, if have then string.upper(object.Name) else "???", mode.Text, "l")
				Menu.fitText(name, c.W - 100)
				name.AnchorPoint = Vector2.new(0, 0.5)
				name.Position = UDim2.fromOffset(90, 28)
				local sub = Menu.label(
					row,
					90,
					60,
					string.upper(object.Rarity) .. (if have then "" else " · NOT FOUND"),
					mode.Text,
					"l",
					rgb(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
				)
				Menu.fitText(sub, c.W - 100)
				sub.AnchorPoint = Vector2.new(0, 0.5)
				sub.Position = UDim2.fromOffset(90, 60)
				table.insert(rings, ring(row))
			end
			pick(selected)
			box.CanvasPosition = scroll
			return
		end

		-- tela larga: catálogo 72% à esquerda, detalhe 28% à direita (fica parado enquanto o catálogo rola)
		local catalog, detail = IndexLayout.split(PW, 100, lc)
		local cells, height = IndexLayout.grid(catalog.W - mode.Scroll, #list, mode.Columns, mode.TileH, mode.Gap)
		local box = scrollBox(6, catalog.W, height + 4)
		local panel = Menu.block(pane, "navy", 6 + detail.X, top, detail.W, 10, 16)
		panel.Size = UDim2.new(0, detail.W, 1, -top)
		local body = verticalPane(panel, "Body")
		body.Position = UDim2.fromOffset(8, 10)
		body.Size = UDim2.new(1, -16, 1, -20)
		body.ScrollBarThickness = 4
		body.ZIndex = 3
		body.Parent = panel
		local function showDetail()
			for _, child in body:GetChildren() do
				child:Destroy()
			end
			local content = Menu.frame(body, 6, 0, detail.W - 28, 10)
			local used = fill(content, detail.W - 28, list[selected], owned[list[selected].Id], false)
			body.CanvasSize = UDim2.fromOffset(0, used + 4)
		end
		for i, object in list do
			local c = cells[i]
			local have = owned[object.Id] ~= nil
			local tile = Menu.button(box, "navy", c.X, c.Y, c.W, c.H, 14, function()
				pick(i)
				showDetail()
			end)
			local icon = Menu.icon(tile, object.Icon, c.W / 2, 30, 48)
			if not have then
				icon.ImageColor3 = rgb(lc.Silhouette)
			end
			local name = Menu.label(tile, c.W / 2, 65, if have then string.upper(object.Name) else "???", 10.5)
			Menu.fitText(name, c.W)
			local rarity = Menu.label(
				tile,
				c.W / 2,
				84,
				string.upper(object.Rarity),
				10.5,
				nil,
				rgb(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
			)
			Menu.fitText(rarity, c.W)
			table.insert(rings, ring(tile))
		end
		pick(selected)
		showDetail()
		box.CanvasPosition = scroll
	end

	render()
	localPlayer:GetAttributeChangedSignal("Wind"):Connect(render)
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		if pane.Visible then
			render()
		end
	end)
	local camera = Workspace.CurrentCamera :: Camera
	local wasNarrow = IndexLayout.isNarrow(camera.ViewportSize.X, IndexConfig :: any)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		local now = IndexLayout.isNarrow(camera.ViewportSize.X, IndexConfig :: any)
		if now ~= wasNarrow then
			wasNarrow = now
			detailStage = false
			render()
		end
	end)
end

function IndexMenu.build(openBundle: (string) -> ()): (Menu.Window, (string?, boolean?) -> ())
	local skillsHeight = (#TornadoConfig.Forms + 1) * 104 + 12
	local window = Menu.window("INDEX", icons.Index, {
		{ Name = "FORMS", Icon = UiConfig.FormIcons.Tornado, Height = 0 },
		{ Name = "REBIRTHS", Icon = UiConfig.Icons.Rebirth, Height = (MAX_REBIRTH_ROWS + 1) * 108 + 10 },
		{ Name = "SKILLS", Icon = icons.Damage, Height = skillsHeight },
		{ Name = "OBJECTS", Icon = icons.Chest, Height = 400 },
	}, 760, 584, "purple")
	local pane = window.Panes[1]
	local tabsHeight = 60
	local formsBody, showForms = anchoredPane(pane, "FormsContent", tabsHeight)
	local skinsBody = Menu.frame(pane, 0, tabsHeight, PW + 12, SkinsMenu.Height)
	skinsBody.Visible = false
	forms(formsBody)
	local showing = false
	local wardrobeOnly = false
	local function active()
		return window.Root.Visible and pane.Visible and showing
	end
	local refresh = SkinsMenu.build(skinsBody, active, function()
		return not wardrobeOnly
	end, openBundle)
	local function showSkins(on: boolean, prefer: string?)
		if showing ~= on then
			pane.CanvasPosition = Vector2.zero
		end
		showing = on
		showForms(not on)
		pane.ScrollingEnabled = on
		pane.ScrollBarThickness = if on then 8 else 0
		skinsBody.Visible = on
		local inset = if wardrobeOnly then 0 else tabsHeight
		skinsBody.Position = UDim2.fromOffset(0, inset)
		pane.CanvasSize = if on then UDim2.fromOffset(0, inset + SkinsMenu.Height) else UDim2.new()
		refresh(prefer)
	end
	local buttons: { TextButton } = {}
	local function choose(on: boolean, prefer: string?)
		showSkins(on, prefer)
		for i, button in buttons do
			Menu.repaint(button, if (i == 2) == on then "purple" else "navy", 12)
		end
	end
	for i, label in { "FORMS", "SKINS" } do
		local button = Menu.button(pane, "navy", 6 + (i - 1) * 272, 4, 264, 48, 12, function()
			choose(i == 2, nil)
		end)
		Menu.label(button, 132, Menu.mid(48), label, 15)
		buttons[i] = button
	end
	local function restrict(only: boolean)
		wardrobeOnly = only
		window.SetTabsVisible(not only)
		for _, button in buttons do
			button.Visible = not only
		end
	end
	choose(false, nil)
	pane:GetPropertyChangedSignal("Visible"):Connect(function()
		refresh(nil)
	end)
	window.Root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Root.Visible and wardrobeOnly then
			restrict(false)
			choose(false, nil)
		else
			refresh(nil)
		end
	end)
	rebirths(window.Panes[2])
	skills(window.Panes[3])
	objects(window.Panes[4])
	return window,
		function(prefer: string?, early: boolean?)
			window.SelectTab(1)
			restrict(early == true)
			choose(true, prefer)
			window.Open()
		end
end

return IndexMenu
