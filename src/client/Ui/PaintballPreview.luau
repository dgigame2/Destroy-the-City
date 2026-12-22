--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TornadoSkinConfig = require(Shared:WaitForChild("Config"):WaitForChild("TornadoSkinConfig"))
local TornadoSkins = require(Shared:WaitForChild("Logic"):WaitForChild("TornadoSkins"))

local SkinSizing = require(Shared:WaitForChild("Logic"):WaitForChild("SkinSizing"))
local VisualModels = require(script.Parent.Parent.City.VisualModels)
local Menu = require(script.Parent.Menu)
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local PaintballPreview = {}

export type Preview = {
	Show: (form: string) -> boolean,
	Clear: () -> (),
	Root: Frame,
}

local FIELD_OF_VIEW = 38
local FRAME_FILL = 0.95 -- esfera que envolve a malha: já sobra margem
local VIEW_DIRECTION = Vector3.new(-0.55, -0.39, -1).Unit

local function resolvePaintball(form: string): string?
	return TornadoSkins.modelName(TornadoSkinConfig, form, "Paintball")
end

-- Use the actual MeshPart transforms, not an imported model pivot or a nominal bounding box.
local function centerGeometry(model: Model): number?
	local parts: { BasePart } = {}
	local corners: { Vector3 } = {}
	local minimum = Vector3.one * math.huge
	local maximum = -minimum
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
			if not item:IsA("MeshPart") or item.Transparency >= 1 then
				continue
			end
			local half = item.Size * 0.5
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local point = item.CFrame * Vector3.new(half.X * sx, half.Y * sy, half.Z * sz)
						minimum = minimum:Min(point)
						maximum = maximum:Max(point)
						table.insert(corners, point)
					end
				end
			end
		end
	end
	if #corners == 0 then
		return nil
	end
	local center = (minimum + maximum) * 0.5
	local radius = 0
	for _, point in corners do
		radius = math.max(radius, (point - center).Magnitude)
	end
	if radius < 0.001 or radius >= math.huge then
		return nil
	end
	-- Detached preview clone only: preserve rotations, relative offsets and attachments.
	for _, part in parts do
		part.CFrame -= center
	end
	return radius
end

local function fitCamera(camera: Camera, radius: number, normalSize: number?)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FIELD_OF_VIEW
	local slope = math.tan(math.rad(FIELD_OF_VIEW * 0.5)) * FRAME_FILL
	local distance = if normalSize
		then SkinSizing.previewDistance(normalSize, TornadoSkinConfig.PreviewSpan, FIELD_OF_VIEW)
		else radius + radius / slope
	camera.CFrame = CFrame.lookAt(-VIEW_DIRECTION * distance, Vector3.zero)
	camera.Focus = CFrame.identity
end

-- matchSkins: mesmo enquadramento das outras skins (menu SKINS). Sem static nem matchSkins, arrastar gira; + / -, roda e pinça dão zoom.
function PaintballPreview.new(
	host: Frame,
	x: number,
	y: number,
	w: number,
	h: number,
	static: boolean?,
	matchSkins: boolean?
): Preview
	assert(w > 0 and h > 0, "PaintballPreview precisa de dimensões positivas")

	local side = math.min(w, h)

	local root = Instance.new("Frame")
	root.Name = "PaintballPreview"
	root.Position = UDim2.fromOffset(x, y)
	root.Size = UDim2.fromOffset(w, h)
	root.BackgroundColor3 = Color3.fromRGB(13, 18, 32)
	root.BackgroundTransparency = 0.22
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.ZIndex = host.ZIndex
	root.Visible = false
	root.Parent = host

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = root

	local gradient = Instance.new("UIGradient")
	gradient.Name = "PreviewShading"
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(155, 165, 190)),
		ColorSequenceKeypoint.new(0.48, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(135, 145, 170)),
	})
	gradient.Parent = root

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "PaintballViewport"
	-- The viewport camera does not report the panel's dimensions. A square stage has equal FOV on both axes.
	viewport.AnchorPoint = Vector2.new(0.5, 0.5)
	viewport.Position = UDim2.fromScale(0.5, 0.5)
	viewport.Size = UDim2.fromOffset(side, side)
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.Ambient = Color3.fromRGB(175, 178, 195)
	viewport.LightColor = Color3.fromRGB(255, 247, 236)
	viewport.LightDirection = Vector3.new(-0.65, -1, -0.45).Unit
	viewport.ZIndex = root.ZIndex + 1
	viewport.Parent = root

	local activeForm: string? = nil
	local activeModel: Model? = nil
	local activeCamera: Camera? = nil
	local destroyed = false
	local orbit: Tween? = nil
	local home: CFrame? = nil

	local function stopOrbit()
		if orbit then
			orbit:Cancel()
			orbit = nil
		end
	end

	local function animate()
		stopOrbit()
		local camera, origin = activeCamera, home
		if not camera or not origin then
			return
		end
		camera.CFrame = origin
		if static or GuiService.ReducedMotionEnabled then
			return
		end
		local focus = camera.Focus.Position
		local rotated = CFrame.fromAxisAngle(Vector3.yAxis, 0.22):VectorToWorldSpace(origin.Position - focus)
		orbit = TweenService:Create(
			camera,
			TweenInfo.new(3.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ CFrame = CFrame.lookAt(focus + rotated, focus) }
		)
		orbit:Play()
	end
	local reduced = if static then nil else GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(animate)

	-- arrastar para os lados gira a câmera em volta do tornado (o balanço automático para até trocar de forma)
	local drags: { RBXScriptConnection } = {}
	local zoom = 1
	local function setZoom(value: number)
		local camera, origin = activeCamera, home
		if not camera or not origin then
			return
		end
		stopOrbit()
		zoom = math.clamp(value, 0.8, 2.5)
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position.Unit * (origin.Position.Magnitude / zoom), Vector3.zero)
	end
	if not static and not matchSkins then
		local drag: InputObject? = nil
		local lastX = 0
		root.Active = true
		for i, sign in { "-", "+" } do
			local factor = if sign == "+" then 1.25 else 0.8
			local button = Menu.button(root, "rewardData", w - 104 + (i - 1) * 50, h - 50, 44, 44, 10, function()
				setZoom(zoom * factor)
			end)
			button.Name = if sign == "+" then "ZoomIn" else "ZoomOut"
			button.ZIndex = root.ZIndex + 2
			Menu.label(button, 22, Menu.mid(44), sign, 24).ZIndex = root.ZIndex + 3
		end
		root.MouseWheelForward:Connect(function()
			setZoom(zoom * 1.12)
		end)
		root.MouseWheelBackward:Connect(function()
			setZoom(zoom / 1.12)
		end)
		local pinchStart = 1
		root.TouchPinch:Connect(function(_, scale, _, state)
			drag = nil -- dois dedos: não girar junto
			if state == Enum.UserInputState.Begin then
				pinchStart = zoom
			else
				setZoom(pinchStart * scale)
			end
		end)
		root.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if
				kind == Enum.UserInputType.MouseButton1
				or kind == Enum.UserInputType.MouseButton2
				or kind == Enum.UserInputType.Touch
			then
				drag, lastX = input, input.Position.X
				stopOrbit()
			end
		end)
		table.insert(
			drags,
			UserInputService.InputChanged:Connect(function(input)
				local held, camera = drag, activeCamera
				if not held or not camera then
					return
				end
				local mouse = held.UserInputType ~= Enum.UserInputType.Touch
				if input ~= held and not (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then
					return
				end
				local turn = CFrame.Angles(0, (lastX - input.Position.X) * 0.012, 0)
				lastX = input.Position.X
				camera.CFrame = CFrame.lookAt(turn * camera.CFrame.Position, Vector3.zero)
			end)
		)
		table.insert(
			drags,
			UserInputService.InputEnded:Connect(function(input)
				if input == drag or (drag and input.UserInputType == drag.UserInputType) then
					drag = nil
				end
			end)
		)
	end

	local function clear()
		stopOrbit()
		home = nil
		activeForm = nil
		viewport.CurrentCamera = nil

		local model = activeModel
		activeModel = nil

		if model then
			model:Destroy()
		end

		local camera = activeCamera
		activeCamera = nil

		if camera then
			camera:Destroy()
		end

		root.Visible = false
		root:SetAttribute("Form", nil)
		root:SetAttribute("Source", nil)
	end

	local function show(form: string): boolean
		if destroyed then
			return false
		end

		local currentModel = activeModel
		local currentCamera = activeCamera

		if
			activeForm == form
			and currentModel
			and currentModel.Parent == viewport
			and currentCamera
			and currentCamera.Parent == viewport
			and viewport.CurrentCamera == currentCamera
		then
			root.Visible = true
			return true
		end

		clear()
		root.Visible = true

		if form == "" then
			return false
		end

		local source = resolvePaintball(form)

		if not source then
			return false
		end

		local model = VisualModels.cloneSkin(source)

		if not model then
			return false
		end

		if not model:IsA("Model") or not model:FindFirstChildWhichIsA("BasePart", true) then
			model:Destroy()
			return false
		end

		local radius = centerGeometry(model)
		if not radius then
			model:Destroy()
			return false
		end

		local camera = Instance.new("Camera")
		camera.Name = "PaintballPreviewCamera"

		fitCamera(camera, radius, if matchSkins then VisualModels.previewSize(source) else nil)

		model.Name = source
		model:SetAttribute("PreviewForm", form)
		model:SetAttribute("PreviewSource", source)
		model.Parent = viewport

		camera.Parent = viewport
		viewport.CurrentCamera = camera

		activeModel = model
		activeCamera = camera
		activeForm = form
		home = camera.CFrame
		zoom = 1
		animate()

		root:SetAttribute("Form", form)
		root:SetAttribute("Source", source)
		root.Visible = true

		return true
	end

	root.Destroying:Connect(function()
		destroyed = true
		stopOrbit()
		if reduced then
			reduced:Disconnect()
		end
		for _, connection in drags do
			connection:Disconnect()
		end
		activeForm = nil
		activeModel = nil
		activeCamera = nil
	end)

	return {
		Show = show,
		Clear = clear,
		Root = root,
	}
end

return PaintballPreview
