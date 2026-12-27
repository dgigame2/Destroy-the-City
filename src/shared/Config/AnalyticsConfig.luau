--!strict
-- Métricas (AnalyticsService): funis na ordem dos acontecimentos, do carregamento ao rebirth 10, e economia de Scrap/Gears.
-- Só o servidor envia, e só em jogo publicado (no Studio some sem erro). Limite do Roblox: 120 + 20 x CCU eventos/min.
local minutes = table.freeze({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 20, 25, 30, 40, 50, 60, 90, 120 })

local start = { "Joined", "Loading done", "First building", "Level 2", "Level 3", "Level 4" }
table.insert(start, "New tornado closed") -- fechou a carta NEW TORNADO UNLOCKED! do nível 4
table.insert(start, "Rewards closed") -- fechou a janela que abre sozinha no fim do tutorial
for level = 5, 14 do
	table.insert(start, "Level " .. level)
end
table.insert(start, "Rebirth 1")

-- Todo nível de todo rebirth (nível máximo = 14 + rebirths): 195 passos. O teto é 100 por funil, então são dois.
local first, second = {}, {}
for rebirth = 1, 10 do
	for level = 1, 14 + rebirth do
		table.insert(if #first < 100 then first else second, `R{rebirth} Lv{level}`)
	end
end

local function funnel(name: string, steps: { string })
	return table.freeze({ Name = name, Steps = table.freeze(steps) })
end

return table.freeze({
	-- Funis (uma vez por jogador), numerados na ordem em que acontecem. O Roblox aceita NO MÁXIMO 10 funis de 100 passos:
	-- estes 9 + Crates usam os 10. Pular um passo marca os anteriores como feitos, por isso ação que dá para pular (PULL,
	-- skill, caixa, Gears, quest) tem funil próprio, e o servidor só manda um passo quando o anterior aconteceu.
	Funnels = table.freeze({
		funnel("1 Start", start),
		funnel("2 PULL lesson", { "PULL shown", "PULL used" }),
		funnel("3 SKILL lesson", { "SKILL shown", "SKILL used" }),
		funnel("4 Objects guide", {
			"Rebirth 1",
			"Opened OBJECTS",
			"Bought crate",
			"Crate animation done",
			"Passed crate result", -- clicou em SEE MY OBJECT (ou NEXT)
			"Equipped object",
			"Closed OBJECTS",
		}),
		funnel("5 First quest", { "Rebirth 1", "Opened QUESTS", "Quest collected" }),
		funnel("6 Levels R1 to R6", first),
		funnel(
			"7 Gears guide",
			{ "Rebirth 2", "Opened OBJECTS", "Picked object", "Upgraded object", "Closed OBJECTS" }
		),
		funnel("9 Levels R6 to R10", second),
		-- loja: abriu uma janela ou oferta -> o Roblox abriu a compra -> comprou
		funnel("Shop", { "Looked", "Prompted", "Bought" }),
	}),
	-- A caixa de cada rebirth: uma volta do funil por caixa. No painel, separar por Custom Field 1 ("R3 Airport").
	Crates = funnel("8 Crates", { "Unlocked", "Bought" }),
	-- Passos que só o cliente vê (remote Track, "Guide"): só valem logo depois do passo anterior do funil.
	ClientSteps = table.freeze({
		"PULL shown",
		"SKILL shown",
		"New tornado closed",
		"Rewards closed",
		"Crate animation done",
		"Passed crate result",
		"Opened QUESTS",
		"Picked object",
		"Closed OBJECTS",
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
	PlayMinutes = minutes, -- marcas do "First Minute"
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
