--!strict
-- INDEX (FORMS e OBJECTS) e janela OBJECTS: contas de layout puras (sem Instances), testadas em tests/UiLayout.spec.luau.

export type Rect = { X: number, Y: number, W: number, H: number }
export type Config = {
	CatalogShare: number,
	Gap: number,
}
-- Tile = menor lado da célula; NavH = faixa de baixo com as setas (alvo de toque quadrado)
export type Tiles = {
	Tile: number,
	Gap: number,
	NavH: number,
	IconPad: number,
	Radius: number,
	Ring: number,
	Text: number,
	ScrollBar: number?, -- presente = grade com rolagem em vez de páginas (largura da barra)
}

local IndexLayout = {}

-- Catálogo à esquerda (CatalogShare) e detalhe à direita, com um vão; juntos ocupam exatamente `width`.
function IndexLayout.split(width: number, height: number, c: Config): (Rect, Rect)
	local usable = width - c.Gap
	local catalog = math.floor(usable * c.CatalogShare + 0.5)
	return { X = 0, Y = 0, W = catalog, H = height }, { X = catalog + c.Gap, Y = 0, W = usable - catalog, H = height }
end

-- Grade de `count` células `cols` por linha dentro de `width` (já sem a barra de rolagem). Devolve células e altura total.
function IndexLayout.grid(width: number, count: number, cols: number, cellH: number, gap: number): ({ Rect }, number)
	local cellW = (width - gap * (cols - 1)) / cols
	local cells = {}
	for i = 1, count do
		local col, row = (i - 1) % cols, (i - 1) // cols
		table.insert(cells, { X = col * (cellW + gap), Y = row * (cellH + gap), W = cellW, H = cellH })
	end
	local rows = math.ceil(count / cols)
	return cells, if rows == 0 then 0 else rows * cellH + (rows - 1) * gap
end

-- Altura do cartão para `rows` linhas encherem `h`; acima de `max` para de crescer.
function IndexLayout.cardHeight(h: number, rows: number, gap: number, max: number): number
	return math.min((h - gap * (rows - 1)) / rows, max)
end

-- Grade com rolagem vertical: células quadradas de lado >= c.Tile, encostadas na barra. Devolve células e altura total.
function IndexLayout.scrollTiles(w: number, count: number, c: Tiles): ({ Rect }, number)
	local usable = w - 2 * (c.ScrollBar or 0) -- barra + o mesmo respiro
	local cols = math.max(1, (usable + c.Gap) // (c.Tile + c.Gap))
	return IndexLayout.grid(usable, count, cols, (usable - c.Gap * (cols - 1)) / cols, c.Gap)
end

-- Grade sem rolagem: todas as `count` células de uma vez se cada uma ficar com lado >= c.Tile; senão, páginas.
-- Devolve as células de UMA página, o número de páginas e a faixa de baixo (setas e/ou progresso), se houver.
function IndexLayout.tiles(w: number, h: number, count: number, c: Tiles, strip: boolean): ({ Rect }, number, Rect?)
	local nav = { X = 0, Y = h - c.NavH, W = w, H = c.NavH }
	local area = if strip then nav.Y - c.Gap else h
	local cols, rows, best = 1, count, 0
	for try = 1, count do
		local need = math.ceil(count / try)
		local side = math.min((w - c.Gap * (try - 1)) / try, (area - c.Gap * (need - 1)) / need)
		if side > best then
			cols, rows, best = try, need, side
		end
	end
	if best < c.Tile then
		strip = true
		area = nav.Y - c.Gap
		cols = math.max(1, (w + c.Gap) // (c.Tile + c.Gap))
		rows = math.max(1, (area + c.Gap) // (c.Tile + c.Gap))
	end
	local cells = IndexLayout.grid(w, cols * rows, cols, (area - c.Gap * (rows - 1)) / rows, c.Gap)
	return cells, math.ceil(count / #cells), if strip then nav else nil
end

export type FormConfig = { MaxH: number, LevelH: number, SkillH: number, SkillGap: number }

-- INDEX > FORMS: topo do conjunto, altura da vitrine, altura de cada um dos 4 stats e y do bloco da skill.
function IndexLayout.formDetail(h: number, c: FormConfig): { Y: number, HeroH: number, Step: number, SkillY: number }
	local used = math.min(h, c.MaxH)
	return {
		Y = (h - used) / 2,
		HeroH = used - c.LevelH,
		Step = (used - c.SkillH - c.SkillGap) / 4,
		SkillY = used - c.SkillH,
	}
end

function IndexLayout.intersects(a: Rect, b: Rect): boolean
	return a.X < b.X + b.W and b.X < a.X + a.W and a.Y < b.Y + b.H and b.Y < a.Y + a.H
end

return IndexLayout
