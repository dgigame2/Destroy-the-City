--!strict
-- Placas de top global dentro da SAFE ZONE: MOST XP e MOST KILLS (PvP), guardados em OrderedDataStore com chave UserId.
-- O servidor soma kills na memória e grava kills/XP a cada FlushSeconds (e ao sair / fechar); as placas se
-- atualizam a cada RefreshSeconds. Números e posições em Config/LeaderboardConfig; contas em Logic/LeaderboardMath.
-- XP = XP total colocado nas barras (LeaderboardMath.totalXp a partir de nível/XP/rebirths; só lê, não mexe no save).
-- shortcut: o servidor desenha as placas por cima da praça que o cliente monta; nome do jogador com cache (sem reler).

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CityService = require(script.Parent.Match.CityService)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builder = require(Shared.City.Builder)
local LeaderboardConfig = require(Shared.Config.LeaderboardConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local LeaderboardMath = require(Shared.Logic.LeaderboardMath)

local Leaderboards = {}

local CFG = LeaderboardConfig
local LAYOUT = CFG.Layout
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

type Row = { Name: TextLabel, Value: TextLabel, Avatar: ImageLabel }

local stores: { [string]: OrderedDataStore } = {}
for _, board in CFG.Boards do
	-- pcall: place não publicado não tem DataStore; o placar fica vazio e o resto do servidor sobe
	pcall(function()
		stores[board.Stat] = DataStoreService:GetOrderedDataStore(board.Store)
	end)
end
local pendingKills: { [Player]: number } = {}
local wiping: { [Player]: boolean } = {} -- pediu /resetdata: sai do ranking em vez de gravar
local writtenXp: { [Player]: number } = {}
local names: { [number]: string } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

function Leaderboards.addKill(player: Player)
	pendingKills[player] = (pendingKills[player] or 0) + 1
	player:SetAttribute("SessionKills", ((player:GetAttribute("SessionKills") :: number?) or 0) + 1) -- BadgeAwards
	local stat = player:FindFirstChild("leaderstats")
	local kills = stat and stat:FindFirstChild("Kills") :: IntValue?
	if kills then
		kills.Value += 1 -- placar do servidor: kills desta sessão
	end
end

-- Lista nativa do Roblox (Tab / canto direito): Level e Rebirths seguem os atributos do jogador.
local function addStats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, info in { { "Level", "TornadoLevel", 1 }, { "Rebirths", "Rebirths", 0 }, { "Kills", "", 0 } } do
		local value = Instance.new("IntValue")
		value.Name = info[1]
		value.Value = (player:GetAttribute(info[2]) :: number?) or info[3]
		value.Parent = stats
		if info[2] ~= "" then
			player:GetAttributeChangedSignal(info[2]):Connect(function()
				value.Value = (player:GetAttribute(info[2]) :: number?) or info[3]
			end)
		end
	end
	stats.Parent = player
end

-- Kills de antes desta sessão: a janela TOP 10 soma com SessionKills na linha YOU. Falhou = a linha não aparece.
local function loadKills(player: Player)
	local ok, saved = pcall(function()
		return stores.Kills:GetAsync(tostring(player.UserId))
	end)
	if ok then
		player:SetAttribute(CFG.KillsAttribute, tonumber(saved) or 0)
	end
end

-- Só o /resetdata chama. No Studio não apaga: o ranking é o mesmo do jogo no ar.
function Leaderboards.queueReset(player: Player)
	wiping[player] = true
end

local function flush(player: Player)
	if player.UserId <= 0 then
		return -- jogador de mentira do teste do Studio: o ranking é o mesmo do jogo no ar
	end
	if wiping[player] then
		if not RunService:IsStudio() then
			for _, store in stores do
				pcall(store.RemoveAsync, store, tostring(player.UserId))
			end
		end
		return
	end
	local add = pendingKills[player]
	if add and add > 0 then
		pendingKills[player] = 0
		local ok = pcall(function()
			stores.Kills:IncrementAsync(tostring(player.UserId), add)
		end)
		if not ok then
			pendingKills[player] = (pendingKills[player] or 0) + add -- tenta de novo no próximo ciclo
		end
	end
	-- sem save carregado os atributos não existem: total 0, não grava
	local total = LeaderboardMath.totalXp(
		TornadoConfig :: any,
		(player:GetAttribute("TornadoLevel") :: number?) or 1,
		(player:GetAttribute("TornadoXp") :: number?) or 0,
		(player:GetAttribute("Rebirths") :: number?) or 0
	)
	if total > 0 and writtenXp[player] ~= total then
		local ok = pcall(function()
			stores.Xp:UpdateAsync(tostring(player.UserId), function(old)
				return math.max(tonumber(old) or 0, total) -- gravação atrasada de outro servidor nunca baixa o ranking
			end)
		end)
		if ok then
			writtenXp[player] = total -- só regrava quando mudou (poupa o limite de requisições)
		end
	end
end

local function nameOf(userId: number): string
	local cached = names[userId]
	if cached then
		return cached
	end
	-- nomes de usuário do Roblox já são moderados pela plataforma: não passam pelo TextService
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	if ok then
		names[userId] = name -- falha não vai para o cache: tenta de novo na próxima leitura
	end
	return if ok then name else "..."
end

local function invisible(part: BasePart)
	part.Anchored = true
	part.CanCollide = false -- o tornado passa por dentro (não trava o jogador gigante)
	part.CanQuery = false
	part.CanTouch = false
end

local function text(
	parent: Instance,
	x0: number,
	x1: number,
	top: number,
	h: number,
	align: Enum.TextXAlignment
): TextLabel
	local w, ph = LAYOUT.Panel.Width, LAYOUT.Panel.Top - LAYOUT.Panel.Bottom
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale((x0 + w / 2) / w, (LAYOUT.Panel.Top - top) / ph)
	label.Size = UDim2.fromScale((x1 - x0) / w, h / ph)
	label.FontFace = FONT
	label.Text = ""
	label.TextColor3 = rgb(CFG.Colors.Text)
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.TextXAlignment = align
	label.Parent = parent
	return label
end

-- Uma placa: o modelo (ou a versão simples de peças) + letreiro e 10 linhas em SurfaceGui sobre peças invisíveis.
local function makeBoard(parent: Instance, title: string, base: CFrame): { Row }
	local s = CFG.Scale
	-- x do desenho = direita de quem olha de frente = -X local (a frente do modelo é -Z)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(-x * s, y * s, z * s)
	end
	local folder = Instance.new("Model")
	folder.Name = "Board " .. title
	folder.Parent = parent
	local prefab = Builder.prefab(CFG.Prefab)
	if prefab then
		local model = prefab:Clone()
		-- o pivô do .rbxmx é a origem do FBX (centro da base, no chão)
		model:ScaleTo(model:GetScale() * s)
		model:PivotTo(base * CFrame.Angles(0, math.rad(CFG.YawOffset), 0))
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				invisible(part)
			end
		end
		model.Parent = folder
	else
		-- placa simples com as medidas do modelo: base redonda, colunas, painel e letreiro
		local function block(name: string, size: Vector3, cframe: CFrame, color: { number }): Part
			local part = Instance.new("Part")
			part.Name = name
			invisible(part)
			part.Size = size * s
			part.CFrame = cframe
			part.Color = rgb(color)
			part.Material = Enum.Material.SmoothPlastic
			part.TopSurface = Enum.SurfaceType.Smooth
			part.Parent = folder
			return part
		end
		local disc =
			block("Base", Vector3.new(1.2, 18, 18), at(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), CFG.Colors.Base)
		disc.Shape = Enum.PartType.Cylinder
		for _, side in { -1, 1 } do
			block("Column", Vector3.new(1.2, 24.2, 1.2), at(side * 7, 13.3, 0), CFG.Colors.Frame)
		end
		local mid = (LAYOUT.Panel.Bottom + LAYOUT.Panel.Top) / 2
		block("PanelFrame", Vector3.new(14.2, 21, 0.6), at(0, mid, 0.12), CFG.Colors.Frame)
		block("Panel", Vector3.new(13.2, 20, 0.3), at(0, mid, -0.25), CFG.Colors.Panel)
		block("Sign", Vector3.new(15.4, 2.8, 0.7), at(0, LAYOUT.Title.Y, 0), CFG.Colors.Title)
	end

	local function surface(name: string, size: Vector3, cframe: CFrame): SurfaceGui
		local part = Instance.new("Part")
		part.Name = name
		invisible(part)
		part.Transparency = 1
		part.CastShadow = false
		part.Size = Vector3.new(size.X * s, size.Y * s, 0.05)
		part.CFrame = cframe
		part.Parent = folder
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = part
		return gui
	end

	-- letreiro: cobre o "LEADERBOARD" do modelo com o título da placa
	local t = LAYOUT.Title
	local head = Instance.new("TextLabel")
	head.Size = UDim2.fromScale(1, 1)
	head.BackgroundColor3 = rgb(CFG.Colors.Title)
	head.FontFace = FONT
	head.Text = title
	head.TextColor3 = rgb(CFG.Colors.Text)
	head.TextStrokeTransparency = 0.3
	head.TextScaled = true
	Instance.new("UICorner").Parent = head
	head.Parent = surface("Title", Vector3.new(t.Width, t.Height, 0), at(t.X, t.Y, t.Front))

	local panel = LAYOUT.Panel
	local gui = surface(
		"Rows",
		Vector3.new(panel.Width, panel.Top - panel.Bottom, 0),
		at(0, (panel.Bottom + panel.Top) / 2, LAYOUT.Front)
	)
	local rows: { Row } = {}
	local r = LAYOUT.Rows
	for i = 0, CFG.Top - 1 do
		local top = r.Top - i * r.Step + r.Height / 2
		if not prefab then
			local bar = text(gui, -6.1, 5.6, top, r.Height, Enum.TextXAlignment.Left)
			bar.BackgroundTransparency = 0
			bar.BackgroundColor3 = rgb(if i == 0 then CFG.Colors.First else CFG.Colors.Row)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = bar
			text(gui, LAYOUT.Rank[1], LAYOUT.Rank[2], top, r.Height, Enum.TextXAlignment.Left).Text = `#{i + 1}`
		end
		-- texto com 70% da altura da linha, centralizado nela
		local inset = r.Height * 0.15
		local name = text(gui, LAYOUT.Name[1], LAYOUT.Name[2], top - inset, r.Height * 0.7, Enum.TextXAlignment.Left)
		local value =
			text(gui, LAYOUT.Value[1], LAYOUT.Value[2], top - inset, r.Height * 0.7, Enum.TextXAlignment.Right)
		value.TextColor3 = rgb(CFG.Colors.Value)
		local a = LAYOUT.Avatar
		local w, ph = panel.Width, panel.Top - panel.Bottom
		local center = r.Top - i * r.Step
		local avatar = Instance.new("ImageLabel")
		avatar.BackgroundTransparency = 1
		avatar.AnchorPoint = Vector2.new(0.5, 0.5)
		avatar.Position = UDim2.fromScale((a.X + w / 2) / w, (panel.Top - center) / ph)
		avatar.Size = UDim2.fromScale(a.Radius * 2 / w, a.Radius * 2 / ph)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = avatar
		avatar.Parent = gui
		rows[i + 1] = { Name = name, Value = value, Avatar = avatar }
	end
	rows[1].Name.Text = "Loading..."
	return rows
end

local function refresh(stat: string, store: OrderedDataStore, rows: { Row })
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, CFG.Top + #CFG.Hidden + 8):GetCurrentPage() -- sobra para as escondidas e as do Studio
	end)
	if not ok then
		return -- mantém o que já está na placa
	end
	local shown = {}
	for _, entry in page do
		local id = tonumber(entry.key) or 0
		if id > 0 and not table.find(CFG.Hidden, id) then -- id negativo = teste do Studio, sem nome no Roblox
			table.insert(shown, entry)
		end
	end
	local list = {}
	for i, row in rows do
		local entry = shown[i]
		local id = if entry then tonumber(entry.key) else nil
		row.Name.Text = if id then nameOf(id) elseif i == 1 then "No one yet" else ""
		row.Value.Text = if id then LeaderboardMath.short(entry.value) else ""
		row.Avatar.Image = if id then `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150` else ""
		if id then
			table.insert(list, { Id = id, Name = row.Name.Text, Value = entry.value })
		end
	end
	-- a mesma lista da placa, para a janela TOP 10 (client/Ui/TopMenu)
	ReplicatedStorage:SetAttribute(CFG.Attribute .. stat, HttpService:JSONEncode(list))
end

function Leaderboards.start()
	local function join(player: Player)
		addStats(player)
		task.spawn(loadKills, player)
	end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		join(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		flush(player)
		pendingKills[player] = nil
		writtenXp[player] = nil
		wiping[player] = nil
	end)
	-- servidor fechando: grava kills/XP de quem ainda está dentro (em paralelo; o Roblox espera até 30 s)
	game:BindToClose(function()
		local left = 0
		for _, player in Players:GetPlayers() do
			left += 1
			task.spawn(function()
				flush(player)
				left -= 1
			end)
		end
		while left > 0 do
			task.wait()
		end
	end)
	task.spawn(function()
		local layout = CityService.layout()
		while layout == nil or layout.SafeZone == nil do
			task.wait(1)
			layout = CityService.layout()
		end
		local safe = layout.SafeZone :: { number }
		local cx, cz = (safe[1] + safe[3]) / 2, (safe[2] + safe[4]) / 2
		local y = layout.SafeZoneY or 0
		local folder = Instance.new("Folder")
		folder.Name = "SafeBoards"
		folder.Parent = workspace
		local boards = {}
		for _, board in CFG.Boards do
			local x, z = LeaderboardMath.spot(safe, CFG.Ring, board.Angle)
			-- de frente para o centro da praça
			local base = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(cx, y, cz))
			table.insert(
				boards,
				{ Stat = board.Stat, Store = stores[board.Stat], Rows = makeBoard(folder, board.Title, base) }
			)
		end
		local last = -math.huge
		while true do
			if os.clock() - last >= CFG.RefreshSeconds then
				last = os.clock()
				for _, board in boards do
					refresh(board.Stat, board.Store, board.Rows)
				end
			end
			task.wait(CFG.FlushSeconds)
			for _, player in Players:GetPlayers() do
				flush(player)
			end
		end
	end)
end

return Leaderboards
