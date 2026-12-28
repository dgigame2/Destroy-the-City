local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Wind = require("../src/shared/Logic/Wind")
local Motion = require("../src/shared/Logic/WindMotion")
local WindConfig = require("../src/shared/Config/WindConfig")
local Orbit = require("../src/shared/Config/OrbitVisualConfig")

return function(t)
	local manifest = serde.decode("json", fs.readFile("assets/objects-motion-production/manifest.json"))
	local project = serde.decode("json", fs.readFile("default.project.json"))
	local library = project.tree.ReplicatedStorage.WindMotionClips

	t.test("Objects production: exact sixteen supported ids use their original Auto/object-Q/Burst buff", function()
		local count, auto, skill, burst = 0, 0, 0, 0
		for id, kind in Motion.Triggers do
			count += 1
			if kind == "Auto" then
				auto += 1
			elseif kind == "Skill" then
				skill += 1
			else
				burst += 1
			end
			local object = assert(Wind.find(WindConfig, id), id)
			local matched = false
			for _, buff in object.Buffs do
				matched = matched or buff.Kind == kind or buff.Kind == "Active" -- 27/12: alguns viraram skill do G; o clipe é o mesmo
			end
			t.truthy(matched)
			t.truthy(library[id])
			t.equal(manifest.clips[id].trigger, kind)
		end
		t.equal(count, 16)
		t.equal(auto, 6)
		t.equal(skill, 6)
		t.equal(burst, 4)
		t.falsy(Motion.supported("Ashfall"))
		t.falsy(Motion.supported("NaturalSand"))
		t.falsy(
			project.tree.ReplicatedStorage["$attributes"]
				and project.tree.ReplicatedStorage["$attributes"].WindMotionReview
		)
	end)

	t.test("Objects production: mounted clips are exact, bounded, and use original target capacity", function()
		local clips, chunked, parts = 0, 0, 0
		for id, entry in manifest.clips do
			clips += 1
			local raw = fs.readFile(entry.source)
			local mount = library[id]["$path"]
			if entry.parts then
				chunked += 1
				local strings = {}
				for i, part in entry.parts do
					local expected = mount .. "/" .. Motion.partName(i) .. ".txt"
					t.equal(part.path, expected)
					local text = fs.readFile(expected)
					t.truthy(#text <= Orbit.ObjectMotion.ChunkBytes)
					t.truthy(utf8.len(text))
					table.insert(strings, text)
					parts += 1
				end
				t.equal(table.concat(strings), raw)
			else
				t.equal(mount, entry.source)
				t.truthy(#raw <= Orbit.ObjectMotion.ValueBytes)
			end
			local clip = serde.decode("json", raw)
			t.equal(clip.id, id)
			t.truthy(entry.authoredDestinations >= 1 and entry.authoredDestinations <= 3)
			t.truthy(entry.meshCount <= Orbit.ObjectMotion.MaxMeshes)
			t.truthy(entry.trackCount <= Orbit.ObjectMotion.MaxTracks)
			t.truthy(entry.triangleCount <= Orbit.ObjectMotion.MaxTriangles)
		end
		t.equal(clips, 16)
		t.equal(chunked, 2)
		t.equal(parts, 5)
	end)

	t.test("Objects production: visual contacts fit authored cap without changing the six-hit Q limit", function()
		t.equal(Orbit.ObjectMotion.ContactCap, 6)
		t.truthy(Orbit.ObjectMotion.LowCacheCount < Orbit.ObjectMotion.CacheCount)
		t.truthy(Orbit.ObjectMotion.LowTracks < Orbit.ObjectMotion.MaxTracks)
		t.truthy(Orbit.ObjectMotion.RemoteTracks < Orbit.ObjectMotion.MaxTracks)
		t.equal(Orbit.ObjectMotion.LowActive, 1)
	end)
end
