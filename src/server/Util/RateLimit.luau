--!strict
-- Limit zapytań na gracza (token bucket): ratePerSec żetonów na sekundę, maksymalnie `burst` naraz.
-- Pierwsza linia każdego handlera remote'a.

local Players = game:GetService("Players")

local RateLimit = {}

local buckets: { [Player]: { [string]: { tokens: number, last: number } } } = {}

function RateLimit.allow(player: Player, key: string, ratePerSec: number, burst: number): boolean
	local now = os.clock()
	local playerBuckets = buckets[player]
	if playerBuckets == nil then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end
	local bucket = playerBuckets[key]
	if bucket == nil then
		bucket = { tokens = burst, last = now }
		playerBuckets[key] = bucket
	end
	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.last) * ratePerSec)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

return RateLimit
