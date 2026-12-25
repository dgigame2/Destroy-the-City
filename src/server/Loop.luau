--!strict
-- Laço eterno de um sistema: um erro num passo vira aviso no console e o passo seguinte roda normalmente.
-- Sem isto, um erro só matava o laço e o sistema parava para todos até o servidor fechar.
local function every(name: string, seconds: number, step: (dt: number) -> ())
	task.spawn(function()
		while true do
			local dt = task.wait(seconds)
			local ok, err = xpcall(step, debug.traceback, dt)
			if not ok then
				warn(`[{name}]`, err)
			end
		end
	end)
end

return { every = every }
