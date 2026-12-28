local PullPose = require("../src/shared/Logic/PullPose")
local Pvp = require("../src/shared/Logic/Pvp")
local PvpConfig = require("../src/shared/Config/PvpConfig")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")
local Tornado = require("../src/shared/Logic/Tornado")

local fx = PvpConfig.PullFx
local pull = PvpConfig.Pull.PullSeconds

-- Ponto mais baixo e mais longe das caixas das peças (a malha cabe dentro da caixa), e a contagem por malha.
local function measure(run)
	local low, far, count = math.huge, 0, {}
	run(function(mesh, forward, height, _, tilt, _, sx, sy, sz, alpha)
		local p = fx.Pieces[mesh]
		count[mesh] = (count[mesh] or 0) + 1
		local reach = math.max(p.Size[1] * sx, p.Size[3] * sz) / 2 + math.abs(p.Center[1]) * sx
		local drop = (p.Size[2] / 2 - p.Center[2]) * sy
		if alpha > 0 then
			low = math.min(low, height - drop - math.sin(math.rad(math.abs(tilt))) * reach)
			if mesh == "ShockWave" then
				far = math.max(far, forward + sx)
			end
		end
	end)
	return low, far, count
end

return function(t)
	t.test("PULL: nada encosta no chão e a onda não passa do alcance, nas 14 formas", function()
		t.equal(#TornadoConfig.Forms, 14)
		for _, form in TornadoConfig.Forms do
			local radius = Tornado.radius(TornadoConfig, form.From)
			for _, charge in { 0, 0.5, 1 } do
				local reach = Pvp.pullReach(PvpConfig, radius, charge, true) -- o desenho usa o alcance na cidade
				for i = 0, 43 do
					local low, far = measure(function(emit)
						PullPose.strike(fx, i / 100, pull, radius, form.Height, reach, charge, 1, emit)
					end)
					t.truthy(low > 0)
					t.truthy(far <= reach)
				end
			end
			local wide = Pvp.pullReach(PvpConfig, radius, 1, true)
			for i = 0, 130 do
				local low = measure(function(emit)
					PullPose.charging(fx, i / 100, 0, 0, radius, wide, 1, emit)
				end)
				t.truthy(low > 0)
			end
		end
	end)

	t.test("PULL: qualidade corta peças mas mantém as fitas mínimas e a primeira onda", function()
		local function strike(age, charge, scale)
			local _, _, count = measure(function(emit)
				PullPose.strike(fx, age, pull, 10, 1.6, 100, charge, scale, emit)
			end)
			return count
		end
		local function ribbons(count)
			return (count.WindRibbon_Long or 0) + (count.WindRibbon_Short or 0)
		end
		t.equal(ribbons(strike(0.1, 0, 1)), 7)
		t.equal(ribbons(strike(0.1, 0, 0)), 4)
		t.equal(ribbons(strike(0.1, 1, 1)), 8)
		t.equal(ribbons(strike(0.1, 1, 0)), 5)
		t.equal(strike(0.1, 1, 0).ReleaseSpiral, 1)
		t.equal(strike(0.3, 1, 1).ShockWave, 2)
		t.equal(strike(0.3, 1, 0).ShockWave, 1)
		t.equal(strike(0.3, 0, 1).ShockWave, 1)
		t.equal(next(strike(pull + fx.Shock.Seconds, 1, 1)), nil) -- acabou: não sobra peça
	end)
end
