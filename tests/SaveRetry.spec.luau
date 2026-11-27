-- Save que falhou: o final insiste até o prazo; o autosave para cedo e cede a vez ao save final.
local SaveRetry = require("../src/shared/Logic/SaveRetry")

return function(t)
	t.test("save final tenta de novo enquanto houver tempo até o prazo", function()
		local now, deadline, tries = 0, 25, 0
		while true do
			tries += 1
			local wait = SaveRetry.nextWait(tries, now, deadline, 3, true, 0.5)
			if wait == nil then
				break
			end
			now += wait
		end
		t.truthy(tries > 3, `só {tries} tentativas em 25 s`) -- mais que o autosave
		t.truthy(now < deadline)
	end)

	t.test("save final nunca agenda tentativa depois do prazo", function()
		t.equal(SaveRetry.nextWait(1, 24.5, 25, 3, true, 0), nil)
		t.truthy(SaveRetry.nextWait(1, 20, 25, 3, true, 0) ~= nil)
	end)

	t.test("autosave: no máximo maxAttempts tentativas", function()
		t.truthy(SaveRetry.nextWait(1, 0, nil, 3, false, 0) ~= nil)
		t.truthy(SaveRetry.nextWait(2, 0, nil, 3, false, 0) ~= nil)
		t.equal(SaveRetry.nextWait(3, 0, nil, 3, false, 0), nil)
	end)

	t.test("autosave desiste na hora se o save final foi pedido", function()
		t.equal(SaveRetry.nextWait(1, 0, nil, 3, true, 0), nil)
	end)

	t.test("espera dobra até o teto", function()
		t.near(SaveRetry.nextWait(1, 0, nil, 99, false, 0) :: number, 1)
		t.near(SaveRetry.nextWait(2, 0, nil, 99, false, 0) :: number, 2)
		t.near(SaveRetry.nextWait(10, 0, nil, 99, false, 0) :: number, 4)
	end)
end
