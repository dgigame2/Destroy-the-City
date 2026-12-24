--!strict
-- Métricas (AnalyticsService): funil do início ao rebirth 10 e economia de Scrap/Gears.
-- Só o servidor envia, e só em jogo publicado (no Studio some sem erro). Limite do Roblox: 120 + 20 x CCU eventos/min.
-- Contadores: passo "<nome><n>" quando o jogador faz a ação pela n-ésima vez na sessão.
local function counter(name: string, prefix: string, marks: { number })
	local steps = {}
	for _, mark in marks do
		table.insert(steps, prefix .. mark)
	end
	return table.freeze({ Name = name, Counter = prefix, Steps = table.freeze(steps) })
end

local minutes = table.freeze({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 20, 25, 30, 40, 50, 60, 90, 120 })
-- Progress: 100 passos (o teto do Roblox por funil), na ORDEM em que o jogo obriga: entrada, barra do nível 1,
-- cada nível, cada rebirth. Passo fora de ordem não entra aqui: o Roblox marca os anteriores e o número mente.
local progress = { "Joined", "SaveLoaded", "Spawned", "GameplayReady", "FirstMove", "FirstDamage", "FirstDestroy" }
for _, name in { "Xp25", "Xp50", "Xp75", "BarFull" } do
	table.insert(progress, name)
end
for level = 2, 14 do
	table.insert(progress, "Level" .. level)
	if level <= 5 then
		table.insert(progress, `Level{level} Half`)
	end
end
for rebirth = 1, 10 do
	table.insert(progress, "Rebirth" .. rebirth)
	if rebirth <= 4 then -- nível máximo = 14 + rebirths
		for level = 2, 14 + rebirth do
			table.insert(progress, `R{rebirth} Level{level}`)
		end
	end
end
table.freeze(progress)

return table.freeze({
	-- Funis (uma vez por jogador). Ordem = número do passo; passar um passo marca os anteriores.
	-- O Roblox aceita NO MÁXIMO 10 funis (100 passos cada) e os 10 estão usados: ação nova vai como passo ou como
	-- "First" (abaixo), não como funil. FirstCrate é à parte: quem não compra caixa também chega ao rebirth 2.
	Funnels = table.freeze({
		table.freeze({ Name = "Progress", Steps = progress }),
		-- Só quem nunca jogou (veterano não conta): onde o novato para nos primeiros minutos. Cada passo sai também como
		-- evento TutorialStep, com os segundos desde a entrada, o aparelho e TutorialConfig.Version.
		table.freeze({
			Name = "Newcomer",
			Newcomer = true,
			Steps = table.freeze({
				"SaveLoaded",
				"Spawned",
				"GameplayReady",
				"FirstMove",
				"FirstDamage",
				"FirstDestroy",
				"BarFull",
				"Level2",
				"Level4",
				"Level5",
				"Level6",
				"Level8",
				"Level10",
				"Level12",
				"Rebirth1",
			}),
		}),
		table.freeze({ Name = "FirstCrate", Steps = table.freeze({ "Rebirth1", "FirstCrate" }) }),
		-- loja: abriu uma janela ou oferta -> o Roblox abriu a compra -> comprou
		table.freeze({ Name = "Shop", Steps = table.freeze({ "Looked", "Prompted", "Bought" }) }),
		counter("Playtime", "Min", minutes), -- minutos na 1ª visita
		counter("Destroys", "Destroy", { 1, 3, 5, 10, 15, 25, 50, 75, 100, 150, 250, 500, 1000, 2500, 5000 }),
		counter("Skills", "Skill", { 1, 2, 3, 5, 10, 15, 25, 50, 75, 100 }),
		counter("Pulls", "Pull", { 1, 2, 3, 5, 10, 25, 50, 100, 250 }),
		counter("Orbs", "Orb", { 1, 3, 5, 10, 25, 50, 100, 250, 500 }),
		counter("Kills", "Kill", { 1, 2, 3, 5, 10, 25, 50, 100 }),
	}),
	-- "First": a 1ª vez de CADA ação na sessão (botão, menu, tipo de construção, nível...), com os segundos desde a
	-- entrada. Fora as ações contadas, vale a 1ª mudança destes atributos do jogador:
	Firsts = table.freeze({
		"TutorialDone",
		"TutorialSkillContact",
		"WindEquipped",
		"Settings",
		"NameTag",
		"AutoCrate",
		"Scrap",
		"Gears",
	}),
	FirstPerMinute = 60, -- fila do "First" (+ FirstPerPlayer por jogador): segura o limite de 120 + 20 x CCU
	FirstPerPlayer = 8,
	PlayMinutes = minutes,
	-- contadores soltos (menu aberto, oferta, compra, skill...): saem juntos; o teto segura o limite de eventos
	CountSeconds = 60,
	CountMax = 8, -- eventos diferentes por jogador a cada envio
	ClientEvents = table.freeze({ Menu = true, Offer = true, Prompt = true, Click = true }), -- o que o cliente pode pedir
	ClientRate = 5, -- pedidos do cliente por segundo
	ClientBurst = 20,
	MoveStuds = 4, -- andar isto desde que ganhou o controle = FirstMove
	FunnelSession = "first", -- id fixo: o funil conta só a 1ª vez de cada jogador
	-- Economia: atributo do jogador = moeda. Ganhos/gastos somam e saem juntos a cada FlushSeconds (e ao sair).
	Currencies = table.freeze({ Scrap = "Scrap", Gears = "Gears" }),
	FlushSeconds = 30,
})
