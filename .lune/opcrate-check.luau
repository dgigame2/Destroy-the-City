local n = 0
local t = {}
function t.test(name, fn)
	fn()
	n += 1
	print("PASS", name)
end
function t.equal(a, b)
	assert(a == b, tostring(a) .. " != " .. tostring(b))
end
function t.falsy(v)
	assert(not v, "esperado falso")
end
function t.truthy(v)
	assert(v, "esperado verdadeiro")
end
function t.near(a, b)
	assert(math.abs(a - b) < 1e-6, "longe demais")
end
function t.throws(fn)
	assert(not pcall(fn), "deveria dar erro")
end
for _, name in { "OpCrate", "NewCrateGuide", "GearGuideTarget", "Onboarding", "Wind" } do
	require("../tests/" .. name .. ".spec")(t)
end
print(n .. " passed")
