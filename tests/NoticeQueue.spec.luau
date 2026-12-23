local Queue = require("../src/shared/Logic/NoticeQueue")

local function job(key: string?)
	return { Key = key, Run = function() end, Cleanup = function() end }
end

return function(t)
	t.test("avisos centrais usam FIFO; só o primeiro inicia o consumidor", function()
		local q = Queue.new()
		local buy, reward, buff = job("buy"), job(nil), job("buff")
		t.truthy(Queue.push(q, buy))
		t.falsy(Queue.push(q, reward))
		t.falsy(Queue.push(q, buff))
		t.equal(Queue.next(q), buy)
		t.equal(Queue.next(q), reward)
		t.equal(Queue.next(q), buff)
		t.truthy(q.Running)
		t.equal(Queue.next(q), nil)
		t.falsy(q.Running)
		t.truthy(Queue.push(q, buy))
	end)

	t.test("aviso idêntico não entope a fila nem interrompe a recompensa", function()
		local q = Queue.new()
		local first = job("buy")
		t.truthy(Queue.push(q, first))
		t.falsy(Queue.push(q, job("buy")))
		t.equal(Queue.next(q), first)
		t.falsy(Queue.push(q, job("buy")))
		t.falsy(Queue.push(q, job(nil)))
		t.falsy(Queue.push(q, job(nil)))
		t.equal(#q.Pending, 2)
		Queue.next(q)
		t.falsy(Queue.push(q, job("buy"))) -- pode voltar depois de terminar
		t.equal(#q.Pending, 2)
	end)

	t.test("aviso que falha no desenho limpa antes de mostrar o próximo", function()
		local q = Queue.new()
		local visible = false
		Queue.push(q, {
			Run = function()
				visible = true
				error("simulated UI failure")
			end,
			Cleanup = function()
				visible = false
			end,
		})
		Queue.push(q, {
			Run = function()
				t.falsy(visible)
				visible = true
			end,
			Cleanup = function()
				visible = false
			end,
		})
		local ran, err = Queue.runNext(q)
		t.truthy(ran)
		t.truthy(err ~= nil)
		t.falsy(visible)
		ran, err = Queue.runNext(q)
		t.truthy(ran)
		t.equal(err, nil)
		t.falsy(visible)
		t.falsy(Queue.runNext(q))
		t.falsy(q.Running)
	end)
end
