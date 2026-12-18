--!strict
-- Visuals only. Legacy box models remain the fallback when the prefabs are absent.
-- Cow, Shark and BabyDragon must face +X in their exported rest pose (object attack actors).
return table.freeze({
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
