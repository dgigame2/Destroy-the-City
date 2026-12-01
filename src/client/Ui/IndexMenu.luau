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
local LIGHT = Color3.fromRGB(191, 230, 255)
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
}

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
	local detail = Menu.frame(pane, 0, 0, PW + 12, 460)
	local function show(index: number)
		for i, button in picks do
			Menu.repaint(button, if i == index then "cyan" else "navy", 14)
		end
		detail:ClearAllChildren()
		local s = stats[index]
		local card = Menu.block(detail, "navy", 6, 210, PW, 218, 18, true)
		local art = Menu.block(card, "cyan", 12, 12, 148, 148, 20)
		Menu.icon(art, UiConfig.FormIcons[s.Name], 74, 72, 130)
		Menu.label(card, 86, 178, `LVL {s.Level}`, 17)
		Menu.label(card, 86, 200, if s.Rebirths == 0 then "FREE" else `REBIRTH {s.Rebirths}`, 12, "c", YELLOW)
		Menu.label(card, 174, 22, string.upper(s.Name), 22, "l")
		local bars = {
			-- vida e dano crescem muito rápido: a barra usa raiz para as primeiras formas aparecerem
			{ "HP", s.Hp / best.Hp, 0.35, "red", short(s.Hp) },
			{ "DAMAGE/S", s.Dps / best.Dps, 0.35, "orange", short(s.Dps) },
			{ "SPEED", s.Speed / best.Speed, 1, "green", string.format("%.1f", s.Speed) },
			{ "SIZE", s.Size / best.Size, 1, "purple", short(s.Size) },
		}
		for j, bar in bars do
			local y = 42 + (j - 1) * 32
			Menu.label(card, 174, y + 12, bar[1] :: string, 12, "l")
			local track = Menu.block(card, "dark", 256, y, 200, 24, 9)
			local part = math.max(0.1, (bar[2] :: number) ^ (bar[3] :: number))
			Menu.block(track, bar[4] :: string, 0, 0, math.floor(200 * part), 24, 9)
			Menu.label(card, 466, y + 12, bar[5] :: string, 13, "l")
		end
		local skill = Menu.block(card, "navy", 174, 174, PW - 188, 34, 10)
		Menu.icon(skill, icons.Damage, 20, 16, 30)
		Menu.label(skill, 42, 16, `{string.upper(s.Skill.Name)} · {s.Skill.Cooldown}s`, 12, "l")
	end
	for index, s in stats do
		local button = Menu.button(
			pane,
			"navy",
			6 + ((index - 1) % 4) * 134,
			4 + ((index - 1) // 4) * 100,
			126,
			92,
			14,
			function()
				show(index)
			end
		)
		Menu.icon(button, UiConfig.FormIcons[s.Name], 63, 36, 68)
		Menu.label(button, 63, 75, string.upper(s.Name), 9.5)
		table.insert(picks, button)
	end
	Menu.label(pane, PW / 2, 444, "Stats at the level where the form unlocks", 11, "c", LIGHT)
	show(1)
end

local MAX_REBIRTH_ROWS = 4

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
		local card = Menu.block(pane, colors[r + 1], 6, 6 + r * 82, PW, 72, 16, true)
		Menu.label(card, 30, 35, tostring(r), 30)
		local function chip(x: number, w: number, text: string)
			local box = Menu.block(card, "navy", x, 8, w, 26, 8)
			Menu.label(box, w / 2, 12, text, 11)
		end
		chip(60, 120, `MAX LVL {max}`)
		chip(186, 78, `XP {short(Tornado.xpFor(tcfg, 1, r))}x`)
		chip(270, 108, string.format("DMG %.1fx", Tornado.dps(tcfg, 1, r) / Tornado.dps(tcfg, 1, 0)))
		local gears = Wind.gearsForRebirth(WindConfig :: any, r, 1)
		if r > 0 and gears > 0 then
			local box = Menu.block(card, "navy", 384, 8, 70, 26, 8)
			Menu.icon(box, icons.Gear, 15, 12, 22)
			Menu.label(box, 46, 12, `+{gears}`, 11)
		end
		local unlocks = {}
		if r == WindConfig.UnlockRebirths then
			table.insert(unlocks, "OBJECTS")
		end
		if r == WindConfig.GearsUnlock then
			table.insert(unlocks, "GEARS")
		end
		local extra = if #unlocks > 0 then "  +  " .. table.concat(unlocks, " & ") else ""
		Menu.label(card, 62, 52, "NEW: " .. string.upper(table.concat(new, ", ")) .. extra, 9, "l", YELLOW)
		for k = 1, math.min(2, #new) do
			local name = new[#new - k + 1]
			Menu.icon(card, UiConfig.FormIcons[name], PW - 30 - (k - 1) * 44, 34, 46)
		end
	end
end

local function skills(pane: ScrollingFrame)
	for index, form in TornadoConfig.Forms do
		local _, skill = Skills.forForm(SkillConfig, index)
		local card = Menu.block(pane, "navy", 6, 6 + (index - 1) * 80, PW, 70, 16)
		Menu.icon(card, UiConfig.FormIcons[form.Name], 36, 33, 56)
		Menu.label(card, 74, 17, string.upper(skill.Name), 16, "l")
		Menu.label(card, 74, 37, DESCRIPTIONS[index] or "", 11, "l", LIGHT)
		Menu.label(card, 74, 54, string.upper(form.Name), 10, "l", YELLOW)
		local time = Menu.block(card, "orange", PW - 90, 18, 76, 32, 10)
		Menu.label(time, 38, 15, `{skill.Cooldown}s`, 15)
	end
	local y = 6 + #TornadoConfig.Forms * 80
	local card = Menu.block(pane, "cyan", 6, y, PW, 70, 16)
	Menu.icon(card, icons.Blast, 36, 33, 56)
	Menu.label(card, 74, 22, "BLAST (ALL FORMS)", 16, "l")
	Menu.label(
		card,
		74,
		46,
		`Hits rivals for {math.floor(PvpConfig.Burst.HpShare * 100 + 0.5)}% of your max HP and damages buildings`,
		10,
		"l"
	)
end

local function objects(pane: ScrollingFrame)
	for index, object in WindConfig.Objects do
		local how = if object.Source == "City"
			then "Drops in the city"
			elseif object.Source == "Robux" then "Robux"
			elseif object.Source == "Bundle" then "Galaxy Dragon bundle"
			else object.Source
		local x, y = 6 + ((index - 1) % 2) * 268, 6 + ((index - 1) // 2) * 80
		local card = Menu.block(pane, if object.Source == "City" then "navy" else "purple", x, y, 260, 70, 14)
		Menu.icon(card, object.Icon, 36, 33, 56)
		Menu.label(card, 70, 17, string.upper(object.Name), 14, "l")
		Menu.label(card, 70, 37, object.Text, 10, "l")
		Menu.label(card, 70, 54, string.upper(how), 9, "l", YELLOW)
	end
end

function IndexMenu.build(): Menu.Window
	local skillsHeight = (#TornadoConfig.Forms + 1) * 80 + 12
	local objectsHeight = math.ceil(#WindConfig.Objects / 2) * 80 + 12
	local window = Menu.window("INDEX", icons.Star, {
		{ Name = "FORMS", Icon = UiConfig.FormIcons.Tornado, Height = 460 },
		{ Name = "REBIRTHS", Icon = icons.Arrows, Height = (MAX_REBIRTH_ROWS + 1) * 82 + 10 },
		{ Name = "SKILLS", Icon = icons.Damage, Height = skillsHeight },
		{ Name = "OBJECTS", Icon = icons.Chest, Height = objectsHeight },
	}, 760, 584)
	forms(window.Panes[1])
	rebirths(window.Panes[2])
	skills(window.Panes[3])
	objects(window.Panes[4])
	return window
end

return IndexMenu
