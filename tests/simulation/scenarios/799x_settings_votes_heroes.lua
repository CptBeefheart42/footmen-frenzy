-- Saved votes on the heroes count like a click on the button, for each of the three answers, and a player without one is
-- still asked.
local M = require("modes")
M.boot(); M.pick("pub")
for slot, vote in pairs({ [1] = "sd", [2] = "ar" }) do T.sync(slot, "ffset", "vote.pool=allow"); T.sync(slot, "ffset", "vote.heroes=" .. vote) end
T.advance(1.5)
M.votePool(4, true)
T.advance(0.5)
T.check("slot 4 is asked, the others are not", function()
    T.eq(#T.buttons(4), 3, "answers"); T.eq(#T.buttons(1) + #T.buttons(2), 0, "open questions of slots 1 and 2")
end)
M.voteHero(4, "AR")
T.advance(4)
T.check("All Random wins two to one", function() T.eq(M.starts(), 1, "starts"); T.eq(udg_selected_mode, 1, "mode") end)
