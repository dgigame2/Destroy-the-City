--!strict
-- Onde está cada Black Hole agora (centro 3D e raio da esfera, calculados por Logic/BlackHole.core, a mesma conta do
-- desenho) para as construções derrubadas por ele irem até o núcleo (WreckPresenter). SkillFx registra, atualiza e
-- encerra; o CityClient acha o buraco certo pelo CityCause (dono + início do Q) que o servidor manda junto do lote.
-- Depois do fim o último centro fica guardado Keep segundos: a confirmação do servidor pode chegar atrasada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.BlackHoleFxConfig)

local BlackHoleTargets = {}

export type Entry = {
	Key: string,
	Pos: Vector3, -- centro 3D da esfera agora (ou no último quadro)
	CoreR: number, -- raio da esfera
	Ended: boolean, -- o buraco já fechou (Pos é o último centro)
	EndedAt: number,
	InFlight: number, -- construções entrando neste momento (menos pedras decorativas)
}

local entries: { [string]: Entry } = {}

local function keyOf(owner: number, start: number): string
	return string.format("%d:%.3f", owner, start)
end

function BlackHoleTargets.register(owner: number, start: number, pos: Vector3, coreR: number): Entry
	local entry: Entry =
		{ Key = keyOf(owner, start), Pos = pos, CoreR = coreR, Ended = false, EndedAt = 0, InFlight = 0 }
	entries[entry.Key] = entry
	return entry
end

function BlackHoleTargets.update(entry: Entry, pos: Vector3, coreR: number)
	entry.Pos, entry.CoreR = pos, coreR
end

-- O buraco fechou: guarda o último centro por Keep segundos.
function BlackHoleTargets.finish(entry: Entry)
	entry.Ended = true
	entry.EndedAt = os.clock()
end

-- Buraco do Q `start` de `owner`, ainda vivo ou dentro da janela de guarda; nil = não conheço (evento de VFX perdido).
function BlackHoleTargets.get(owner: number, start: number): Entry?
	local entry = entries[keyOf(owner, start)]
	if entry == nil then
		return nil
	end
	if entry.Ended and os.clock() - entry.EndedAt > Config.Suck.Keep then
		entries[entry.Key] = nil
		return nil
	end
	return entry
end

-- Limpa os vencidos (chamado de vez em quando pelo SkillFx).
function BlackHoleTargets.sweep()
	local now = os.clock()
	for key, entry in entries do
		if entry.Ended and now - entry.EndedAt > Config.Suck.Keep then
			entries[key] = nil
		end
	end
end

return BlackHoleTargets
