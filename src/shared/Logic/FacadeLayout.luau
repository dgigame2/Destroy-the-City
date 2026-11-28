--!strict
-- Layout do atlas de fachada (gerado por .lune/facades.luau, usado pelo CityClient na caixa de longe).
-- 8 casas lado a lado: 1..4 = lados Front (-Z), Back (+Z), Left (-X), Right (+X) no espaço do modelo;
-- 5..8 = teto já girado para a rotação 0/90/180/270 da construção (o teto da caixa é no espaço do mundo).
-- Cada casa: Slot x Slot px de desenho + Pad px de borda repetida de cada lado.
-- Lado: (s, t) da casa, 0..1 com t = 0 em cima -> eixo U do modelo (USign: + = do mínimo ao máximo) e Y.

export type Face = { Axis: number, Sign: number, U: number, USign: number }

local FacadeLayout = {}

FacadeLayout.Slot = 64
FacadeLayout.Pad = 1
FacadeLayout.Count = 8

-- quem olha o lado de fora tem à direita: Front -> -X, Back -> +X, Left -> +Z, Right -> -Z
FacadeLayout.Faces = table.freeze({
	table.freeze({ Axis = 3, Sign = -1, U = 1, USign = -1 }),
	table.freeze({ Axis = 3, Sign = 1, U = 1, USign = 1 }),
	table.freeze({ Axis = 1, Sign = -1, U = 3, USign = 1 }),
	table.freeze({ Axis = 1, Sign = 1, U = 3, USign = -1 }),
}) :: { Face }

-- Teto (no mundo, conferido no Studio): s anda em +X e t (de cima para baixo da imagem) em -Z.
FacadeLayout.TopUSign = 1
FacadeLayout.TopVSign = -1

-- Casa do lado da caixa cuja normal, no espaço do modelo, é `n` (vetor unitário em X ou Z).
function FacadeLayout.sideSlot(nx: number, nz: number): number
	return if nz < -0.5 then 1 elseif nz > 0.5 then 2 elseif nx < -0.5 then 3 else 4
end

-- Casa do teto para a rotação da construção (graus, múltiplo de 90).
function FacadeLayout.topSlot(rotation: number): number
	return 5 + math.round(rotation / 90) % 4
end

-- StudsPerTile e OffsetStuds (U ou V) para mostrar só a casa `slot` numa face de `size` studs.
function FacadeLayout.tileU(slot: number, size: number): (number, number)
	local cell = FacadeLayout.Slot + 2 * FacadeLayout.Pad
	local perPx = size / FacadeLayout.Slot
	return FacadeLayout.Count * cell * perPx, -((slot - 1) * cell + FacadeLayout.Pad) * perPx
end

function FacadeLayout.tileV(size: number): (number, number)
	local perPx = size / FacadeLayout.Slot
	return (FacadeLayout.Slot + 2 * FacadeLayout.Pad) * perPx, -FacadeLayout.Pad * perPx
end

return table.freeze(FacadeLayout)
