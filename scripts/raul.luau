--!strict
-- Raul: gets the police off you, with a menu like Lester's in GTA V.
--
-- Raul can call you when you have stars (off by default; F3 or D-pad up answers, Backspace
-- declines). You call him with F3 or the Raul app.
-- Menu: Up / Down, Enter picks, Backspace hangs up (pad: D-pad, A, B).
--
-- Version 0.30:
--   * German or English, after the game's language. His lines are the game's own
--     subtitles, shown as text. No voice.
--   * Prices: CONFIG.price_*; paid from the Buck Me bank account when Raul takes the job,
--     given back if the job is lost.
--   * vise.log shows every step as "raul: ...".

local GameUI = require("game_ui")

local CONFIG = {
    call_key = "F3",
    show_lines = true, -- Raul's lines as small subtitles; false shows none
    app_icon = "raul/raul_icon.png", -- Raul's contact picture, cut from a screenshot
    call_icon = "raul/raul_phone.png", -- green phone circle on the call notice
    ring_sound = "raul/ring.wav",
    font_regular = "status-hud/segoeui.ttf",
    font_bold = "status-hud/segoeuib.ttf",

    refuse_stars = 5, -- from this many stars on Raul refuses
    wait_per_star = 15.0, -- seconds of work per star
    wait_min = 15.0,
    wait_max = 60.0,
    often_calls = 3, -- jobs he takes within often_window before he is annoyed
    often_window = 600.0,
    ignore_seconds = 120.0, -- how long the police look away
    ammo_wait = 10.0, -- seconds from Raul's yes to the crate falling
    ammo_key = "E", -- take the ammo at the crate
    crate_model = "prop_am_crate_wood_01a", -- the wooden crate the user picked (number 2 in the viewer)

    -- Prices in dollars, paid to Raul when he takes the job.
    price_per_star = 500,
    price_features = 3000, -- clothes, weapon and person
    price_ignore = 3500,
    price_ammo = 1000, -- ammo crate

    -- true: any call from the phone's contacts opens Raul's menu, also calls to others and calls you
    -- get (VISE cannot tell which contact you picked; calls to his contact are not reported
    -- either, tested 21-12-2026). false (default): call him with F3 or his app.
    contact_calls = false,
    raul_calls = false, -- true: Raul calls by himself when you have stars
    call_after_unseen = 4.0, -- stars and out of sight for this long
    call_after_wanted = 30.0, -- or stars for this long, seen or not
    call_cooldown = 120.0, -- at least this long between his calls
    ring_seconds = 14.0,
}

-- Texts in German and English. The game's language picks one; any language but German shows
-- English. Raul's lines are the game's own subtitles (german_ / american_story000 raul.zldbmt).
local TEXT: { [string]: { [string]: string } } = {
    de = {
        pickup = "Rufst du mich an oder hat wer dein Handy geklont?",
        raul_calls = "Harter Tag, eh?",
        accept = "Geht klar.",
        hangup = "Ich ruf dich bald an.",
        done = "Immer sauber bleiben.",
        too_often = "Oye, no, nicht der Scheiß schon wieder ...",
        seen = "Hey, die Cops verziehen sich nicht von allein. Häng sie ab.",
        refuse = "Nein, nein, nein, ich arbeite nicht mit Chaoten.",

        stars = "Fahndung entfernen",
        stars_help = "Löscht deine Sterne, und das PD vergisst dich. Verschwinde erst aus dem Sichtfeld der Cops.",
        features = "Merkmale vergessen",
        features_help = "Das PD vergisst Kleidung, Aussehen und Wagen. Geht, sobald deine Sterne weg sind.",
        both = "Komplettpaket",
        both_help = "Löscht deine Sterne, und die Cops ignorieren dich danach zwei Minuten lang.",
        ignore = "Cops wegschauen lassen",
        ignore_help = "Die Cops ignorieren dich zwei Minuten lang.",
        ammo = "Munition liefern",
        ammo_help = "Raul wirft eine Kiste in deiner Nähe ab. Sie füllt die Munition deiner Waffen auf.",
        crate_down = "Munitionskiste abgeworfen. Sie ist auf der Karte markiert.",
        crate_take = "Aufbrechen",
        crate_taken = "Munition aufgefüllt.",
        crate_failed = "Der Abwurf hat nicht geklappt. Du bekommst dein Geld zurück.",
        crate_blip = "Munitionskiste",
        hang_up = "Auflegen",
        hang_up_help = "Beendet den Anruf.",

        per_star = " / Stern",
        account = "Buck Me Konto: ",
        no_money = "Nicht genug auf dem Konto: %s nötig.",
        pay_failed = "Die Zahlung hat nicht geklappt.",
        look_again = "Die Cops schauen wieder hin.",
        not_wanted = "Du wirst gerade nicht gesucht.",
        not_known = "Das PD kennt dich gerade nicht.",
        chase_first = "Erst müssen deine Sterne weg sein.",
        already_over = "Die Suche war schon vorbei. Du bekommst dein Geld zurück.",
        working = "Raul ist dran",
        lose_them = "Häng die Cops ab",
        contact_subtitle = "Regelt das.",
        ringing = "Ruft an ",
        dialing = "Wird gewählt ",
        answer = "Annehmen",
        decline = "Ablehnen",
        back_key = "Rück",
        ignore_timer = "Cops schauen weg",
        thousands = ".",
    },
    en = {
        pickup = "You really calling me or someone cloned your phone?",
        raul_calls = "Tough day, eh?",
        accept = "I got you.",
        hangup = "I'll be calling you soon.",
        done = "Stay out of trouble.",
        too_often = "Oye no, not this shit again.",
        seen = "Hey, these cops aren't just gonna go away, drop 'em.",
        refuse = "No, no, no I don't work with messy people.",

        stars = "Clear wanted level",
        stars_help = "Clears your stars and the PD forgets you. Get out of the cops' sight first.",
        features = "Forget features",
        features_help = "The PD forgets your clothes, appearance and vehicle. Works once your stars are gone.",
        both = "Full package",
        both_help = "Clears your stars, then the cops ignore you for two minutes.",
        ignore = "Make the cops look away",
        ignore_help = "The cops ignore you for two minutes.",
        ammo = "Ammo drop",
        ammo_help = "Raul drops a crate near you. It refills the ammo of your weapons.",
        crate_down = "Ammo crate dropped. It is marked on the map.",
        crate_take = "Break open",
        crate_taken = "Ammo refilled.",
        crate_failed = "The drop did not work. You get your money back.",
        crate_blip = "Ammo crate",
        hang_up = "Hang up",
        hang_up_help = "Ends the call.",

        per_star = " / star",
        account = "Buck Me account: ",
        no_money = "Not enough in your account: %s needed.",
        pay_failed = "The payment did not go through.",
        look_again = "The cops are watching again.",
        not_wanted = "You are not wanted right now.",
        not_known = "The PD does not know you right now.",
        chase_first = "Your stars have to be gone first.",
        already_over = "The search was already over. You get your money back.",
        working = "Raul is on it",
        lose_them = "Lose the cops",
        contact_subtitle = "Handles it.",
        ringing = "Calling ",
        dialing = "Dialing ",
        answer = "Answer",
        decline = "Decline",
        back_key = "Bksp",
        ignore_timer = "Cops look away",
        thousands = ",",
    },
}

-- LOCALIZATION::GET_CURRENT_LANGUAGE returns joaat of the language code (map-reveal read "de"
-- as 0x64CB58DA on 18-12-2026). Read in the first tick and again at every call.
local LANGUAGE_DE = 0x64CB58DA
local language = "en"
local language_read = false

-- Reads the game's language; logs only when it changes.
local function read_language()
    local ok, id = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
    local now = if ok and id == LANGUAGE_DE then "de" else "en"
    if now ~= language or not language_read then
        vise.log(string.format("raul: game language %s -> %s", tostring(id), now))
    end
    language = now
    language_read = true
end

local function T(key: string): string
    return TEXT[language][key] or TEXT.en[key] or key
end

-- The faction the game's own scripts pass to the LAW natives for the police.
local POLICE = 298468673

type Job = "stars" | "features" | "both" | "ignore" | "ammo"
type Row = { key: string, value: string?, job: Job? } -- key: T(key) is the row, T(key .. "_help") its help

local ROWS: { Row } = {
    { key = "stars", job = "stars" },
    { key = "features", job = "features" },
    { key = "both", job = "both" },
    { key = "ignore", job = "ignore" },
    { key = "ammo", job = "ammo" },
    { key = "hang_up", value = "" },
}

local clock = 0.0

-- "idle", "incoming" (Raul rings), "outgoing" (you ring him), "menu", "talk"
local mode = "idle"
local mode_ends = 0.0
local mode_since = 0.0 -- when the current mode began, for the slide-in
local next_ring = 0.0
local selected = 1

local talk: { { line: string, seconds: number } } = {}
local talk_index = 0
local after_talk: (() -> ())? = nil

-- Read twice a second.
local next_read = 0.0
local stars = 0
local seen = false
local known = false -- the police would recognise you: your face, clothes or vehicle
local sight_error_logged = false

local wanted_since: number? = nil
local unseen_since: number? = nil
local called_this_time = false
local next_raul_call = 0.0

local job: Job? = nil
local job_ends = 0.0
local job_told_seen = false
local job_times: { number } = {}
local job_paid = 0 -- what the running job cost, given back if it is lost
local refund: (why: string) -> () -- set in the money section below
local ignore_ends: number? = nil

-- The ammo crate: nil (none), "asked" (spawn sent, waiting for the object) or "down" (lying there).
local crate_stage: string? = nil
local crate: string? = nil
local crate_blip: number? = nil
local crate_spot = { 0.0, 0.0, 0.0 }
local crate_asked_at = 0.0
local crate_paid = 0 -- given back if the crate never comes
local crate_near = false -- the player stands at the crate: the own prompt shows (no game prompt)
local crate_prompt: any = nil -- the game's own interaction prompt on the crate
local crate_opened = false
local crate_ground = 0.0 -- where the crate stops falling
local crate_z = 0.0
local crate_vz = 0.0
local crate_player_z = 0.0 -- the player's height at the drop, if no ground is found
local crate_blip_tried = false -- the map marker is made once the crate lies still
local next_crate_check = 0.0
local drop_crate: (ped: string, paid: number) -> () -- set in the crate section below
local ignore_ped: string? = nil
local next_ignore_refresh = 0.0
local ignore_old_max: number? = nil -- the most stars allowed before Raul set it to 0
local ignore_refresh_failed = false

local contact_id: number? = nil
local app_id: number? = nil
local next_add_try = 0.0
local add_errors: { [string]: string } = {}

local function log(text: string)
    vise.log("raul: " .. text)
end

local subtitle = ""
local subtitle_ends = 0.0
local subtitle_name = "" -- who speaks, drawn in orange; "" for none

local function say(line: string, seconds: number, name: string?)
    subtitle = line
    subtitle_name = if name == nil then "Raul:" else name
    subtitle_ends = clock + seconds
end

-- The game ------------------------------------------------------------------

local function player_ped(): string?
    local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if ok and vise.native.handle_valid(ped) then
        return ped
    end
    return nil
end

local function is_dead(ped: string): boolean
    local ok, dead = pcall(vise.native.call, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    return ok and dead == true
end

local function in_mission(): boolean
    local gameui = (vise :: any).gameui
    if gameui == nil or type(gameui.mission_flag) ~= "function" then
        return false
    end
    local ok, flag = pcall(gameui.mission_flag)
    return ok and flag ~= false
end

local function wanted_level(ped: string): number
    local ok, level = pcall(vise.native.call, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
    return if ok and type(level) == "number" then level else 0
end

local last_sight = ""

-- 1 is unknown, 2 and 3 known, as the game's own scripts read it.
local function police_know_you(ped: string): boolean
    local _, open = pcall(vise.native.call, "LAW::IS_LAW_INCIDENT_ACTIVE", "h,i32,b->b", ped, 0, false)
    for _, part in { "IDENTITY", "APPEARANCE", "VEHICLE" } do
        local ok, state = pcall(vise.native.call, "LAW::_GET_RECOGNITION_STATE_FOR_PED_" .. part,
            "h,i32,b,b,b,b->i32", ped, 0, open == true, false, true, true)
        if ok and type(state) == "number" and state > 1 then
            return true
        end
    end
    return false
end

-- Whether the police see you right now. Blinking stars mean they lost track of you and only search:
-- then Raul can work. (_IS_SUSPECT_VISIBLE stays false in the middle of a chase, and
-- _GET_IS_PED_SPOTTED_BY_LAW stays true while they search, so neither is used.)
local function read_police(ped: string)
    stars = wanted_level(ped)
    seen = false
    known = police_know_you(ped)
    if stars <= 0 then
        last_sight = ""
        return
    end
    local ok, lost = pcall(vise.native.call, "LAW::_HAS_LAW_LOST_TRACK_OF_PED", "h->b", ped)
    if ok then
        seen = lost ~= true
    elseif not sight_error_logged then
        sight_error_logged = true
        log("sight check failed: " .. tostring(lost))
    end
    local sight = string.format("%d stars, lost track %s", stars, if ok then tostring(lost) else "?")
    if sight ~= last_sight then
        last_sight = sight
        log("police: " .. sight)
    end
end

local function run(what: string, ...: any)
    local ok, why = pcall(vise.native.call, ...)
    log(what .. (if ok then ": called" else ": FAILED " .. tostring(why)))
end

-- The vehicle you sit in, or the one you drove last.
local function player_vehicle(ped: string): string?
    local ok, vehicle = pcall(vise.native.call, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if not ok or not vise.native.handle_valid(vehicle) then
        ok, vehicle = pcall(vise.native.call, "PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
    end
    return if ok and vise.native.handle_valid(vehicle) then vehicle else nil
end

-- Ends the chase the way the game's own scripts do: the records, the stars, then the open incident.
-- What the police know of your looks hangs on your crimes, and the game books those on you and on your
-- vehicle. Left on either, the next officer who sees you gives the stars back, and as long as an
-- incident is open the game writes your looks right back down. So it is always all of it, in this order.
local function clear_police(ped: string)
    run("records", "LAW::_CLEAR_PED_LAW_RECORDS_FOR_FACTION", "h,i32,i32,b->", ped, POLICE, 0, true)
    run("wanted level", "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", ped)
    local ok, incident = pcall(vise.native.call, "LAW::_GET_WANTED_INCIDENT_FOR_PED", "h,i32,b->i32", ped, 0, false)
    if ok and incident >= 0 then
        -- One that a mission holds is the mission's business.
        local _, owner = pcall(vise.native.call, "LAW::_GET_WANTED_LAW_INCIDENT_OWNER_THREAD", "i32,b->i32", incident, false)
        if type(owner) ~= "number" or owner <= 0 then
            run("incident", "MISC::DELETE_INCIDENT", "i32->", incident)
        end
    end
    run("crimes", "LAW::_ABSOLVE_PED_CRIMES", "h,i32,h->", ped, 0, ped)
    local vehicle = player_vehicle(ped)
    if vehicle ~= nil then
        run("crimes with the vehicle", "LAW::_ABSOLVE_PED_CRIMES", "h,i32,h->", vehicle, 0, ped)
    end
    run("witnesses", "LAW::_ABSOLVE_PED_FROM_WITNESSES", "h,i32,b->", ped, POLICE, false)
end

local function stop_ignore()
    if ignore_ends == nil then
        return
    end
    ignore_ends = nil
    if ignore_ped ~= nil and vise.native.handle_valid(ignore_ped) then
        run("police look again", "PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", ignore_ped, false)
    end
    run("stars allowed again", "PLAYER::SET_MAX_WANTED_LEVEL", "i32->", ignore_old_max or 6)
    ignore_old_max = nil
    ignore_ped = nil
end

local function start_ignore(ped: string)
    stop_ignore()
    run("police look away", "PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", ped, true)
    local ok_max, old_max = pcall(vise.native.call, "PLAYER::GET_MAX_WANTED_LEVEL", "->i32")
    ignore_old_max = if ok_max and type(old_max) == "number" and old_max > 0 then old_max else 6
    run("no stars allowed", "PLAYER::SET_MAX_WANTED_LEVEL", "i32->", 0)
    next_ignore_refresh = clock + 1.0
    ignore_ped = ped
    ignore_ends = clock + CONFIG.ignore_seconds
end

-- Jobs ----------------------------------------------------------------------

local function recent_jobs(): number
    for i = #job_times, 1, -1 do
        if clock - job_times[i] > CONFIG.often_window then
            table.remove(job_times, i)
        end
    end
    return #job_times
end

local function annoyed(): boolean
    return recent_jobs() >= CONFIG.often_calls
end

local function start_job(kind: Job)
    local wait = if kind == "ammo" then CONFIG.ammo_wait
        else math.clamp(stars * CONFIG.wait_per_star, CONFIG.wait_min, CONFIG.wait_max)
    job = kind
    job_ends = clock + wait
    job_told_seen = false
    table.insert(job_times, clock)
    log(string.format("working on '%s' for %.0f s, %d stars", kind, wait, stars))
end

local function update_job(ped: string)
    if ignore_ends ~= nil and (clock >= (ignore_ends :: number) or ignore_ped ~= ped) then
        stop_ignore()
        say(T("look_again"), 4.0, "")
    end
    -- The game may switch it back by itself (a new crime, a cutscene), so set it again every second.
    if ignore_ends ~= nil and clock >= next_ignore_refresh then
        next_ignore_refresh = clock + 1.0
        local ok, why = pcall(vise.native.call, "PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", ped, true)
        if not ok and not ignore_refresh_failed then
            ignore_refresh_failed = true
            log("police look away again: FAILED " .. tostring(why))
        end
        local level = wanted_level(ped)
        pcall(vise.native.call, "PLAYER::SET_MAX_WANTED_LEVEL", "i32->", 0)
        if level > 0 then
            log(string.format("stars while the police look away: %d, %.0f s left", level, (ignore_ends :: number) - clock))
            pcall(vise.native.call, "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", ped)
        end
    end
    -- No search and no reports while they look away (the game's own scripts call this every frame).
    if ignore_ends ~= nil then
        pcall(vise.native.call, "LAW::_DISABLE_INCIDENTS_THIS_FRAME", "->")
    end
    local kind = job
    if kind == nil or clock < job_ends then
        return
    end
    read_police(ped)
    if seen and kind ~= "ignore" and kind ~= "ammo" then
        -- Raul finishes once nobody is looking; check again in a second.
        job_ends = clock + 1.0
        if not job_told_seen then
            job_told_seen = true
            say(T("seen"), 5.0)
        end
        return
    end
    job = nil
    log(string.format("job '%s' done, stars before: %d, known: %s", kind, stars, tostring(known)))
    if kind == "ammo" then
        drop_crate(ped, job_paid)
        job_paid = 0
        return
    end
    if (kind == "stars" or kind == "features") and stars <= 0 and not known then
        refund("the search was already over")
        say(T("already_over"), 5.0, "")
        return
    end
    job_paid = 0
    if kind ~= "ignore" then
        clear_police(ped)
    end
    if kind == "ignore" or kind == "both" then
        start_ignore(ped)
    end
    log("stars after: " .. tostring(wanted_level(ped)))
    say(T("done"), 5.0)
end

-- Calls ---------------------------------------------------------------------

-- Money -----------------------------------------------------------------------

-- Raul is paid from the Buck Me bank account (PATHSET_PLAYER_CURRENCY_BANK, as in lib/vise_helpers.luau).
-- The cash in the pocket is PATHSET_PLAYER_CURRENCY = 0x96F2DE61 and is not touched.
local ACCOUNT = 0x545AA73A
local cash: number? = nil -- the account balance, read when the menu opens and after paying
local balance_logged = false

-- VISE::_ADD_CASH returns the new balance; adding 0 only reads it (tested on the cash 20-12-2026).
local function add_cash(delta: number): number?
    local ok, balance = pcall(vise.native.call, "VISE::_ADD_CASH", "u32,i64->i64", ACCOUNT, delta)
    if ok and type(balance) == "number" then
        return balance
    end
    log(string.format("cash %+d failed: %s", delta, tostring(balance)))
    return nil
end

local function read_cash()
    cash = add_cash(0)
end

local function money(amount: number): string
    local digits = tostring(math.floor(amount))
    local sep = T("thousands")
    local grouped = (string.gsub(string.reverse(digits), "(%d%d%d)", "%1" .. sep))
    grouped = string.reverse(grouped)
    if string.sub(grouped, 1, 1) == sep then
        grouped = string.sub(grouped, 2)
    end
    return "$" .. grouped
end

local function price_of(kind: Job): number
    if kind == "stars" then
        return stars * CONFIG.price_per_star
    elseif kind == "features" then
        return CONFIG.price_features
    elseif kind == "both" then
        return stars * CONFIG.price_per_star + CONFIG.price_ignore
    end
    if kind == "ammo" then
        return CONFIG.price_ammo
    end
    return CONFIG.price_ignore
end

local function affordable(kind: Job): boolean
    return cash ~= nil and (cash :: number) >= price_of(kind)
end

refund = function(why: string)
    if job_paid > 0 then
        log(string.format("refund %d: %s", job_paid, why))
        add_cash(job_paid)
        job_paid = 0
    end
end

-- Ammo crate ------------------------------------------------------------------

-- The ammo types of every weapon the player has held, kept between loads. Ammo is kept per
-- type, so filling a type fills every weapon that shoots it.
local AMMO_KEY = "raul_ammo_types"
local AMMO_REASON = 1320276250 -- the reason the game's own scripts pass to SET_PED_AMMO_BY_TYPE
local known_ammo: { [number]: boolean } = {}
do
    local saved = vise.storage.get(AMMO_KEY)
    if type(saved) == "string" then
        for id in string.gmatch(saved, "%d+") do
            known_ammo[tonumber(id) :: number] = true
        end
    end
end

local function call(name: string, sig: string, ...: any): (boolean, ...any)
    return pcall(vise.native.call, name, sig, ...)
end

local function ammo_type_in_hand(ped: string): number?
    local ok_w, weapon = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped)
    if not ok_w or type(weapon) ~= "number" or weapon == 0 then
        return nil
    end
    local ok_t, kind = call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON", "h,u32->u32", ped, weapon)
    if not ok_t or type(kind) ~= "number" or kind == 0 then
        return nil
    end
    return kind
end

-- Twice a second: notes the ammo type of the weapon in hand.
local function remember_ammo(ped: string)
    local kind = ammo_type_in_hand(ped)
    if kind == nil or known_ammo[kind] then
        return
    end
    known_ammo[kind] = true
    local list = {}
    for id in known_ammo do
        table.insert(list, tostring(id))
    end
    vise.storage.set(AMMO_KEY, table.concat(list, ","))
    log(string.format("new ammo type %d (%d known)", kind, #list))
end

-- Fills every known ammo type up to what the player can carry.
local function refill_ammo(ped: string)
    local hand = ammo_type_in_hand(ped)
    if hand ~= nil then
        known_ammo[hand] = true
    end
    -- The max cannot be read (GET_MAX_AMMO_BY_TYPE answers false), but SET_PED_AMMO_BY_TYPE stops at
    -- the max by itself: 9999 fills up (82 -> 100 tested 20-12-2026).
    for kind in known_ammo do
        local _, before = call("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", ped, kind)
        call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", ped, kind, 9999, AMMO_REASON)
        local _, after = call("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", ped, kind)
        log(string.format("ammo type %d: %s -> %s", kind, tostring(before), tostring(after)))
    end
end

local function remove_crate()
    if crate_prompt ~= nil then
        pcall(function() crate_prompt:remove() end)
        crate_prompt = nil
    end
    crate_opened = false
    if crate_blip ~= nil then
        pcall(GameUI.remove_blip, crate_blip :: number)
        crate_blip = nil
    end
    local h = crate
    if h ~= nil then
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
        call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
        local _, still = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
        if still == true then
            call("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
        end
    end
    crate, crate_stage, crate_near, crate_paid = nil, nil, false, 0
end

-- Sends the spawn: the crate appears 25 m up, 6-9 m in front of the player, and falls.
local refund_crate: (why: string) -> ()

drop_crate = function(ped: string, paid: number)
    local ok_p, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    local ok_f, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
    if not (ok_p and ok_f) then
        fx, fy = 0, 1
    end
    local ahead, side = 6 + math.random() * 3, (math.random() - 0.5) * 6
    crate_spot = { x + fx * ahead - fy * side, y + fy * ahead + fx * side, z + 25 }
    crate_player_z = z
    local ok_c, queued = call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", vise.mm3_64(CONFIG.crate_model),
        crate_spot[1], crate_spot[2], crate_spot[3], false)
    log(string.format("crate asked for at %.1f %.1f %.1f: %s %s", crate_spot[1], crate_spot[2], crate_spot[3],
        tostring(ok_c), tostring(queued)))
    crate_paid = paid
    if not ok_c or queued ~= 1 then
        refund_crate("spawn refused")
        return
    end
    crate_stage, crate_asked_at, next_crate_check = "asked", clock, clock
end

refund_crate = function(why: string)
    if crate_paid > 0 then
        log(string.format("crate refund %d: %s", crate_paid, why))
        add_cash(crate_paid)
    end
    remove_crate()
    say(T("crate_failed"), 5.0, "")
end

local function open_crate()
    local ped = player_ped()
    if crate_opened or crate == nil or ped == nil then
        return
    end
    crate_opened = true
    if crate_prompt ~= nil then
        pcall(function() crate_prompt:remove() end)
        crate_prompt = nil
    end
    refill_ammo(ped :: string)
    say(T("crate_taken"), 4.0, "")
    next_crate_check = clock + 1.5
end

local function update_crate(ped: string)
    if crate_stage == nil then
        return
    end
    if crate_stage == "asked" then
        if clock < next_crate_check then
            return
        end
        next_crate_check = clock + 0.25
        local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
            crate_spot[1], crate_spot[2], crate_spot[3], 3.0, vise.mm3_64(CONFIG.crate_model), 0, false)
        if ok and type(h) == "string" and vise.native.handle_valid(h) then
            -- This wooden crate stays in the air with the game's physics: Raul lets it fall himself.
            crate, crate_stage, crate_paid = h, "falling", 0
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
            call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", crate_spot[1], crate_spot[2], crate_player_z)
            local out_z, out_n = buffer.create(4), buffer.create(16)
            local ok_g, hit = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b",
                crate_spot[1], crate_spot[2], crate_spot[3] - 2, out_z, out_n)
            crate_ground = if ok_g and hit == true then buffer.readf32(out_z, 0) else crate_player_z - 1
            crate_z, crate_vz = crate_spot[3], 0
            log(string.format("crate falls to %.1f (ground found: %s)", crate_ground, tostring(ok_g and hit)))
            next_crate_check = clock
            crate_blip_tried = false
            log(string.format("crate came after %.1f s", clock - crate_asked_at))
            say(T("crate_down"), 5.0, "")
            local ok_pr, handle, why = pcall(GameUI.prompt_on, h, T("crate_take"), { 0, 0, 0.9 }, function()
                open_crate()
            end)
            crate_prompt = if ok_pr then handle else nil
            log("crate prompt: " .. (if crate_prompt ~= nil then "game prompt" else "own prompt (" .. tostring(if ok_pr then why else handle) .. ")"))
        elseif clock - crate_asked_at > 10 then
            refund_crate("no crate within 10 s")
        end
        return
    end
    if crate_stage == "falling" then
        local h = crate :: string
        local dt = math.max(clock - next_crate_check, 0)
        next_crate_check = clock
        crate_vz = math.min(crate_vz + 9.81 * dt, 14)
        crate_z -= crate_vz * dt
        if crate_z <= crate_ground then
            crate_z, crate_stage = crate_ground, "down"
            log(string.format("crate landed at %.1f", crate_ground))
        end
        call("ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b->", h, crate_spot[1], crate_spot[2], crate_z, false, false, false, false)
        return
    end
    -- down
    local h = crate :: string
    local _, exists = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    if exists ~= true then
        log("crate gone (the game removed it)")
        remove_crate()
        return
    end
    local _, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    local _, cx, cy, cz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    local _, riding = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
    local d = math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2 + (pz - cz) ^ 2)
    -- Map marker once the crate lies still (on the falling object the game made none).
    if not crate_blip_tried then
        local _, speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
        if type(speed) == "number" and speed < 0.3 then
            crate_blip_tried = true
            local where = { cx, cy, cz }
            local ok_b, id, why = pcall(GameUI.blip, { coords = where, color = vise.joaat("COLOR_YELLOW"), text = T("crate_blip") })
            if not (ok_b and type(id) == "number") then
                log("crate blip with name failed: " .. tostring(if ok_b then why else id))
                ok_b, id, why = pcall(GameUI.blip, { coords = where, color = vise.joaat("COLOR_YELLOW") })
            end
            crate_blip = if ok_b and type(id) == "number" then id else nil
            log(string.format("crate landed at %.1f %.1f %.1f, blip %s %s", cx, cy, cz, tostring(id), tostring(why)))
        end
    end
    if crate_opened then
        crate_near = false
        if clock >= next_crate_check then
            remove_crate()
        end
        return
    end
    crate_near = crate_prompt == nil and d < 2.5 and riding ~= true and mode ~= "menu"
    if crate_near and vise.input.just_pressed(CONFIG.ammo_key) then
        open_crate()
    end
    if crate_opened then
        next_crate_check = clock + 1.5
    end
end

local function row_enabled(row: Row): boolean
    if row.job == nil then
        return true
    elseif not affordable(row.job :: Job) then
        return false
    elseif row.job == "ignore" then
        return ignore_ends == nil
    elseif row.job == "ammo" then
        return crate_stage == nil
    elseif row.job == "features" then
        -- While the search is on, the game writes your looks right back down.
        return stars <= 0 and known
    end
    return stars > 0 and not seen
end

-- Why a row that you can pay for is off.
local function row_refused(kind: Job)
    if kind == "features" then
        say(T(if stars > 0 then "chase_first" else "not_known"), 4.0, "")
    elseif kind == "stars" or kind == "both" then
        if seen then
            say(T("seen"), 4.0)
        else
            say(T("not_wanted"), 4.0, "")
        end
    end
end

local function next_talk()
    talk_index += 1
    local step = talk[talk_index]
    if step == nil then
        mode = "idle"
        local done = after_talk
        after_talk = nil
        if done ~= nil then
            done()
        end
        return
    end
    mode = "talk"
    mode_ends = clock + step.seconds
    say(step.line, step.seconds)
end

local function start_talk(lines: { { line: string, seconds: number } }, done: (() -> ())?)
    talk = lines
    talk_index = 0
    after_talk = done
    next_talk()
end

local function open_menu(greeting: string)
    if stars >= CONFIG.refuse_stars then
        log("refused, " .. stars .. " stars")
        start_talk({ { line = T("refuse"), seconds = 3.5 } }, nil)
        return
    elseif job ~= nil then
        log("still working on '" .. job .. "'")
        start_talk({ { line = T("hangup"), seconds = 2.5 } }, nil)
        return
    elseif annoyed() then
        log("too often")
        start_talk({ { line = T("too_often"), seconds = 3.5 } }, nil)
        return
    end
    read_cash()
    mode = "menu"
    selected = 1
    for i, row in ROWS do
        if row_enabled(row) then
            selected = i
            break
        end
    end
    say(greeting, 4.0)
    log(string.format("menu open, %d stars, seen: %s, Buck Me: %s", stars, tostring(seen), tostring(cash)))
end

local phone_call = false -- the call came from the phone's own call screen

local function call_raul()
    if mode ~= "idle" then
        return
    end
    read_language()
    mode = "outgoing"
    phone_call = false
    mode_ends = clock + 2.0
    mode_since = clock
    log("you call Raul")
end

local function raul_calls(why: string)
    read_language()
    mode = "incoming"
    mode_ends = clock + CONFIG.ring_seconds
    mode_since = clock
    next_ring = clock
    called_this_time = true
    next_raul_call = clock + CONFIG.call_cooldown
    log("Raul calls: " .. why)
end

local function hang_up(why: string)
    mode = "idle"
    log("hung up: " .. why)
end

local function pick()
    local row = ROWS[selected]
    if row.job == nil then
        hang_up("menu")
    elseif not row_enabled(row) then
        if not affordable(row.job :: Job) then
            say(string.format(T("no_money"), money(price_of(row.job :: Job))), 4.0, "")
        else
            row_refused(row.job :: Job)
        end
    else
        local kind = row.job :: Job
        local price = price_of(kind)
        local before = add_cash(0)
        if before == nil or before < price then
            say(string.format(T("no_money"), money(price)), 4.0, "")
            return
        end
        local after = if price > 0 then add_cash(-price) else before
        if after == nil or after > before - price then
            log("payment failed, job not taken")
            say(T("pay_failed"), 4.0, "")
            return
        end
        cash = after
        job_paid = price
        log(string.format("paid %d for '%s', cash %d -> %d", price, kind, before, after :: number))
        start_talk({
            { line = T("accept"), seconds = 2.0 },
            { line = T("hangup"), seconds = 2.5 },
        }, function()
            start_job(kind)
        end)
    end
end

local function pressed(key: string, pad: string?): boolean
    if vise.input.just_pressed(key) then
        return true
    end
    if pad == nil then
        return false
    end
    local ok, down = pcall(vise.input.pad_just_pressed, pad)
    return ok and down == true
end

local function update_call()
    if mode == "idle" then
        if pressed(CONFIG.call_key) then
            call_raul()
        end
    elseif mode == "incoming" then
        if pressed(CONFIG.call_key, "DPAD_UP") then
            open_menu(T("raul_calls"))
        elseif pressed("BACKSPACE") then
            hang_up("declined")
        elseif clock >= mode_ends then
            hang_up("not answered")
        elseif clock >= next_ring then
            next_ring = clock + 2.6
            GameUI.sound(CONFIG.ring_sound)
        end
    elseif mode == "outgoing" then
        if clock >= mode_ends then
            open_menu(T("pickup"))
        end
    elseif mode == "talk" then
        if clock >= mode_ends then
            next_talk()
        end
    elseif mode == "menu" then
        if pressed("UP", "DPAD_UP") then
            selected = if selected > 1 then selected - 1 else #ROWS
        elseif pressed("DOWN", "DPAD_DOWN") then
            selected = if selected < #ROWS then selected + 1 else 1
        elseif pressed("ENTER", "A") then
            pick()
        elseif pressed("BACKSPACE", "B") then
            hang_up("menu")
        end
    end
end

-- A call from the phone's contacts. VISE does not say which contact was picked,
-- so any call the game's call screen starts counts as a call to Raul.
local was_on_call = false
local call_state_error_logged = false

local last_call_state = ""

local function update_phone_call()
    local phone = (vise :: any).gameui and (vise :: any).gameui.phone
    if type(phone) ~= "table" or type(phone.call_state) ~= "function" then
        return
    end
    local ok, state = pcall(phone.call_state)
    if not ok or type(state) ~= "table" then
        if not call_state_error_logged then
            call_state_error_logged = true
            log("call state not readable: " .. tostring(state))
        end
        return
    end
    -- Every change of the call state goes to the log, to tell calls you get from calls you make.
    local seen_state = string.format("%s on_call %s id %s screen %s applied %s", tostring(state.state),
        tostring(state.is_on_call), tostring(state.active_id), tostring(state.screen_registered), tostring(state.applied))
    if seen_state ~= last_call_state then
        last_call_state = seen_state
        log("phone: " .. seen_state)
    end
    local on_call = state.is_on_call == true and (state.active_id == 0 or state.active_id == nil)
    if on_call and not was_on_call and CONFIG.contact_calls then
        log("phone call started on the call screen, mode " .. mode)
        if mode == "idle" then
            call_raul()
            phone_call = true
        elseif mode == "incoming" then
            open_menu(T("raul_calls"))
        end
    end
    was_on_call = on_call
end

-- When Raul rings by himself: once each time you get stars.
local function update_raul_calls()
    if stars <= 0 then
        wanted_since = nil
        unseen_since = nil
        called_this_time = false
        return
    end
    if wanted_since == nil then
        wanted_since = clock
    end
    if seen then
        unseen_since = nil
    elseif unseen_since == nil then
        unseen_since = clock
    end
    if not CONFIG.raul_calls or called_this_time or mode ~= "idle" or clock < next_raul_call
        or stars >= CONFIG.refuse_stars or ignore_ends ~= nil or job ~= nil or annoyed() or in_mission() then
        return
    end
    if unseen_since ~= nil and clock - (unseen_since :: number) >= CONFIG.call_after_unseen then
        raul_calls("out of sight")
    elseif clock - (wanted_since :: number) >= CONFIG.call_after_wanted then
        raul_calls("wanted for a while")
    end
end

-- The menu keys' game actions off while a call needs them (lists from status-hud).
local KEY_BLOCK: { [number]: { number } } = {
    [0x8] = { 0xf1142fe4, 0x156f7119, 0x308588e6, 0x5b48f938, 0xb28245d7, 0xe7d49e21, 0xed3bb0ff }, -- Backspace
    [0x26] = { 0x4cf871d0, 0x59e9dc49, 0x360f061b, 0x3076e97c, 0x733901f3, 0x760a9c6f, 0xf3b879f1, 0x0dc15add, 0x6319db71, 0x125a70e5, 0x911cb09e, 0x5641487b, 0x9352939d, 0xcb73efb9, 0xb341e812, 0xabe6ca70, 0x7232bab3, 0x0a51c67e, 0x9ca97399, 0x8cffe0a1, 0x16c4fd80, 0xfd8d64a7, 0x54a852aa }, -- Up
    [0x28] = { 0x0f39b3d4, 0x548b5c3f, 0xcf8a4eca, 0x7dbcd016, 0x293bf09c, 0x84543902, 0xb1da5574, 0x05ca7c52, 0xf8480eed, 0x4403f97f, 0x29502fe5, 0x57260f88, 0x6e1f639b, 0xd1887b3f, 0x428d5f39, 0x585e942d, 0x084dff95, 0x658c5d4e, 0x63898d36, 0x78114ab3, 0x377fa74f, 0xd155cccb }, -- Down
    [0xD] = { 0xc7b5340a, 0x43dbf61f, 0x5734a944, 0xcdc4e4e9, 0x8dddc16e, 0x79767699, 0x085e9ac1 }, -- Enter
}
local PAD_BLOCK: { number } = {}
for _, name in { "PHONE_RESPOND", "SCRIPT_PAD_UP", "HUD_QUICK_SELECT_TOGGLE_FLASHLIGHT",
    "HUD_QUICK_SELECT_AUDIO_UP", "GAME_MENU_UP_ALT", "SCRIPT_PAD_DOWN", "HUD_QUICK_SELECT_AUDIO_DOWN",
    "GAME_MENU_DOWN_ALT" } do
    table.insert(PAD_BLOCK, vise.joaat("INPUT_" .. name))
end
local key_recent: { [number]: number } = {}

local function block(list: { number })
    for _, control in list do
        pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, false)
    end
end

local function block_keys()
    local active = mode == "menu"
    for key, list in KEY_BLOCK do
        local ok, down = pcall(vise.input.is_key_down, key)
        if active and ok and down == true then
            key_recent[key] = clock + 0.4
        end
        -- A little longer, for actions the game starts when the key is let go.
        if clock < (key_recent[key] or -1) then
            block(list)
        end
    end
    if active or mode == "incoming" then
        block(PAD_BLOCK)
    end
end

-- Phone entries -------------------------------------------------------------

local function note_add(what: string, id: any, why: any): number?
    if type(id) == "number" then
        log(what .. " added")
        return id
    end
    if add_errors[what] ~= tostring(why) then
        add_errors[what] = tostring(why)
        log(what .. " not added yet: " .. tostring(why))
    end
    return nil
end

local function update_phone_entries()
    if clock < next_add_try or (contact_id ~= nil and app_id ~= nil) then
        return
    end
    next_add_try = clock + 5.0
    if contact_id == nil then
        -- VISE did not report a picked contact in the first test; the app and F3 are the sure ways.
        contact_id = note_add("contact",
            GameUI.phone.contact({ name = "Raul", subtitle = T("contact_subtitle"), on_call = function()
                log("contact: VISE reports a call to the Raul contact")
                call_raul()
            end }))
    end
    if app_id == nil then
        app_id = note_add("app", GameUI.phone.app({
            id = "raul_call",
            label = "Raul",
            icon_path = CONFIG.app_icon,
            on_open = call_raul,
        }))
    end
end

-- Drawing -------------------------------------------------------------------

local fonts: { [string]: number } = {}
local function font(size: number, bold: boolean): number?
    local px = math.clamp(math.round(size), 6, 128)
    local key = (if bold then "b" else "r") .. px
    if fonts[key] == nil then
        local ok, id = pcall(vise.ui.load_font, if bold then CONFIG.font_bold else CONFIG.font_regular, px)
        fonts[key] = if ok and type(id) == "number" then id else 0
    end
    return if fonts[key] > 0 then fonts[key] else nil
end

local function width(text: string, f: number?): number
    return vise.ui.measure_text(text, f) or 0
end

local function wrap(text: string, f: number?, limit: number): { string }
    local lines: { string } = {}
    local line = ""
    for word in string.gmatch(text, "%S+") do
        local longer = if line == "" then word else line .. " " .. word
        if line ~= "" and width(longer, f) > limit then
            table.insert(lines, line)
            line = word
        else
            line = longer
        end
    end
    table.insert(lines, line)
    return lines
end

-- The call notice, in the bottom right corner, in the game's own call style: a dark pill with a green
-- phone circle, the name in bold white, the status in grey, keys as small white boxes.
local image_failed = false

local function draw_image(path: string, x: number, y: number, w: number, h: number, a: number)
    if image_failed then
        return
    end
    local ok, why = pcall(vise.ui.draw_image, path, x, y, w, h, 1, 1, 1, a)
    if not ok then
        image_failed = true
        log("picture not drawn: " .. tostring(why))
    end
end

-- A key as a white box with a black letter, then its label. Returns the width used.
local function key_badge(x: number, y: number, s: number, key: string, label: string, a: number): number
    local kf, lf = font(17 * s, true), font(17 * s, false)
    local kw = math.max(width(key, kf) + 12 * s, 26 * s)
    vise.ui.draw_rect(x, y, kw, 26 * s, 1, 1, 1, a, 5 * s)
    vise.ui.draw_text(x + (kw - width(key, kf)) / 2, y + 3 * s, key, 0.05, 0.05, 0.06, a, kf)
    if label == "" then
        return kw
    end
    vise.ui.draw_text(x + kw + 8 * s + 1 * s, y + 4 * s, label, 0, 0, 0, 0.7 * a, lf)
    vise.ui.draw_text(x + kw + 8 * s, y + 3 * s, label, 0.92, 0.92, 0.94, a, lf)
    return kw + 8 * s + width(label, lf)
end

local function draw_call_box(view_w: number, view_h: number, s: number, ringing: boolean)
    local name_f, status_f = font(22 * s, true), font(19 * s, false)
    local dots = string.rep(".", 1 + math.floor(clock * 2.5) % 3)
    local status = (if ringing then T("ringing") else T("dialing")) .. dots
    local h = 64 * s
    local circle = 48 * s
    local text_x = 8 * s + circle + 16 * s
    local w = text_x + math.max(width("Raul", name_f), width(T("dialing") .. "...", status_f), 150 * s) + 44 * s

    -- Slides in from the right over a quarter second.
    local t = math.clamp((clock - mode_since) / 0.25, 0, 1)
    local a = t
    local margin = 24 * s
    local x = view_w - w - margin + (1 - t) * (1 - t) * (w + margin)
    local y = view_h - h - margin

    vise.ui.draw_rect(x, y, w, h, 0.10, 0.10, 0.12, 0.93 * a, h / 2)

    local cx, cy = x + 8 * s, y + (h - circle) / 2
    if ringing then
        local p = (clock % 1.2) / 1.2
        local grow = p * 14 * s
        vise.ui.draw_rect_outline(cx - grow / 2, cy - grow / 2, circle + grow, circle + grow,
            0.12, 0.62, 0.29, (1 - p) * 0.9 * a, (circle + grow) / 2, 2 * s)
    end
    draw_image(CONFIG.call_icon, cx, cy, circle, circle, a)

    vise.ui.draw_text(x + text_x, y + 8 * s, "Raul", 1, 1, 1, a, name_f)
    vise.ui.draw_text(x + text_x, y + 34 * s, status, 0.78, 0.78, 0.80, a, status_f)

    if ringing then
        -- Keys above the pill, right-aligned.
        local lf = font(17 * s, false)
        local total = 0.0
        for _, pair in { { CONFIG.call_key, T("answer") }, { T("back_key"), T("decline") } } do
            total += math.max(width(pair[1], font(17 * s, true)) + 12 * s, 26 * s) + 8 * s + width(pair[2], lf)
        end
        total += 20 * s
        local kx, ky = x + w - total - 6 * s, y - 36 * s
        kx += key_badge(kx, ky, s, CONFIG.call_key, T("answer"), a) + 20 * s
        key_badge(kx, ky, s, T("back_key"), T("decline"), a)
    end
end

local function draw_menu(s: number)
    local x, y, w = 36 * s, 36 * s, 430 * s
    local pad, head_h, row_h = 14 * s, 40 * s, 37 * s
    local bold, regular, small = font(21 * s, true), font(21 * s, false), font(18 * s, false)

    vise.ui.draw_rect(x, y, w, head_h, 0.0, 0.0, 0.0, 0.94, 0)
    vise.ui.draw_text(x + pad, y + 6 * s, "RAUL", 1, 1, 1, 1, bold)
    local count = selected .. " / " .. #ROWS
    vise.ui.draw_text(x + w - pad - width(count, regular), y + 6 * s, count, 1, 1, 1, 1, regular)
    y += head_h

    vise.ui.draw_rect(x, y, w, row_h * #ROWS, 0.0, 0.0, 0.0, 0.66, 0)
    for i, row in ROWS do
        local enabled = row_enabled(row)
        local shade = if enabled then 1.0 else 0.5
        if i == selected then
            vise.ui.draw_rect(x, y, w, row_h, 0.94, 0.94, 0.94, 0.96, 0)
            shade = if enabled then 0.05 else 0.5
        end
        vise.ui.draw_text(x + pad, y + 5 * s, T(row.key), shade, shade, shade, 1, regular)
        local value = if row.job ~= nil then money(price_of(row.job :: Job)) else (row.value or "")
        if row.job == "stars" and stars <= 0 then
            value = money(CONFIG.price_per_star) .. T("per_star")
        end
        if value ~= "" then
            vise.ui.draw_text(x + w - pad - width(value, regular), y + 5 * s, value,
                shade, shade, shade, 1, regular)
        end
        y += row_h
    end

    y += 5 * s
    local lines = wrap(T(ROWS[selected].key .. "_help"), small, w - 2 * pad)
    if cash ~= nil then
        table.insert(lines, T("account") .. money(cash :: number))
    end
    vise.ui.draw_rect(x, y, w, (#lines * 25 + 16) * s, 0.0, 0.0, 0.0, 0.82, 0)
    for i, line in lines do
        vise.ui.draw_text(x + pad, y + (7 + (i - 1) * 25) * s, line, 1, 1, 1, 1, small)
    end
end

-- A plain subtitle without a box: the name in orange, then the line in white.
local function draw_subtitle(view_w: number, view_h: number, s: number)
    local f = font(32 * s, false)
    local lines = wrap(subtitle, f, view_w * 0.5)
    local y = view_h * 0.88 - #lines * 40 * s
    for i, line in lines do
        local name = if i == 1 then subtitle_name else ""
        local name_w = if name ~= "" then width(name, f) + 9 * s else 0
        local x = (view_w - name_w - width(line, f)) / 2
        if name ~= "" then
            vise.ui.draw_text(x + 2 * s, y + 2 * s, name, 0, 0, 0, 0.85, f)
            vise.ui.draw_text(x, y, name, 0.96, 0.62, 0.29, 1, f)
        end
        vise.ui.draw_text(x + name_w + 2 * s, y + 2 * s, line, 0, 0, 0, 0.85, f)
        vise.ui.draw_text(x + name_w, y, line, 1, 1, 1, 1, f)
        y += 40 * s
    end
end

-- While Raul works or the police look away: a small timer on the right edge, in the middle of the screen.
local function draw_timer(view_w: number, view_h: number, s: number, label: string, left: number)
    local time = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
    local label_f, time_f = font(17 * s, false), font(18 * s, true)
    local h, dot = 34 * s, 10 * s
    local w = 14 * s + dot + 10 * s + width(label, label_f) + 14 * s + width(time, time_f) + 16 * s
    local x, y = view_w - w - 24 * s, (view_h - h) / 2
    vise.ui.draw_rect(x, y, w, h, 0.10, 0.10, 0.12, 0.90, h / 2)
    -- Green dot, blinking in the last ten seconds.
    local on = left > 10 or (clock % 0.6) < 0.35
    if on then
        vise.ui.draw_rect(x + 14 * s, y + (h - dot) / 2, dot, dot, 0.12, 0.62, 0.29, 1, dot / 2)
    end
    local tx = x + 14 * s + dot + 10 * s
    vise.ui.draw_text(tx, y + 6 * s, label, 0.85, 0.85, 0.87, 1, label_f)
    vise.ui.draw_text(x + w - 16 * s - width(time, time_f), y + 5 * s, time, 1, 1, 1, 1, time_f)
end

-- At the crate: a dark pill in the lower middle with the key to take the ammo.
local function draw_crate_prompt(view_w: number, view_h: number, s: number)
    local label = T("crate_take")
    local lf = font(17 * s, false)
    local kf = font(17 * s, true)
    local kw = math.max(width(CONFIG.ammo_key, kf) + 12 * s, 26 * s)
    local w, h = 14 * s + kw + 8 * s + width(label, lf) + 16 * s, 40 * s
    local x, y = (view_w - w) / 2, view_h * 0.70
    vise.ui.draw_rect(x, y, w, h, 0.10, 0.10, 0.12, 0.90, h / 2)
    key_badge(x + 14 * s, y + (h - 26 * s) / 2, s, CONFIG.ammo_key, label, 1)
end

vise.ui.on_hud(function()
    if crate_near then
        local view_w, view_h = vise.ui.viewport_size()
        draw_crate_prompt(view_w, view_h, math.max(view_h / 1080, 0.5))
    end
    if job ~= nil or ignore_ends ~= nil then
        local view_w, view_h = vise.ui.viewport_size()
        local ends = if job ~= nil then job_ends else ignore_ends :: number
        local label = if job == nil then "ignore_timer" elseif job_told_seen and seen then "lose_them" else "working"
        draw_timer(view_w, view_h, math.max(view_h / 1080, 0.5), T(label), math.max(0, ends - clock))
    end
    if CONFIG.show_lines and clock < subtitle_ends then
        local view_w, view_h = vise.ui.viewport_size()
        draw_subtitle(view_w, view_h, math.max(view_h / 1080, 0.5))
    end
    if mode ~= "incoming" and mode ~= "outgoing" and mode ~= "menu" then
        return
    end
    local view_w, view_h = vise.ui.viewport_size()
    local s = math.max(view_h / 1080, 0.5)
    if mode == "incoming" then
        draw_call_box(view_w, view_h, s, true)
    elseif mode == "outgoing" and phone_call then
        return
    elseif mode == "outgoing" then
        draw_call_box(view_w, view_h, s, false)
    else
        draw_menu(s)
    end
end)

-- Tick ----------------------------------------------------------------------

vise.on_tick(function(dt: number)
    clock += math.clamp(dt, 0.0, 0.25)
    if not vise.native.available() then
        return
    end
    if not language_read then
        read_language()
    end
    update_phone_entries()
    GameUI.update()
    if not balance_logged then
        balance_logged = true
        log("Buck Me balance: " .. tostring(add_cash(0)))
    end

    local ped = player_ped()
    if ped == nil or is_dead(ped) then
        if mode ~= "idle" or job ~= nil then
            log("call and job dropped: no living player")
            if job ~= nil then
                refund("job dropped")
            end
            mode = "idle"
            after_talk = nil
            job = nil
        end
        stop_ignore()
        return
    end
    if clock >= next_read then
        next_read = clock + 0.5
        read_police(ped)
        remember_ammo(ped)
        update_raul_calls()
    end
    update_phone_call()
    update_call()
    block_keys()
    update_job(ped)
    update_crate(ped)
end)

vise.on_unload(function(reason: string)
    if crate_stage == "asked" then
        refund_crate("script unloaded before the crate came")
    end
    remove_crate()
    if job ~= nil then
        refund("script unloaded before the job was done")
    end
    if reason ~= "shutdown" then
        stop_ignore()
        GameUI.close_all()
    end
end)

log("loaded, version 0.30")
