-- Kinship RP: the K namespace, saved data and migrations, the event bus, the
-- error log, extension points, your profiles, Chronicle and Kin, and /kin.

local ADDON, ns = ...
local Loc = ns.L
local K = {}
ns.K = K
_G.KinshipRP = K

K.MEDIA = "Interface\\AddOns\\KinshipRP\\Media\\"
-- Kinship's mark: a K in the game's own typeface on a plain pale disc.
K.ICON = K.MEDIA .. "Icon"
K.MONOGRAM = K.ICON

-- Icons for Kinship's kinds of thing, all the game's own.
local GAME = "Interface\\Icons\\"
K.ART = {
  IconNote = GAME .. "INV_Misc_Note_01",                   -- notes, letters, documents
  IconKin = GAME .. "Spell_Holy_PrayerOfFortitude",        -- people and kin
  IconFire = GAME .. "Spell_Fire_Fire",                    -- gatherings, effects
  IconPlace = GAME .. "INV_Misc_Map_01",                   -- places and the map
  IconMilestone = GAME .. "INV_Misc_Ribbon_01",            -- milestones and quests
  IconDungeon = GAME .. "INV_Sword_04",                    -- dungeons and battles
  IconPalette = GAME .. "INV_Misc_Gem_Variety_01",         -- the profile stage
}
-- A Kinship icon name ("IconNote") as a texture path.
function K.Art(name) return K.ART[name] or name end

---------------------------------------------------------------------------
-- Small helpers every part of Kinship uses
---------------------------------------------------------------------------
-- Your saved settings ({} before they've loaded).
function K.Settings() return K.db and K.db.settings or {} end

-- The server's clock, the same for everyone (effects and their timers).
function K.Now() return GetServerTime and GetServerTime() or time() end

-- A player's name without their realm. fallback (default "?") stands in for
-- no name at all.
function K.Short(name, fallback)
  if not K.Safe(name) or type(name) ~= "string" or name == "" then return fallback or "?" end
  return Ambiguate and Ambiguate(name, "none") or name
end

-- Text with colour codes and other escapes taken out, trimmed.
function K.Plain(s)
  if not K.Safe(s) or s == false then return "" end
  return strtrim((tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "")))
end

-- Cut to at most max bytes, never leaving half a letter at the end.
function K.CutBytes(s, max)
  if type(s) ~= "string" then return "" end
  if #s <= max then return s end
  local i = max
  -- The byte after the cut carries on a letter: go back to where it starts
  while i > 0 and s:byte(i + 1) >= 0x80 and s:byte(i + 1) < 0xC0 do i = i - 1 end
  return s:sub(1, i)
end

-- Cut to at most max letters, as an edit box counts them. Outside English a
-- letter can take two or more bytes.
function K.Cut(s, max)
  if type(s) ~= "string" then return "" end
  if #s <= max then return s end
  local at, size = 1, #s
  for _ = 1, max do
    if at > size then return s end
    local b = s:byte(at)
    at = at + (b < 0xC0 and 1 or b < 0xE0 and 2 or b < 0xF0 and 3 or 4)
  end
  return at > size and s or s:sub(1, at - 1)
end

-- Lowercase, including accented and Cyrillic capitals (string.lower only
-- knows A to Z). The text keeps its length, so positions still line up.
local LOWER = {}
for i = 0x80, 0x9E do if i ~= 0x97 then LOWER["\195" .. string.char(i)] = "\195" .. string.char(i + 0x20) end end
for i = 0x80, 0x8F do LOWER["\208" .. string.char(i)] = "\209" .. string.char(i + 0x10) end
for i = 0x90, 0x9F do LOWER["\208" .. string.char(i)] = "\208" .. string.char(i + 0x20) end
for i = 0xA0, 0xAF do LOWER["\208" .. string.char(i)] = "\209" .. string.char(i - 0x20) end
function K.Lower(s)
  return (tostring(s or ""):lower():gsub("[\195\208][\128-\191]", LOWER))
end

-- A title before a name ("Lady" + "Mira Moonshadow"), unless the name
-- already holds it: some RP addons share the title inside the name too.
--
-- A title with "of" in it reads after the name instead: "Lion Brightblade,
-- Son of the Forest", not "Son of the Forest Lion Brightblade".
function K.TitleAfter(title)
  return (" " .. K.Plain(title or ""):lower() .. " "):find(" of ", 1, true) ~= nil
end

function K.Titled(title, name)
  title, name = strtrim(title or ""), name or ""
  if title == "" then return name end
  local t, n = K.Plain(title):lower(), K.Plain(name):lower()
  if t ~= "" and (" " .. n .. " "):find(" " .. t .. "[ ,]") then return name end
  if K.TitleAfter(title) then return name .. ", " .. title end
  return title .. " " .. name
end

-- An epithet without the name or title copied into it. Some profiles repeat
-- them there ("Lion Brightblade Son of the Forest"), which only says them twice.
-- text is the epithet as the caller shows it; it comes back untouched unless
-- something had to come out.
function K.Epithet(p, text)
  text = text or ""
  if not p or text == "" then return text end
  local plain = K.Plain(text)
  local low = plain:lower()
  local cut = false
  for _, part in ipairs({ K.Plain(p.rpName or ""), K.Plain(p.prefix or "") }) do
    if #part > 2 then
      local i, j = low:find(part:lower(), 1, true)
      if i then
        plain = plain:sub(1, i - 1) .. " " .. plain:sub(j + 1)
        low = plain:lower()
        cut = true
      end
    end
  end
  if not cut then return text end
  -- Tidy what's left: spaces, and commas or dashes left hanging at either end
  plain = plain:gsub("%s+", " ")
  plain = plain:gsub("^[%s,;:%-]+", ""):gsub("[%s,;:%-]+$", "")
  return plain
end

---------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------
local DEFAULTS = {
  version    = 1,
  profiles   = {},          -- [charGUID] = { name, active, list = { [profileName] = profile } }
  chronicle  = {},          -- [charGUID] = { entries = {}, zones = {}, instances = {} }
  kin        = {},          -- [charGUID] = { [nameKey] = kinEntry }
  houses     = {},          -- [houseKey] = { crest, motto, desc }
  groups     = {},          -- [groupKey] = { crest, motto, desc, members }   (Groups.lua)
  gatherings = {},          -- gatherings (yours and your guild's)
  gatherTomb = {},          -- [id] = time a gathering was removed (stops it coming back)
  registry   = {},          -- [nameKey] = { name, profile, t } other players' shared profiles
  notes      = {},          -- [nameKey] = your private note about another player
  migration  = {},          -- moving over from other RP addons: { dismissed, imported }
  rivals     = {},          -- [charGUID] = { [nameKey] = rival }   (Warfront)
  letters    = {},          -- [charGUID] = { list = { letter, ... } }
  statusButton = { shown = true, pos = nil },
  settings   = {
    chatNames = true, chatEmotes = true, chatOOC = true, chatNPC = true,
    warToasts = true, warChronicle = true, warSightings = true, warTooltip = true,
    parleyNarrate = false,
    lettersFrom = "anyone",   -- anyone | known (Kin, guild, house)
    -- Extended features: the master switch ("on") and one switch per module
    ext = { on = true, inventory = true, documents = true, auras = true, campaigns = true,
            dialogues = true, scripting = true, interop = true },
  },
}

local function CopyDefaults(src, dst)
  for k, v in pairs(src) do
    if dst[k] == nil then
      dst[k] = type(v) == "table" and CopyDefaults(v, {}) or v
    elseif type(v) == "table" and type(dst[k]) == "table" then
      CopyDefaults(v, dst[k])
    end
  end
  return dst
end

---------------------------------------------------------------------------
-- Saved-data schema. K.db.schema says which layout the saved data is in.
-- When an update changes that layout, raise K.SCHEMA and add a step to
-- MIGRATIONS: MIGRATIONS[n] = function(db) upgrades schema n - 1 to n.
-- Steps run in order at load, on the raw saved data, before the defaults are
-- filled in. Write each step so running it twice does no harm, and never
-- delete a step: someone may update from a much older version.
--   Schema 0: no schema field (0.3.x and earlier)
--   Schema 1: 1.0.0, the first public release
---------------------------------------------------------------------------
K.SCHEMA = 1
local MIGRATIONS = {
  [1] = function() end,   -- 1.0.0 keeps 0.3.x's layout; it only adds the schema field
}

-- Returns true when the data is at K.SCHEMA. A failed step stops the run and
-- leaves db.schema at the last step that worked, so it's tried again next
-- load. Data from a newer Kinship is left exactly as it is.
local function Migrate(db, fresh)
  if fresh then db.schema = K.SCHEMA; return true end
  local from = tonumber(db.schema) or 0
  if from > K.SCHEMA then
    K.newerSchema = from
    return false
  end
  for n = from + 1, K.SCHEMA do
    local step = MIGRATIONS[n]
    if step then
      local ok, err = pcall(step, db)
      if not ok then
        K.migrationFailed = n
        K:CaughtError("migration " .. n, err)
        return false
      end
    end
    db.schema = n
  end
  return true
end
K.Migrate = Migrate   -- also used to bring a restored backup up to date

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local issecret = _G.issecretvalue or function() return false end
-- Check for a secret value before anything else touches it (even ~= nil).
function K.Safe(v) return not issecret(v) and v ~= nil end

-- Yes or no, where a hidden answer counts as no: even "if v then" is an error
-- on a secret value. In combat and world PvP the game can hide nearly
-- anything about another player, so ask about units through these.
function K.Yes(v) return not issecret(v) and v and true or false end

function K.IsPlayer(unit)
  if not K.Safe(unit) or type(unit) ~= "string" then return false end
  return K.Yes(UnitExists(unit)) and K.Yes(UnitIsPlayer(unit))
end

-- A unit's full name, or nil when there's none or it's hidden.
function K.UnitFullName(unit)
  if not K.Safe(unit) or not K.Yes(UnitExists(unit)) then return nil end
  local name = GetUnitName(unit, true)
  return K.Safe(name) and type(name) == "string" and name ~= "" and name or nil
end

function K.IsMyUnit(unit)
  if not K.Safe(unit) then return false end
  local me = UnitIsUnit(unit, "player")
  if K.Safe(me) then return me and true or false end
  return K:IsMe(K.UnitFullName(unit))
end

-- Another player's full name from their unit; nil for you, for anything that
-- isn't a player, and when the game won't say.
function K.OtherPlayer(unit)
  if not K.IsPlayer(unit) or K.IsMyUnit(unit) then return nil end
  return K.UnitFullName(unit)
end

function K:Print(msg)
  print("|T" .. self.ICON .. ":14:14|t |cff2e8580Kinship|r: " .. tostring(msg))
end

-- Tiny event bus so panels refresh when data changes.
K.listeners = {}
function K:On(event, fn)
  self.listeners[event] = self.listeners[event] or {}
  table.insert(self.listeners[event], fn)
end
function K:Fire(event, ...)
  for _, fn in ipairs(self.listeners[event] or {}) do
    local ok, err = pcall(fn, ...)
    if not ok then self:CaughtError(event, err) end
  end
end

-- Errors Kinship caught instead of letting them break something: kept for
-- /kin bug (the last 25, repeats counted rather than listed, saved across a
-- /reload).
-- where: a short label such as "nameplates" or an event name.
K.errors = {}
local MAX_ERRORS = 25
function K:CaughtError(where, err)
  if issecret(err) or issecret(where) then return end
  where, err = tostring(where or "?"), tostring(err)
  for _, e in ipairs(self.errors) do
    if e.where == where and e.msg == err then
      e.n, e.t = (e.n or 1) + 1, time()
      return
    end
  end
  table.insert(self.errors, { where = where, msg = err:sub(1, 600), t = time(), n = 1, v = self.VERSION })
  while #self.errors > MAX_ERRORS do table.remove(self.errors, 1) end
end

-- When the game blocks something Kinship asked for ("Interface action failed
-- because of an AddOn"), note which call it was, for /kin bug.
do
  local blocked = CreateFrame("Frame")
  for _, e in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do pcall(blocked.RegisterEvent, blocked, e) end
  blocked:SetScript("OnEvent", function(_, event, addon, fn)
    if addon == ADDON then K:CaughtError(event == "ADDON_ACTION_FORBIDDEN" and "forbidden" or "blocked", tostring(fn)) end
  end)
end

-- pcall that notes a failure with K:CaughtError instead of hiding it:
-- K.Try(where, fn, ...) returns what pcall(fn, ...) would. Code that runs
-- every frame can fail over and over, so the same error is noted at most
-- once every 10 seconds.
local lastNoted, notedCount = {}, 0
local function Noted(where, ok, ...)
  if not ok then
    local err = ...
    local id = tostring(where) .. "\001" .. (issecret(err) and "" or tostring(err))
    local now = GetTime()
    if not lastNoted[id] or now - lastNoted[id] > 10 then
      if not lastNoted[id] then notedCount = notedCount + 1 end
      if notedCount > 200 then wipe(lastNoted); notedCount = 1 end
      lastNoted[id] = now
      K:CaughtError(where, err)
    end
  end
  return ok, ...
end
function K.Try(where, fn, ...) return Noted(where, pcall(fn, ...)) end

-- Lua errors raised from Kinship's own files are noted too, then passed on
-- to whatever error handler was there before (the game's, or BugSack's).
local function WatchErrors()
  if not geterrorhandler or not seterrorhandler then return end
  local prev = geterrorhandler()
  seterrorhandler(function(msg, ...)
    if type(msg) == "string" and not issecret(msg)
        and msg:find("AddOns[/\\]KinshipRP[/\\]") then
      pcall(K.CaughtError, K, "lua", msg)
    end
    if prev then return prev(msg, ...) end
  end)
end

function K:CharKey() return UnitGUID("player") end

---------------------------------------------------------------------------
-- Extension points. Features plug in here instead of editing shared files.
---------------------------------------------------------------------------
-- Extra tooltip lines for players: fn(tooltip, unit, name, profile, isMe).
-- profile is their shared profile (or yours), possibly nil.
K.tooltipProviders = {}
function K:AddTooltipLines(fn) table.insert(self.tooltipProviders, fn) end

-- Buttons on the target bar (shown when you target a player):
-- { id, icon, label, order, onClick = fn(unit, name), shown = fn(unit, name) -> bool }
K.targetButtons = {}
function K:RegisterTargetButton(def)
  table.insert(self.targetButtons, def)
  table.sort(self.targetButtons, function(a, b) return (a.order or 50) < (b.order or 50) end)
  self:Fire("TARGET_BUTTONS")
end

-- Sections on the Settings page: { id, title, order, build = fn(card) }.
-- card:Toggle(label, desc, key | { get, set }), card:Note(text), card:Button(label, onClick), card:Space(px).
K.settingsSections = {}
function K:RegisterSettings(def)
  table.insert(self.settingsSections, def)
  table.sort(self.settingsSections, function(a, b) return (a.order or 50) < (b.order or 50) end)
end

-- Extra profile fields over MSP:
-- { publish = fn(my, profile) -- set msp.my fields from your profile
--   read = fn(fields, out)    -- copy received fields into the stored profile table
--   full = { "XX", ... }      -- fields to fetch when someone's full profile is opened
--   tooltip = { "XX", ... } } -- fields that should travel with the tooltip data
K.profileFields = {}
function K:AddProfileField(def) table.insert(self.profileFields, def) end

-- Extended features: a master switch and one switch per module, under
-- Settings > Extended features. K:ExtOn(module) is false when either is off;
-- K:ExtOn() asks about the master switch alone. Switching off takes effect at
-- once. Switching on something that was off at login waits for a /reload, so
-- a module never runs half set up (its events and timers start at login).
K.EXT_MODULES = { "inventory", "documents", "auras", "campaigns", "dialogues", "scripting", "interop" }
local extBoot = {}
local function ExtSettings() return K.db and type(K.db.settings.ext) == "table" and K.db.settings.ext or nil end

function K:ExtOn(module)
  local s = ExtSettings()
  if not s or s.on == false or not extBoot.on then return false end
  if module == nil then return true end
  return s[module] ~= false and extBoot[module] == true
end

-- The saved switch, whatever the session is running with.
function K:ExtWanted(module)
  local s = ExtSettings()
  if not s then return false end
  if module == nil then return s.on ~= false end
  return s[module] ~= false
end

function K:SetExt(module, on)
  local s = ExtSettings()
  if not s then return end
  s[module or "on"] = on and true or false
  self:Fire("EXTENDED")
end

-- True when a switch was turned on after login and needs a /reload.
function K:ExtNeedsReload()
  local s = ExtSettings()
  if not s then return false end
  if s.on ~= false and not extBoot.on then return true end
  for _, m in ipairs(self.EXT_MODULES) do
    if s[m] ~= false and not extBoot[m] and (s.on ~= false) then return true end
  end
  return false
end

local function SnapshotExt()
  if type(K.db.settings.ext) ~= "table" then K.db.settings.ext = {} end   -- missing switches count as on
  local s = ExtSettings()
  extBoot.on = s.on ~= false
  for _, m in ipairs(K.EXT_MODULES) do extBoot[m] = s[m] ~= false end
end

-- Players whose profiles, letters and messages you've chosen not to see.
-- Replaced by the Safety module; everything checks it.
function K:IsIgnored(_name) return false end

-- Forever characters have a first and last name. How the client reports them
-- to addons still needs checking in the beta, so we split on the first space
-- and let players correct their house name by hand.
function K.SplitName(full)
  if not full then return nil, nil end
  local first, last = full:match("^(%S+)%s+(.+)$")
  return first or full, last
end

function K:PlayerName() return UnitName("player") or "?" end

-- Total RP 3 running too? Then Kinship works alongside it (Compat.lua):
-- Total RP 3 keeps profiles, tooltips, nameplates and chat names. Settled at
-- login for the whole session, since what's hooked then stays hooked.
function K:TRP3Loaded()
  local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or rawget(_G, "IsAddOnLoaded")
  if not loaded then return false end
  local ok, v = pcall(loaded, "totalRP3")
  return ok and v and true or false
end

function K:Compat()
  if self.compat ~= nil then return self.compat end
  local v = self:TRP3Loaded()
  if IsLoggedIn and IsLoggedIn() then self.compat = v end
  return v
end

-- Start a whisper to someone in the chat box, on whichever chat API the client has.
function K:Whisper(name)
  if type(name) ~= "string" or name == "" then return end
  local util = type(ChatFrameUtil) == "table" and ChatFrameUtil or nil
  local tell = (util and util.SendTell) or rawget(_G, "ChatFrame_SendTell")
  if type(tell) == "function" and pcall(tell, name) then return end
  local open = (util and util.OpenChat) or rawget(_G, "ChatFrame_OpenChat")
  if type(open) == "function" then pcall(open, "/w " .. name .. " ") end
end

function K:CurrentPlace()
  local id = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local info = id and C_Map.GetMapInfo(id)
  local name = info and info.name
  if not name or name == "" then name = GetZoneText() end
  return name ~= "" and name or "somewhere unknown", id
end

function K.FormatDate(t) return date("%d %b %Y", t or time()) end

---------------------------------------------------------------------------
-- Profiles
---------------------------------------------------------------------------
K.STATUS = {
  ic   = { label = Loc["In Character"],     short = Loc["IC"],   color = { 0.35, 0.85, 0.45 } },
  ooc  = { label = Loc["Out of Character"], short = Loc["OOC"],  color = { 0.60, 0.65, 0.72 } },
  lfrp = { label = Loc["Looking for RP"],   short = Loc["LFRP"], color = { 0.95, 0.78, 0.30 } },
}
K.STATUS_ORDER = { "ic", "lfrp", "ooc" }

-- Warfront: how you approach fights, and what your character can go through.
K.STANCES = {
  open = { label = Loc["Open war"], short = Loc["Open war"], icon = "Interface\\Icons\\Ability_DualWield",
           color = { 0.90, 0.36, 0.30 },
           desc = Loc["Any fight, any time. If our banners differ, attacking on sight is fair game."] },
  duel = { label = Loc["Honour first"], short = Loc["Honour"], icon = "Interface\\Icons\\Ability_Warrior_BattleShout",
           color = { 0.95, 0.76, 0.36 },
           desc = Loc["Fights are welcome, but challenge or emote first. No ambushes, no corpse camping."] },
  none = { label = Loc["Non-combatant"], short = Loc["Non-combatant"], icon = "Interface\\Icons\\Spell_Holy_SealOfProtection",
           color = { 0.55, 0.74, 0.86 },
           desc = Loc["Prefers to stay out of PvP stories. Will yield or flee rather than fight."] },
}
K.STANCE_ORDER = { "open", "duel", "none" }

-- Consent uses the standard MSP fields, so other RP addons understand it.
-- Values (as every MSP addon sends them): "1" yes, "2" no, "3" ask first.
K.CONSENT = {
  { key = "RI", label = Loc["Injury"],          desc = Loc["Wounds, scars and lasting harm"] },
  { key = "RD", label = Loc["Death"],           desc = Loc["Your character dying in a story"] },
  { key = "RO", label = Loc["Capture"],         desc = Loc["Being captured, bound or controlled"] },
  { key = "RM", label = Loc["Crime & theft"],   desc = Loc["Robbery, threats and other crimes"] },
  { key = "RR", label = Loc["Romance"],         desc = Loc["Romantic storylines"] },
}
K.CONSENT_VALUES = {
  { key = "1", label = Loc["Yes"], color = { 0.40, 0.80, 0.48 } },
  { key = "3", label = Loc["Ask"], color = { 0.95, 0.76, 0.36 } },
  { key = "2", label = Loc["No"],  color = { 0.90, 0.36, 0.30 } },
}

local function NewProfile()
  local _, surname = K.SplitName(K:CharacterName())   -- the whole name: the surname is the default house
  return {
    rpName = "", prefix = "", nickname = "",   -- full roleplay name, short title ("Lord"), nickname
    epithet = "", glance = "", pronouns = "", age = "", height = "", home = "",
    race = "", class = "", eyes = "", birthplace = "",   -- race/class: only if different from the game's
    house = surname or "", motto = "", currently = "", ooc = "",
    appearance = "", personality = "", history = "",
    status = "ooc", stance = "duel", consent = {},
  }
end
K.BlankProfile = NewProfile

-- The name to show for your character: roleplay name if set, else the game's.
function K:DisplayName(p)
  p = p or self:Profile()
  local n = strtrim(p.rpName or "")
  if n == "" then n = self:CharacterName() end   -- the game's whole name, surname and all
  local prefix = strtrim(p.prefix or "")
  return K.Titled(prefix, n)
end

-- The name a profile goes by out in the world, plain text: its roleplay
-- name with its title, or, when it leaves the roleplay name empty (plenty of
-- people play under their character's own, and Forever's have two parts),
-- the character's name with the title before it ("Operative Brennan Black").
-- char is that character's name (yours if nil). Second value: true when it's
-- the character's own name, so there's no need to show it again beside it.
-- Nil when there's nothing beyond the game's own name to show.
function K:ShownName(p, char)
  if not p then return nil end
  local Clean = self.UI and self.UI.Clean or tostring
  local prefix = K.Plain(Clean(p.prefix or ""))
  local rp = K.Plain(Clean(p.rpName or ""))
  if rp ~= "" then return K.Titled(prefix, rp), false end
  if prefix == "" then return nil end
  char = char or self:CharacterName()
  if type(char) ~= "string" or char == "" then return nil end
  return K.Titled(prefix, char), true
end

-- Out in the world (tooltips, nameplates, unit frames, chat) a roleplay name
-- is in the colour its player chose for it, or in the colour the game would
-- give the name when they didn't, and has the character's own name beside it
-- in grey (the name whispers, invites, /who and the friends list go by)
-- unless you turn that off.
K.CHAR_NAME_COLOR = { 0.62, 0.62, 0.62 }
K.CHAR_NAME_HEX = "9d9d9d"

-- A character's name as the game shows it (no realm; with the surname Forever
-- characters have). Yours when name is nil.
function K:CharacterName(name)
  name = name or self:MyName()
  if type(name) ~= "string" or name == "" then return self:PlayerName() end
  return Ambiguate and Ambiguate(name, "none") or name
end

-- Whether the character's name goes after a roleplay name ("Aldric Vane
-- (Leeroy Jenkins)") or the roleplay name stands alone. Settings > Names.
function K.CharNameBeside()
  local s = K.db and K.db.settings
  return not (s and s.charNameBeside == false)
end

-- " (Leeroy Jenkins)" in grey to go after a roleplay name, or "" when that's
-- switched off, there's no character name, or the roleplay name already holds
-- it ("Gorwan Ironwill, Son of Smith" for Gorwan Ironwill).
function K.CharNameTail(rp, char)
  rp, char = rp or "", char or ""
  if char == "" or not K.CharNameBeside() or rp:lower():find(char:lower(), 1, true) then return "" end
  return " |cff" .. K.CHAR_NAME_HEX .. "(" .. char .. ")|r"
end

-- "Aldric Vane (Leeroy Jenkins)": the roleplay name in colour hex (left as
-- the surrounding text when nil) and the character's name after it in grey.
-- Just the character name when there's no roleplay name.
function K.BothNames(rp, char, hex)
  rp, char = rp or "", char or ""
  if rp == "" then return char end
  local out = hex and ("|cff" .. hex .. rp .. "|r") or rp
  return out .. K.CharNameTail(rp, char)
end

-- The colour a profile's name is shown in: the one its player chose (in
-- Kinship or another roleplay addon), lifted towards white if it's too dark
-- to read on a tooltip or over the world. Nil when they chose none or you
-- switched players' colours off: the name then keeps the colour the game
-- gives it there (class colour in chat, the tooltip's or plate's own colour).
function K.NameColorOf(p)
  local r, g, b
  local s = K.db and K.db.settings
  if K.Persona and p and not (s and s.ownNameColors == false) then r, g, b = K.Persona.NameColor(p) end
  if not r then return nil end
  local lum = 0.299 * r + 0.587 * g + 0.114 * b
  if lum < 0.5 then
    local t = (0.5 - lum) / (1 - lum)
    r, g, b = r + (1 - r) * t, g + (1 - g) * t, b + (1 - b) * t
  end
  return r, g, b
end

function K.NameHexOf(p)
  local r, g, b = K.NameColorOf(p)
  if not r then return nil end
  return ("%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

function K:SetStance(stance)
  if not self.STANCES[stance] then return end
  self:Profile().stance = stance
  self:Fire("PROFILE")
end

function K:SetConsent(field, value)
  local p = self:Profile()
  p.consent = p.consent or {}
  p.consent[field] = value
  self:Fire("PROFILE")
end

function K:MyProfiles()
  local key = self:CharKey()
  local p = self.db.profiles[key]
  if not p then
    p = { active = "Main", list = { Main = NewProfile() } }
    self.db.profiles[key] = p
  end
  p.name = self:PlayerName()
  -- The whole name: on Forever the plain one is the first name only ("Vax" of Vax Orus)
  p.full = self:MyName()
  return p
end

function K:Profile()
  local p = self:MyProfiles()
  if not p.list[p.active] then p.active = next(p.list) or "Main"; p.list[p.active] = p.list[p.active] or NewProfile() end
  return p.list[p.active]
end

function K:SetField(field, value)
  self:Profile()[field] = value
  self:Fire("PROFILE")
end

function K:SetStatus(status)
  if not self.STATUS[status] then return end
  self:Profile().status = status
  self:Fire("PROFILE")
end

function K:CycleStatus()
  local cur = self:Profile().status
  for i, s in ipairs(self.STATUS_ORDER) do
    if s == cur then return self:SetStatus(self.STATUS_ORDER[i % #self.STATUS_ORDER + 1]) end
  end
  self:SetStatus("ic")
end

function K:ProfileNames()
  local out = {}
  for name in pairs(self:MyProfiles().list) do out[#out + 1] = name end
  table.sort(out)
  return out
end

function K:SwitchProfile(name)
  local p = self:MyProfiles()
  if p.list[name] then p.active = name; self:Fire("PROFILE") end
end

function K:NewProfile(name, copyCurrent)
  local p = self:MyProfiles()
  name = strtrim(name or "")
  if name == "" or p.list[name] then return false end
  if copyCurrent then
    -- Deep copy: consent, glances and traits are tables of their own.
    p.list[name] = CopyTable(self:Profile())
    -- A copy is your own: a later import must never mistake it for the original.
    p.list[name].source, p.list[name].sourceSig = nil, nil
  else
    p.list[name] = NewProfile()
  end
  p.active = name
  self:Fire("PROFILE")
  return true
end

function K:DeleteProfile(name)
  local p = self:MyProfiles()
  local count = 0
  for _ in pairs(p.list) do count = count + 1 end
  if count <= 1 or not p.list[name] then return false end
  p.list[name] = nil
  if p.active == name then p.active = next(p.list) end
  self:Fire("PROFILE")
  return true
end

-- The house a character belongs to (their surname unless they changed it).
function K:HouseName() return strtrim(self:Profile().house or "") end
function K:HouseKey(name) name = name or self:HouseName(); return name ~= "" and name:lower() or nil end

function K:House()
  local key = self:HouseKey()
  if not key then return nil end
  self.db.houses[key] = self.db.houses[key] or { crest = "Interface\\Icons\\INV_Shield_05", motto = "", desc = "" }
  return self.db.houses[key]
end

---------------------------------------------------------------------------
-- Chronicle
---------------------------------------------------------------------------
K.ENTRY = {
  place     = { label = "Places",     icon = K.Art("IconPlace") },
  milestone = { label = "Milestones", icon = K.Art("IconMilestone") },
  dungeon   = { label = "Dungeons",   icon = K.Art("IconDungeon") },
  kin       = { label = Loc["Kin"],        icon = K.Art("IconKin") },
  note      = { label = Loc["Notes"],      icon = K.Art("IconNote") },
  battle    = { label = "Battles",    icon = K.Art("IconDungeon") },
  letter    = { label = Loc["Letters"],    icon = K.Art("IconNote") },
}

function K:Chronicle()
  local key = self:CharKey()
  local c = self.db.chronicle[key]
  if not c then
    c = { entries = {}, zones = {}, instances = {} }
    self.db.chronicle[key] = c
  end
  return c
end

function K:AddEntry(kind, title, text, place)
  local c = self:Chronicle()
  local entry = {
    kind = kind, title = title, text = text or "",
    place = place or (self:CurrentPlace()), level = UnitLevel("player"), t = time(),
  }
  table.insert(c.entries, entry)
  self:Fire("CHRONICLE", entry)
  return entry
end

function K:RemoveEntry(entry)
  local c = self:Chronicle()
  for i, e in ipairs(c.entries) do
    if e == entry then table.remove(c.entries, i); self:Fire("CHRONICLE"); return true end
  end
end

---------------------------------------------------------------------------
-- Kin (companions)
---------------------------------------------------------------------------
K.RELATIONS = {
  { key = "",          label = Loc["Companion"] },
  { key = "friend",    label = Loc["Friend"] },
  { key = "family",    label = Loc["Family"] },
  { key = "mentor",    label = Loc["Mentor"] },
  { key = "rival",     label = Loc["Rival"] },
}
function K.RelationLabel(key)
  for _, r in ipairs(K.RELATIONS) do if r.key == (key or "") then return r.label end end
  return Loc["Companion"]
end

function K:KinList()
  local key = self:CharKey()
  self.db.kin[key] = self.db.kin[key] or {}
  return self.db.kin[key]
end

function K:KinFor(name)
  if not self.Safe(name) or not name then return nil end
  return self:KinList()[name:lower()]
end

-- Remember someone you've adventured with. how: "group" | "manual"
function K:MeetUnit(unit, how)
  local name = K.OtherPlayer(unit)
  if not name then return end
  local _, class = UnitClass(unit)
  return self:MeetName(name, self.Safe(class) and class or nil, how)
end

---------------------------------------------------------------------------
-- The Chronicle notes the bonds you make, not everyone you group with (the
-- Kin page keeps who you met, where and when).
---------------------------------------------------------------------------
local BOND_WORDS = {
  friend = Loc["Became friends with %s"], family = Loc["Welcomed %s as family"], love = Loc["Grew close to %s"],
  ally = Loc["Made an ally of %s"], mentor = Loc["Began a mentor's bond with %s"], business = Loc["Struck a deal with %s"],
  unfriendly = Loc["Fell out with %s"], rival = Loc["Made a rival of %s"], enemy = Loc["Made an enemy of %s"],
}
local BOND_REDO = 600   -- a change of mind within this long rewrites the entry

function K:NoteBond(name, relKey)
  if not (self.db and name and relKey) or relKey == "neutral" then return end
  local def = self.RelationDef and self:RelationDef(relKey)
  local fmt = BOND_WORDS[relKey]
  local title = fmt and fmt:format(name) or (def and (def.label .. ": " .. name))
  if not title then return end
  local c, key, now = self:Chronicle(), name:lower(), time()
  for i = #c.entries, math.max(1, #c.entries - 20), -1 do
    local e = c.entries[i]
    if e.bondWith == key and now - (e.t or 0) < BOND_REDO and e.title == e.autoTitle then
      e.title, e.autoTitle = title, title
      self:Fire("CHRONICLE", e)
      return e
    end
  end
  local e = self:AddEntry("kin", title)
  e.bondWith, e.autoTitle = key, title
  return e
end

-- Chronicles from before kept a "Travelled with" entry for everyone you
-- grouped with. Those go, once per character, except any you've written in.
local function ClearTravelled()
  local c = K:Chronicle()
  if c.clearedTravel then return end
  c.clearedTravel, c.foldedTravel = true, nil
  local keep, n = {}, 0
  for _, e in ipairs(c.entries) do
    local auto = e.kind == "kin" and type(e.title) == "string" and e.title:find("^Travelled with ")
      and ((e.text or "") == "" or e.text == e.autoText)
    if auto then n = n + 1 else keep[#keep + 1] = e end
  end
  if n > 0 then
    c.entries = keep
    K:Fire("CHRONICLE")
  end
end

-- Older Chronicles also said "Set foot in" beside "Entered" for every dungeon:
-- the "Set foot in" goes, once per character, unless you've written in it.
local function ClearDungeonDoubles()
  local c = K:Chronicle()
  if c.tidiedDungeons then return end
  c.tidiedDungeons = true
  local entered = {}
  for _, e in ipairs(c.entries) do
    if e.kind == "dungeon" and e.place then entered[e.place] = e.t or 0 end
  end
  local keep, n = {}, 0
  for _, e in ipairs(c.entries) do
    local t = e.kind == "place" and (e.text or "") == "" and e.place and entered[e.place]
    if t and math.abs((e.t or 0) - t) < 600 and e.title == "Set foot in " .. e.place then
      n = n + 1
    else
      keep[#keep + 1] = e
    end
  end
  if n > 0 then
    c.entries = keep
    K:Fire("CHRONICLE")
  end
end

K:On("LOGIN", function()
  K.Try("chronicle", ClearTravelled)
  K.Try("chronicle", ClearDungeonDoubles)
end)

function K:MeetName(name, class, how)
  local list, key = self:KinList(), name:lower()
  local e = list[key]
  if not e then
    local place = self:CurrentPlace()
    e = { name = name, rel = "", how = how or "group",
          met = { place = place, level = UnitLevel("player"), t = time() } }
    list[key] = e
    self:Fire("KIN")
  end
  e.seen = time()
  if class then e.class = class end
  return e
end

-- Who joins Kin from your groups: "rp" (people with a roleplay profile, the
-- default), "all", or "off". People already in your Kin are kept up to date
-- whatever this is.
function K:KinFromGroups()
  local v = self.db and self.db.settings.kinFromGroups
  return (v == "all" or v == "off") and v or "rp"
end

-- Kin who are only there because you grouped once: no bond, not added by
-- you, no roleplay profile, nothing of yours written about them.
function K:IsPassingKin(e)
  if type(e) ~= "table" or e.how ~= "group" or (e.rel or "") ~= "" then return false end
  if self.RelationKey and self:RelationKey(e.name) then return false end
  local key = self.NameKey(e.name)
  local reg = key and self.db.registry and self.db.registry[key]
  return not (reg and reg.profile)
end

-- Take those out. Returns how many went.
function K:TidyKin()
  local list, n = self:KinList(), 0
  for key, e in pairs(list) do
    if self:IsPassingKin(e) then list[key] = nil; n = n + 1 end
  end
  if n > 0 then self:Fire("KIN") end
  return n
end

function K:AddKinByName(name)
  name = strtrim(name or "")
  if name == "" then return end
  local list, key = self:KinList(), name:lower()
  if list[key] then return list[key] end
  local place = self:CurrentPlace()
  list[key] = { name = name, rel = "", how = "manual", met = { place = place, level = UnitLevel("player"), t = time() } }
  self:Fire("KIN")
  return list[key]
end

function K:RemoveKin(key) self:KinList()[key] = nil; self:Fire("KIN") end

---------------------------------------------------------------------------
-- Automatic Chronicle entries
---------------------------------------------------------------------------
local function OnZone()
  local c = K:Chronicle()
  local place, id = K:CurrentPlace()
  local zoneKey = id or place
  local inInstance, kind = IsInInstance()
  local dungeon = inInstance and (kind == "party" or kind == "raid")
  if zoneKey and not c.zones[zoneKey] then
    c.zones[zoneKey] = time()
    -- In a dungeon or raid, "Entered" below says it (and each of its floors
    -- is a map of its own, so this would say it again and again).
    if not dungeon then K:AddEntry("place", "Set foot in " .. place, nil, place) end
  end
  if dungeon then
    local name = GetInstanceInfo()
    if K.Safe(name) and name and not c.instances[name] then
      c.instances[name] = time()
      K:AddEntry("dungeon", Loc["Entered "] .. name, nil, name)
    end
  end
end

local function OnLevel(level)
  if K.Safe(level) and type(level) == "number" and (level % 5 == 0 or level == 60) then
    K:AddEntry("milestone", (Loc["Reached level %d"]):format(level))
  end
end

-- Who counts as travelling with you: your party, or in a raid only your own
-- group of five. Battlegrounds and arenas fill up with strangers, so they
-- never add anyone.
-- Grouped with, but their profile hadn't arrived yet: [nameKey] = { name, class }
local waiting = {}

local function Grouped(unit)
  local name = K.OtherPlayer(unit)
  if not name then return end
  local mode = K:KinFromGroups()
  if mode == "all" or K:KinList()[name:lower()] then return K:MeetUnit(unit, "group") end
  if mode == "off" then return end
  local key = K.NameKey(name)
  if not key then return end
  local reg = K.db.registry and K.db.registry[key]
  if reg and reg.profile then return K:MeetUnit(unit, "group") end
  local _, class = UnitClass(unit)
  waiting[key] = { name = name, class = K.Safe(class) and class or nil }
end

-- Their profile came in: they join, if you're still together.
K:On("REGISTRY", function(key, entry)
  local w = key and waiting[key]
  if not w then return end
  waiting[key] = nil
  if K:KinFromGroups() ~= "rp" or not (entry and entry.profile) then return end
  if K.Yes(UnitInParty(w.name)) or K.Yes(UnitInRaid(w.name)) then K:MeetName(w.name, w.class, "group") end
end)

local function OnGroup()
  local inInstance, kind = IsInInstance()
  if inInstance and (kind == "pvp" or kind == "arena") then return end
  if IsInRaid() then
    local n, mine = GetNumGroupMembers(), nil
    for i = 1, n do
      local me = UnitIsUnit("raid" .. i, "player")
      if K.Safe(me) and me then mine = select(3, GetRaidRosterInfo(i)) break end
    end
    if not mine then return end
    for i = 1, n do
      local sub = select(3, GetRaidRosterInfo(i))
      if sub == mine then K.Try("group", Grouped, "raid" .. i) end
    end
  else
    for i = 1, GetNumSubgroupMembers() do K.Try("group", Grouped, "party" .. i) end
  end
end

-- The roster changes in bursts; look once it settles.
local groupPending
local function ScheduleGroup()
  if groupPending then return end
  groupPending = true
  C_Timer.After(2, function() groupPending = nil; K.Try("group", OnGroup) end)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" then
    if ... ~= ADDON then return end
    -- Nothing saved yet: a new install (or the data didn't load).
    local fresh = type(KinshipRPDB) ~= "table" or next(KinshipRPDB) == nil
    if type(KinshipRPDB) ~= "table" then KinshipRPDB = {} end
    local current = Migrate(KinshipRPDB, fresh)
    K.db = CopyDefaults(DEFAULTS, KinshipRPDB)
    -- Keep caught errors across a /reload (anything caught before now first).
    if type(K.db.errorLog) ~= "table" then K.db.errorLog = {} end
    for _, e in ipairs(K.errors) do table.insert(K.db.errorLog, e) end
    while #K.db.errorLog > MAX_ERRORS do table.remove(K.db.errorLog, 1) end
    K.errors = K.db.errorLog
    WatchErrors()
    SnapshotExt()
    if not current then
      C_Timer.After(8, function()
        if K.newerSchema then
          K:Print("|cffe6a04cYour saved data comes from a newer version of Kinship.|r Update Kinship before you change "
            .. "anything, or some of it may not show.")
        else
          K:Print("|cffe6a04cKinship couldn't finish updating your saved data.|r It will try again "
            .. "next time you log in. Type /kin bug to report it.")
        end
      end)
    end
  elseif event == "PLAYER_LOGIN" then
    K:MyProfiles()
    for _, e in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "GROUP_ROSTER_UPDATE" }) do
      ev:RegisterEvent(e)
    end
    K:Fire("LOGIN")
  elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
    C_Timer.After(1, function() K.Try("zone", OnZone) end)
  elseif event == "PLAYER_LEVEL_UP" then
    OnLevel(...)
  elseif event == "GROUP_ROSTER_UPDATE" then
    ScheduleGroup()
  end
end)

---------------------------------------------------------------------------
-- Slash commands and addon compartment
---------------------------------------------------------------------------
function KinshipRP_OnCompartmentClick() K.Journal:Toggle() end

SLASH_KINSHIPRP1, SLASH_KINSHIPRP2 = "/kinship", "/kin"
SlashCmdList.KINSHIPRP = function(input)
  local cmd, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if cmd == "" then
    K.Journal:Toggle()
  elseif cmd == "community" then
    K.Journal:Open("house")
  elseif cmd == "overview" or cmd == "profile" or cmd == "chronicle" or cmd == "kin" or cmd == "house" or cmd == "gatherings"
      or cmd == "directory" or cmd == "warfront" or cmd == "letters" or cmd == "settings"
      or cmd == "persona" or cmd == "companions" or cmd == "quests" or cmd == "inventory" then
    K.Journal:Open(cmd)
  elseif (cmd == "effects" or cmd == "auras") and K.Auras then
    if K:ExtOn("auras") then K.Auras:OpenJournal() else K:Print(Loc["Effects are switched off (Settings > Extended features)."]) end
  elseif (cmd == "look" or cmd == "listen" or cmd == "talk" or cmd == "interact") and K.ExtCampaign then
    K.ExtCampaign:Act(cmd == "interact" and "ACTION" or cmd:upper())
  elseif cmd == "satchel" and K.Satchel then
    K.Satchel:Toggle()
  elseif (cmd == "outfit" or cmd == "wear") and K.Worn then
    if not K:ExtOn("inventory") then
      K:Print(Loc["Items are switched off (Settings > Extended features)."])
    elseif rest == "" then
      K.Journal:Open("inventory")
      local c = K.Journal.content[K.Journal:Index("inventory")]
      if c and c.frames then
        c.tab = 5
        K.Journal:RefreshCurrent()
        local tab = c.frames[5]
        if tab and tab.ShowView then tab:ShowView("outfits") end
      end
    else
      local o = K.Worn:FindOutfit(rest)
      if o then K.Worn:ChangeInto(o) else K:Print((Loc["You have no outfit called \"%s\"."]):format(K.UI.Escape(rest))) end
    end
  elseif cmd == "bags" or cmd == "items" then
    K.Journal:Open("inventory")
  elseif (cmd == "roll" or cmd == "dice") and K.Dice then
    if rest ~= "" then K.Dice:Roll(rest) else K.Dice:Toggle() end
  elseif (cmd == "scan" or cmd == "map") and K.MapScan then
    -- The scan lives on the world map, so open it first.
    if WorldMapFrame and not WorldMapFrame:IsShown() and ToggleWorldMap then ToggleWorldMap() end
    C_Timer.After(0.3, function() K.MapScan:Scan() end)
  elseif (cmd == "share" or cmd == "export" or cmd == "import") and K.ProfileShare then
    K.ProfileShare:Open(cmd == "import" and "import" or nil)
  elseif cmd == "ignore" and K.Safety then
    local who = rest ~= "" and rest or nil
    who = who or K.OtherPlayer("target")
    if who then K.Safety:ConfirmIgnore(who) else K:Print(Loc["Ignore whom? Target them, or type /kin ignore Name."]) end
  elseif cmd == "bar" then
    K.db.settings.targetBar = K.db.settings.targetBar == false
    if K.TargetBar then K.TargetBar:Update() end
    K:Print(Loc["Target bar "] .. (K.db.settings.targetBar and "on" or "off"))
  elseif cmd == "parley" then
    K.Parley:Toggle()
  elseif cmd == "letter" or cmd == "write" then
    local to = rest ~= "" and rest or nil
    to = to or K.OtherPlayer("target")
    K.Letters:Compose(to)
  elseif cmd == "bug" and K.BugReport then
    K.BugReport:Open()
  elseif cmd == "backup" and K.Backup then
    K.Backup:Open(rest:lower() == "restore" and "restore" or nil)
  elseif (cmd == "kofi" or cmd == "support") and K.Support then
    K.Support:Show()
  elseif cmd == "plates" and K.Plates then
    K.Plates:Preview()
  elseif cmd == "view" then
    K:ViewUnitProfile("target")
  elseif cmd == "status" and K:Compat() then
    K:Print(Loc["Your status is set in Total RP 3 while it runs."])
  elseif cmd == "status" then
    local s = rest:lower()
    if s == "lf" then s = "lfrp" end
    if K.STATUS[s] then K:SetStatus(s) else K:CycleStatus() end
    K:Print(Loc["Status: "] .. K.STATUS[K:Profile().status].label)
  elseif cmd == "button" then
    K.db.statusButton.shown = not K.db.statusButton.shown
    K.StatusButton:Update()
  else
    for _, line in ipairs({
      Loc["/kin - open your Kinship journal"],
      Loc["/kin kofi - a link to support Kinship on Ko-fi"],
      Loc["/kin satchel - open your roleplay satchel"],
      Loc["/kin outfit [name] - change into a saved outfit (or open your outfits)"],
      Loc["/kin profile | persona | companions | directory | kin | house | letters - open a page"],
      Loc["/kin chronicle | quests | gatherings | warfront | inventory | settings - open a page"],
      Loc["/kin effects - wounds, boons and states on your character"],
      Loc["/kin roll [2d6+3] - roll dice (or open the dice tray)"],
      Loc["/kin scan - find roleplayers nearby on the map"],
      Loc["/kin plates - preview nameplates with your settings, and what their marks mean"],
      Loc["/kin share | import - share a profile as text, or bring one in"],
      Loc["/kin ignore [name] - hide someone everywhere in Kinship"],
      Loc["/kin bar - show or hide the target bar"],
      Loc["/kin parley - open the Parley wheel (bind a key for hold-and-release)"],
      Loc["/kin letter [name] - write a letter to someone (or your target)"],
      Loc["/kin view - view your target's profile (or your own)"],
      Loc["/kin status [ic|lf|ooc] - set or cycle your status"],
      Loc["/kin button - show or hide the status button"],
      Loc["/kin backup [restore] - back up all of Kinship's saved data as text, or restore it"],
      Loc["/kin bug - details to copy into a bug report"],
    }) do K:Print(line) end
  end
end

