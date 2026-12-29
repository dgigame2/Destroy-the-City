--!strict
-- Baby Dragon com ossos: aplica os clipes de Config/DragonMotion direto em Bone.Transform (não usa Animator nem asset de animação).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoneClip = require(Shared.Logic.BoneClip)
local Motion = require(Shared.Config.DragonMotion)

local DragonPose = {}

local built: { [string]: { { CFrame } } } = {}
local function clipOf(name: string): { { CFrame } }
	local ready = built[name]
	if ready then
		return ready
	end
	local out = {}
	local moved = #Motion.Bones * 4
	for _, raw in Motion.Clips[name].Frames do
		local frame = {}
		for i, bone in Motion.Bones do
			local at = table.find(Motion.Moved, bone)
			local p = if at then moved + (at - 1) * 3 else nil
			local q = (i - 1) * 4
			frame[i] = CFrame.new(
				if p then raw[p + 1] / 1000 else 0,
				if p then raw[p + 2] / 1000 else 0,
				if p then raw[p + 3] / 1000 else 0,
				raw[q + 1] / 1000,
				raw[q + 2] / 1000,
				raw[q + 3] / 1000,
				raw[q + 4] / 1000
			)
		end
		table.insert(out, frame)
	end
	built[name] = out
	return out
end

-- os ossos na ordem dos clipes; nil = a peça ainda não tem o esqueleto
function DragonPose.bones(root: Instance): { Bone }?
	local list = {}
	for _, name in Motion.Bones do
		local bone = root:FindFirstChild(name, true)
		if not bone or not bone:IsA("Bone") then
			return nil
		end
		table.insert(list, bone)
	end
	return list
end

-- Mudar MeshPart.Size não muda os ossos (Model:ScaleTo muda): põe o esqueleto no tamanho da malha.
function DragonPose.fit(bones: { Bone }, scale: number)
	local source = ReplicatedStorage.Assets:FindFirstChild("M_DX_BabyDragon_corpo")
	if not source then
		return
	end
	for _, bone in bones do
		local rest = source:FindFirstChild(bone.Name, true)
		if rest and rest:IsA("Bone") then
			bone.CFrame = rest.CFrame.Rotation + rest.CFrame.Position * scale
		end
	end
end

-- voo + `breath` (0 a 1) do sopro no segundo `breathTime`. scale = studs por unidade do Blender.
function DragonPose.apply(bones: { Bone }, scale: number, flyTime: number, breath: number?, breathTime: number?)
	local function sample(name: string, time: number)
		local clip, frames = Motion.Clips[name], clipOf(name)
		local i, j, f = BoneClip.frames(#frames, clip.Seconds, clip.Loop, time)
		return frames[i], frames[j], f
	end
	local w = breath or 0
	local a, b, f = sample("Fly", flyTime)
	local c, d, g = sample("FireBreath", breathTime or 0)
	for i, bone in bones do
		local pose = if w >= 1
			then c[i]:Lerp(d[i], g)
			elseif w <= 0 then a[i]:Lerp(b[i], f)
			else a[i]:Lerp(b[i], f):Lerp(c[i]:Lerp(d[i], g), w)
		bone.Transform = pose.Rotation + pose.Position * scale
	end
end

return DragonPose
