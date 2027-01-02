-- Plays the running scenario once more as a game of its own, for a scenario that needs several: the same match on several
-- computers, or a player's next match with the files the last one left.
local M = {}
--- The words this game was started with (M.start); none in the game that runs the scenario itself.
M.words = table.move(arg, 5, #arg, 1, {})

--- Starts a game with these words; returns the pipe with what it prints. Several can run at the same time.
function M.start(...)
    local command = {}
    for _, word in ipairs({ arg[-1], arg[0], arg[1], arg[2], arg[3], arg[4], ... }) do command[#command + 1] = '"' .. word .. '"' end
    return assert(io.popen(table.concat(command, " ") .. " 2>&1"))
end

return M
