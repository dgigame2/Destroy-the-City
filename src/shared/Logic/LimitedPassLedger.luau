--!strict
-- State of one offer across servers. All state transitions are pure and used inside UpdateAsync.

local Ledger = {}

export type Hold = { Token: string, Until: number }
export type State = { LegacySold: number, Holds: { [string]: Hold }, Purchasers: { [string]: boolean } }

function Ledger.validId(id: unknown): boolean
	return type(id) == "number" and id > 0 and id < math.huge and id % 1 == 0
end

function Ledger.enabled(passMode: unknown, launchEnabled: unknown, id: unknown): boolean
	return passMode == true and launchEnabled == true and Ledger.validId(id)
end

-- Roblox pass IDs must map to exactly one offer; never grant two bundles on a misconfigured ID.
function Ledger.availableId(id: unknown, key: string, bundles: { any }, otherPasses: { any }): boolean
	if not Ledger.validId(id) then
		return false
	end
	for _, offer in bundles do
		if offer.Key ~= key and offer.PassMode == true and offer.GamePassId == id then
			return false
		end
	end
	for _, offer in otherPasses do
		if offer.PassId == id then
			return false
		end
	end
	return true
end

function Ledger.confirmedOwnership(ok: boolean, result: any): boolean?
	if not ok or type(result) ~= "table" or type(result.Owned) ~= "boolean" then
		return nil
	end
	return result.Owned
end

function Ledger.state(raw: any, legacySold: number?, now: number): State?
	if raw == nil then
		if legacySold == nil then
			return nil
		end
		return { LegacySold = legacySold, Holds = {}, Purchasers = {} }
	end
	if
		type(raw) ~= "table"
		or type(raw.LegacySold) ~= "number"
		or raw.LegacySold < 0
		or raw.LegacySold >= math.huge
		or raw.LegacySold ~= raw.LegacySold
		or type(raw.Holds) ~= "table"
		or type(raw.Purchasers) ~= "table"
	then
		return nil
	end
	local state: State = { LegacySold = math.max(raw.LegacySold, legacySold or 0), Holds = {}, Purchasers = {} }
	for user, value in raw.Purchasers do
		if type(user) ~= "string" or value ~= true then
			return nil
		end
		state.Purchasers[user] = true
	end
	for user, hold in raw.Holds do
		if
			type(user) ~= "string"
			or type(hold) ~= "table"
			or type(hold.Token) ~= "string"
			or type(hold.Until) ~= "number"
			or hold.Until ~= hold.Until
			or hold.Until >= math.huge
		then
			return nil
		end
		if hold.Until > now and not state.Purchasers[user] then
			state.Holds[user] = { Token = hold.Token, Until = hold.Until }
		end
	end
	return state
end

function Ledger.sold(state: State): number
	local n = state.LegacySold
	for _ in state.Purchasers do
		n += 1
	end
	return n
end

function Ledger.available(state: State, limit: number): number
	local n = limit - Ledger.sold(state)
	for _ in state.Holds do
		n -= 1
	end
	return math.max(0, n)
end

function Ledger.reserve(state: State, user: string, token: string, now: number, seconds: number, limit: number): string
	if state.Purchasers[user] then
		return "owned"
	end
	local hold = state.Holds[user]
	if hold then
		return if hold.Token == token then "reserved" else "reserved_elsewhere"
	end
	if Ledger.available(state, limit) <= 0 then
		return "sold_out"
	end
	state.Holds[user] = { Token = token, Until = now + seconds }
	return "reserved"
end

function Ledger.release(state: State, user: string, token: string): boolean
	local hold = state.Holds[user]
	if hold and hold.Token == token then
		state.Holds[user] = nil
		return true
	end
	return false
end

-- Official ownership, not the presence of a hold, is the authority for settlement.
function Ledger.confirm(state: State, user: string): boolean
	state.Holds[user] = nil
	if state.Purchasers[user] then
		return false
	end
	state.Purchasers[user] = true
	return true
end

return Ledger
