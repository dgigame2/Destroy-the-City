--!strict
-- Tempo dos clipes por osso (Config/DragonMotion). Só contas, sem Instances.
local BoneClip = {}

export type Breath = { Fire: number, LoopFrom: number, LoopTo: number, End: number }

-- quadro anterior, próximo e quanto falta entre eles
function BoneClip.frames(count: number, seconds: number, loop: boolean, time: number): (number, number, number)
	if loop then
		local x = (time / seconds * count) % count
		local i = math.floor(x)
		return i + 1, (i + 1) % count + 1, x - i
	end
	local x = math.clamp(time / seconds, 0, 1) * (count - 1)
	local i = math.min(math.floor(x), count - 2)
	return i + 1, i + 2, x - i
end

-- segundo do clipe do sopro na idade `age`: puxa o ar para o fogo sair em `start`, repete o meio até `stop` e fecha a boca.
-- As voltas do meio são esticadas para caber um número inteiro: sem salto ao parar.
function BoneClip.breath(b: Breath, start: number, stop: number, age: number): number
	if age <= start then
		return math.max(b.Fire - (start - age), 0)
	end
	if age >= stop then
		return math.min(b.LoopTo + age - stop, b.End)
	end
	local open = b.LoopFrom - b.Fire
	if age < start + open then
		return b.Fire + age - start
	end
	local middle, length = stop - start - open, b.LoopTo - b.LoopFrom
	local turns = math.max(math.round(middle / length), 1)
	return b.LoopFrom + ((age - start - open) / middle * turns) % 1 * length
end

return BoneClip
