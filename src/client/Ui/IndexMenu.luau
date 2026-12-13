--!strict
-- Janela INDEX: formas (vida, dano, velocidade, tamanho, skill), rebirths, skills e objetos.
-- Todos os números saem das configs do jogo (mudou o balanceamento, o Index muda junto).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local WindConfig = require(Shared.Config.WindConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Tornado = require(Shared.Logic.Tornado)
local Pvp = require(Shared.Logic.Pvp)
local Skills = require(Shared.Logic.Skills)
local Wind = require(Shared.Logic.Wind)

local Menu = require(script.Parent.Menu)

local icons = MonetizationConfig.Icons
local tcfg = TornadoConfig :: Tornado.Config
local PW = 536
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

local FORM_ROWS = math.ceil(#TornadoConfig.Forms / 4) -- botões das formas, 4 por linha
local CARD_Y = 8 -- o cartão de detalhes fica em cima (sempre visível); os botões das formas vêm embaixo
local GRID_Y = CARD_Y + 250 + 14 -- primeira linha de botões

local IndexMenu = {}

local function short(n: number): string
	return if n >= 1000 then string.format("%.1fK", n / 1000) else tostring(math.floor(n + 0.5))
end

local function forms(pane: ScrollingFrame)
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

	local picks: { TextButton } = {}
	local detail = Menu.frame(pane, 0, 0, PW + 12, GRID_Y + FORM_ROWS * 112 + 30)
	local function show(index: number)
		for i, button in picks do
			Menu.repaint(button, if i == index then "purple" else "navy", 14)
		end
		detail:ClearAllChildren()
		local s = stats[index]
		local card = Menu.block(detail, "navy", 6, CARD_Y, PW, 250, 18, true)
		local art = Menu.block(card, "purple", 12, 12, 160, 160, 20)
		Menu.icon(art, UiConfig.FormIcons[s.Name], 80, 78, 142)
		Menu.label(card, 92, 192, `LVL {s.Level}`, 20)
		Menu.label(card, 92, 220, if s.Rebirths == 0 then "FREE" else `REBIRTH {s.Rebirths}`, 14, "c", YELLOW)
		Menu.label(card, 188, 24, string.upper(s.Name), 26, "l")
		local bars = {
			-- vida e dano crescem muito rápido: a barra usa raiz para as primeiras formas aparecerem
			{ "HP", s.Hp / best.Hp, 0.35, "red", short(s.Hp) },
			{ "DAMAGE/S", s.Dps / best.Dps, 0.35, "orange", short(s.Dps) },
			{ "SPEED", s.Speed / best.Speed, 1, "green", string.format("%.1f", s.Speed) },
			{ "SIZE", s.Size / best.Size, 1, "purple", short(s.Size) },
		}
		for j, bar in bars do
			local y = 50 + (j - 1) * 36
			Menu.label(card, 188, y + 13, bar[1] :: string, 14, "l")
			local track = Menu.block(card, "dark", 306, y, 140, 26, 9)
			local part = math.max(0.1, (bar[2] :: number) ^ (bar[3] :: number))
			Menu.block(track, bar[4] :: string, 0, 0, math.floor(140 * part), 26, 9)
			Menu.label(card, 456, y + 13, bar[5] :: string, 15, "l")
		end
		local skill = Menu.block(card, "navy", 188, 196, PW - 202, 44, 12)
		Menu.icon(skill, icons.Damage, 24, 22, 34)
		Menu.label(skill, 50, 22, `{string.upper(s.Skill.Name)} · {s.Skill.Cooldown}s`, 14, "l")
	end
	for index, s in stats do
		local button = Menu.button(
			pane,
			"navy",
			6 + ((index - 1) % 4) * 134,
			GRID_Y + ((index - 1) // 4) * 112,
			126,
			104,
			14,
			function()
				show(index)
			end
		)
		Menu.icon(button, UiConfig.FormIcons[s.Name], 63, 36, 64)
		-- nome em até 2 linhas (quebra nos espaços; palavra única longa cabe em 1 linha)
		local name = Menu.label(button, 63, 85, string.upper(BUTTON_NAMES[s.Name] or s.Name), 10.5)
		name.AutomaticSize = Enum.AutomaticSize.None
		name.Size = UDim2.fromOffset(120, 34)
		name.TextWrapped = true
		name.TextScaled = true -- encolhe só o necessário para caber em 2 linhas
		local limit = name:FindFirstChildOfClass("UITextSizeConstraint") -- o piso padrão do Style.heavy é 14: não encolhia
		if limit then
			limit.MinTextSize = 8
			limit.MaxTextSize = 14
		end
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		table.insert(picks, button)
	end
	Menu.label(pane, PW / 2, GRID_Y + FORM_ROWS * 112 + 12, "Stats at the level where the form unlocks", 12, "c", LIGHT)
	show(1)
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

local function objects(pane: ScrollingFrame)
	for index, object in WindConfig.Objects do
		local how = if object.Source == "City"
			then "Drops in the city"
			elseif object.Source == "Robux" then "Robux"
			elseif object.Source == "Bundle" then "Galaxy Dragon bundle"
			elseif object.Source == "Event" then (if object.Id == "Shark"
				then "Only from the SHARK ATTACK and SHARK & COW PARTY events"
				elseif object.Id == "Cow" then "Only from the COW PARTY and SHARK & COW PARTY events"
				else "Only from ADMIN events")
			else object.Source
		local x, y = 6 + ((index - 1) % 2) * 268, 6 + ((index - 1) // 2) * 108
		local card = Menu.block(pane, if object.Source == "City" then "navy" else "purple", x, y, 260, 100, 14)
		Menu.icon(card, object.Icon, 38, 40, 60)
		Menu.label(card, 76, 18, string.upper(object.Name), 15, "l")
		local text = Menu.paragraph(card, 76, 34, 176, 38, object.Text, 11.5)
		text.TextColor3 = Color3.new(1, 1, 1)
		Menu.label(card, 76, 74, string.upper(how), 11, "l", YELLOW)
	end
end

function IndexMenu.build(): Menu.Window
	local skillsHeight = (#TornadoConfig.Forms + 1) * 104 + 12
	local objectsHeight = math.ceil(#WindConfig.Objects / 2) * 108 + 12
	local window = Menu.window("INDEX", icons.Index, {
		{ Name = "FORMS", Icon = UiConfig.FormIcons.Tornado, Height = GRID_Y + FORM_ROWS * 112 + 40 },
		{ Name = "REBIRTHS", Icon = icons.Arrows, Height = (MAX_REBIRTH_ROWS + 1) * 108 + 10 },
		{ Name = "SKILLS", Icon = icons.Damage, Height = skillsHeight },
		{ Name = "OBJECTS", Icon = icons.Chest, Height = objectsHeight },
	}, 760, 584, "purple")
	forms(window.Panes[1])
	rebirths(window.Panes[2])
	skills(window.Panes[3])
	objects(window.Panes[4])
	return window
end

return IndexMenu
