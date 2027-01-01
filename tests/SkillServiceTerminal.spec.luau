-- Exercise the real SkillService with a controllable clock and an in-memory city.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Skills = require("../src/shared/Logic/Skills")
local SkillConfig = require("../src/shared/Config/SkillConfig")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")

local source = fs.readFile("src/server/Match/SkillService.luau")

local function serverCast(form, config)
	local elapsed: number = 0
	local position = { X = 0, Y = 2, Z = 0 }
	local player = {
		UserId = 8,
		Parent = true,
		GetAttribute = function(_, _key)
			return nil
		end,
	}
	local silent = { Connect = function() end }
	local special = {}
	local loop
	local events = { start = 0, finish = 0, orb = 0, calls = 0, damage = 0 }
	local targetX, targetZ
	local root = { Position = position }
	local workspace = {
		GetServerTimeNow = function()
			return elapsed
		end,
	}
	local players = {
		PlayerAdded = silent,
		PlayerRemoving = silent,
		GetPlayers = function()
			return {}
		end,
	}
	local shared = {
		Logic = { Pvp = "pvp", Skills = "skills", Tornado = "tornado" },
		Config = { SkillConfig = "config", TornadoConfig = "tconfig" },
		Remotes = "remotes",
		Tornadoes = "tornadoes",
	}
	local modules = {
		pvp = {
			direction = function(x, z)
				return x, z
			end,
		},
		skills = Skills,
		tornado = {
			form = function()
				return form
			end,
			dps = function()
				return 1
			end,
			radius = function()
				return 1
			end,
		},
		tornadoes = {
			list = function()
				return {}
			end,
		},
		config = config,
		tconfig = TornadoConfig,
		orbs = {
			collectAt = function(_, _, _, _, cap)
				assert(cap == 30, "a coleta do Maelstrom preserva o limite de 30")
				events.orb += 1
			end,
		},
		pvpService = {
			alive = function()
				return true
			end,
			rootOf = function()
				return root
			end,
			levelOf = function()
				return form
			end,
		},
		tornadoService = {
			skillStarted = function() end,
			reportHits = function()
				return function() end
			end,
			hitCity = function(_, x, z, r, damage)
				events.calls += 1
				if targetX ~= nil and (targetX - x) ^ 2 + (targetZ - z) ^ 2 <= r * r then
					events.damage += damage
				end
				return 0
			end,
		},
		remotes = {
			Names = { Functions = { Special = "special" }, Unreliable = { SkillFx = "start", SkillEndFx = "finish" } },
			func = function()
				return special
			end,
			unreliable = function(name)
				return {
					FireAllClients = function()
						events[name] += 1
					end,
				}
			end,
		},
	}
	local services = {
		Players = players,
		Workspace = workspace,
		ReplicatedStorage = {
			WaitForChild = function()
				return shared
			end,
		},
	}
	local env = {
		game = {
			GetService = function(_, name)
				return assert(services[name], "servico inesperado: " .. name)
			end,
		},
		script = {
			Parent = {
				Parent = { Loop = "loop" },
				OrbService = "orbs",
				PvpService = "pvpService",
				TornadoService = "tornadoService",
			},
		},
		warn = function(...)
			error(table.concat({ ... }, " ")) -- o Loop engole o erro do passo; no teste ele tem que aparecer
		end,
		require = function(name)
			return assert(modules[name], name)
		end,
		task = {
			spawn = function(f)
				loop = coroutine.create(f)
			end,
			wait = coroutine.yield,
		},
	}
	modules.loop = luau.load(fs.readFile("src/server/Loop.luau"), { environment = env })()
	local svc = luau.load(source, { environment = env })()
	svc.start()
	assert(coroutine.resume(loop))
	assert(special.OnServerInvoke(player, 1, 0) == config[form].Name, "o servidor deve aceitar a skill")
	return function(t, x, z)
		elapsed, targetX, targetZ = t, x, z
		local ok, err = coroutine.resume(loop, TornadoConfig.Tick)
		assert(ok, err)
	end,
		events
end

return function(t)
	for _, row in { { 10, "Spiral Devastation", 4, 3.6, 60, 1.3, 30 }, { 13, "Fang Storm", 2.8, 5.6, 50, 5.6, 0 } } do
		local form, name, terminalR, terminalDamage, oldCap, tickRate, orbCap = table.unpack(row)
		t.test(name .. ": mantem ticks ativos e corta o dano terminal sem deixar rastro", function()
			local def = SkillConfig[form]
			t.equal(def.Name, name)
			t.equal(def.Burst, nil)
			t.equal(def.CityRate, tickRate)
			t.equal(if def.Orbs then def.Orbs.Cap else 0, orbCap)
			local duration = Skills.duration(def)
			local elapsed = duration - 0.2
			local zone = Skills.zones(def, elapsed, 0, 0, 0, 0, 1, 0, 1)[1]
			local oldConfig = table.clone(SkillConfig)
			local oldDef = table.clone(def)
			oldDef.Burst = { Size = terminalR, City = terminalDamage, Cap = oldCap, PerItem = 0.03 }
			oldConfig[form] = oldDef
			local tick, now = serverCast(form, SkillConfig)
			local tickOld, before = serverCast(form, oldConfig)
			local targetX, targetZ = Skills.burstAt(def, 0, 0, 0, 0, 1, 0, 1)
			for _, run in { tick, tickOld } do
				run(elapsed, zone.X, zone.Z)
			end
			t.truthy(now.damage > 0)
			t.near(now.damage, before.damage)
			t.equal(now.calls, before.calls)
			t.equal(now.start, 1)
			t.equal(now.orb, if orbCap > 0 then 1 else 0)
			local activeDamage, activeCalls, activeOrbs = now.damage, now.calls, now.orb
			-- At exact expiry replace the active target with a late entrant at the old burst center.
			for _, at in { duration, duration + 0.2, duration + 0.4 } do
				tick(at, targetX, targetZ)
				tickOld(at, targetX, targetZ)
			end
			t.near(now.damage, activeDamage)
			t.equal(now.calls, activeCalls)
			t.equal(now.orb, activeOrbs)
			t.equal(now.finish, 0)
			t.near(before.damage - activeDamage, terminalDamage)
			t.equal(before.finish, 1)
		end)
	end

	t.test("Vortex Slam ainda da dano e emite a explosao no fim", function()
		local run, events = serverCast(3, SkillConfig)
		local def = SkillConfig[3]
		run(Skills.duration(def), 0, 0)
		t.truthy(events.damage > 0)
		t.equal(events.finish, 1)
	end)
end
