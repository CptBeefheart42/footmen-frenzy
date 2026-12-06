# 799X league bot pooling option

The default requires no message. Standard Public starts a 230-second countdown at match start. Pro and Private start open. Only allies can receive gold. Items remain shareable in all cases.

For a Public lobby configured for No-Pool, send the exact in-game chat message `-nopool` from the hosting bot once the game has loaded, before the countdown expires. Sending it again is harmless. Gold then stays closed for that match, including the Allies menu, F3 and autopool. The map announces acceptance. There is no player vote or manual unlock. The next lobby starts with its normal defaults.

Registration captures the original playing user slots of CoralShark#113567, OhNaahs#1537 and LustyPuppy#1929 at initialization (including the fleet's optional `(EFL)` clan prefix), whether observing or occupying a player slot. Watcher accounts, ordinary players and similar display names do not receive the command. This uses the map's Battle.net account convention, not a separate authentication service.

The map implements the receiver. The fleet operator must connect the lobby option to its existing chat sender and verify both option states with a real hosted game. No bot service or fleet configuration is changed here.
