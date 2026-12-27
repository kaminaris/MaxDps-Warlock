local addonName, addonTable = ...
_G[addonName] = addonTable

--- @type MaxDps
if not MaxDps then return end

local Warlock = MaxDps:NewModule('Warlock', 'AceEvent-3.0')
addonTable.Warlock = Warlock

local MaxDps = MaxDps

if MaxDps:IsForeverWow() then
	-- Shared by the three Forever rotations. Affliction loads first in v11.2.22.
	local COE, DURATION = 440892, 300
	local ranks = { [COE] = true, [1311676] = true, [1311677] = true, [1311680] = true }
	local byGUID, current, currentGUID, pending = {}

	local function readable(value)
		return not MaxDps:issecretvalue(value) and (not canaccessvalue or canaccessvalue(value))
	end

	local function isElements(id, name)
		if readable(id) and ranks[id] then return true end
		return readable(name) and type(name) == "string" and name == C_Spell.GetSpellName(COE)
	end

	local function isElementsCast(id)
		return readable(id) and type(id) == "number" and (ranks[id] or isElements(id, C_Spell.GetSpellName(id)))
	end

	-- A GUID may become hidden when combat starts. Keep the same selection until
	-- PLAYER_TARGET_CHANGED, but never share an anonymous timer with the next mob.
	local function syncTarget()
		local ok, guid = pcall(UnitGUID, "target")
		if not ok or not readable(guid) or type(guid) ~= "string" then return end
		if currentGUID and currentGUID ~= guid then current = nil end
		currentGUID = guid
		current = current or byGUID[guid]
		byGUID[guid] = current
		return guid
	end

	local function remember(record)
		current = record
		if currentGUID then byGUID[currentGUID] = record end
	end

	-- true = present, false = definitely absent, nil = restricted or incomplete.
	local function scan()
		if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
		local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
		if not get then return end
		local unknown = false
		for i = 1, 80 do
			local aura = get("target", i, "HARMFUL")
			if not readable(aura) then return end
			if not aura then
				if not unknown then return false end
				return
			end
			if isElements(aura.spellId, aura.name) then
				local expires = aura.expirationTime
				if readable(expires) and type(expires) == "number" and expires > 0 then
					return true, expires
				end
				return true
			end
			if not readable(aura.spellId) or not aura.spellId then unknown = true end
		end
	end

	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_TARGET_CHANGED")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
	events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	events:SetScript("OnEvent", function(_, event, _, targetOrCast, castOrSpell, sentSpell)
		if event == "PLAYER_ENTERING_WORLD" then
			byGUID, current, currentGUID, pending = {}, nil, nil, nil
		elseif event == "PLAYER_TARGET_CHANGED" then
			current, currentGUID = nil, nil
			if pending then pending.switched = true end
			local now = GetTime()
			for guid, record in pairs(byGUID) do
				if record.expires <= now then byGUID[guid] = nil end
			end
		elseif event == "UNIT_SPELLCAST_SENT" then
			-- SENT carries target name, cast GUID and spell ID. SUCCEEDED omits the name.
			if readable(castOrSpell) and castOrSpell and isElementsCast(sentSpell) then
				syncTarget()
				local name = UnitName("target")
				local other = readable(targetOrCast) and targetOrCast and targetOrCast ~= ""
					and readable(name) and name and name ~= targetOrCast
				pending = { cast = castOrSpell, guid = currentGUID, other = other }
			end
		elseif isElementsCast(castOrSpell) then
			local now = GetTime()
			local record = { expires = now + DURATION, grace = now + 1.5 }
			local sent = pending
			pending = nil
			if sent and readable(targetOrCast) and sent.cast == targetOrCast then
				if sent.other then return end
				if sent.switched then
					if sent.guid then byGUID[sent.guid] = record end
					return
				end
			end
			if not UnitExists("target") then return end
			syncTarget()
			remember(record)
		end
	end)

	local function elementsActive()
		local now, guid = GetTime(), syncTarget()
		local ok, active, expires = pcall(scan)
		if ok and active then
			if expires and (not current or current.expires ~= expires or current.grace) then
				remember({ expires = expires })
			end
			return true
		end
		if current and current.grace and now < current.grace then return true end
		if ok and active == false then
			remember(nil)
			return false
		end
		if current and current.expires > now then return true end

		-- The core combines its viewer with cast timers. A stale timer (especially
		-- the shared "target" bucket) is not independent evidence for this mob.
		local timers = MaxDps.watcherExpires and MaxDps.watcherExpires[guid or "target"]
		local untilTime = timers and timers[C_Spell.GetSpellName(COE)]
		if untilTime and untilTime > now then return false end
		return MaxDps.IsTrackedAuraActive(COE)
	end

	function addonTable.ShouldCastElements()
		return UnitExists("target") and not MaxDps.IsTrackedAuraActive(702) and not elementsActive()
			and not MaxDps.IsSpellOnCooldown(COE, true)
	end
end

Warlock.spellMeta = {
	__index = function(t, k)
		print('Spell Key ' .. k .. ' not found!')
	end
}

function Warlock:Enable()
	if not MaxDps:IsClassicWow() then
	    if MaxDps.Spec == 1 then
	    	MaxDps:Print(MaxDps.Colors.Info .. 'Warlock Affliction', "info")
	    	MaxDps.NextSpell = Warlock.Affliction
	    elseif MaxDps.Spec == 2 then
	    	MaxDps:Print(MaxDps.Colors.Info .. 'Warlock Demonology', "info")
	    	MaxDps.NextSpell = Warlock.Demonology
	    	--self:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED', 'CLEU')
	    elseif MaxDps.Spec == 3 then
	    	MaxDps:Print(MaxDps.Colors.Info .. 'Warlock Destruction', "info")
	    	MaxDps.NextSpell = Warlock.Destruction
	    end
	else
		MaxDps:Print(MaxDps.Colors.Info .. 'Warlock DPS', "info");
		MaxDps.NextSpell = Warlock.DPS;
	end

	Warlock.playerLevel = UnitLevel('player')
	return true
end

function Warlock:Disable()
	self:UnregisterAllEvents()
end