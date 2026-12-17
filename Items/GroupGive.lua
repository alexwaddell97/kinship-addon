-- Kinship RP: giving to your whole party or raid.
-- First the group is asked who has Kinship (groupAsk, answered by whisper
-- with groupHere). A few seconds later everyone who answered gets an offer,
-- all in one group message (Trade.lua's OfferGroup), and each person accepts
-- or declines it as they would any offer. When every offer has ended, you
-- get a summary: who took it, who turned it down or had no room, who didn't
-- answer, who has no Kinship (or an older version) and who is offline.
-- Items come from your bags ("bag"), or for your own designs are made
-- fresh for each person ("mint", from the Workshop), so your bags don't change.
--   groupAsk   giver -> party/raid  { id }
--   groupHere  member -> giver      { id, open }   (open: they accept item offers)

local _, ns = ...
local Loc = ns.L
local K = ns.K
local UI = K.UI
local Safe = K.Safe
local I = K.Items
local G = {}
K.GroupGive = G
K.Net:Gate({ "groupAsk", "groupHere" }, "inventory")

local ASK_WAIT = 4          -- seconds to wait for "I have Kinship" answers
local GIVE_UP = 90          -- the summary comes by then, whatever is still open
local MAX_PEOPLE = 40

local Short = I.Short

---------------------------------------------------------------------------
-- Your group
---------------------------------------------------------------------------
-- Everyone else in your party or raid: { { name, key, online }, ... }
function G.Roster()
  local out = {}
  if not IsInGroup() then return out end
  local raid = IsInRaid()
  local n = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
  for i = 1, math.min(n or 0, MAX_PEOPLE) do
    local unit = (raid and "raid" or "party") .. i
    if UnitExists(unit) and not UnitIsUnit(unit, "player") then
      local name = GetUnitName(unit, true)
      local key = Safe(name) and type(name) == "string" and name ~= "" and K.NameKey(name)
      if key then
        local ok, on = pcall(UnitIsConnected, unit)
        out[#out + 1] = { name = name, key = key, online = not (ok and Safe(on) and not on) }
      end
    end
  end
  return out
end

-- "Your raid (12 others)", for the give window.
function G:Who()
  local n = #G.Roster()
  local label = IsInRaid() and Loc["Your raid"] or Loc["Your party"]
  return n == 1 and (label .. Loc[" (1 other)"]) or (label .. (Loc[" (%d others)"]):format(n))
end

function G:Busy() return self.run ~= nil and not self.run.finished end

---------------------------------------------------------------------------
-- Handing out
---------------------------------------------------------------------------
-- entries = { { id, n }, ... } with n for each person; src = "bag" or "mint".
-- Returns the run, or nil and a reason.
function G:Start(entries, src)
  if self:Busy() then return nil, Loc["You're still handing out to your group."] end
  if not IsInGroup() then return nil, Loc["You're not in a party or raid."] end
  if not K.Net:Ready() then return nil, Loc["Kinship can't send messages right now."] end
  if type(entries) ~= "table" or not entries[1] or not I:Get(entries[1].id) then return nil, Loc["Choose something to give."] end
  local roster = G.Roster()
  if #roster == 0 then return nil, Loc["There's nobody else in your group."] end
  local run = { id = ("%d%04d"):format(time(), math.random(0, 9999)), entries = entries, src = src or "bag",
                people = {}, byKey = {}, state = "asking", at = GetTime() }
  for _, p in ipairs(roster) do
    local person = { name = p.name, key = p.key, status = p.online and "asking" or "offline" }
    run.people[#run.people + 1] = person
    run.byKey[p.key] = person
  end
  if not K.Net:Send("groupAsk", { id = run.id }, IsInRaid() and "RAID" or "PARTY") then
    return nil, Loc["The offer couldn't be sent."]
  end
  self.run = run
  C_Timer.After(ASK_WAIT, function() G:SendOffers(run) end)
  K:Fire("GROUPGIVE", run)
  return run
end

local function Count(run, status)
  local n = 0
  for _, p in ipairs(run.people) do if p.status == status then n = n + 1 end end
  return n
end

function G:SendOffers(run)
  if run.state ~= "asking" then return end
  run.state = "offering"
  local targets = {}
  for _, p in ipairs(run.people) do
    if p.status == "here" then targets[#targets + 1] = { name = p.reply or p.name, key = p.key } end
  end
  if #targets == 0 then return self:Finish(run) end
  local offers, skipped = K.Trade:OfferGroup(targets, run.entries, { src = run.src, quiet = true, group = run.id })
  if not offers then
    run.error = skipped
    return self:Finish(run)
  end
  for _, p in ipairs(skipped) do
    local person = run.byKey[p.key]
    if person then person.status = "busy" end
  end
  for key, o in pairs(offers) do
    local person = run.byKey[key]
    if person then person.status = "offered"; person.offer = o end
  end
  if Count(run, "offered") == 0 then return self:Finish(run) end
  C_Timer.After(GIVE_UP, function() G:Finish(run) end)
  K:Fire("GROUPGIVE", run)
end

-- How an offer ended, as a status: given, declined, full, busy, closed, quiet.
local function Outcome(o)
  if o.state == "done" then return "given" end
  if o.state == "declined" then
    if o.why == "full" or o.why == "busy" or o.why == "closed" then return o.why end
    if o.why == "expired" then return "quiet" end
    return "declined"
  end
  if o.state == "expired" then return "quiet" end
end

-- An offer from this run changed: settle that person, and finish when nobody's left.
local function Update()
  local run = G.run
  if not run or run.finished or run.state ~= "offering" then return end
  for _, p in ipairs(run.people) do
    if p.status == "offered" and p.offer then
      local out = Outcome(p.offer)
      if out then p.status = out end
    end
  end
  if Count(run, "offered") == 0 then G:Finish(run) else K:Fire("GROUPGIVE", run) end
end

local function Names(run, status)
  local list = {}
  for _, p in ipairs(run.people) do
    if p.status == status then list[#list + 1] = Short(p.name) end
  end
  return list
end

-- The summary: a toast, and the details in chat.
function G:Finish(run)
  if run.finished then return end
  for _, p in ipairs(run.people) do
    if p.status == "offered" then p.status = (p.offer and Outcome(p.offer)) or "quiet"
    elseif p.status == "asking" then p.status = "none" end
  end
  run.finished = true
  local first = run.entries[1]
  local def = I:Get(first.id)
  local what = I:Label(def, first.n)
  local given, total = Count(run, "given"), #run.people
  if run.error then
    run.short = run.error
    I.Error(run.error)
  else
    run.short = (Loc["Given to %d of %d."]):format(given, total)
    K:Print((Loc["Handed out %s: %d of %d in your group took it."]):format(what, given, total))
    local lines = {
      { "declined", Loc["Turned it down: "] }, { "full", Loc["No room in their bags: "] },
      { "quiet", Loc["Didn't answer: "] }, { "busy", Loc["Still answering another offer from you: "] },
      { "closed", Loc["Not accepting items: "] }, { "none", Loc["No Kinship, or an older version: "] },
      { "offline", Loc["Offline: "] },
    }
    for _, l in ipairs(lines) do
      local list = Names(run, l[1])
      if #list > 0 then K:Print(l[2] .. table.concat(list, ", ") .. ".") end
    end
    UI.Toast({
      icon = def and I.IconTexture(def.icon) or I.DEFAULT_ICON, iconCoords = { 0.08, 0.92, 0.08, 0.92 },
      title = (Loc["Given to %d of %d"]):format(given, total),
      text = what .. "\n" .. Loc["The details are in your chat window."],
      color = given > 0 and I.Quality(def and def.quality).color or { 0.90, 0.36, 0.30 },
      duration = 8,
    })
  end
  K:Fire("GROUPGIVE", run)
end

-- A short line for the give window and the Workshop while it runs.
function G:Status(run)
  if run.finished then return run.short or "" end
  if run.state == "asking" then return Loc["Asking your group who has Kinship..."] end
  local open, all = Count(run, "offered"), 0
  for _, p in ipairs(run.people) do if p.offer then all = all + 1 end end
  return (Loc["Waiting for %d of %d to answer..."]):format(open, all)
end

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------
K.Net:On("groupAsk", function(msg, sender, channel)
  if (channel ~= "PARTY" and channel ~= "RAID") or type(msg.id) ~= "string" or #msg.id > 20 then return end
  if K:IsIgnored(sender) then return end
  K.Net:Send("groupHere", { id = msg.id, open = K.db.settings.itemOffers and true or false }, "WHISPER", sender)
end)

K.Net:On("groupHere", function(msg, sender, channel)
  local run = G.run
  if channel ~= "WHISPER" or not run or run.state ~= "asking" or msg.id ~= run.id then return end
  local p = run.byKey[K.NameKey(sender) or ""]
  if not p or (p.status ~= "asking" and p.status ~= "offline") then return end
  p.status = msg.open and "here" or "closed"
  p.reply = sender
  -- Everyone online has answered: no need to wait out the rest.
  if Count(run, "asking") == 0 then G:SendOffers(run) end
end)

K:On("TRADE", function(o) if o and o.group then Update() end end)

local roster = CreateFrame("Frame")
roster:RegisterEvent("GROUP_ROSTER_UPDATE")
roster:SetScript("OnEvent", function() K:Fire("GROUPGIVE") end)
