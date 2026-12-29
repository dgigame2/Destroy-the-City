local BoneClip = require("../src/shared/Logic/BoneClip")
local Motion = require("../src/shared/Config/DragonMotion")

return function(t)
	t.test("o voo em laço emenda o último quadro no primeiro", function()
		local i, j, f = BoneClip.frames(12, 0.8, true, 0.8 * 11.5 / 12)
		t.equal(i, 12)
		t.equal(j, 1)
		t.near(f, 0.5)
		t.equal((BoneClip.frames(12, 0.8, true, 0.8 * 7)), 1)
	end)
	t.test("clipe sem laço para no último quadro", function()
		local i, j, f = BoneClip.frames(28, 1.35, false, 9)
		t.equal(i, 27)
		t.equal(j, 28)
		t.near(f, 1)
	end)
	t.test("o fogo sai na hora marcada e o sopro não salta", function()
		local b = Motion.Breath
		t.near(BoneClip.breath(b, 0.85, 3.35, 0), 0)
		t.near(BoneClip.breath(b, 0.85, 3.35, 0.85), b.Fire)
		t.near(BoneClip.breath(b, 0.85, 3.35, 3.35), b.LoopTo)
		t.near(BoneClip.breath(b, 0.85, 3.35, 9), b.End)
		local last = BoneClip.breath(b, 0.85, 3.35, 3.3499)
		t.truthy(math.abs(last - b.LoopTo) < 0.01)
		for age = 0.95, 3.3, 0.05 do
			local at = BoneClip.breath(b, 0.85, 3.35, age)
			t.truthy(at >= b.LoopFrom - 1e-6 and at <= b.LoopTo + 1e-6)
		end
	end)
	t.test("cada quadro do dragão tem todos os ossos", function()
		local size = #Motion.Bones * 4 + #Motion.Moved * 3
		for _, clip in Motion.Clips do
			for _, frame in clip.Frames do
				t.equal(#frame, size)
			end
		end
	end)
end
