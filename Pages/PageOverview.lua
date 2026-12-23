-- Kinship RP: Overview, the page the journal opens on. Your status and
-- "Currently" ready to change, who's roleplaying around you, and what's
-- waiting for you: letters, quests, gatherings and gaps in your profile.

local _, ns = ...
local Loc = ns.L
local K = ns.K
local UI = K.UI

local CW, CH = 696, 466
local LEFT_W, GAP = 318, 8
local YOU_H = 236
local NEARBY = 15 * 60   -- as the Directory's Nearby filter

local function Settings() return K.db.settings end

---------------------------------------------------------------------------
-- What's waiting
---------------------------------------------------------------------------
-- Parts of a profile worth filling in, most useful first. One is suggested at
-- a time, until it's done or you close it.
local IDEAS = {
  { key = "looks", icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
    title = Loc["Describe how your character looks"], sub = Loc["People read it when they open your profile."],
    done = function(p) return (p.appearance or "") ~= "" end,
    open = function() K:OpenProfileSection("appearance") end },
  { key = "glances", icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
    title = Loc["Add a glance"], sub = Loc["Something people notice first, like a scar."],
    done = function(p) return #(p.glances or {}) > 0 end,
    open = function() K.Journal:Open("persona") end },
  { key = "consent", icon = "Interface\\Icons\\INV_Shield_06",
    title = Loc["Set your boundaries"], sub = Loc["What your character can go through in a story."],
    done = function(p) return next(p.consent or {}) ~= nil end,
    open = function() K:OpenProfileSection("boundaries") end },
}

local function Letters(out)
  local from, n = {}, 0
  for _, l in ipairs(K:LetterBox()) do
    if l.dir == "in" and not l.read and not K:IsIgnored(l.from) then
      n = n + 1
      if #from < 3 then from[#from + 1] = K.Short(l.from) end
    end
  end
  if n == 0 then return end
  out[#out + 1] = { icon = K.Art("IconNote"), title = n == 1 and Loc["1 unread letter"] or (Loc["%d unread letters"]):format(n),
    sub = Loc["From "] .. table.concat(from, ", ") .. (n > #from and "..." or ""),
    open = function() K.Journal:Open("letters") end }
end

local function Quests(out)
  local Q = K.Quests
  if not (Q and K.Journal:PageEnabled("quests")) then return end
  local offer = Q.pending[1]
  if offer then
    out[#out + 1] = { icon = Q.DEFAULT_ICON, title = Loc["A quest is offered to you"],
      sub = UI.Escape(offer.q.title) .. Loc[", from "] .. K.Short(offer.from), open = function() Q:ShowOffer() end }
  end
  local active = {}
  for _, e in pairs(Q:Log()) do if e.state == "active" then active[#active + 1] = e end end
  table.sort(active, function(a, b)
    if (a.tracked and 1 or 0) ~= (b.tracked and 1 or 0) then return a.tracked and true or false end
    return tostring(a.id) < tostring(b.id)
  end)
  for i = 1, math.min(2, #active) do
    local e = active[i]
    local done, total = Q.Progress(e)
    out[#out + 1] = { icon = e.icon or Q.DEFAULT_ICON, title = UI.Escape(e.title),
      sub = total > 0 and (Loc["Quest, %d of %d done"]):format(done, total) or Loc["Quest"],
      open = function() Q:Open(e.id) end }
  end
end

local function Gatherings(out)
  local list, day = {}, 86400
  for _, scope in ipairs({ "guild", "house", "public" }) do
    for _, g in ipairs(K:VisibleGatherings(scope)) do
      if type(g.day) == "number" and g.day + day / 2 > time() and g.day < time() + 14 * day then list[#list + 1] = g end
    end
  end
  table.sort(list, function(a, b) if a.day ~= b.day then return a.day < b.day end return tostring(a.id) < tostring(b.id) end)
  for i = 1, math.min(2, #list) do
    local g = list[i]
    out[#out + 1] = { icon = K.Art("IconFire"), title = UI.Escape(g.title),
      sub = K.GatheringWhen(g) .. (K:IsGoing(g) and Loc["  ·  You're going"] or ""),
      open = function() K.Journal:Open("gatherings") end }
  end
end

local function Idea(out)
  local p, hidden = K:Profile(), Settings().ideasHidden or {}
  for _, idea in ipairs(IDEAS) do
    if not hidden[idea.key] and not idea.done(p) then
      out[#out + 1] = { icon = idea.icon, title = idea.title, sub = idea.sub, open = idea.open, idea = idea.key }
      return
    end
  end
end

local function Waiting()
  local out = {}
  for _, add in ipairs({ Letters, Quests, Gatherings, Idea }) do K.Try("overview", add, out) end
  return out
end

---------------------------------------------------------------------------
-- Who's around: people met in the last 15 minutes, those in character or
-- looking for roleplay first
---------------------------------------------------------------------------
local RANK = { lfrp = 1, ic = 2 }
local function Around()
  local out, now = {}, time()
  for _, e in pairs(K.Registry or {}) do
    if e.profile and e.name and now - (e.t or 0) <= NEARBY and not K:IsIgnored(e.name) then out[#out + 1] = e end
  end
  table.sort(out, function(a, b)
    local ra, rb = RANK[a.profile.status] or 3, RANK[b.profile.status] or 3
    if ra ~= rb then return ra < rb end
    return (a.t or 0) > (b.t or 0)
  end)
  return out
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local function BuildYou(c)
  local card = UI.Panel(c)
  card:SetPoint("TOPLEFT")
  card:SetSize(LEFT_W, YOU_H)
  c.you = card
  local W = LEFT_W - 32

  local ring = UI.Circle(card, 48, "ARTWORK", 0)
  ring:SetPoint("TOPLEFT", 16, -14)
  UI:OnTheme(function(t) ring:SetVertexColor(t.ui[1], t.ui[2], t.ui[3], 1) end)
  c.face = card:CreateTexture(nil, "ARTWORK", nil, 1)
  c.face:SetSize(43, 43)
  c.face:SetPoint("CENTER", ring)
  UI.Round(c.face)
  c.name = UI.Text(card, "", "Title", "heading", W - 60)
  c.name:SetPoint("TOPLEFT", ring, "TOPRIGHT", 12, -5)
  c.name:SetWordWrap(false)
  c.epithet = UI.Text(card, "", "Small", "subtle", W - 60)
  c.epithet:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -4)
  c.epithet:SetWordWrap(false)

  local states = {}
  for _, key in ipairs(K.STATUS_ORDER) do
    states[#states + 1] = { key = key, label = K.STATUS[key].label, color = K.STATUS[key].color }
  end
  c.status = UI.Segments(card, states, 95, function(key) K:SetStatus(key) end)
  c.status:FitTo(W)
  c.status:SetPoint("TOPLEFT", 16, -74)

  local label = UI.Text(card, Loc["Currently"], "Label", "subtle")
  label:SetPoint("TOPLEFT", 17, -108)
  c.currently = UI.TextArea(card, W, 62, 255, function(text) K:SetField("currently", text) end)
  c.currently:SetPoint("TOPLEFT", 16, -122)
  -- A hint while it's empty
  local hint = UI.Text(c.currently, Loc["What is your character doing right now?"], "Body", "subtle", W - 26)
  hint:SetPoint("TOPLEFT", 9, -8)
  hint:SetWordWrap(false)
  hint:SetAlpha(0.7)
  local eb = c.currently.edit
  local function Hint() hint:SetShown(eb:GetText() == "" and not eb:HasFocus()) end
  for _, e in ipairs({ "OnTextChanged", "OnEditFocusGained", "OnEditFocusLost" }) do eb:HookScript(e, Hint) end
  Hint()
  UI.Tooltip(eb, Loc["Currently"], Loc["What your character is doing right now. Others see it on your tooltip."])

  local bw = (W - 8) / 2
  c.edit = UI.Button(card, Loc["Edit profile"], bw, 24)
  c.edit:SetPoint("BOTTOMLEFT", 16, 14)
  c.edit:SetScript("OnClick", function() K.Journal:Open("profile") end)
  c.preview = UI.Button(card, Loc["Preview"], bw, 24)
  c.preview:SetPoint("BOTTOMRIGHT", -16, 14)
  c.preview:SetScript("OnClick", function() K.Viewer:ShowSelf() end)
  UI.Tooltip(c.preview, Loc["Preview"], Loc["See your profile the way other players will."])
end

local function BuildWaiting(c)
  local h = CH - YOU_H - GAP
  local card = UI.Panel(c)
  card:SetPoint("TOPLEFT", 0, -YOU_H - GAP)
  card:SetSize(LEFT_W, h)
  c.waitCard = card
  local head = UI.Section(card, Loc["Waiting for you"])
  head:SetPoint("TOPLEFT", 19, -13)
  local W = LEFT_W - 12
  c.waiting = UI.List(card, W, h - 38, 44, Loc["Nothing right now. Letters, quests and gatherings show here."], function(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(28, 28)
    row.icon:SetPoint("LEFT", 10, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.title = UI.Text(row, "", "Body", "text", W - 78)
    row.title:SetPoint("TOPLEFT", 48, -8)
    row.title:SetWordWrap(false)
    row.sub = UI.Text(row, "", "Small", "subtle", W - 78)
    row.sub:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
    row.sub:SetWordWrap(false)
    row.close = UI.CloseButton(row, true, 16)
    row.close:SetPoint("RIGHT", -4, 0)
    row.close:SetScript("OnClick", function()
      local s = Settings()
      s.ideasHidden = s.ideasHidden or {}
      s.ideasHidden[row.item.idea] = true
      K.Journal:RefreshCurrent()
    end)
    UI.Tooltip(row.close, Loc["Don't suggest this"])
    row:SetScript("OnClick", function(self) self.item.open() end)
  end, { bare = true, fill = true, emptyIcon = K.Art("IconMilestone") })
  c.waiting:SetPoint("TOPLEFT", 6, -34)
end

local function BuildAround(c)
  local W = CW - LEFT_W - GAP
  local card = UI.Panel(c)
  card:SetPoint("TOPLEFT", LEFT_W + GAP, 0)
  card:SetSize(W, CH)
  c.aroundCard = card
  local head = UI.Section(card, Loc["Around you"])
  head:SetPoint("TOPLEFT", 19, -13)
  c.count = UI.Text(card, "", "Small", "subtle")
  c.count:SetPoint("TOPRIGHT", -16, -13)
  local RW = W - 12
  c.around = UI.List(card, RW, CH - 34 - 50, 52,
    Loc["Nobody in the last 15 minutes. Mouse over players and their profiles will show here."], function(row)
    row.dot = UI.Gem(row, 15)
    row.dot:SetPoint("TOPLEFT", 12, -12)
    row.name = UI.Text(row, "", "Header", "heading", RW - 150)
    row.name:SetPoint("TOPLEFT", 32, -9)
    row.name:SetWordWrap(false)
    row.sub = UI.Text(row, "", "Small", "subtle", RW - 54)
    row.sub:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
    row.sub:SetWordWrap(false)
    row.chip = UI.Chip(row)
    row.chip:SetPoint("TOPRIGHT", -8, -8)
    row:SetScript("OnClick", function(self, button)
      if button == "RightButton" then K.DirectoryMenu(self, self.item) else K:ViewProfile(self.item.name) end
    end)
  end, { bare = true, fill = true, emptyIcon = K.Art("IconPlace") })
  c.around:SetPoint("TOPLEFT", 6, -34)
  c.all = UI.Button(card, Loc["Open the Directory"], 160, 24)
  c.all:SetPoint("BOTTOMLEFT", 16, 14)
  c.all:SetScript("OnClick", function() K.Journal:Open("directory") end)
end

K:RegisterPage({
  id = "overview", trp3 = "hide", group = "You", title = Loc["Overview"], heading = Loc["Overview"],
  subtitle = Loc["Who's around, and what's waiting for you."],
  icon = { "Interface\\Icons\\INV_Misc_Rune_01", round = true },

  build = function(c)
    BuildYou(c)
    BuildWaiting(c)
    BuildAround(c)
  end,

  refresh = function(c)
    local p = K:Profile()
    SetPortraitTexture(c.face, "player")
    c.name:SetText(K:DisplayName(p))
    c.epithet:SetText(p.epithet ~= "" and UI.Escape(p.epithet) or Loc["Profile: "] .. K:MyProfiles().active)
    c.status:Select(p.status)
    if not c.currently.edit:HasFocus() then
      c.currently.edit:SetText(p.currently or "")
      c.currently.edit:SetCursorPosition(0)
    end

    c.waiting:SetItems(Waiting(), function(row, it)
      row.icon:SetTexture(it.icon)
      row.title:SetText(it.title)
      row.sub:SetText(it.sub)
      row.close:SetShown(it.idea ~= nil)
    end)

    local people = Around()
    c.count:SetText(#people > 0 and (#people == 1 and Loc["1 person"] or (Loc["%d people"]):format(#people)) or "")
    c.around:SetItems(people, function(row, e)
      local st = K.STATUS[e.profile.status]
      row.dot:SetStatus(e.profile.status)
      row.name:SetText(K.DirectoryName(e))
      row.sub:SetText(K.DirectoryLine(e))
      row.chip:Set(st and st ~= K.STATUS.ooc and st.label or nil, st and st.color)
    end)
  end,
})

local function Refresh() if K.Journal:IsShowing("overview") then K.Journal:RefreshCurrent() end end
for _, e in ipairs({ "LETTERS", "QUESTS", "IGNORE" }) do K:On(e, Refresh) end

-- Profiles can arrive many at a time in a crowd: redraw once for all of them.
local waiting
K:On("REGISTRY", function()
  if waiting then return end
  waiting = true
  C_Timer.After(0.5, function() waiting = nil; K.Try("overview", Refresh) end)
end)
