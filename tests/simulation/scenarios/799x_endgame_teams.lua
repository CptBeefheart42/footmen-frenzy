-- Covers every team branch of Trig_check_if_team_active (Teams 1..4) and Trig_END
-- (3v3v3v3 Teams 1..4 winning, 6v6 West/East winning, MMD flags, game result state, and no-winner guard).
local lobby = {
    [1]  = { name = "P1#1001" },
    [2]  = { name = "P2#1002" },
    [3]  = { name = "P3#1003" },
    [4]  = { name = "P4#1004" },
    [5]  = { name = "P5#1005" },
    [6]  = { name = "P6#1006" },
    [7]  = { name = "P7#1007" },
    [8]  = { name = "P8#1008" },
    [9]  = { name = "P9#1009" },
    [10] = { name = "P10#1010" },
    [11] = { name = "P11#1011" },
    [12] = { name = "P12#1012" },
    [13] = { name = "Obs#9999", observer = true },
}
T.lobby(lobby, 13)
T.boot()
T.advance(60)

-- 1. Trig_check_if_team_active: each team t=1..4 stays active while >=1 slot is active,
-- and marks udg_force_defeat[t]=true + disables all 3 slots once all 3 have left/become inactive.
T.check("check_if_team_active: teams 1..4 stay active while players remain", function()
    for t = 1, 4 do
        T.eq(udg_force_defeat[t], false, "team " .. t .. " not defeated initially")
    end
end)

for t = 1, 4 do
    local base = (t - 1) * 3
    -- Mark 2 of 3 players left; team must still NOT be defeated.
    udg_leave_or_votekick[base + 1] = true
    udg_leave_or_votekick[base + 2] = true
    ConditionalTriggerExecute(gg_trg_check_if_team_active)
    T.check("check_if_team_active: team " .. t .. " still active with 1 remaining", function()
        T.eq(udg_force_defeat[t], false, "team " .. t .. " force_defeat")
    end)

    -- Mark 3rd player left; team must now be defeated and all 3 slots set inactive.
    DisableTrigger(gg_trg_Kill_units_of_inactive_player)
    udg_leave_or_votekick[base + 3] = true
    ConditionalTriggerExecute(gg_trg_check_if_team_active)
    T.check("check_if_team_active: team " .. t .. " defeated when all 3 gone", function()
        T.eq(udg_force_defeat[t], true, "team " .. t .. " force_defeat")
        for s = base + 1, base + 3 do
            T.eq(udg_player_active[s], false, "slot " .. s .. " inactive")
        end
        T.eq(IsTriggerEnabled(gg_trg_Kill_units_of_inactive_player), true, "kill inactive enabled")
    end)
end

-- 2. Trig_END: capture RemovePlayer verdicts, MMD flags, and PLAYER_STATE_GAME_RESULT per case.
DisableTrigger(gg_trg_Kill_units_of_inactive_player)
DisableTrigger(gg_trg_check_if_team_active)
local verdicts, mmdFlags, gameResults = {}, {}, {}
local origRemovePlayer = RemovePlayer
function RemovePlayer(p, result)
    if p then
        local slot = p.id + 1
        if result == PLAYER_GAME_RESULT_VICTORY then verdicts[slot] = "victory"
        elseif result == PLAYER_GAME_RESULT_DEFEAT then verdicts[slot] = "defeat" end
    end
    return origRemovePlayer(p, result)
end
local origMMD = MMD_FlagPlayer
function MMD_FlagPlayer(p, flag)
    if p then mmdFlags[p.id + 1] = flag end
    if origMMD then return origMMD(p, flag) end
end
local origSetState = SetPlayerStateBJ
function SetPlayerStateBJ(p, state, val)
    if p and state == PLAYER_STATE_GAME_RESULT then gameResults[p.id + 1] = val end
    return origSetState(p, state, val)
end

local function resetEndState(mode6v6, activeSlots)
    verdicts, mmdFlags, gameResults = {}, {}, {}
    udg_mode_6v6 = mode6v6
    -- the end screen (799x_endscreen.lua) stays away: here the map's own end windows give the verdicts
    FF_ES_on, FF_ES_stays = true, false
    for s = 1, 12 do
        udg_player_active[s] = false
    end
    for _, s in ipairs(activeSlots) do
        udg_player_active[s] = true
    end
end

-- Guard: two opposing teams still active -> no victory/defeat/MMD triggered.
resetEndState(false, { 1, 4 })
ConditionalTriggerExecute(gg_trg_END)
T.advance(22)
T.check("Trig_END: no verdict while multiple teams remain active", function()
    for s = 1, 12 do
        T.eq(verdicts[s], nil, "slot " .. s .. " no verdict")
        T.eq(mmdFlags[s], nil, "slot " .. s .. " no MMD flag")
    end
end)

local cases = {
    { label = "3v3v3v3 Team 1 wins", mode6v6 = false, active = { 1 },      winners = { 1, 2, 3 },             wait = 22 },
    { label = "3v3v3v3 Team 2 wins", mode6v6 = false, active = { 4 },      winners = { 4, 5, 6 },             wait = 22 },
    { label = "3v3v3v3 Team 3 wins", mode6v6 = false, active = { 7 },      winners = { 7, 8, 9 },             wait = 22 },
    { label = "3v3v3v3 Team 4 wins", mode6v6 = false, active = { 10 },     winners = { 10, 11, 12 },          wait = 22 },
    { label = "6v6 West wins",       mode6v6 = true,  active = { 1, 10 },  winners = { 1, 2, 3, 10, 11, 12 }, wait = 22 },
    { label = "6v6 East wins",       mode6v6 = true,  active = { 4, 7 },   winners = { 4, 5, 6, 7, 8, 9 },    wait = 22 },
}

for _, c in ipairs(cases) do
    local winSet = {}
    for _, s in ipairs(c.winners) do winSet[s] = true end
    resetEndState(c.mode6v6, c.active)
    ConditionalTriggerExecute(gg_trg_END)
    T.advance(c.wait)
    T.check("Trig_END: " .. c.label, function()
        for s = 1, 12 do
            local wantVerdict = winSet[s] and "victory" or "defeat"
            local wantMMD = winSet[s] and MMD_FLAG_WINNER or MMD_FLAG_LOSER
            T.eq(verdicts[s], wantVerdict, "slot " .. s .. " verdict")
            T.eq(mmdFlags[s], wantMMD, "slot " .. s .. " MMD flag")
            if winSet[s] then
                T.eq(gameResults[s], 0, "slot " .. s .. " PLAYER_STATE_GAME_RESULT")
            end
        end
    end)
end
