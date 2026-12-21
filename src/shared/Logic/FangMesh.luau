--!strict
-- Presa de malha do Fang Storm (puro, testável no Lune): escala da malha e balanço dos estilhaços.
-- Só aparência; o cliente (client/City/FangMeshFx) vira CFrame/Size. O dano é do servidor (Skills/SkillService).

local FangMesh = {}

-- escala da malha (modelo de comprimento `modelLength` em escala 1) para a presa ter `len` studs
function FangMesh.scale(len: number, modelLength: number): number
	if modelLength <= 0 then
		return 0
	end
	return math.max(len, 0) / modelLength
end

-- sobe-e-desce dos estilhaços (studs em escala 1), defasado por presa. reduced = movimento reduzido: parado.
function FangMesh.bob(t: number, index: number, amp: number, speed: number, reduced: boolean): number
	if reduced then
		return 0
	end
	return amp * math.sin(t * speed + index * 1.7)
end

-- giro dos estilhaços em volta do eixo da presa (rad). reduced = parado.
function FangMesh.spin(t: number, index: number, speed: number, reduced: boolean): number
	if reduced then
		return 0
	end
	return t * speed + index * 1.3
end

-- escala por eixo: k (uniforme) x squash por eixo local {X, Y, Z}; usada no Size e no Offset de cada peça
function FangMesh.axisScale(k: number, squash: { number }): (number, number, number)
	return k * squash[1], k * squash[2], k * squash[3]
end

-- eixos da malha depois do Roll em volta do comprimento (X), no quadro da presa (Y = cima do mundo, +Z = fora da órbita, -X = frente):
-- devolve (curva, espessura) como {x, y, z}. Deitada: espessura com |y| = 1 e curva horizontal (y = 0).
function FangMesh.rollAxes(rollDeg: number): ({ number }, { number })
	local r = math.rad(rollDeg)
	return { 0, math.cos(r), math.sin(r) }, { 0, -math.sin(r), math.cos(r) }
end

-- Envelope visual: a aresta chega depois da matéria; a saída é escalonada por presa.
function FangMesh.alpha(
	progress: number,
	index: number,
	inSeconds: number,
	inStep: number,
	outSeconds: number,
	outStep: number,
	edgeLag: number
): number
	local stagger = math.max(index - 1, 0)
	local entering = math.clamp((progress - stagger * inStep - edgeLag) / inSeconds, 0, 1)
	local ending = math.clamp((1 - progress - stagger * outStep) / outSeconds, 0, 1)
	return entering * entering * (3 - 2 * entering) * ending
end

return FangMesh
