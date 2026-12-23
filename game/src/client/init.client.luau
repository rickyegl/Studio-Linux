--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Round = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Round"))

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "CoinRush", false
local label = Instance.new("TextLabel")
label.AnchorPoint, label.Position, label.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12), UDim2.fromOffset(420, 52)
label.BackgroundColor3, label.BackgroundTransparency = Color3.fromRGB(20, 24, 34), 0.25
label.TextColor3, label.TextScaled, label.Font = Color3.new(1, 1, 1), true, Enum.Font.GothamBold
label.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = label
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Hud").OnClientEvent:Connect(function(phase: string, left: number, winner: string?)
	if phase == "play" then
		label.Text = `First to {Round.GOAL} coins wins! {left}s`
	else
		label.Text = `{winner or "Nobody"} won! Next round in {left}s`
	end
end)

-- Coins spin only on screen; the server keeps where they are.
RunService.RenderStepped:Connect(function()
	local turn = CFrame.Angles(0, os.clock() * 3, 0)
	for _, coin in workspace.Coins:GetChildren() do
		if coin:IsA("BasePart") then
			coin.CFrame = CFrame.new(coin.Position) * turn * CFrame.Angles(0, 0, math.rad(90))
		end
	end
end)
