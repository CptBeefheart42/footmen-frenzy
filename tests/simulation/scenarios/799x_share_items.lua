-- The gold-transfer setting must never restrict who can carry a dropped item.
T.lobby({ [1] = {name="Alpha#1111"}, [2] = {name="Bravo#2222"},
          [3] = {name="Charlie#3333"}, [4] = {name="Delta#4444"} }, 1)
T.boot()
T.advance(20)
T.pickHeroes()
require("shared_items")()
