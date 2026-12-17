--!strict
-- INDEX > OBJECTS: contas de layout puras (sem Instances), testadas em tests/UiLayout.spec.luau.

export type Rect = { X: number, Y: number, W: number, H: number }
export type Config = {
	NarrowViewport: number,
	CatalogShare: number,
	Gap: number,
}

local IndexLayout = {}

-- Celular estreito: o detalhe vira uma etapa própria.
function IndexLayout.isNarrow(viewportW: number, c: Config): boolean
	return viewportW < c.NarrowViewport
end

-- Tela larga: catálogo (72%) à esquerda e detalhe (28%) à direita, com um vão; juntos ocupam exatamente `width`.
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

-- Lista de uma coluna (celular estreito).
function IndexLayout.list(width: number, count: number, rowH: number, gap: number): ({ Rect }, number)
	return IndexLayout.grid(width, count, 1, rowH, gap)
end

function IndexLayout.intersects(a: Rect, b: Rect): boolean
	return a.X < b.X + b.W and b.X < a.X + a.W and a.Y < b.Y + b.H and b.Y < a.Y + a.H
end

-- Quantos objetos o jogador já tem (owned = tabela id -> dado do save).
function IndexLayout.found(ids: { string }, owned: { [string]: any }?): number
	local n = 0
	for _, id in ids do
		if owned ~= nil and owned[id] ~= nil then
			n += 1
		end
	end
	return n
end

return IndexLayout
