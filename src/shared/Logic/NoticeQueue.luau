--!strict
-- Estado puro: uma notificação central de cada vez, sem repetir avisos idênticos.
local NoticeQueue = {}

export type Job = { Run: () -> (), Cleanup: () -> (), Key: string? }
export type State = { Pending: { Job }, Current: Job?, Running: boolean }

function NoticeQueue.new(): State
	return { Pending = {}, Current = nil, Running = false }
end

-- true apenas quando é necessário iniciar o consumidor.
function NoticeQueue.push(state: State, job: Job): boolean
	if job.Key ~= nil then
		if state.Current and state.Current.Key == job.Key then
			return false
		end
		for _, pending in state.Pending do
			if pending.Key == job.Key then
				return false
			end
		end
	end
	table.insert(state.Pending, job)
	if state.Running then
		return false
	end
	state.Running = true
	return true
end

-- Só chamado pelo consumidor, depois de limpar o aviso anterior.
function NoticeQueue.next(state: State): Job?
	local job = table.remove(state.Pending, 1)
	state.Current = job
	state.Running = job ~= nil
	return job
end

-- Sempre limpa a tela anterior antes de avançar, inclusive se o desenho falhar.
function NoticeQueue.runNext(state: State): (boolean, string?)
	local job = NoticeQueue.next(state)
	if not job then
		return false, nil
	end
	local ok, err = pcall(job.Run)
	local cleaned, cleanupErr = pcall(job.Cleanup)
	return true, if not ok then tostring(err) elseif not cleaned then tostring(cleanupErr) else nil
end

return NoticeQueue
