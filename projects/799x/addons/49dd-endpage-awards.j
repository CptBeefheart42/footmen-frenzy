// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the page "Awards" of the end screen: up to six awards on cards of the
// same size, on each the hero of the player who won it.

globals
    // who won each award, and what for
    integer FF_EP_awards = 0
    integer array FF_EP_awardSlot
    integer array FF_EP_awardKey
    // an award's name in two lines and what its number counts
    string array FF_EP_awardTop
    string array FF_EP_awardLow
    string array FF_EP_awardFor
    // the awards' cards, all alike: where each one is, their size, and how wide the hero's place on them is
    real array FF_EP_cardX
    real array FF_EP_cardY
    constant real FF_EP_CARD_W = 466.0
    constant real FF_EP_CARD_H = 320.0
    constant real FF_EP_CARD_HERO = 214.0
    integer FF_EP_mine = 0
endglobals

// How far a player is ahead of another in a number, above 0 when they are. Of equals it is the one with more hero kills,
// then with fewer heroes lost.
function FF_EP_Ahead takes integer slot, integer other, integer key returns integer
    local integer ahead = FF_EV_Stat(slot, key) - FF_EV_Stat(other, key)
    if FF_EV_FewIsGood(key) then
        set ahead = -ahead
    endif
    if ahead == 0 then
        set ahead = FF_EV_Stat(slot, FF_ML_HKILLS) - FF_EV_Stat(other, FF_ML_HKILLS)
    endif
    if ahead == 0 then
        set ahead = FF_EV_Stat(other, FF_ML_HLOST) - FF_EV_Stat(slot, FF_ML_HLOST)
    endif
    return ahead
endfunction

// Whether a number of a player can win an award: some of it, or few losses of a hero who was there until the end.
function FF_EP_Counts takes integer slot, integer key returns boolean
    if FF_EV_FewIsGood(key) then
        return FF_EV_here[slot] and FF_EV_heroId[slot] != 0 and FF_EP_Stayed(slot)
    endif
    return FF_EV_here[slot] and FF_EV_Stat(slot, key) > 0
endfunction

// Who is the best in a number, 0 for nobody.
function FF_EP_BestAt takes integer key returns integer
    local integer slot = 1
    local integer best = 0
    loop
        exitwhen slot > 12
        if FF_EP_Counts(slot, key) then
            if best == 0 or FF_EP_Ahead(slot, best, key) > 0 then
                set best = slot
            endif
        endif
        set slot = slot + 1
    endloop
    return best
endfunction

function FF_EP_Award takes integer key returns nothing
    local integer slot = FF_EP_BestAt(key)
    if slot != 0 then
        set FF_EP_awardKey[FF_EP_awards] = key
        set FF_EP_awardSlot[FF_EP_awards] = slot
        set FF_EP_awards = FF_EP_awards + 1
    endif
endfunction

// Where the cards go: rows of three, four awards in two rows of two, every row in the middle.
function FF_EP_PlaceCards takes nothing returns nothing
    local integer i = 0
    local integer wide = 3
    local integer row
    local integer inRow
    local real y = 226.0
    if FF_EP_awards == 4 then
        set wide = 2
    elseif FF_EP_awards <= 3 then
        set y = 394.0
    endif
    loop
        exitwhen i >= FF_EP_awards
        set row = i / wide
        set inRow = IMinBJ(wide, FF_EP_awards - row * wide)
        set FF_EP_cardX[i] = 960.0 - (inRow * (FF_EP_CARD_W + 21.0) - 21.0) / 2.0 + ModuloInteger(i, wide) * (FF_EP_CARD_W + 21.0)
        set FF_EP_cardY[i] = y + row * (FF_EP_CARD_H + 16.0)
        set i = i + 1
    endloop
endfunction

// Gives the awards; one that nobody earned is left out.
function FF_EP_GiveAwards takes nothing returns nothing
    set FF_EP_awards = 0
    call FF_EP_Award(FF_ML_DENIED)
    call FF_EP_Award(FF_ML_TRANSMUTES)
    call FF_EP_Award(FF_ML_HLOST)
    call FF_EP_Award(FF_ML_SENT)
    call FF_EP_Award(FF_ML_HILL)
    call FF_EP_Award(FF_ML_HKILLS)
    call FF_EP_PlaceCards()
endfunction

// The card of an award: at the left its winner's hero stands on a ledge (FF_ES_MakeStars), at the right are the words.
function FF_EP_MakeCard takes integer i returns nothing
    local integer slot = FF_EP_awardSlot[i]
    local integer key = FF_EP_awardKey[i]
    local real x = FF_EP_cardX[i]
    local real y = FF_EP_cardY[i]
    local real right = x + FF_EP_CARD_HERO + 18.0
    local real w = FF_EP_CARD_W - FF_EP_CARD_HERO - 24.0
    local string panel = FF_FR_PANEL
    local string name = FF_EV_name[slot]
    local boolean mine = FF_EP_IsMe(slot)
    // the hill pays everybody in the team the same
    if key == FF_ML_HILL then
        set name = "Team " + I2S((slot - 1) / 3 + 1)
        set mine = (slot - 1) / 3 + 1 == FF_EP_MyTeam()
    endif
    if mine then
        set panel = FF_FR_MINE
        set name = name + " (you)"
        set FF_EP_mine = FF_EP_mine + 1
    endif
    call FF_EP_Box(FF_EP_AWARDS, x, y, 3.0, FF_EP_CARD_H, panel)
    call FF_EP_Box(FF_EP_AWARDS, x, y + FF_EP_CARD_H - 18.0, FF_EP_CARD_HERO, 18.0, panel)
    call FF_EP_Box(FF_EP_AWARDS, x + FF_EP_CARD_HERO, y, FF_EP_CARD_W - FF_EP_CARD_HERO, FF_EP_CARD_H, panel)
    call FF_EP_Box(FF_EP_AWARDS, x, y, FF_EP_CARD_W, 6.0, FF_FR_Color(slot))
    call FF_EP_Text(FF_EP_AWARDS, right, y + 22.0, w, 36.0, "Head32", FF_FR_WHITE, FF_EP_awardTop[key])
    call FF_EP_Text(FF_EP_AWARDS, right, y + 56.0, w, 36.0, "Head32", FF_FR_WHITE, FF_EP_awardLow[key])
    call FF_EP_Text(FF_EP_AWARDS, right, y + 104.0, w, 58.0, "Head54", FF_FR_SKY, FF_FR_Number(FF_EV_Stat(slot, key)))
    call FF_EP_Text(FF_EP_AWARDS, right, y + 164.0, w, 26.0, "Body18", FF_FR_WHITE, FF_EP_awardFor[key])
    call FF_EP_Text(FF_EP_AWARDS, right, y + 228.0, w, 28.0, "Bold20", FF_FR_WHITE, name)
    call FF_EP_Text(FF_EP_AWARDS, right, y + 256.0, w, 24.0, "Body18", FF_FR_SOFT, FF_EV_HeroName(slot))
endfunction

// The page's heading; how many awards this computer's player won is known once all cards are made.
function FF_EP_MakeAwards takes nothing returns nothing
    local string text = I2S(FF_EP_awards) + " awards"
    if FF_EP_awards == 1 then
        set text = "1 award"
    elseif FF_EP_awards == 0 then
        set text = "Nobody earned one this time"
    endif
    if FF_EP_mine > 0 and FF_EP_mine == FF_EP_awards then
        set text = text + ", all yours"
    elseif FF_EP_mine == 1 then
        set text = text + ", one of them is yours"
    elseif FF_EP_mine > 1 then
        set text = text + ", " + I2S(FF_EP_mine) + " of them are yours"
    endif
    call FF_EP_Text(FF_EP_AWARDS, 240.0, 110.0, 600.0, 70.0, "Head60", FF_FR_WHITE, "Awards")
    call FF_EP_Text(FF_EP_AWARDS, 244.0, 178.0, 800.0, 36.0, "Body24", FF_FR_WHITE, text)
    call FF_EP_TextTo(FF_EP_AWARDS, 1280.0, 112.0, 400.0, 36.0, "Body20", FF_FR_WHITE, FF_EV_mode + ", " + FF_FR_Clock(FF_EV_length), TEXT_JUSTIFY_RIGHT)
endfunction
