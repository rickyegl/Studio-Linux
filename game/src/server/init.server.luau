--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Round = require(ReplicatedStorage.Shared.Round)

local coins = workspace:WaitForChild("Coins")
local hud = ReplicatedStorage.Remotes.Hud
local rng = Random.new()
local state = Round.new()

local function place(coin: BasePart)
	local x, z = Round.coinSpot(function()
		return rng:NextNumber()
	end)
	coin.CFrame = CFrame.new(x, 3, z) * CFrame.Angles(0, 0, math.rad(90))
end

local function showScore(player: Player)
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Coins")
	if value and value:IsA("IntValue") then
		value.Value = state.scores[player.UserId] or 0
	end
end

for i = 1, Round.COINS do
	local coin = Instance.new("Part")
	coin.Name = "Coin" .. i
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.6, 4, 4)
	coin.Color = Color3.fromRGB(255, 205, 60)
	coin.Material = Enum.Material.Metal
	coin.Anchored, coin.CanCollide = true, false
	place(coin)
	coin.Parent = coins
	coin.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and Round.collect(state, player.UserId) then
			place(coin)
			showScore(player)
		end
	end)
end

local function join(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local value = Instance.new("IntValue")
	value.Name = "Coins"
	value.Parent = stats
	stats.Parent = player
	Round.join(state, player.UserId)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	Round.leave(state, player.UserId)
end)
for _, player in Players:GetPlayers() do
	join(player)
end

local sent = 0
RunService.Heartbeat:Connect(function(dt)
	local before = state.number
	Round.tick(state, dt)
	if state.number ~= before then
		for _, player in Players:GetPlayers() do
			showScore(player)
		end
	end
	sent += dt
	if sent >= 0.25 then
		sent = 0
		local winner = state.winner and Players:GetPlayerByUserId(state.winner)
		hud:FireAllClients(state.phase, math.ceil(state.left), winner and winner.DisplayName or nil)
	end
end)
