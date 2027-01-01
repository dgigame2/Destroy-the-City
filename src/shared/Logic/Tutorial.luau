--!strict
-- Passos do tutorial do core loop e dica de "parado" (puro, testável no Lune; o TutorialClient desenha).
-- Passos: destroy (1ª destruição) -> fill (encher a barra) -> evolve (tocar EVOLVE) -> recap (resumo) -> play (níveis
-- seguintes, joga em paz com dicas curtas) -> off ao chegar no RevealLevel. O save só guarda `Done` (sobe e nunca desce).
-- Quem já fez nunca vê o tutorial de novo.

local UiLayout = require("./UiLayout")
local Wind = require("./Wind")

local Tutorial = {}

export type Stage = "off" | "destroy" | "fill" | "evolve" | "recap" | "play"

export type State = {
	Done: boolean, -- tutorial acabou (chegou ao RevealLevel, rebirth, ou save antigo)
	Evolved: boolean, -- evoluiu nesta sessão (mostra o resumo depois de cada EVOLVE)
	RecapElapsed: number, -- segundos desde o último EVOLVE
	Destroyed: boolean, -- destruiu algo nesta sessão
	CanEvolve: boolean,
	Level: number,
	Xp: number,
}

-- Não manda abrir uma caixa paga se ela estiver indisponível ou se faltar Scrap.
function Tutorial.objectTip(
	onFirstUnlock: boolean,
	equipped: boolean,
	owned: boolean,
	restricted: boolean,
	affordable: boolean
): ("equip" | "crate" | "scrap")?
	if not onFirstUnlock or equipped then
		return nil
	end
	if owned then
		return "equip"
	end
	if restricted then
		return nil
	end
	return if affordable then "crate" else "scrap"
end

function Tutorial.affordableCrate(
	cfg: Wind.Config,
	rebirths: number,
	scrap: number,
	legacy: boolean,
	restricted: boolean
): Wind.Crate?
	if restricted then
		return nil
	end
	local access = { Legacy = legacy, Scrap = scrap }
	for _, crate in cfg.Crates do
		if Wind.cratePurchaseCost(cfg, access :: any, crate, 1, rebirths) then
			return crate
		end
	end
	return nil
end

function Tutorial.gearUpgradeReady(cfg: Wind.Config, rebirths: number, gears: number, owned: any): boolean
	if not Wind.unlocked(cfg, rebirths) or not Wind.gearsUnlocked(cfg, rebirths) or type(owned) ~= "table" then
		return false
	end
	for id, item in owned do
		if
			type(id) == "string"
			and type(item) == "table"
			and type(item.Stars) == "number"
			and Wind.starUpgradeCost(cfg, id, item.Stars, gears)
		then
			return true
		end
	end
	return false
end

function Tutorial.introDone(key: string, objectsOpened: boolean, questsOpened: boolean, gearsUpgraded: boolean): boolean
	if key == "Objects" then
		return objectsOpened
	elseif key == "Quests" then
		return questsOpened
	elseif key == "Gears" then
		return gearsUpgraded
	end
	return false
end

-- Tutorial já feito ao carregar? `flag` = o salvo (nil = save antigo sem o campo: quem passou do nível 1 já sabe jogar).
-- Chegar ao RevealLevel ou fazer rebirth também conta (o servidor marca nessa hora).
function Tutorial.doneAtLoad(flag: boolean?, level: number, rebirths: number, revealLevel: number): boolean
	return flag == true or rebirths > 0 or level >= revealLevel or (flag == nil and level > 1)
end

-- Em qual passo está. Feito (Done): off. A barra cheia sempre pede EVOLVE; depois de cada EVOLVE, o resumo.
function Tutorial.stage(s: State, recapSeconds: number): Stage
	if s.Done then
		return "off"
	end
	if s.CanEvolve then
		return "evolve"
	end
	if s.Evolved and s.RecapElapsed < recapSeconds then
		return "recap"
	end
	if s.Level > 1 then
		return "play"
	end
	-- destruiu ou já tem XP (orb conta): hora de encher a barra
	if s.Destroyed or s.Xp > 0 then
		return "fill"
	end
	return "destroy"
end

-- UIs liberadas no nível `level`, t segundos depois do fim do resumo. Lista de chaves, na ordem do Config.
function Tutorial.unlocked(
	schedule: { { Key: string, Level: number, At: number } },
	t: number,
	level: number
): { string }
	local out = {}
	for _, item in schedule do
		if t >= item.At and level >= item.Level then
			table.insert(out, item.Key)
		end
	end
	return out
end

-- Dica de parado: ainda parado há `still` s, nos primeiros níveis, sem menu aberto. No tutorial só no "fill"/"play"
-- (no "destroy" as setas no chão já guiam; no "evolve"/"recap" o objetivo é o botão).
function Tutorial.shouldHint(
	still: number,
	stillSeconds: number,
	level: number,
	maxLevel: number,
	menuOpen: boolean,
	stage: Stage
): boolean
	return (stage == "off" or stage == "fill" or stage == "play")
		and not menuOpen
		and level <= maxLevel
		and still >= stillSeconds
end

-- Parado ou não: a distância andada desde a última amostra só conta acima do limite (ruído do tornado).
function Tutorial.moved(dx: number, dz: number, minDistance: number): boolean
	return dx * dx + dz * dz >= minDistance * minDistance
end

-- Cada alvo conta somente enquanto permanece no conjunto de contatos do jogador.
-- Começa na primeira amostra, não credita o tempo antes de encostar.
function Tutorial.skillContact(
	previous: { [number]: number }?,
	targets: { number },
	now: number,
	seconds: number
): ({ [number]: number }, boolean)
	local current = {}
	for _, id in targets do
		local since = (previous and previous[id]) or now
		if now - since >= seconds then
			return {}, true
		end
		current[id] = since
	end
	return current, false
end

-- Qual ataque ensinar agora (um por vez, na ordem PULL -> skill). `Pull`/`Skill` = dá para ensinar já; `Started` = a dica
-- já está na tela e vai até o fim; `PullDone` = usou o PULL ou o tempo da dica dele acabou (só aí vem a skill).
function Tutorial.attackLesson(s: {
	Pull: boolean,
	PullStarted: boolean,
	PullDone: boolean,
	Skill: boolean,
	SkillStarted: boolean,
}): ("pull" | "skill")?
	if not s.PullDone then
		return if s.Pull or s.PullStarted then "pull" else nil
	end
	return if s.Skill or s.SkillStarted then "skill" else nil
end

-- Orb ou construção? Distâncias em studs (nil = não existe). Orb ganha se estiver até `ratio` x a distância
-- da construção (orb dá XP mais rápido e quase sempre está perto). "none" se não há nenhuma.
function Tutorial.hintKind(orbDist: number?, buildingDist: number?, ratio: number): "orb" | "building" | "none"
	if orbDist and buildingDist then
		return if orbDist <= buildingDist / ratio then "orb" else "building"
	end
	if orbDist then
		return "orb"
	end
	if buildingDist then
		return "building"
	end
	return "none"
end

-- Seta presa na borda: (sx, sy) é onde o alvo cai na tela (pode estar fora). Devolve o ponto dentro do retângulo
-- [margin, w-margin] x [margin, maxY] e o ângulo (graus, 0 = aponta para cima, horário) para o alvo.
-- maxY mantém a seta longe do analógico e do pulo (embaixo).
function Tutorial.edgeArrow(
	w: number,
	h: number,
	sx: number,
	sy: number,
	margin: number,
	maxY: number
): (number, number, number)
	local cx, cy = w / 2, h / 2
	local dx, dy = sx - cx, sy - cy
	local angle = math.deg(math.atan2(dx, -dy))
	local halfW, halfH = cx - margin, (maxY - margin) / 2
	local midY = margin + halfH
	local ox, oy = sx - cx, sy - midY
	local k = math.max(math.abs(ox) / halfW, math.abs(oy) / halfH, 1)
	return cx + ox / k, midY + oy / k, angle
end

-- Lugar do banner: centralizado em x, topo em `topY`; encolhe (até minK) e/ou anda para a direita até não
-- cobrir o analógico nem o pulo (zones), nem os botões do HUD em `avoid`. Devolve x do centro, topo y, escala k, ou nil se nem no mínimo cabe.
-- `center` (toque): nunca sai do centro; encolhe para acabar acima do tornado (no máximo até minK). As zonas não
-- contam: o texto não pega toque e no meio da tela não cobre o desenho do analógico nem o pulo.
function Tutorial.place(
	viewW: number,
	viewH: number,
	topY: number,
	w: number,
	h: number,
	maxK: number,
	minK: number,
	gap: number,
	pad: number,
	avoid: { UiLayout.Rect }?,
	center: boolean?
): (number?, number, number)
	local zones = UiLayout.touchZones(viewW, viewH, pad)
	local k = maxK
	if center then
		local zoneTop = viewH * 0.42 -- o tornado começa aqui
		k = math.clamp((zoneTop - topY) / h, minK, maxK)
		zones = {}
	end
	while k >= minK - 1e-6 do
		local bw, bh = w * k, h * k
		local x0 = (viewW - bw) / 2
		-- candidatos: centro e logo à direita de cada zona
		local candidates = { x0 }
		if not center then
			for _, z in zones do
				table.insert(candidates, z.X1 + gap)
			end
		end
		for _, cx0 in candidates do
			if cx0 >= gap and cx0 + bw <= viewW - gap then
				local r = UiLayout.rect(cx0, topY, bw, bh)
				local hit = false
				for _, z in zones do
					if UiLayout.intersects(r, z, gap) then
						hit = true
						break
					end
				end
				for _, box in avoid or {} do
					hit = hit or UiLayout.intersects(r, box, gap / 2)
				end
				if not hit then
					return cx0 + bw / 2, topY, k
				end
			end
		end
		k -= 0.05
	end
	return nil, topY, minK
end

-- Micro tutorial de orb: orb do tipo ainda não ensinado, a até `radius` studs, nos primeiros níveis, fora do
-- "destroy"/"evolve"/"recap" (lá o objetivo é outro).
function Tutorial.orbTip(
	level: number,
	maxLevel: number,
	dist: number?,
	radius: number,
	seen: boolean,
	stage: Stage
): boolean
	return dist ~= nil
		and dist <= radius
		and not seen
		and level <= maxLevel
		and (stage == "fill" or stage == "play" or stage == "off")
end

-- Seta em cima da construção mais perto que este nível já quebra: na 1ª destruição e enquanto enche a barra nos
-- primeiros níveis (no "evolve"/"recap" o objetivo é outro).
function Tutorial.guides(stage: Stage, level: number, maxLevel: number): boolean
	return stage == "destroy" or ((stage == "fill" or stage == "play") and level <= maxLevel)
end

-- Casa de verdade? O nome do modelo contém "house", fora os de `notHouse` (Warehouse, Doghouse...).
function Tutorial.isHouse(template: string, notHouse: { [string]: boolean }): boolean
	return string.find(string.lower(template), "house", 1, true) ~= nil and not notHouse[template]
end

-- Alvo do guia numa lista do mais perto ao mais longe: o 1º se já está ao alcance (`touch` studs); senão a 1ª casa;
-- sem casa, o 1º. Devolve o índice, nil = lista vazia.
function Tutorial.guidePick(list: { { House: boolean, Dist: number } }, touch: number): number?
	if #list == 0 then
		return nil
	end
	if list[1].Dist > touch then
		for i, item in list do
			if item.House then
				return i
			end
		end
	end
	return 1
end

export type OrbInfo = {
	Name: string,
	Kind: string?,
	Seconds: number?,
	Label: string?,
	Storm: boolean?,
}

-- O que a orb faz. A de XP não diz número (o ganho já flutua na tela, com os bônus); a de buff usa os do OrbConfig.
-- `buffTime` = multiplicador de duração dos buffs do jogador (VIP).
function Tutorial.orbText(orb: OrbInfo, buffTime: number): string
	if orb.Kind then
		local name = if orb.Storm then "STORM ORB" else "BOOST ORB"
		return `{name}: {orb.Label or orb.Name} FOR {math.floor((orb.Seconds or 0) * buffTime + 0.5)}s`
	end
	local rarity = if orb.Name == "Common" then "" else string.upper(orb.Name) .. " "
	return `{rarity}XP ORB: FILLS YOUR BAR`
end

-- Apresentações que um rebirth abre: as de `Rebirth` em (before, after]. Só na passagem (quem entra já com o rebirth
-- não vê de novo). Lista na ordem do Config.
function Tutorial.intros(list: { { Rebirth: number } }, before: number, after: number): { number }
	local out = {}
	for i, item in list do
		if item.Rebirth > before and item.Rebirth <= after then
			table.insert(out, i)
		end
	end
	return out
end

export type Rect = { X: number, Y: number, W: number, H: number }

-- FOCO: caixa do anel = alvo (x, y, w, h) + pad, cortada na tela e em pixels inteiros.
function Tutorial.focusHole(vw: number, vh: number, x: number, y: number, w: number, h: number, pad: number): Rect
	local x0, y0 = math.clamp(math.floor(x - pad), 0, vw), math.clamp(math.floor(y - pad), 0, vh)
	local x1, y1 = math.clamp(math.ceil(x + w + pad), x0, vw), math.clamp(math.ceil(y + h + pad), y0, vh)
	return { X = x0, Y = y0, W = x1 - x0, H = y1 - y0 }
end

-- Seta do FOCO (centro ax, ay; rotação do "▼": 0 aponta para baixo, 180 para cima, 90 para a esquerda, -90 para a
-- direita) e legenda (centro cx, cy) do lado do buraco com mais espaço: embaixo ou em cima; se não couber, do lado.
-- `beside`: sempre do lado (o que está em cima do botão precisa ficar à vista).
function Tutorial.focusArrow(
	vw: number,
	vh: number,
	hole: Rect,
	size: number,
	capW: number,
	capH: number,
	gap: number,
	beside: boolean?,
	centered: boolean?
): (number, number, number, number, number)
	local midX, midY = hole.X + hole.W / 2, hole.Y + hole.H / 2
	local function clampX(x: number, half: number): number
		return math.clamp(x, half + gap, math.max(half + gap, vw - half - gap))
	end
	local need = gap * 3 + size + capH
	local below, above = vh - (hole.Y + hole.H), hole.Y
	-- No cartão de caixa, seta e legenda compartilham o mesmo eixo.
	if centered and math.max(below, above) >= need then
		local x = clampX(midX, math.max(size, capW) / 2)
		if below >= above then
			local ay = hole.Y + hole.H + gap + size / 2
			return x, ay, 180, x, ay + size / 2 + gap + capH / 2
		end
		local ay = hole.Y - gap - size / 2
		return x, ay, 0, x, ay - size / 2 - gap - capH / 2
	end
	if not beside and math.max(below, above) >= need then
		if below >= above then
			local ay = hole.Y + hole.H + gap + size / 2
			return clampX(midX, size / 2), ay, 180, clampX(midX, capW / 2), ay + size / 2 + gap + capH / 2
		end
		local ay = hole.Y - gap - size / 2
		return clampX(midX, size / 2), ay, 0, clampX(midX, capW / 2), ay - size / 2 - gap - capH / 2
	end
	-- do lado: seta encostada no buraco, legenda embaixo da seta (ou em cima, se não couber)
	local right, left = vw - (hole.X + hole.W), hole.X
	local ax, rot
	if right >= left then
		ax, rot = hole.X + hole.W + gap + size / 2, 90
	else
		ax, rot = hole.X - gap - size / 2, -90
	end
	local ay = math.clamp(midY, size / 2 + gap, math.max(size / 2 + gap, vh - size / 2 - gap))
	local cy = ay + size / 2 + gap + capH / 2
	if cy + capH / 2 > vh - gap then
		cy = ay - size / 2 - gap - capH / 2
	end
	local cx = if rot == 90
		then math.max(ax - size / 2 + capW / 2, hole.X + hole.W + gap + capW / 2)
		else math.min(ax + size / 2 - capW / 2, hole.X - gap - capW / 2)
	return ax, ay, rot, clampX(cx, capW / 2), cy
end

-- Posição de rolagem para centralizar um cartão na área visível, em pixels de tela.
function Tutorial.focusScroll(
	current: number,
	cardX: number,
	cardW: number,
	paneX: number,
	paneW: number,
	maxScroll: number
): number
	return math.clamp(current + cardX + cardW / 2 - paneX - paneW / 2, 0, math.max(0, maxScroll))
end

-- O ponto (cx, cz) deixa o jogador (px, pz) mais perto do destino (gx, gz), sem desviar mais que ~60 graus?
function Tutorial.forward(px: number, pz: number, cx: number, cz: number, gx: number, gz: number): boolean
	local function far(ax: number, az: number, bx: number, bz: number): number
		return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
	end
	return far(px, pz, gx, gz) - far(cx, cz, gx, gz) >= 0.5 * far(px, pz, cx, cz)
end

export type Dash = { X: number, Z: number, Length: number, AlongX: boolean }

-- Traços em volta do retângulo {minX, minZ, maxX, maxZ}: cada lado começa e termina com um traço (os cantos fecham).
-- Área grande: traços e vãos crescem para nunca passar de ~max.
function Tutorial.dashes(rect: { number }, dash: number, space: number, max: number): { Dash }
	local w, d = rect[3] - rect[1], rect[4] - rect[2]
	local k = math.max(1, 2 * (w + d) / ((dash + space) * max))
	local out: { Dash } = {}
	local function side(length: number, alongX: boolean, x0: number, z0: number)
		local size = math.min(dash * k, length / 2)
		local count = math.max(2, math.floor((length + space * k) / ((dash + space) * k)))
		local pitch = (length - size) / (count - 1)
		for i = 0, count - 1 do
			local at = size / 2 + i * pitch
			table.insert(out, {
				X = if alongX then x0 + at else x0,
				Z = if alongX then z0 else z0 + at,
				Length = size,
				AlongX = alongX,
			})
		end
	end
	side(w, true, rect[1], rect[2])
	side(w, true, rect[1], rect[4])
	side(d, false, rect[1], rect[2])
	side(d, false, rect[3], rect[2])
	return out
end

-- Nascimento no tutorial: pontos em volta da caixa {minX, minZ, maxX, maxZ} (4 lados e 4 cantos), afastados `dist`
-- da caixa, do mais perto ao mais longe de (ox, oz) (a praça: o jogador nasce do lado de quem vem do centro).
function Tutorial.spawnSpots(box: { number }, dist: number, ox: number, oz: number): { { number } }
	local cx, cz = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
	local spots = {}
	for _, d in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local x = if d[1] < 0 then box[1] - dist elseif d[1] > 0 then box[3] + dist else cx
		local z = if d[2] < 0 then box[2] - dist elseif d[2] > 0 then box[4] + dist else cz
		table.insert(spots, { x, z })
	end
	table.sort(spots, function(a, b)
		return (a[1] - ox) ^ 2 + (a[2] - oz) ^ 2 < (b[1] - ox) ^ 2 + (b[2] - oz) ^ 2
	end)
	return spots
end

-- 1º EVOLVE de um jogador novo (nível 1, sem rebirth, tutorial em andamento): o AUTO EVOLVE espera ele clicar.
function Tutorial.firstEvolve(level: number, rebirths: number, active: boolean): boolean
	return active and level <= 1 and rebirths == 0
end

return Tutorial
