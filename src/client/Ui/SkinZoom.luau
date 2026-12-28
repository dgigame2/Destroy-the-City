--!strict
-- Zoom da prévia de skin: roda do mouse e pinça de dois dedos. Usado na FREE SKIN (3D) e nos bundles da SHOP (imagem).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local C = require(ReplicatedStorage:WaitForChild("Shared").Config.ShopFxConfig).Zoom

local SkinZoom = {}

-- apply recebe a escala nova. scroll = lista rolável em volta: a roda só vira zoom (e a lista só trava) depois que o mouse
-- SE MEXE em cima da prévia; se a prévia chegou embaixo do mouse parado, a roda continua rolando a loja.
-- Devolve a função que volta a escala para 1 (sem chamar apply).
function SkinZoom.bind(
	target: GuiObject,
	apply: (number) -> (),
	scroll: ScrollingFrame?,
	onPinch: (() -> ())?
): () -> ()
	local zoom, pinchStart = 1, 1
	local armed = scroll == nil
	local function hold(on: boolean)
		if scroll then
			scroll.ScrollingEnabled = not on
		end
	end
	local function set(value: number)
		zoom = math.clamp(value, C.Min, C.Max)
		apply(zoom)
	end
	target.MouseWheelForward:Connect(function()
		if armed then
			set(zoom * C.Wheel)
		end
	end)
	target.MouseWheelBackward:Connect(function()
		if armed then
			set(zoom / C.Wheel)
		end
	end)
	target.TouchPinch:Connect(function(_, scale, _, state)
		if state == Enum.UserInputState.Begin then
			pinchStart = zoom
			hold(true)
			if onPinch then
				onPinch()
			end
		elseif state == Enum.UserInputState.Change then
			set(pinchStart * scale)
		else
			hold(false)
		end
	end)
	if scroll then
		target.MouseMoved:Connect(function()
			if not armed and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
				armed = true
				hold(true)
			end
		end)
		target.MouseLeave:Connect(function()
			armed = false
			hold(false)
		end)
		target.Destroying:Connect(function() -- a loja refaz as páginas com o mouse em cima
			hold(false)
		end)
	end
	return function()
		zoom = 1
	end
end

return SkinZoom
