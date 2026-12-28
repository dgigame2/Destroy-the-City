--!strict
-- Tier de qualidade e LOD por chunk (puro, testável no Lune). O cliente (client/City/Quality, LodManager)
-- só aplica o resultado.

local Quality = {}

type Config = {
	Tiers: { [string]: any },
	Order: { string },
	Default: string,
	LowFps: number,
	MediumFps: number,
	ChunkSize: number,
	Hysteresis: number,
}

type AutoConfig = Config & {
	StartTier: string,
	UpgradeMargin: number,
	UpgradeSamples: number,
}

-- Tier automático: toque sem teclado = Low; FPS medido abaixo de LowFps = Low, abaixo de MediumFps = Medium;
-- senão o padrão.
-- `chosen` (escolha do jogador no menu) vence tudo.
function Quality.pick(touch: boolean, keyboard: boolean, avgFps: number?, chosen: string?, cfg: Config): string
	if chosen and cfg.Tiers[chosen] then
		return chosen
	end
	if touch and not keyboard then
		return "Low"
	end
	if avgFps and avgFps < cfg.LowFps then
		return "Low"
	end
	if avgFps and avgFps < cfg.MediumFps then
		return "Medium"
	end
	return cfg.Default
end

-- Chunk (inteiros) de uma posição XZ.
function Quality.chunkOf(x: number, z: number, size: number): (number, number)
	return math.floor(x / size), math.floor(z / size)
end

-- Chave única do chunk (para tabela).
function Quality.chunkKey(cx: number, cz: number): number
	return (cx + 32768) * 65536 + (cz + 32768)
end

-- Distância (no plano) do ponto até o centro do chunk.
function Quality.chunkDistance(cx: number, cz: number, x: number, z: number, size: number): number
	local dx, dz = (cx + 0.5) * size - x, (cz + 0.5) * size - z
	return math.sqrt(dx * dx + dz * dz)
end

export type Band = "Near" | "Mid" | "Far"
local RANK = { Near = 1, Mid = 2, Far = 3 }

-- Faixa de LOD com histerese: para AFASTAR (Near -> Mid, Mid -> Far) a distância tem que passar o limite
-- x (1 + h); para APROXIMAR basta ficar abaixo do limite. Assim não fica trocando na borda.
-- `half` = metade da diagonal do chunk: a distância conta do ponto do chunk mais perto (nada some de perto).
function Quality.band(distance: number, current: Band?, near: number, mid: number, h: number, half: number): Band
	local d = math.max(distance - half, 0)
	local plain: Band = if d <= near then "Near" elseif d <= mid then "Mid" else "Far"
	if current == nil or RANK[plain] <= RANK[current] then
		return plain -- aproximando (ou primeira vez): troca já
	end
	-- afastando: só sai da faixa atual depois da folga
	local limit = if current == "Near" then near else mid
	if d <= limit * (1 + h) then
		return current
	end
	return if current == "Near" and d <= mid then "Mid" else plain
end

-- Degrau da versão simples de longe (faixa Far): 1 = malha média, 2 = malha mínima, 3 = PNG reto.
-- `size` = altura / LodHeight, limitada: prédio alto segura a malha por mais tempo, casinha troca antes.
function Quality.step(distance: number, current: number?, steps: { number }, h: number, size: number): number
	local d = distance / size
	local plain = if d <= steps[1] then 1 elseif d <= steps[2] then 2 else 3
	if current == nil or plain <= current then
		return plain
	end
	return if d <= steps[plain - 1] * (1 + h) then plain - 1 else plain
end

-- Peça é "detalhe" (some na faixa Mid)?
function Quality.isDetail(sx: number, sy: number, sz: number, maxVolume: number): boolean
	return sx * sy * sz <= maxVolume
end

-- O teclado virtual pode continuar disponível mesmo quando o jogador usa toque.
function Quality.auto(touch: boolean, keyboard: boolean, prefersTouch: boolean, fps: number?, cfg: AutoConfig): string
	if touch and (prefersTouch or not keyboard) then
		return "Low"
	end
	if not fps then
		return cfg.StartTier
	end
	return Quality.pick(false, keyboard, fps, nil, cfg)
end

-- Reduz na próxima janela ruim. Sobe um nível por vez, após várias janelas com folga.
function Quality.adapt(current: string, target: string, fps: number, streak: number, cfg: AutoConfig): (string, number)
	local from = table.find(cfg.Order, current) or 1
	local to = table.find(cfg.Order, target) or 1
	if to <= from then
		return target, 0
	end
	local threshold = if current == "Low" then cfg.LowFps else cfg.MediumFps
	if fps < threshold + cfg.UpgradeMargin then
		return current, 0
	end
	if streak + 1 >= cfg.UpgradeSamples then
		return cfg.Order[from + 1], 0
	end
	return current, streak + 1
end

-- O limite acompanha a altura. Deixa uma folga para não piscar na borda.
function Quality.hideFar(distance: number, size: number, visible: boolean, limit: number, h: number): boolean
	return distance > limit * size * (if visible then 1 + h else 1)
end

return Quality
