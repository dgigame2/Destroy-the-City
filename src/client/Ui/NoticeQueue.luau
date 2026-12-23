--!strict
-- Fila única da faixa central. Um erro de desenho nunca prende os próximos avisos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logic = require(ReplicatedStorage:WaitForChild("Shared").Logic.NoticeQueue)

local NoticeQueue = {}
local state = Logic.new()
local listeners: { (boolean) -> () } = {}

local function announce(busy: boolean)
	for _, listener in listeners do
		local ok, err = pcall(listener, busy)
		if not ok then
			warn("[NoticeQueue]", err)
		end
	end
end

function NoticeQueue.busy(): boolean
	return state.Running
end

function NoticeQueue.onChanged(listener: (boolean) -> ())
	table.insert(listeners, listener)
end

function NoticeQueue.push(run: () -> (), cleanup: () -> (), key: string?)
	if not Logic.push(state, { Run = run, Cleanup = cleanup, Key = key }) then
		return
	end
	announce(true)
	task.spawn(function()
		while true do
			local ran, err = Logic.runNext(state)
			if not ran then
				break
			end
			if err then
				warn("[NoticeQueue]", err)
			end
		end
		announce(false)
	end)
end

return NoticeQueue
