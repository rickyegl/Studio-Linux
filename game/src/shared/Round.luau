--!strict
-- Pure round rules: no Roblox services in here, so the same file runs in Roblox and in the tests.
local Round = {}
Round.__index = Round

Round.LENGTH = 60 -- seconds
Round.BREAK = 8
Round.GOAL = 15
Round.COINS = 12
Round.HALF = 70 -- coins stay this far from the middle at most
Round.CLEAR = 10 -- and this far from the spawn at least

export type State = {
	phase: "play" | "break",
	left: number,
	scores: { [number]: number },
	winner: number?,
	number: number,
}

function Round.new(): State
	return { phase = "play", left = Round.LENGTH, scores = {}, winner = nil, number = 1 }
end

function Round.join(s: State, id: number)
	if s.scores[id] == nil then
		s.scores[id] = 0
	end
end

function Round.leave(s: State, id: number)
	s.scores[id] = nil
end

local function finish(s: State, winner: number?)
	s.phase, s.left, s.winner = "break", Round.BREAK, winner
end

-- Returns true if the coin counted.
function Round.collect(s: State, id: number): boolean
	if s.phase ~= "play" or s.scores[id] == nil then
		return false
	end
	s.scores[id] += 1
	if s.scores[id] >= Round.GOAL then
		finish(s, id)
	end
	return true
end

-- The leader when time runs out; a tie, or nobody scoring, has no winner.
function Round.leader(s: State): number?
	local best, who, tied = 0, nil :: number?, false
	for id, n in s.scores do
		if n > best then
			best, who, tied = n, id, false
		elseif n == best and n > 0 then
			tied = true
		end
	end
	return if tied then nil else who
end

function Round.tick(s: State, dt: number)
	s.left = math.max(0, s.left - dt)
	if s.left > 0 then
		return
	end
	if s.phase == "play" then
		finish(s, Round.leader(s))
	else
		for id in s.scores do
			s.scores[id] = 0
		end
		s.phase, s.left, s.winner, s.number = "play", Round.LENGTH, nil, s.number + 1
	end
end

-- rand() gives 0..1. Always lands on the plate and off the spawn pad.
function Round.coinSpot(rand: () -> number): (number, number)
	for _ = 1, 50 do
		local x, z = (rand() * 2 - 1) * Round.HALF, (rand() * 2 - 1) * Round.HALF
		if math.sqrt(x * x + z * z) >= Round.CLEAR then
			return x, z
		end
	end
	return Round.CLEAR, Round.CLEAR
end

return Round
