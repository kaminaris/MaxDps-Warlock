local _, addonTable = ...
local Warlock = addonTable.Warlock
local MaxDps = _G.MaxDps
if not MaxDps then return end

local Affliction = {}

local coeLCExpire
local coeLCCT
-- remember Curse of the Elements on the current target for 5 min.
-- Forever can hide target GUIDs in combat, so when the GUID is unreadable we keep
-- one timer and only drop it when the target dies or is cleared.
local COE_DURATION = 300
local coeByTarget = addonTable.LFH_COE_TARGETS or {}  -- shared by the three spec files
addonTable.LFH_COE_TARGETS = coeByTarget
local function coeTargetKey()
    local guid = UnitGUID("target")
    if guid ~= nil and not MaxDps:issecretvalue(guid) and type(guid) == "string" then return guid end
    return "target"
end
local function coeOnTarget(now)
    if not UnitExists("target") then coeByTarget["target"] = nil return false end
    local dead = UnitIsDead("target")
    if dead == true and not MaxDps:issecretvalue(dead) then coeByTarget["target"] = nil return false end
    local key = coeTargetKey()
    local expire = coeByTarget[key] or (key ~= "target" and coeByTarget["target"])
    return expire ~= nil and expire ~= false and now < expire
end

function Warlock:Affliction()
    local now = GetTime()

    -- Backup: rebuild timer if aura is detected but timer was lost
    if not coeLCExpire and MaxDps.IsTrackedAuraActive(440892) then
        coeLCExpire = now + 300
        coeLCCT = nil
    end

    -- Primary expiration handling
    if coeLCExpire and now >= coeLCExpire then
        coeLCExpire = nil
        coeLCCT = nil
    end

    -- Cast succeeded but aura never appeared
    if coeLCCT and (now - coeLCCT) > 5 and not MaxDps.IsTrackedAuraActive(440892) then
        coeLCExpire = nil
        coeLCCT = nil
    end

    if MaxDps:SmartAoe() <= 1 then
        if (MaxDps.Power("mana") < 10 or MaxDps.Starved()) then MaxDps:GlowDefensiveHPMidnight(1454, true) end --  Life Tap
        if (not MaxDps.IsTrackedAuraActive(440892) and not MaxDps.IsTrackedAuraActive(702) and not coeOnTarget(now)) and not MaxDps.IsSpellOnCooldown(440892, true) then return 440892 end --  Curse of the Elements
        if not MaxDps.IsSpellOnCooldown(18288, true) then return 18288 end --  Amplify Curse
        if not MaxDps.IsSpellOnCooldown(603, true) then return 603 end --  Bane of Doom
        if (not MaxDps.Spells[603] and not MaxDps.IsTrackedAuraActive(980)) and not MaxDps.IsSpellOnCooldown(980, true) then return 980 end --  Bane of Agony
        if (not MaxDps.IsTrackedAuraActive(172)) and not MaxDps.IsSpellOnCooldown(172, true) then return 172 end --  Corruption
        if (not MaxDps.IsTrackedAuraActive(18265)) and not MaxDps.IsSpellOnCooldown(18265, true) then return 18265 end --  Siphon Life
        if (not MaxDps.IsTrackedAuraActive(348)) and not MaxDps.IsSpellOnCooldown(348, true) then return 348 end --  Immolate
        if not MaxDps.IsSpellOnCooldown(686, true) then return 686 end --  Shadow Bolt
    end

    if MaxDps:SmartAoe() == 2 then
        if (MaxDps.Power("mana") < 10 or MaxDps.Starved()) then MaxDps:GlowDefensiveHPMidnight(1454, true) end -- Life Tap
        if (not MaxDps.IsTrackedAuraActive(440892) and not MaxDps.IsTrackedAuraActive(702) and not coeOnTarget(now)) and not MaxDps.IsSpellOnCooldown(440892, true) then return 440892 end --  Curse of the Elements
        if not MaxDps.IsSpellOnCooldown(18288, true) then return 18288 end -- Amplify Curse
        if not MaxDps.IsSpellOnCooldown(603, true) then return 603 end -- Bane of Doom
        if (not MaxDps.Spells[603] and not MaxDps.IsTrackedAuraActive(980)) and not MaxDps.IsSpellOnCooldown(980, true) then return 980 end -- Bane of Agony
        if (not MaxDps.IsTrackedAuraActive(172)) and not MaxDps.IsSpellOnCooldown(172, true) then return 172 end -- Corruption
        if (not MaxDps.IsTrackedAuraActive(18265)) and not MaxDps.IsSpellOnCooldown(18265, true) then return 18265 end -- Siphon Life
        if (not MaxDps.IsTrackedAuraActive(348)) and not MaxDps.IsSpellOnCooldown(348, true) then return 348 end -- Immolate
        if not MaxDps.IsSpellOnCooldown(686, true) then return 686 end -- Shadow Bolt
    end

    if MaxDps:SmartAoe() > 2 then
        if (MaxDps.Power("mana") < 10 or MaxDps.Starved()) then MaxDps:GlowDefensiveHPMidnight(1454, true) end --  Life Tap
        if MaxDps.Near(10) then MaxDps:GlowDefensiveHPMidnight(1949, true) end --  Hellfire
        if (not MaxDps.IsTrackedAuraActive(440892) and not MaxDps.IsTrackedAuraActive(702) and not coeOnTarget(now)) and not MaxDps.IsSpellOnCooldown(440892, true) then return 440892 end --  Curse of the Elements
        if not MaxDps.IsSpellOnCooldown(18288, true) then return 18288 end --  Amplify Curse
        if not MaxDps.IsSpellOnCooldown(603, true) then return 603 end --  Bane of Doom
        if (not MaxDps.Spells[603] and not MaxDps.IsTrackedAuraActive(980)) and not MaxDps.IsSpellOnCooldown(980, true) then return 980 end --  Bane of Agony
        if (not MaxDps.IsTrackedAuraActive(172)) and not MaxDps.IsSpellOnCooldown(172, true) then return 172 end --  Corruption
        if (not MaxDps.IsTrackedAuraActive(18265)) and not MaxDps.IsSpellOnCooldown(18265, true) then return 18265 end --  Siphon Life
        if (not MaxDps.IsTrackedAuraActive(348)) and not MaxDps.IsSpellOnCooldown(348, true) then return 348 end --  Immolate
        if not MaxDps.IsSpellOnCooldown(5740, true) then return 5740 end --  Rain of Fire
        if not MaxDps.IsSpellOnCooldown(686, true) then return 686 end --  Shadow Bolt
    end
end

local totemFrame = CreateFrame("Frame")
totemFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
totemFrame:SetScript("OnEvent", function(_, event, _, _, spellId)
    local now = GetTime()

    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if MaxDps:issecretvalue(spellId) then return end

        local name = spellId and C_Spell.GetSpellName(spellId)

        if name == C_Spell.GetSpellName(440892) then
            coeLCCT = now
            coeLCExpire = now + 300
            coeByTarget[coeTargetKey()] = now + COE_DURATION -- LFH-PATCH
            for k, e in pairs(coeByTarget) do if e < now then coeByTarget[k] = nil end end
            if addonTable.LFH_COE_DEBUG and addonTable.LFH_COE_PRINTED ~= now then addonTable.LFH_COE_PRINTED = now; print("|cff88ccffMaxDps curse patch|r curse noted on " .. (coeTargetKey() == "target" and "hidden-GUID target" or "target")) end
        end
    end
end)