--!strict
-- Existing object effects remain the fallback if the optional mesh budget/API is unavailable.
local Assets = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Http = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Motion = require(ReplicatedStorage.Shared.Logic.WindMotion)
local OrbitConfig = require(ReplicatedStorage.Shared.Config.OrbitVisualConfig)
local Config = OrbitConfig.ObjectMotion
local Options = require(script.Parent.Parent.Options)

local Player = {}
local cache: { [string]: any } = {}
local equipped: { [PVInstance]: { Id: string, Own: boolean, Low: boolean } } = {}
local refs: { [string]: number } = {}
local cacheFailures: { [string]: number } = {}
local memoryFailures = 0
local queue: { { Id: string, Own: boolean, Low: boolean } } = {}
local active: { [PVInstance]: any } = {}
local pending = false
local unavailable = false
local connection: RBXScriptConnection? = nil

local function vector(v, divisor)
	return Vector3.new(v[1], v[3], -v[2]) / divisor
end

local function dispose(entry)
	for _, part in entry.parts do
		part:Destroy()
	end
	for _, mesh in entry.meshes do
		mesh:Destroy()
	end
end

local function textOf(node: Instance?): string?
	if not node then
		return nil
	end
	if node:IsA("StringValue") then
		local size = #node.Value
		local max = if ReplicatedStorage:GetAttribute("WindMotionReview") == true
			then Config.TotalBytes
			else Config.ValueBytes
		return if size > 0 and size <= max then node.Value else nil
	end
	if not node:IsA("Folder") then
		return nil
	end
	local n = #node:GetChildren()
	if n < 2 or n > Config.MaxChunks then
		return nil
	end
	local parts = {}
	local total = 0
	for i = 1, n do
		local part = node:FindFirstChild(Motion.partName(i))
		if not part or not part:IsA("StringValue") or #part.Value == 0 or #part.Value > Config.ChunkBytes then
			return nil
		end
		total += #part.Value
		table.insert(parts, part.Value)
	end
	return if total <= Config.TotalBytes then table.concat(parts) else nil
end

local function reserve(own: boolean, low: boolean)
	local count, victim = 0, nil
	for id, entry in cache do
		count += 1
		if
			not entry.loading
			and entry.users == 0
			and (own or not entry.own)
			and (
				not victim
				or (cache[victim].own and not entry.own)
				or (entry.own == cache[victim].own and entry.used < cache[victim].used)
			)
		then
			victim = id
		end
	end
	if count < (if low then Config.LowCacheCount else Config.CacheCount) then
		return true
	end
	if not victim then
		return false
	end
	local entry = cache[victim]
	cache[victim] = nil
	dispose(entry)
	return true
end

-- Malhas já importadas (assets/perto): nada para montar nem memória de EditableMesh. nil = falta alguma.
local function imported(id: string, count: number): { MeshPart }?
	local folder = ReplicatedStorage:FindFirstChild("WindMotionMeshes")
	local parts = {}
	for i = 1, if folder then count else 0 do
		local source = (folder :: Instance):FindFirstChild(`O_{id}_{i}`)
		if not source or not source:IsA("MeshPart") then
			return nil
		end
		table.insert(parts, source)
	end
	for i, source in parts do
		local part = source:Clone()
		part.CanCollide, part.CanQuery, part.CanTouch, part.Anchored, part.CastShadow = false, false, false, true, false
		parts[i] = part
	end
	return if count > 0 and #parts == count then parts else nil
end

local function prepare(id: string, entry, text: string, low: boolean)
	local first = nil
	if ReplicatedStorage:FindFirstChild("WindMotionMeshes") == nil then
		if not RunService:IsStudio() then
			return
		end
		-- Sem memória para malha: falha já, antes de ler o clipe inteiro (tentava de novo a cada RetrySeconds e travava um quadro).
		first = assert(Assets:CreateEditableMesh(), "editable mesh memory unavailable")
		table.insert(entry.meshes, first)
	end
	local clip = Http:JSONDecode(text)
	assert(clip.id == id and #clip.meshes <= Config.MaxMeshes and #clip.nodes <= Config.MaxTracks, "invalid clip")
	assert(clip.impact > 0 and clip.endFrame <= 180 and #clip.root > 0, "invalid timeline")
	local triangles = 0
	for _, shape in clip.meshes do
		triangles += #shape[2]
	end
	assert(triangles <= (if low then Config.LowTriangles else Config.MaxTriangles), "clip exceeds device budget")
	entry.clip = clip
	local ready = imported(id, #clip.meshes)
	if ready then
		entry.parts = ready
		ContentProvider:PreloadAsync(ready)
		entry.ready = true
		return
	end
	-- No jogo, se a importação estiver incompleta, WindClient usa o efeito simples.
	-- Só o Studio monta clipes de revisão a partir dos vértices.
	if not RunService:IsStudio() then
		return
	end
	-- a malha inteira num quadro só travava: monta aos poucos (Config.BuildBudget s por quadro)
	local started = os.clock()
	local function breathe()
		if os.clock() - started > Config.BuildBudget then
			task.wait()
			started = os.clock()
		end
	end
	task.wait() -- a leitura do clipe já gastou este quadro
	for i, shape in clip.meshes do
		if not refs[id] then
			return
		end
		-- AssetService may reject this API or return nil when device editable memory is exhausted.
		local mesh = if i == 1 and first
			then first
			else assert(Assets:CreateEditableMesh(), "editable mesh memory unavailable")
		if mesh ~= first then
			table.insert(entry.meshes, mesh)
		end
		local vertices, colors = {}, {}
		for _, v in shape[1] do
			table.insert(vertices, mesh:AddVertex(vector(v, 10000)))
			breathe()
		end
		for _, rgb in shape[3] do
			table.insert(colors, mesh:AddColor(Color3.fromRGB(rgb[1], rgb[2], rgb[3]), 1))
		end
		for _, f in shape[2] do
			local face = mesh:AddTriangle(vertices[f[1]], vertices[f[2]], vertices[f[3]])
			local color = colors[f[4]]
			mesh:SetFaceColors(face, { color, color, color })
			breathe()
		end
		local part = Assets:CreateMeshPartAsync(Content.fromObject(mesh))
		part.Color = Color3.new(1, 1, 1)
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Anchored = true
		part.CastShadow = false
		table.insert(entry.parts, part)
	end
	entry.ready = true
end

local function pump()
	if pending or unavailable then
		return
	end
	while #queue > 0 do
		local job = table.remove(queue, 1)
		local id = job.Id
		if not refs[id] or cache[id] or os.clock() < (cacheFailures[id] or 0) then
			continue
		end
		local folder = ReplicatedStorage:FindFirstChild("WindMotionClips")
		local text = textOf(folder and folder:FindFirstChild(id))
		if text == nil or not reserve(job.Own, job.Low) then
			cacheFailures[id] = os.clock() + Config.RetrySeconds
			continue
		end
		pending = true
		local entry =
			{ ready = false, loading = true, meshes = {}, parts = {}, users = 0, used = os.clock(), own = job.Own }
		cache[id] = entry
		task.spawn(function()
			local ok, why = pcall(prepare, id, entry, text, job.Low)
			entry.loading = false
			if not ok or not entry.ready or not refs[id] then
				cache[id] = nil
				dispose(entry)
				if ok and not entry.ready and refs[id] then
					cacheFailures[id] = os.clock() + Config.RetrySeconds
				end
				if not ok then
					cacheFailures[id] = os.clock() + Config.RetrySeconds
					local reason = string.lower(tostring(why))
					if string.find(reason, "memory", 1, true) then
						-- aparelho sem memória para malha: insistir a cada RetrySeconds só gastava quadro
						memoryFailures += 1
						cacheFailures[id] = os.clock() + Config.RetrySeconds * 2 ^ math.min(memoryFailures, 6)
					else
						memoryFailures = 0
					end
					unavailable = string.find(reason, "permission", 1, true) ~= nil
						or string.find(reason, "not enabled", 1, true) ~= nil
						or string.find(reason, "not allowed", 1, true) ~= nil
					if unavailable then
						table.clear(queue)
					end
					if ReplicatedStorage:GetAttribute("WindMotionReview") == true then
						warn("WindMotion", id, why)
					end
				end
			end
			pending = false
			task.defer(pump)
		end)
		return
	end
end

local function request(id: string, own: boolean, low: boolean)
	if unavailable or cache[id] or os.clock() < (cacheFailures[id] or 0) then
		return
	end
	for i, job in queue do
		if job.Id == id then
			if own and not job.Own then
				table.remove(queue, i)
				table.insert(queue, 1, { Id = id, Own = own, Low = low })
			end
			return
		end
	end
	if #queue >= Config.QueueCount then
		if not own then
			return
		end
		table.remove(queue)
	end
	local job = { Id = id, Own = own, Low = low }
	if own then
		table.insert(queue, 1, job)
	else
		table.insert(queue, job)
	end
	pump()
end

local function stop(orbit: PVInstance)
	local cast = active[orbit]
	if not cast then
		return
	end
	active[orbit] = nil
	cast.Entry.users -= 1
	cast.Restore()
	cast.Folder:Destroy()
	if next(active) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

function Player.bind(id: string, orbit: PVInstance, own: boolean?, low: boolean?)
	if not Motion.supported(id) or equipped[orbit] then
		return
	end
	local localOwner = own == true
	equipped[orbit] = { Id = id, Own = localOwner, Low = low == true }
	refs[id] = (refs[id] or 0) + 1
	orbit.Destroying:Once(function()
		stop(orbit)
		equipped[orbit] = nil
		local remaining = (refs[id] or 1) - 1
		refs[id] = if remaining > 0 then remaining else nil
		if remaining <= 0 then
			local entry = cache[id]
			if entry and not entry.loading then
				cache[id] = nil
				dispose(entry)
			end
		end
	end)
	-- Warm only equipped local clips; remote actors enqueue on a visible real cast.
	if localOwner and Options.fxScale() > 0 then
		request(id, true, low == true)
	end
end

local function contact(parent, pos, tint, size)
	local part = Instance.new("Part")
	part.Name = "WindContact"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.05
	part.Position = pos
	local attachment = Instance.new("Attachment")
	attachment.Parent = part
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.Color = ColorSequence.new(tint)
	particles.Size = NumberSequence.new(size * 0.16, 0)
	particles.Speed = NumberRange.new(size * 0.3, size * 0.8)
	particles.SpreadAngle = Vector2.new(100, 100)
	particles.Lifetime = NumberRange.new(0.10, 0.22)
	particles.LightEmission = 0.55
	particles.Rate = 0
	particles.Parent = attachment
	part.Parent = parent
	particles:Emit(5)
	Debris:AddItem(part, 0.32)
end

local hidden: { [PVInstance]: any } = {}
local function hide(orbit)
	local state = hidden[orbit]
	if not state then
		state = { count = 0, parts = {} }
		hidden[orbit] = state
		local pieces = orbit:GetDescendants()
		if orbit:IsA("BasePart") then
			table.insert(pieces, orbit)
		end
		for _, p in pieces do
			if p:IsA("BasePart") then
				state.parts[p] = p.LocalTransparencyModifier
				p.LocalTransparencyModifier = 1
			end
		end
	end
	state.count += 1
	return function()
		state.count -= 1
		if state.count == 0 then
			hidden[orbit] = nil
			for p, alpha in state.parts do
				if p.Parent and p.LocalTransparencyModifier == 1 then
					p.LocalTransparencyModifier = alpha
				end
			end
		end
	end
end

local function pose(row)
	local x, y, z, w = row[6], row[8], -row[7], row[5]
	local rotation = if w == 0
			and x == 0
			and y == 0
			and z == 0
		then CFrame.identity
		else CFrame.new(0, 0, 0, x, y, z, w)
	return CFrame.new(row[2], row[4], -row[3]) * rotation, Vector3.new(row[9], row[11], row[10])
end

local function play(
	orbit: PVInstance,
	contacts: { Vector3 },
	folder: Instance,
	low: boolean,
	tint: Color3,
	fullTiming: boolean?
): boolean
	local binding = equipped[orbit]
	if not binding or not orbit.Parent or #contacts == 0 or Options.fxScale() <= 0 then
		return false
	end
	local camera = Workspace.CurrentCamera
	if
		not camera
		or (not binding.Own and (camera.CFrame.Position - orbit:GetPivot().Position).Magnitude > Config.RemoteDistance)
	then
		return false
	end
	local targets = {}
	for i = 1, math.min(#contacts, Config.ContactCap) do
		local v = contacts[i]
		if typeof(v) == "Vector3" and v.Magnitude < math.huge then
			table.insert(targets, v)
		end
	end
	if #targets == 0 then
		return false
	end
	contacts = targets
	local id = binding.Id
	local entry = cache[id]
	if not entry or not entry.ready then
		request(id, binding.Own, low)
		return false
	end
	stop(orbit)
	local running = 0
	for _ in active do
		running += 1
	end
	local reduced = GuiService.ReducedMotionEnabled
	if running >= (if low or reduced then Config.LowActive else Config.MaxActive) then
		return false
	end
	local budget = if low or reduced
		then Config.LowTracks
		elseif binding.Own then Config.MaxTracks
		else Config.RemoteTracks
	local clip = entry.clip
	local visibleNodes = {}
	-- Preserve the main actor/track for every existing target before making room for secondary particles.
	for index, node in clip.nodes do
		if contacts[node.dest] and node.actor then
			table.insert(visibleNodes, index)
		end
	end
	for index, node in clip.nodes do
		if #visibleNodes >= budget then
			break
		end
		local extra = node.contact or string.find(node.name, "Fumaça") or string.find(node.name, "Poeira")
		if contacts[node.dest] and not node.actor and (not (low or reduced) or not extra or index % 3 == 0) then
			table.insert(visibleNodes, index)
		end
	end
	if #visibleNodes == 0 or #visibleNodes > budget then
		return false
	end
	local from = orbit:GetPivot().Position
	local extent = if orbit:IsA("Model") then orbit:GetExtentsSize() else (orbit :: BasePart).Size
	local size = math.max(extent.X, extent.Y, extent.Z, 0.1)
	local unit = size / 2.8
	local axes = {}
	for _, target in contacts do
		local dx = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		local axis = if dx.Magnitude > 0.001 then dx.Unit else Vector3.xAxis
		table.insert(axes, CFrame.fromMatrix(from, axis, Vector3.yAxis, axis:Cross(Vector3.yAxis)))
	end
	local cast = Instance.new("Folder")
	cast.Name = "WindMotion_" .. clip.id
	local tracks = {}
	for _, i in visibleNodes do
		local node = clip.nodes[i]
		local template = entry.parts[node.mesh]
		if not template then
			cast:Destroy()
			return false
		end
		local part = template:Clone()
		part.Name = node.name
		part.Transparency = 1
		part.Parent = cast
		table.insert(tracks, { part = part, node = node, cursor = 1, size = part.MeshSize })
	end
	cast.Parent = folder
	local restore = hide(orbit)
	local start = os.clock()
	local full = fullTiming == true and ReplicatedStorage:GetAttribute("WindMotionReview") == true
	local function draw()
		local elapsed = os.clock() - start
		local frame = if full then elapsed * 60 else Motion.frame(elapsed, clip.impact, OrbitConfig.ReviewLeadSeconds)
		local view = Workspace.CurrentCamera
		if
			frame > clip.endFrame
			or not equipped[orbit]
			or not orbit.Parent
			or not cast.Parent
			or not view
			or (not binding.Own and (view.CFrame.Position - from).Magnitude > Config.RemoteDistance)
		then
			stop(orbit)
			return
		end
		for _, track in tracks do
			local node = track.node
			local rows = node.poses
			while track.cursor < #rows and rows[track.cursor + 1][1] <= frame do
				track.cursor += 1
			end
			local a = rows[track.cursor]
			local b = rows[math.min(track.cursor + 1, #rows)]
			local cf, scale = pose(a)
			if b ~= a then
				local weight = math.clamp((frame - a[1]) / (b[1] - a[1]), 0, 1)
				local endCf, endScale = pose(b)
				-- The hidden sample contains no orientation or position.
				if a[9] == 0 then
					cf = endCf
				elseif b[9] ~= 0 then
					cf = cf:Lerp(endCf, weight)
				end
				scale = scale:Lerp(endScale, weight)
			end
			local visible = scale.Magnitude > 0.004
			track.part.Transparency = if visible then 0 else 1
			if visible then
				local axis = axes[node.dest]
				local target = axis:PointToObjectSpace(contacts[node.dest])
				local base = cf.Position - Vector3.new(-2.05, 1.62, 0)
				local rootSample = clip.root[math.min(#clip.root, 1 + math.floor(frame / 2))]
				local along = if node.actor then rootSample[1] + 2.05 else base.X
				local delta = target - Vector3.new(5.2, -0.07, 0) * unit
				-- Optional clip fields: `mouth` keeps a jet glued to the emitter, `lunge` lets a diving actor reach the target.
				local from0 = if clip.mouth and not node.actor
					then math.clamp(rootSample[1] + 2.05 + clip.mouth, 0, 4.5)
					else 0
				local reach = clip.lunge or 5.2
				-- Offset of the actor itself (first target); a glued effect or load starts there and ends on its own target.
				local carried = Vector3.zero
				if clip.mouth then
					local first = axes[1]:PointToObjectSpace(contacts[1]) - Vector3.new(5.2, -0.07, 0) * unit
					carried = first * math.clamp((rootSample[1] + 2.05) / reach, 0, 1)
				end
				local t = math.clamp((along - from0) / (5.2 - from0), 0, 1)
				local offset = if node.actor then delta * math.clamp(along / reach, 0, 1) else carried:Lerp(delta, t)
				local rotation = cf.Rotation
				-- Stretch individual stream spans between their transformed endpoints.
				if
					string.find(node.name, "ondulada")
					or string.find(node.name, "Sopro de brasa")
					or string.find(node.name, "Traçante")
					or string.find(node.name, "Pulso")
					or string.find(node.name, "Foco")
				then
					local v = rotation.XVector * unit + (delta - carried) * (rotation.XVector.X / (5.2 - from0))
					if v.Magnitude > 0.001 then
						scale *= Vector3.new(v.Magnitude / unit, 1, 1)
						rotation = CFrame.fromRotationBetweenVectors(rotation.XVector, v.Unit) * rotation
					end
				end
				track.part.Size = (track.size * scale * unit):Max(Vector3.one * 0.001)
				local position = axis:PointToWorldSpace(base * unit + offset)
				if clip.mouth and not node.actor and node.dest > 1 then
					-- Resting on the model it follows the first target's facing; only the flight turns to its own.
					position = axes[1]
						:PointToWorldSpace(base * unit + carried)
						:Lerp(axis:PointToWorldSpace(base * unit + delta), t)
				end
				track.part.CFrame = CFrame.new(position) * axis.Rotation * rotation
			end
		end
	end
	entry.users += 1
	entry.used = start
	active[orbit] = { Entry = entry, Folder = cast, Restore = restore, Draw = draw }
	local initialized = pcall(draw)
	if not initialized then
		stop(orbit)
		return false
	end
	if not active[orbit] then
		return false
	end
	-- Only create contact marks after a successful animation start; no duplicate fallback.
	for _, target in contacts do
		pcall(contact, cast, target, tint, size)
	end
	if not connection and next(active) then
		connection = RunService.RenderStepped:Connect(function()
			for key, state in active do
				if not pcall(state.Draw) then
					stop(key)
				end
			end
		end)
	end
	-- Parent removal/respawn is handled above; this also bounds cleanup if render updates are suspended.
	local state = active[orbit]
	task.delay(clip.endFrame / 60 + Config.WatchdogMargin, function()
		if state and active[orbit] == state then
			stop(orbit)
		end
	end)
	return true
end

function Player.play(
	orbit: PVInstance,
	contacts: { Vector3 },
	folder: Instance,
	low: boolean,
	tint: Color3,
	fullTiming: boolean?
): boolean
	local ok, played = pcall(play, orbit, contacts, folder, low, tint, fullTiming)
	if not ok then
		stop(orbit)
		return false
	end
	return played
end

return Player
