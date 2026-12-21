local Wind = require("../src/shared/Logic/Wind")
local Config = require("../src/shared/Config/WindConfig")
local cfg = (Config :: any) :: Wind.Config
local policy = cfg.ObjectEconomy
local function buff(id)
	return assert(Wind.find(cfg, id)).Buffs[1]
end
return function(t)
	t.test("original prices and object gates remain", function()
		t.equal(cfg.UnlockRebirths, 1)
		t.equal(cfg.Crates[4].Price, 5000)
		t.equal(cfg.Crates[5].Price, 6000)
		t.equal(cfg.Crates[5].Rebirth, 5)
		t.equal(cfg.Crates[7].Price, 9000)
		t.equal(Wind.find(cfg, "OilTank").Unlock, 4)
		t.equal(Wind.find(cfg, "Buoy").Unlock, 7)
		t.equal(cfg.Crates[10].Price, 16000)
	end)
	t.test("Mailbox is proportional per eligible real direct destruction", function()
		t.truthy(Wind.qualifyingBuilding(1, 1, true, false))
		t.truthy(Wind.qualifyingBuilding(7, 0.4, true, false))
		t.falsy(Wind.qualifyingBuilding(0, 1, true, false))
		t.falsy(Wind.qualifyingBuilding(3, 0, true, false))
		t.falsy(Wind.qualifyingBuilding(3, 2, true, false))
		t.falsy(Wind.qualifyingBuilding(3, 1, false, false))
		t.falsy(Wind.qualifyingBuilding(3, 1, true, true))
		t.near(Wind.mailboxScrap(buff("Mailbox"), 1, 5, 1), 1)
		t.near(Wind.mailboxScrap(buff("Mailbox"), 5, 5, 0.4), 0.8)
		t.near(Wind.mailboxScrap(buff("Mailbox"), 5, 5, 0.4) + Wind.mailboxScrap(buff("Mailbox"), 5, 5, 0.6), 2)
	end)
	t.test(
		"Bank Vault always upgrades ATM, rates capped at level 24, no stacking even if loadout duplicated",
		function()
			local w = Wind.new(cfg)
			w.Owned.ATM = { Stars = 5, Pieces = 0 }
			w.Owned.BankVault = { Stars = 1, Pieces = 0 }
			w.Equipped = { "ATM", "BankVault", "BankVault" }
			for _, n in { 1, 4, 8, 15, 20, 24, 80 } do
				local _, rate = Wind.activeIncome(w, cfg, n)
				t.near(rate, 14 * (1 + 0.09 * (math.min(n, 24) - 1)))
				t.truthy(rate > Wind.incomeRate(buff("ATM"), 5, 5, n))
				t.near(Wind.incomeRate(buff("BankVault"), 5, 5, n), 1.75 * Wind.incomeRate(buff("ATM"), 5, 5, n))
			end
			local id, rate = Wind.activeIncome(w, cfg, 24)
			t.equal(id, "BankVault")
			t.near(rate, 42.98)
		end
	)
	t.test("income starts at zero, respects actual eligible minute and weighted levels", function()
		local clock = nil
		local full = 0
		for i = 0, 119 do
			local gain
			clock, gain = Wind.advanceIncome(clock, i * 0.5, "life1", "ATM", if i <= 60 then 8 else 20, true, policy)
			full += gain
		end
		t.near(full, 0)
		local payout
		clock, payout = Wind.advanceIncome(clock, 60, "life1", "ATM", 20, true, policy)
		t.near(payout, 14)
		clock, payout = Wind.advanceIncome(clock, 60, "life1", "ATM", 20, true, policy)
		t.equal(payout, 0)
	end)
	t.test("income discards ineligible time and forbids catch-up, respawn, switching savings", function()
		local clock = nil
		local pay = 0
		for i = 0, 118 do
			clock, pay = Wind.advanceIncome(clock, i * 0.5, "life1", "ATM", 10, true, policy)
		end
		clock, pay = Wind.advanceIncome(clock, 59.5, "life1", "BankVault", 22, true, policy)
		t.equal(clock.Seconds, 0)
		t.equal(pay, 0)
		clock, pay = Wind.advanceIncome(clock, 119, "life1", "BankVault", 22, true, policy)
		t.near(clock.Seconds, policy.MaxDelta)
		t.equal(pay, 0)
		clock, pay = Wind.advanceIncome(clock, 120, "life1", "BankVault", 22, false, policy)
		t.equal(clock, nil)
		t.equal(pay, 0)
		clock, pay = Wind.advanceIncome(clock, 180, "life2", "BankVault", 22, true, policy)
		t.equal(clock.Seconds, 0)
		t.equal(pay, 0)
		clock, pay = Wind.advanceIncome(clock, 181, "life3", "BankVault", 22, true, policy)
		t.equal(clock.Seconds, 0)
		t.equal(pay, 0)
	end)
	t.test("Buoy emergency cure is capped, cooldown-gated, no resurrection; Food Cart unchanged", function()
		t.near(Wind.clutchHeal(buff("Buoy"), 1, 5, 35, 100, 10, 8), 5.2)
		t.near(Wind.clutchHeal(buff("Buoy"), 5, 5, 35, 100, 10, 8), 7)
		t.equal(Wind.clutchHeal(buff("Buoy"), 5, 5, 40, 100, 10, 8), 0)
		t.equal(Wind.clutchHeal(buff("Buoy"), 5, 5, 0, 100, 10, 8), 0)
		t.equal(Wind.clutchHeal(buff("Buoy"), 5, 5, 35, 100, 7.99, 8), 0)
		t.near(Wind.clutchHeal(buff("Buoy"), 5, 5, 35, 100, 8, 8), 7)
		t.equal(buff("FoodCart").Kind, "Heal")
		t.near(buff("FoodCart").To, 0.015)
	end)
	t.test("Oil Tank pressure is forward-only, narrow, quota-bound and deterministic", function()
		local b = buff("OilTank")
		t.equal(b.Kind, "Pressure")
		t.equal(buff("Barrel").Kind, "Burst")
		local ids = Wind.pressureTargets({
			{ Id = 5, X = 1, Z = 0.1 },
			{ Id = 2, X = 1, Z = 0.1 },
			{ Id = 7, X = 0.5, Z = 0.5 },
			{ Id = 8, X = -0.5, Z = 0 },
			{ Id = 9, X = 3, Z = 0 },
			{ Id = 1, X = 2, Z = 0 },
		}, 0, 0, 1, 0, 2.4, 0.36, 2)
		t.equal(#ids, 2)
		t.equal(ids[1], 2)
		t.equal(ids[2], 5)
		t.equal(#Wind.pressureTargets({}, 0, 0, 0, 0, 2, 0.5, 3), 0)
	end)
end
