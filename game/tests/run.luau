-- Tests without Studio: `lune run tests/run <place.rbxl>` from the game folder.
-- 1. the round rules  2. bots playing whole rounds against those rules  3. what is really inside the built place
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Round = require("../src/shared/Round")

local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("ok    " .. name)
	else
		failed += 1
		print("FAIL  " .. name .. "\n      " .. tostring(err))
	end
end
local function eq(a, b, what: string?)
	if a ~= b then
		error(`{what or "value"}: expected {b}, got {a}`, 2)
	end
end

test("a coin counts for a player who joined, and for nobody else", function()
	local s = Round.new()
	Round.join(s, 1)
	eq(Round.collect(s, 1), true)
	eq(Round.collect(s, 2), false)
	eq(s.scores[1], 1)
end)
test("reaching the goal ends the round and locks the scores", function()
	local s = Round.new()
	Round.join(s, 1)
	for _ = 1, Round.GOAL do
		Round.collect(s, 1)
	end
	eq(s.phase, "break")
	eq(s.winner, 1)
	eq(Round.collect(s, 1), false)
	eq(s.scores[1], Round.GOAL)
end)
test("time running out picks the leader", function()
	local s = Round.new()
	Round.join(s, 1)
	Round.join(s, 2)
	Round.collect(s, 2)
	Round.tick(s, Round.LENGTH)
	eq(s.winner, 2)
end)
test("a tie or an empty round has no winner", function()
	local s = Round.new()
	Round.join(s, 1)
	Round.join(s, 2)
	eq(Round.leader(s), nil)
	Round.collect(s, 1)
	Round.collect(s, 2)
	eq(Round.leader(s), nil)
end)
test("after the break, scores reset and the next round starts", function()
	local s = Round.new()
	Round.join(s, 1)
	Round.collect(s, 1)
	Round.tick(s, Round.LENGTH)
	Round.tick(s, Round.BREAK)
	eq(s.phase, "play")
	eq(s.scores[1], 0)
	eq(s.number, 2)
	eq(s.winner, nil)
end)
test("someone who leaves can't win", function()
	local s = Round.new()
	Round.join(s, 1)
	Round.join(s, 2)
	Round.collect(s, 1)
	Round.leave(s, 1)
	Round.tick(s, Round.LENGTH)
	eq(s.winner, nil)
end)
test("5,000 coins all land on the plate and clear of the spawn", function()
	for _ = 1, 5000 do
		local x, z = Round.coinSpot(math.random)
		assert(math.abs(x) <= Round.HALF and math.abs(z) <= Round.HALF, "off the plate")
		assert(math.sqrt(x * x + z * z) >= Round.CLEAR, "on the spawn")
	end
end)

-- Bots run at Roblox's default walking speed, 20 steps a second. Each goes for the nearest coin that
-- no other bot is after; without that they bunch up and follow each other around.
local function play(bots: number, rounds: number)
	local s, coins, at, lengths = Round.new(), {}, {}, {}
	for i = 1, Round.COINS do
		coins[i] = { Round.coinSpot(math.random) }
	end
	for id = 1, bots do
		Round.join(s, id)
		at[id] = { math.random(-5, 5), math.random(-5, 5) }
	end
	local clock, started, goals = 0, 0, 0
	while #lengths < rounds do
		local phase, taken = s.phase, {}
		for id, p in at do
			local best, near = nil, math.huge
			for _, c in coins do
				local d = math.sqrt((c[1] - p[1]) ^ 2 + (c[2] - p[2]) ^ 2)
				if d < near and not taken[c] then
					best, near = c, d
				end
			end
			taken[best] = true
			if near < 3 then
				if Round.collect(s, id) then
					best[1], best[2] = Round.coinSpot(math.random)
				end
			else
				local step = 16 * 0.05 / near
				p[1] += (best[1] - p[1]) * step
				p[2] += (best[2] - p[2]) * step
			end
		end
		-- Look after the clock moves too: a round can end by the goal or by running out of time.
		Round.tick(s, 0.05)
		clock += 0.05
		if phase == "play" and s.phase == "break" then
			table.insert(lengths, clock - started)
			goals += if s.winner and s.scores[s.winner] >= Round.GOAL then 1 else 0
		end
		if phase == "break" and s.phase == "play" then
			started = clock
		end
		assert(clock < rounds * 100, "rounds never end")
	end
	local sum = 0
	for _, l in lengths do
		sum += l
	end
	return sum / rounds, goals
end
for _, bots in { 1, 4 } do
	test(`{bots} bot(s) finish 20 rounds inside the time limit`, function()
		local average, goals = play(bots, 20)
		print(string.format("      average round %.0f s, %d of 20 won by reaching the goal", average, goals))
		assert(average <= Round.LENGTH + 0.1, "a round ran over")
	end)
end

test("every script compiles", function()
	for _, file in { "src/shared/Round.luau", "src/server/init.server.luau", "src/client/init.client.luau" } do
		luau.compile(fs.readFile(file))
	end
end)

test("the built place holds the map and every script", function()
	local game = roblox.deserializePlace(fs.readFile(process.args[1] or "../build/CoinRush.rbxl"))
	local function find(path: string, class: string)
		local at = game
		for name in string.gmatch(path, "[^/]+") do
			at = at:FindFirstChild(name) or error("missing " .. path)
		end
		eq(at.ClassName, class, path)
		return at
	end
	find("Workspace/Spawn", "SpawnLocation")
	find("Workspace/Coins", "Folder")
	eq(find("Workspace/Baseplate", "Part").Size.X, 160)
	find("ReplicatedStorage/Remotes/Hud", "RemoteEvent")
	eq(find("ReplicatedStorage/Shared/Round", "ModuleScript").Source, fs.readFile("src/shared/Round.luau"), "Round source")
	find("ServerScriptService/Server", "Script")
	find("StarterPlayer/StarterPlayerScripts/Client", "LocalScript")
end)

print(`\n{passed} passed, {failed} failed`)
process.exit(if failed > 0 then 1 else 0)
