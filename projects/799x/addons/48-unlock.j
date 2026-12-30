// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): what debug mode (50-debug.j) unlocks for everybody.
//
//   techs   the base tiers 1 to 3, Overdrive, the turtle's second level and Summoner Mastery 4 do not wait for their time
//   shops   every item and creep is in stock, FF_UL_STOCK of each, without the waiting time at the start of a game
//
// Things that need the upgrade R00J stay locked: it does not exist, the map takes them out of the game that way.

globals
    constant integer FF_UL_STOCK = 5
    constant string FF_UL_DIGITS = "0123456789"
    constant string FF_UL_UPPER = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    constant string FF_UL_LOWER = "abcdefghijklmnopqrstuvwxyz"
    integer FF_UL_shops = 0
    integer array FF_UL_shop
    string array FF_UL_items
    string array FF_UL_creeps
    timer FF_UL_timer = null
endglobals

// The place of `char` in `chars`, or -1.
function FF_UL_Find takes string char, string chars returns integer
    local integer i = 0
    loop
        exitwhen i >= StringLength(chars)
        if SubString(chars, i, i + 1) == char then
            return i
        endif
        set i = i + 1
    endloop
    return -1
endfunction

// The character code (ASCII) of a digit or letter.
function FF_UL_Code takes string char returns integer
    local integer i = FF_UL_Find(char, FF_UL_DIGITS)
    if i >= 0 then
        return 48 + i
    endif
    set i = FF_UL_Find(char, FF_UL_UPPER)
    if i >= 0 then
        return 65 + i
    endif
    return 97 + FF_UL_Find(char, FF_UL_LOWER)
endfunction

// The object id that starts at character `at` of `ids`: "n00Q" gives 'n00Q'.
function FF_UL_Id takes string ids, integer at returns integer
    local integer id = 0
    local integer i = at
    loop
        exitwhen i >= at + 4
        set id = id * 256 + FF_UL_Code(SubString(ids, i, i + 1))
        set i = i + 1
    endloop
    return id
endfunction

// Notes what a kind of shop sells, as object ids separated by one character.
function FF_UL_Sells takes integer shop, string items, string creeps returns nothing
    set FF_UL_shop[FF_UL_shops] = shop
    set FF_UL_items[FF_UL_shops] = items
    set FF_UL_creeps[FF_UL_shops] = creeps
    set FF_UL_shops = FF_UL_shops + 1
endfunction

// The map's shops and their goods, as in the object data (fields usei and useu; tests/test_debug_shops.py compares them).
// The units that only turn a shop's page are left out.
function FF_UL_Shops takes nothing returns nothing
    call FF_UL_Sells('h001', "I013,I014,I016", "")
    call FF_UL_Sells('h01G', "I013,I014,I016", "")
    call FF_UL_Sells('n000', "I000,shas,pnvl,pghe,pgma,nams,wneg,whwd,I01O,pres,dust", "")
    call FF_UL_Sells('n004', "hval,evtl,ckng,bgst,belv,ciri,rde3,mcou,pmna,rwiz,rlif", "")
    call FF_UL_Sells('n007', "I032,stel,pinv,pnvu,I01Y,I02F,ssil,tcas,tgrh", "")
    call FF_UL_Sells('n00R', "", "hrdh,n00Q,uobs,n00S,h00R,n005,o00H,o00A,h000,n006,n00A")
    call FF_UL_Sells('n012', "nspi,I01Z,I00I,I003,I002,stwa,rat9,I006", "n01P,n00U,o00B")
    call FF_UL_Sells('n01B', "ofro,I02J,I03C,olig,sror,sbch,I00C,ratf,tmmt,ward,oven", "")
    call FF_UL_Sells('n01T', "modt,I00D,I00F,brac,ankh,prvt,clfm,clsd,gobm", "")
    call FF_UL_Sells('n01Y', "I00B,I02L,I00Z,I00L,I00M,I00Q,I00O,I00N,I02O,I02X,I03Z", "")
    call FF_UL_Sells('n02N', "I02T,I020,I02P,I017,I01P,sres,I008,srrc,sand,I00G,sreg,I005", "")
    call FF_UL_Sells('n02U', "", "n052,o00K,n011,n00T,n033,h03B,nws1,n001,ushd,n03M")
    call FF_UL_Sells('n02Z', "I02U,I04B,I00S,I00K,I01I,I01S", "")
    call FF_UL_Sells('n03L', "", "h03O,uobs")
    call FF_UL_Sells('n045', "I024,I009,I01Q,tkno,tgxp,tret,desc,I00H,I004", "")
    call FF_UL_Sells('n046', "rag1,rin1,rst1,cnob,crys,I00E,frhg,lgdh", "")
endfunction

// Fills the shelves of the enumerated unit if it is a shop.
function FF_UL_Stock takes nothing returns nothing
    local unit u = GetEnumUnit()
    local integer shop = 0
    local integer at
    loop
        exitwhen shop >= FF_UL_shops or FF_UL_shop[shop] == GetUnitTypeId(u)
        set shop = shop + 1
    endloop
    if shop < FF_UL_shops then
        set at = 0
        loop
            exitwhen at >= StringLength(FF_UL_items[shop])
            call AddItemToStock(u, FF_UL_Id(FF_UL_items[shop], at), FF_UL_STOCK, FF_UL_STOCK)
            set at = at + 5
        endloop
        set at = 0
        loop
            exitwhen at >= StringLength(FF_UL_creeps[shop])
            call AddUnitToStock(u, FF_UL_Id(FF_UL_creeps[shop], at), FF_UL_STOCK, FF_UL_STOCK)
            set at = at + 5
        endloop
    endif
    set u = null
endfunction

// Lets the map's own timed unlocks happen at once. The map starts their timers when the modes are chosen; until then this
// tries again every second.
function FF_UL_Techs takes nothing returns nothing
    if TimerGetRemaining(udg_timer_tech_delay_t3) <= 0.0 then
        return
    endif
    call PauseTimer(FF_UL_timer)
    call StartTimerBJ(udg_timer_tech_delay_t1, false, 0.0)
    call StartTimerBJ(udg_timer_tech_delay_t2, false, 0.0)
    call StartTimerBJ(udg_timer_tech_delay_t3, false, 0.0)
    call TriggerExecute(gg_trg_Overdrive)
    call TriggerExecute(gg_trg_Taunt_Turtle_Upgrade)
    call TechDelay_UnlockAll('R00O')
endfunction

// Unlocks all techs and fills all shops, for everybody.
function FF_UL_All takes nothing returns nothing
    local group g = CreateGroup()
    call FF_UL_Shops()
    call GroupEnumUnitsInRect(g, GetWorldBounds(), null)
    call ForGroup(g, function FF_UL_Stock)
    call DestroyGroup(g)
    set FF_UL_timer = CreateTimer()
    call TimerStart(FF_UL_timer, 1.0, true, function FF_UL_Techs)
    set g = null
endfunction
