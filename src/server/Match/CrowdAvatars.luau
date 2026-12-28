--!strict
-- Avatares das pessoas da cidade, montados no SERVIDOR (no cliente a criação pode falhar no jogo publicado).
-- Para cada jogador: visuais genéricos (cfg.Looks) + amigos do Roblox (até MaxFriendAvatars), criados aqui e postos numa
-- ScreenGui dentro do PlayerGui DELE. O PlayerGui só replica para o dono: cada um recebe só os próprios
-- amigos, sem remote, e o cliente não escolhe userId de ninguém. Fim do trabalho: atributo Done = true.
-- Se tudo falhar a pasta chega vazia e o cliente monta o Bacon Hair R6 sozinho (sem chamada Async).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrowdConfig = require(Shared.Config.CrowdConfig)

local CrowdAvatars = {}

local cfg = CrowdConfig

local function lookDescription(b: any): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	d.HairAccessory = b.Hair
	d.Shirt = b.Shirt
	d.Pants = b.Pants
	local skin = Color3.fromRGB(b.Skin[1], b.Skin[2], b.Skin[3])
	d.HeadColor, d.TorsoColor = skin, skin
	d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin
	return d
end

-- Modelo leve: sem scripts, sem colisão/toque/raycast. nil = falhou.
local function makeModel(desc: HumanoidDescription): Model?
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	if not model:FindFirstChildOfClass("Humanoid") or not model:FindFirstChild("HumanoidRootPart") then
		model:Destroy()
		return nil
	end
	return model
end

local function friendIds(player: Player): { number }
	local ids = {}
	local ok, pages = pcall(function()
		return Players:GetFriendsAsync(player.UserId)
	end)
	if ok and pages then
		-- todas as páginas, senão o sorteio só pega os primeiros amigos da lista
		for _ = 1, 40 do
			for _, f in (pages :: any):GetCurrentPage() do
				table.insert(ids, f.Id)
			end
			if
				(pages :: any).IsFinished or not pcall(function()
					(pages :: any):AdvanceToNextPageAsync()
				end)
			then
				break
			end
		end
	end
	for i = #ids, 2, -1 do
		local j = math.random(i)
		ids[i], ids[j] = ids[j], ids[i]
	end
	return ids
end

local function build(player: Player)
	local gui = Instance.new("ScreenGui")
	gui.Name = "CrowdAvatars"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local playerGui = player:WaitForChild("PlayerGui", 30)
	if not playerGui or not player.Parent then
		return
	end
	gui.Parent = playerGui

	for _, look in cfg.Looks do
		local model = player.Parent and makeModel(lookDescription(look))
		if model then
			model.Name = "Look"
			model.Parent = gui
		end
	end
	local count = 0
	for _, id in friendIds(player) do
		if count >= cfg.MaxFriendAvatars or not player.Parent then
			break
		end
		local ok, desc = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(id)
		end)
		local model = ok and makeModel(desc)
		if model then
			count += 1
			model.Name = "Friend"
			model.Parent = gui
		end
	end
	gui:SetAttribute("Done", true)
end

function CrowdAvatars.start()
	Players.PlayerAdded:Connect(build)
	for _, player in Players:GetPlayers() do
		task.spawn(build, player)
	end
end

return CrowdAvatars
