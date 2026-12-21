local rbx = require("@lune/roblox")
local Motion = require("../src/shared/Logic/SkinMotion")
local CFrame = rbx.CFrame

return function(t)
	t.test("Galaxy acompanha o giro preservando offset escalado e orientação", function()
		local localPose = CFrame.new(0.5, 2, -1.25) * CFrame.Angles(0, 0.3, -0.2)
		for _, k in { 0.38, 1, 2.75 } do
			for _, rotation in { 0, 0.5, math.pi, math.pi * 2 } do
				local outer = CFrame.new(35, 18, 200) * CFrame.Angles(0.3, rotation, 0.1)
				local result = Motion.pose(outer, localPose, k)
				local relative = outer:ToObjectSpace(result)
				t.truthy((relative.Position - localPose.Position * k).Magnitude < 0.0001)
				t.truthy((relative.LookVector - localPose.LookVector).Magnitude < 0.0001)
			end
		end
	end)

	t.test("Twin fica no eixo comum quando as duas colunas giram independentemente", function()
		local pair = CFrame.new(10, 0, 30) * CFrame.Angles(0.24, 0, -0.13)
		local relative = CFrame.new(0.0484974, 3.4742205, -1.1363835)
		local unit = 1.7
		local common = Motion.pose(pair, relative, unit)
		local mainOffset = CFrame.new(2.2 * unit, 0, -0.5 * unit)
		local rotateMain = pair * mainOffset * CFrame.Angles(0, math.pi, 0) * mainOffset:Inverse()
		local wrong = Motion.pose(rotateMain, relative, unit)
		t.truthy((common.Position - wrong.Position).Magnitude > 6)
		t.truthy(((pair:ToObjectSpace(common)).Position - relative.Position * unit).Magnitude < 0.0001)
	end)
end
