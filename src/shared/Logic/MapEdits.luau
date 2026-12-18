--!strict
-- Edições do mapa feitas à mão no Studio (plugin City Preview), aplicadas às construções geradas (pura, testável no Lune).
-- Cada edição acha a construção pela chave estável Template + X + Z originais (arredondados a 0,1 stud), não pelo id
-- (o id muda se o gerador mudar). Remove = some do jogo; NewX/NewZ/NewRotation = muda de lugar ou gira.
-- Chave sem construção (o gerador mudou e ela não existe mais) é ignorada e contada em Missing.
-- Os dados ficam em Config/MapEditsData (o plugin escreve esse arquivo com MapEdits.source).

export type Edit = {
	Template: string,
	X: number,
	Z: number,
	Remove: boolean?,
	NewX: number?,
	NewZ: number?,
	NewRotation: number?,
}

local MapEdits = {}

function MapEdits.key(template: string, x: number, z: number): string
	return string.format("%s|%d|%d", template, math.round(x * 10), math.round(z * 10))
end

-- chave -> edição (a última vence se houver chave repetida)
function MapEdits.index(edits: { Edit }): { [string]: Edit }
	local byKey = {}
	for _, edit in edits do
		byKey[MapEdits.key(edit.Template, edit.X, edit.Z)] = edit
	end
	return byKey
end

-- Aplica na lista (muda a própria lista: remove e move). Devolve quantas edições acharam construção e quantas não.
-- placements: lista de CityGen.Placement (Template, X, Z, Rotation)
function MapEdits.apply(placements: { any }, edits: { Edit }): (number, number)
	if #edits == 0 then
		return 0, 0
	end
	local byKey = MapEdits.index(edits)
	local used: { [string]: boolean } = {}
	local kept = table.create(#placements)
	for _, p in placements do
		local k = MapEdits.key(p.Template, p.X, p.Z)
		local edit = byKey[k]
		if edit then
			used[k] = true
		end
		if edit and edit.Remove then
			continue
		end
		if edit then
			p.X = edit.NewX or p.X
			p.Z = edit.NewZ or p.Z
			p.Rotation = edit.NewRotation or p.Rotation
		end
		table.insert(kept, p)
	end
	table.clear(placements)
	table.move(kept, 1, #kept, 1, placements)
	local applied = 0
	for _ in used do
		applied += 1
	end
	local unique = 0
	for _ in byKey do
		unique += 1
	end
	return applied, unique - applied
end

local function num(value: number): string
	return (string.format("%.2f", value):gsub("%.?0+$", ""))
end

-- Texto do módulo Config/MapEditsData (o plugin grava isso no Source).
function MapEdits.source(edits: { Edit }): string
	local lines = {
		"--!strict",
		"-- Edições do mapa feitas no Studio (plugin City Preview > Salvar edições). NÃO edite à mão sem saber o formato.",
		"-- Formato: { Template, X, Z (posição ORIGINAL gerada = chave), Remove = true | NewX, NewZ, NewRotation }.",
		"-- Aplicado em Logic/MapEdits (via City/CityWorld.layout): vale no servidor e no cliente. Vazio = cidade original.",
		"",
	}
	if #edits == 0 then
		table.insert(lines, "return table.freeze({})") -- igual ao que o StyLua deixa
		return table.concat(lines, "\n") .. "\n"
	end
	table.insert(lines, "return table.freeze({")
	for _, e in edits do
		-- X/Z gravados já arredondados a 0,1 (a chave): 2 casas podiam virar a chave para o vizinho
		local fields = {
			string.format("Template = %q", e.Template),
			"X = " .. num(math.round(e.X * 10) / 10),
			"Z = " .. num(math.round(e.Z * 10) / 10),
		}
		if e.Remove then
			table.insert(fields, "Remove = true")
		else
			if e.NewX then
				table.insert(fields, "NewX = " .. num(e.NewX))
			end
			if e.NewZ then
				table.insert(fields, "NewZ = " .. num(e.NewZ))
			end
			if e.NewRotation then
				table.insert(fields, "NewRotation = " .. num(e.NewRotation))
			end
		end
		table.insert(lines, "\t{ " .. table.concat(fields, ", ") .. " },")
	end
	table.insert(lines, "})")
	return table.concat(lines, "\n") .. "\n"
end

return MapEdits
