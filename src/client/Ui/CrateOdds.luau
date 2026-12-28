--!strict
-- Botão CHANCES do cartão de caixa (janela OBJECTS): uma folha com ícone, nome, raridade e % sai de trás do cartão, para
-- o lado. Tocar em CHANCES de novo (ou na folha) fecha. As % são as de Wind.crateOdds (as mesmas que o servidor sorteia).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WindConfig = require(Shared.Config.WindConfig)
local Wind = require(Shared.Logic.Wind)

local Menu = require(script.Parent.Menu)
local Style = require(script.Parent.Style)

local CrateOdds = {}

local IN = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local OUT = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local closeOpen: (() -> ())? = nil

local GOLD = Color3.fromRGB(255, 214, 80)

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function CrateOdds.percent(value: number): string
	return (string.gsub(string.format("%.1f", value), "%.0$", "")) .. "%"
end

-- Fecha a gaveta aberta (troca de aba, janela fechada, tela que mudou de tamanho).
function CrateOdds.close()
	if closeOpen then
		closeOpen()
	end
end

-- onRoom(largura, cartão): a gaveta pede (ou devolve, com 0) espaço na lista das caixas.
function CrateOdds.attach(
	card: Frame,
	title: TextLabel,
	crate: any,
	percents: { [string]: number },
	onRoom: (number, Frame) -> ()
)
	title.BackgroundColor3 = Color3.fromRGB(13, 24, 50)
	title.BackgroundTransparency = 0.1
	title.TextColor3 = GOLD
	round(title, 8)
	local edge = Instance.new("UIStroke")
	edge.Color = GOLD
	edge.Thickness = 2
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = title

	-- a gaveta: irmã do cartão na lista (LayoutOrder logo depois dele), abre da borda dele para o lado e empurra as
	-- caixas seguintes. O conteúdo fica preso à direita da gaveta: parece sair de trás do cartão.
	local drawer: Frame? = nil
	local function close()
		local made = drawer
		if made == nil then
			return
		end
		drawer = nil
		if closeOpen == close then
			closeOpen = nil
		end
		onRoom(0, card)
		local function gone()
			made:Destroy()
		end
		if GuiService.ReducedMotionEnabled then
			gone()
			return
		end
		local tween = TweenService:Create(made, OUT, { Size = UDim2.fromScale(0, 1) })
		tween.Completed:Once(gone)
		tween:Play()
	end
	local function open()
		if closeOpen then
			closeOpen() -- uma gaveta por vez
		end
		closeOpen = close
		local width = card.Size.X.Offset
		local frame = Instance.new("Frame")
		frame.Name = "ChancesDrawer"
		frame.BackgroundTransparency = 1
		frame.ClipsDescendants = true
		frame.LayoutOrder = card.LayoutOrder + 1
		frame.Size = UDim2.fromScale(0, 1)
		frame.ZIndex = card.ZIndex - 1
		local made = Instance.new("TextButton")
		made.Name = "ChancesSheet"
		made.Text = ""
		made.AutoButtonColor = false
		made.BorderSizePixel = 0
		made.BackgroundColor3 = Color3.fromRGB(16, 32, 68)
		made.AnchorPoint = Vector2.new(1, 0)
		made.Position = UDim2.fromScale(1, 0)
		made.Size = UDim2.new(0, width, 1, 0)
		made.ZIndex = 40
		round(made, 18)
		local head = Style.heavy("Title", "CHANCES", 22)
		head.TextColor3 = GOLD
		head.Position = UDim2.fromOffset(0, 6)
		head.Size = UDim2.new(1, 0, 0, 28)
		head.ZIndex = 41
		head.Parent = made
		local foot = Style.label("Close", "TAP TO CLOSE", 13)
		foot.AnchorPoint = Vector2.new(0, 1)
		foot.Position = UDim2.new(0, 0, 1, -4)
		foot.Size = UDim2.new(1, 0, 0, 18)
		foot.ZIndex = 41
		foot.Parent = made
		local n = #crate.Items
		for i, item in crate.Items do
			local object = Wind.find(WindConfig :: any, item.Id) :: any
			local tint = WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 }
			local color = Color3.fromRGB(tint[1], tint[2], tint[3])
			local row = Instance.new("Frame")
			row.Name = item.Id
			row.BackgroundColor3 = Color3.fromRGB(13, 24, 50):Lerp(color, 0.2)
			row.BorderSizePixel = 0
			row.Position = UDim2.new(0, 8, (i - 1) / n, 38 - (i - 1) * 64 / n)
			row.Size = UDim2.new(1, -16, 1 / n, -64 / n - 6)
			row.ZIndex = 41
			round(row, 10)
			local icon = Style.art("Icon", object.Icon, UDim2.fromScale(0.9, 0.9), 42)
			icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0, 4, 0.5, 0)
			icon.Parent = row
			local limit = Instance.new("UISizeConstraint")
			limit.MaxSize = Vector2.new(70, 70)
			limit.Parent = icon
			local function text(value: string, size: number, x: number, w: number, y: number, h: number, tone: Color3)
				local label = Style.heavy("Text", value, size)
				label.TextXAlignment = Enum.TextXAlignment.Left
				label.TextColor3 = tone
				label.Position = UDim2.new(0, x, y, 0)
				label.Size = UDim2.new(1, w, h, 0)
				label.ZIndex = 42
				label.Parent = row
				label.TextScaled = true
			end
			text(object.Name, 18, 80, -170, 0.12, 0.42, Color3.new(1, 1, 1))
			text(object.Rarity, 14, 80, -170, 0.54, 0.34, Color3.new(1, 1, 1):Lerp(color, 0.6))
			local chance = Style.heavy("Chance", CrateOdds.percent(percents[item.Id] or 0), 34)
			chance.AnchorPoint = Vector2.new(1, 0.5)
			chance.Position = UDim2.new(1, -8, 0.5, 0)
			chance.Size = UDim2.fromOffset(78, 40)
			chance.ZIndex = 42
			chance.Parent = row
			Menu.fitText(chance, 78)
			row.Parent = made
		end
		made.Activated:Connect(close)
		made.Parent = frame
		frame.Parent = card.Parent
		drawer = frame
		local full = UDim2.new(0, width, 1, 0)
		if GuiService.ReducedMotionEnabled then
			frame.Size = full
		else
			TweenService:Create(frame, IN, { Size = full }):Play()
		end
		onRoom(width, card)
	end
	-- área de toque: o botão e os quadros das chances logo abaixo dele
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AnchorPoint = Vector2.new(0.5, 0)
	hit.Position = UDim2.new(0.5, 0, 0, -4)
	hit.Size = UDim2.new(1.8, 0, 0, 104)
	hit.ZIndex = title.ZIndex + 4
	hit.Activated:Connect(function()
		if drawer then
			close()
		else
			open()
		end
	end)
	hit.Parent = title
end

return CrateOdds
