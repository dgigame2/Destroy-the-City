--!strict
-- Onda do Tidal Surge (puro, testável no Lune): quanto da onda aparece em cada instante e para onde ela olha.
-- Só aparência; o cliente (client/City/TidalWaveFx) vira CFrame/Size. O dano é do servidor (Skills/SkillService).

local TidalWave = {}

-- fração do tamanho cheio (0..1) em t segundos de uma skill que dura `duration`:
-- nasce pequena (start), cresce até 1 em `rise` s (sai rápido, assenta devagar) e encolhe até `finish` nos últimos `sink` s
function TidalWave.scale(t: number, duration: number, rise: number, sink: number, start: number, finish: number): number
	local up = math.clamp(t / rise, 0, 1)
	up = start + (1 - start) * up * (2 - up)
	local out = math.clamp((duration - t) / sink, 0, 1)
	return up * (finish + (1 - finish) * out)
end

-- giro em Y (radianos, CFrame.Angles(0, yaw, 0)) para a FRENTE da malha apontar para (dx, dz).
-- No Studio a frente (túnel) da malha ficou em +Z, ou seja, o oposto do LookVector (testado: com -Z ela andava de ré).
function TidalWave.yaw(dx: number, dz: number): number
	return -math.atan2(dz, dx) + math.pi / 2
end

return TidalWave
