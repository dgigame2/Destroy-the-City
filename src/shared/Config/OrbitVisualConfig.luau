--!strict
-- Visuals only. Legacy box models remain the fallback when the prefabs are absent.
-- Cow, Shark and BabyDragon must face +X in their exported rest pose (object attack actors).
return table.freeze({
	ReviewLeadSeconds = 0.08,
	ObjectMotion = table.freeze({
		ContactCap = 6,
		ValueBytes = 160000,
		ChunkBytes = 120000,
		TotalBytes = 360000,
		MaxChunks = 3,
		CacheCount = 4,
		LowCacheCount = 2,
		QueueCount = 6,
		RetrySeconds = 12,
		BuildBudget = 0.002, -- s por quadro montando a malha de um clipe
		MaxMeshes = 12,
		MaxTriangles = 9000,
		LowTriangles = 9000,
		MaxActive = 3,
		LowActive = 1,
		MaxTracks = 96,
		LowTracks = 48,
		RemoteTracks = 54,
		RemoteDistance = 240,
		WatchdogMargin = 0.25,
	}),
	Prefabs = table.freeze({
		ATM = "DE_Orbit_ATM",
		ArmoredTruck = "DE_Orbit_ArmoredTruck",
		BabyDragon = "DE_Orbit_BabyDragon",
		BankVault = "DE_Orbit_BankVault",
		Cow = "DE_Orbit_Cow",
		Excavator = "DE_Orbit_Excavator",
		Helicopter = "DE_Orbit_Helicopter",
		Jet = "DE_Orbit_Jet",
		Meteor = "DE_Orbit_Meteor",
		MiniBlackHole = "DE_Orbit_MiniBlackHole",
		Rocket = "DE_Orbit_Rocket",
		Satellite = "DE_Orbit_Satellite",
		Shark = "DE_Orbit_Shark",
		Submarine = "DE_Orbit_Submarine",
		Train = "DE_Orbit_Train",
	}),
	-- Override only the circulating thumbnails, not city props or object effects.
	OrbitOnlyPrefabs = table.freeze({
		IceCreamStand = "DE_Orbit_IceCreamStand",
		FoodCart = "DE_Orbit_FoodCart",
	}),
	Orbit = table.freeze({
		HeightFractions = table.freeze({ 0.18, 0.36, 0.54 }),
		MinimumRadius = 1.35,
		ModelSize = 0.45,
		Clearance = 0.05,
		DragonBank = math.rad(14), -- Baby Dragon: inclinação para dentro da curva
		DragonFlapDistance = 240, -- studs da câmera (mais 4 raios) até onde ele bate as asas
	}),
	MeteorTrail = table.freeze({
		OuterWidth = 0.71,
		CoreWidth = 0.31,
		OuterLifetime = 0.17,
		CoreLifetime = 0.12,
		SparkRate = 20,
		WarpMin = 28,
		WarpRadius = 2,
	}),
})
