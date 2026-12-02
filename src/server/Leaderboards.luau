--!strict
-- Placas de top global dentro da SAFE ZONE: MOST KILLS (PvP) e MOST REBIRTHS, guardados em OrderedDataStore.
-- O servidor soma kills/rebirths na memória e grava a cada FLUSH_SECONDS; as placas se atualizam a cada REFRESH_SECONDS.
-- shortcut: o servidor desenha as placas por cima da praça que o cliente monta; nome do jogador com cache (sem reler).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local CityService = require(script.Parent.Match.CityService)

local Leaderboards = {}

local FLUSH_SECONDS = 60
local REFRESH_SECONDS = 90
local TOP = 10

local killStore = DataStoreService:GetOrderedDataStore("TopKills")
local rebirthStore = DataStoreService:GetOrderedDataStore("TopRebirths")
local pendingKills: { [Player]: number } = {}
local names: { [number]: string } = {}

function Leaderboards.addKill(player: Player)
	pendingKills[player] = (pendingKills[player] or 0) + 1
end

local function flush(player: Player)
	local add = pendingKills[player]
	if add and add > 0 then
		pendingKills[player] = 0
		local ok = pcall(function()
			killStore:IncrementAsync(tostring(player.UserId), add)
		end)
		if not ok then
			pendingKills[player] = (pendingKills[player] or 0) + add -- tenta de novo no próximo ciclo
		end
	end
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	if rebirths > 0 then
		pcall(function()
			rebirthStore:SetAsync(tostring(player.UserId), rebirths)
		end)
	end
end

local function nameOf(userId: number): string
	local cached = names[userId]
	if cached then
		return cached
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = if ok then name else "???"
	return names[userId]
end

local function makeBoard(parent: Instance, title: string, cframe: CFrame): TextLabel
	local board = Instance.new("Part")
	board.Name = "Board " .. title
	board.Anchored = true
	board.CanCollide = false
	board.CanQuery = false
	board.Size = Vector3.new(22, 28, 1)
	board.CFrame = cframe
	board.Color = Color3.fromRGB(15, 49, 93)
	board.Material = Enum.Material.SmoothPlastic
	board.Parent = parent
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.PixelsPerStud = 30
	gui.Parent = board
	local head = Instance.new("TextLabel")
	head.Size = UDim2.fromScale(1, 0.12)
	head.BackgroundColor3 = Color3.fromRGB(255, 160, 40)
	head.Font = Enum.Font.GothamBlack
	head.Text = title
	head.TextColor3 = Color3.new(1, 1, 1)
	head.TextScaled = true
	head.Parent = gui
	local list = Instance.new("TextLabel")
	list.Position = UDim2.fromScale(0, 0.13)
	list.Size = UDim2.fromScale(1, 0.87)
	list.BackgroundTransparency = 1
	list.Font = Enum.Font.GothamBold
	list.Text = "Loading..."
	list.TextColor3 = Color3.new(1, 1, 1)
	list.TextSize = 36
	list.TextXAlignment = Enum.TextXAlignment.Left
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Parent = gui
	return list
end

local function refresh(store: OrderedDataStore, list: TextLabel)
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if not ok then
		return
	end
	local lines = {}
	for rank, entry in pages do
		table.insert(lines, `{rank}. {nameOf(tonumber(entry.key) or 0)}  -  {entry.value}`)
	end
	list.Text = if #lines > 0 then table.concat(lines, "\n") else "No one yet"
end

function Leaderboards.start()
	Players.PlayerRemoving:Connect(function(player)
		flush(player)
		pendingKills[player] = nil
	end)
	task.spawn(function()
		local layout = CityService.layout()
		while layout == nil or layout.SafeZone == nil do
			task.wait(1)
			layout = CityService.layout()
		end
		local safe = layout.SafeZone
		local cx, cz = (safe[1] + safe[3]) / 2, (safe[2] + safe[4]) / 2
		local y = (layout.SafeZoneY or 0) + 15
		local folder = Instance.new("Folder")
		folder.Name = "SafeBoards"
		folder.Parent = workspace
		-- ao norte do monumento, de frente para o centro da praça
		local look = Vector3.new(cx, y, cz)
		local kills = makeBoard(
			folder,
			"MOST KILLS",
			CFrame.lookAt(Vector3.new(cx - 24, y, cz - 52), look + Vector3.new(-24, 0, 0))
		)
		local rebirths = makeBoard(
			folder,
			"MOST REBIRTHS",
			CFrame.lookAt(Vector3.new(cx + 24, y, cz - 52), look + Vector3.new(24, 0, 0))
		)
		local last = 0
		while true do
			if os.clock() - last >= REFRESH_SECONDS then
				last = os.clock()
				refresh(killStore, kills)
				refresh(rebirthStore, rebirths)
			end
			task.wait(FLUSH_SECONDS)
			for _, player in Players:GetPlayers() do
				flush(player)
			end
		end
	end)
end

return Leaderboards
