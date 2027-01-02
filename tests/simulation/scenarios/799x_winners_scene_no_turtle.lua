-- The winners' scene leaves the turtle out when one certain player is among the winners.
T.lobby({ [1] = { name = "Chieftanlust#1234" }, [2] = { name = "Helper#30002" }, [4] = { name = "Rival#30003" } })
T.boot()
T.advance(60)
T.pickHeroes()   -- the map renames the players here
T.unit(2, "n00Q")
T.unit(2, "n011")
FF_WN_Track()
FF_WN_count = 0
FF_WN_AddTeam(1)
FF_WN_GatherArmy()

T.check("the golem comes along, the turtle does not", function()
    local kinds = {}
    for i = 0, FF_WN_armySize - 1 do kinds[FF_WN_armyId[i]] = (kinds[FF_WN_armyId[i]] or 0) + 1 end
    T.eq(FF_WN_armySize, 37, "36 troops and the golem")
    T.eq(kinds[T.id("n011")], 1, "golem")
    T.eq(kinds[T.id("n00Q")], nil, "turtle")
end)
