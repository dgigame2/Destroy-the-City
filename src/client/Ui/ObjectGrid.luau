--!strict
-- Grade de objetos (INDEX > OBJECTS: cabe inteira ou vira páginas < >; janela OBJECTS: c.ScrollBar = rolagem).
-- Cor da célula = raridade; silhueta = ainda não achado; contorno branco = selecionado; amarelo = equipado; SKILL = usa a tecla G.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local IndexConfig = require(Shared.Config.IndexConfig)
local WindConfig = require(Shared.Config.WindConfig)
local UiPalette = require(Shared.Config.UiPalette)
local IndexLayout = require(Shared.Logic.IndexLayout)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)
local Wind = require(Shared.Logic.Wind)
local Menu = require(script.Parent.Menu)
local MenuFx = require(script.Parent.MenuFx)
local NativeText = require(script.Parent.NativeText)
local OfferStage = require(script.Parent.OfferStage)
local Style = require(script.Parent.Style)
local WindowFx = require(script.Parent.WindowFx)

export type Grid = {
	Resize: (number, number) -> (),
	Update: ({ [string]: any }, { string }, { [string]: boolean }?) -> (),
	Select: (string) -> (), -- só marca e mostra a página dele; não chama onPick
}

local ObjectGrid = {}
ObjectGrid.List = table.freeze(ObjectDisplay.sorted(WindConfig.Objects, WindConfig.RarityRank))

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- progress = faixa "COLLECTED n/N" sempre à vista; sem ela a faixa de baixo só existe quando há mais de uma página.
function ObjectGrid.build(parent: Instance, c: IndexLayout.Tiles, progress: boolean, onPick: (string) -> ()): Grid
	local objects = ObjectGrid.List
	local width, height = 0, 0
	local owned: { [string]: any } = {}
	local equipped: { string } = {}
	local state = ""
	local selected, page = 1, 1
	local perPage = 1
	local rings: { [number]: UIStroke } = {}
	local ready: { [string]: boolean } = {} -- os Gears já pagam a melhoria
	local scroller: ScrollingFrame? = nil
	local scrollY = 0

	-- rola só o necessário para o selecionado aparecer
	local function reveal()
		local view = scroller
		if view then
			local cell = IndexLayout.scrollTiles(width, #objects, c)[selected]
			local top = view.CanvasPosition.Y
			local y = math.clamp(top, cell.Y + cell.H - height, cell.Y)
			if y ~= top then
				view.CanvasPosition = Vector2.new(0, y)
			end
		end
	end

	local function mark()
		for i, ring in rings do
			local on = table.find(equipped, objects[i].Id) ~= nil
			ring.Enabled = i == selected or on
			ring.Color = rgb(if i == selected then IndexConfig.Select else IndexConfig.Equipped)
		end
	end

	local function draw()
		if scroller then
			scrollY = scroller.CanvasPosition.Y -- equipar redesenha: não volta ao topo
			scroller = nil
		end
		for _, child in parent:GetChildren() do
			child:Destroy()
		end
		table.clear(rings)
		if width <= 0 or height <= 0 then
			return
		end
		local holder = parent
		local cells: { IndexLayout.Rect }, pages: number, nav: IndexLayout.Rect?
		if c.ScrollBar then
			local all, canvas = IndexLayout.scrollTiles(width, #objects, c)
			cells, pages = all, 1
			local view = Instance.new("ScrollingFrame")
			view.BackgroundTransparency = 1
			view.BorderSizePixel = 0
			view.Size = UDim2.fromOffset(width, height)
			view.CanvasSize = UDim2.fromOffset(0, canvas)
			view.ScrollingDirection = Enum.ScrollingDirection.Y
			view.ScrollBarThickness = c.ScrollBar
			view.ScrollBarImageColor3 = Color3.fromHex(UiPalette.Action)
			view.Parent = parent
			view.CanvasPosition = Vector2.new(0, scrollY)
			scroller, holder = view, view
		else
			cells, pages, nav = IndexLayout.tiles(width, height, #objects, c, progress)
		end
		perPage = #cells
		page = math.clamp(page, 1, pages)
		local first = (page - 1) * perPage
		for slot, cell in cells do
			local i = first + slot
			local object = objects[i]
			if not object then
				break
			end
			local theme = (IndexConfig.Rarity :: any)[object.Rarity] or "gray"
			local function pick()
				selected = i
				mark()
				onPick(object.Id)
			end
			local tile = if c.Clean
				then Menu.clean(holder, cell.X, cell.Y, cell.W, cell.H, c.Radius, pick)
				else Menu.button(holder, theme, cell.X, cell.Y, cell.W, cell.H, c.Radius, pick)
			if c.Clean then
				tile.BackgroundColor3 = rgb((WindConfig.RarityColor :: any)[object.Rarity] or IndexConfig.Select)
				tile.BackgroundTransparency = c.Clean
			end
			tile.Name = object.Id
			local size = math.min(cell.W, cell.H) - c.IconPad
			local icon =
				Menu.icon(tile, object.Icon, cell.W / 2, if c.Clean then cell.H / 2 else Menu.mid(cell.H), size)
			if owned[object.Id] == nil then
				icon.ImageColor3 = rgb(IndexConfig.Silhouette)
				if not progress then -- janela OBJECTS: o que falta fica apagado, o que você tem se destaca
					local shade = Menu.frame(tile, 0, 0, 0, 0)
					shade.Name = "Shade"
					shade.Size = UDim2.fromScale(1, 1)
					shade.BackgroundColor3 = Color3.new(0, 0, 0)
					shade.BackgroundTransparency = IndexConfig.MissingShade
					shade.ZIndex = 1
					local round = Instance.new("UICorner")
					round.CornerRadius = UDim.new(0, c.Radius)
					round.Parent = shade
				end
			end
			WindowFx.card(tile, slot)
			if Wind.activeBuff(WindConfig, object.Id) then -- etiqueta: este é de skill (tecla G), e só cabe um
				local tag = Menu.frame(tile, 0, 0, 0, 0)
				tag.Name = "SkillTag"
				tag.AnchorPoint = Vector2.new(0.5, 1)
				tag.Position = UDim2.new(0.5, 0, 1, -c.Ring)
				tag.Size = UDim2.fromScale(0.8, 0.28)
				tag.BackgroundColor3 = Color3.fromRGB(122, 44, 210)
				tag.BackgroundTransparency = 0
				tag.ZIndex = 7
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0, 5)
				round.Parent = tag
				local text = Style.heavy("Text", "SKILL", 14)
				text.Size = UDim2.fromScale(1, 1)
				text.TextScaled = true
				text.ZIndex = 8
				text.Parent = tag
			end
			MenuFx.upgrade(tile, ready[object.Id] == true, 24)
			local ring = Instance.new("Frame")
			ring.Name = "Ring"
			ring.BackgroundTransparency = 1
			ring.Position = UDim2.fromOffset(c.Ring, c.Ring) -- contorno para dentro: não corta na borda nem toca o vizinho
			ring.Size = UDim2.new(1, -2 * c.Ring, 1, -2 * c.Ring)
			ring.ZIndex = 6
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, c.Radius - c.Ring)
			corner.Parent = ring
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = c.Ring
			stroke.Parent = ring
			ring.Parent = tile
			rings[i] = stroke
		end
		mark()
		if nav == nil then
			return
		end
		if pages > 1 then
			for _, dir in { -1, 1 } do
				local x = if dir < 0 then 0 else width - nav.H
				local arrow = OfferStage.arrow(parent, x + nav.H / 2, nav.Y + nav.H / 2, dir < 0)
				arrow.Size = UDim2.fromOffset(nav.H, nav.H)
				arrow.Activated:Connect(function()
					page = (page - 1 + dir) % pages + 1
					draw()
				end)
			end
		end
		local textW = width - (if pages > 1 then 2 * nav.H else 0)
		if progress then
			local found = 0
			for _, object in objects do
				if owned[object.Id] ~= nil then
					found += 1
				end
			end
			local y = nav.Y + (if pages > 1 then nav.H * 0.28 else nav.H / 2)
			local label = Menu.label(parent, width / 2, y, "", c.Text)
			NativeText.set(
				label,
				"index_collection_progress",
				{ count = found, total = #objects },
				`COLLECTED {found}/{#objects}`
			)
			Menu.fitText(label, textW)
		end
		if pages > 1 then
			local y = nav.Y + nav.H * (if progress then 0.74 else 0.5)
			Menu.fitText(Menu.label(parent, width / 2, y, `{page}/{pages}`, c.Text), textW)
		end
	end

	return {
		Resize = function(w: number, h: number)
			if w == width and h == height then
				return
			end
			width, height = w, h
			if not c.ScrollBar then
				page = (selected - 1) // #IndexLayout.tiles(w, h, #objects, c, progress) + 1
			end
			draw()
			reveal()
		end,
		Update = function(nowOwned: { [string]: any }, nowEquipped: { string }, nowReady: { [string]: boolean }?)
			local key = table.concat(nowEquipped, ",")
			for _, object in objects do
				key ..= if nowReady and nowReady[object.Id] then "2" elseif nowOwned[object.Id] ~= nil then "1" else "0"
			end
			if key ~= state then
				state, owned, equipped, ready = key, nowOwned, nowEquipped, nowReady or {}
				draw()
			end
		end,
		Select = function(id: string)
			for i, object in objects do
				if object.Id == id then
					selected = i
				end
			end
			local target = (selected - 1) // perPage + 1
			if target ~= page then
				page = target
				draw()
			else
				mark()
			end
			reveal()
		end,
	}
end

return ObjectGrid
