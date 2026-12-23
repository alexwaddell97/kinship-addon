-- Kinship RP: Directory. Everyone whose roleplay profile has reached you,
-- from Kinship and from other RP addons (Total RP 3, MyRolePlay, XRP).

local _, ns = ...
local Loc = ns.L
local K = ns.K
local UI = K.UI

local FILTERS = {
  { key = "all", label = Loc["Everyone"] }, { key = "nearby", label = Loc["Nearby"] }, { key = "ic", label = Loc["In Character"] },
  { key = "lfrp", label = Loc["Looking for RP"] }, { key = "kin", label = Loc["Your Kin"] }, { key = "help", label = Loc["RP help"] },
}
local ADDONS = {
  totalrp3 = "Total RP 3", kinshiprp = "Kinship", myroleplay = "MyRolePlay", xrp = "XRP", gnomtec_badge = "Badge",
}
local SORTS = {
  { key = "recent", label = Loc["Recent"] }, { key = "name", label = Loc["Name"] }, { key = "bonds", label = Loc["Bonds"] },
}
local LIST_W, CW, CH = 404, 696, 466
local NEARBY = 15 * 60

local Short = K.Short

local function AddonLabel(va)
  local first = type(va) == "string" and va:match("^([^/;]+)")
  if not first then return nil end
  return ADDONS[first:lower()] or first
end

local function DisplayName(e)
  local p = e.profile or {}
  local rp = strtrim(UI.Clean(p.rpName))
  if rp == "" then return Short(e.name) end
  local prefix = UI.Clean(p.prefix)
  return K.Titled(prefix, rp)
end

-- The line under a name: what they're doing, else who they are. Never the name again.
local function Line(e)
  local p = e.profile or {}
  if (p.currently or "") ~= "" then return UI.Escape((p.currently:gsub("%s+", " "))) end
  if (p.epithet or "") ~= "" then return UI.Escape(p.epithet) end
  if (p.house or "") ~= "" then return Loc["of House "] .. UI.Escape(p.house) end
  local who = strtrim(UI.Clean(p.race) .. " " .. UI.Clean(p.class))
  if who ~= "" then return who end
  local short = Short(e.name)
  return short ~= DisplayName(e) and short or ""
end

-- The start of what they wrote about themselves, as plain text.
local function Excerpt(p)
  for _, key in ipairs({ "appearance", "personality", "history" }) do
    local text = p[key]
    if type(text) == "string" and text ~= "" then
      text = text:gsub("{link%*[^*}]*%*([^}]*)}", "%1"):gsub("{.-}", " "):gsub("\n%s*[#%-]+", "\n"):gsub("^%s*#+", "")
      text = strtrim((UI.Clean(text):gsub("%s+", " ")))
      if text ~= "" then return K.Cut(text, 600) end
    end
  end
end

-- What the preview lists, first four that are filled in.
local FACTS = {
  { "race", Loc["Race"] }, { "class", Loc["Class"] }, { "pronouns", Loc["Pronouns"] }, { "age", Loc["Age"] },
  { "home", Loc["Home"] }, { "height", Loc["Height"] },
}

local function Matches(e, filter, search)
  local p = e.profile or {}
  if filter == "nearby" and time() - (e.t or 0) > NEARBY then return false end
  if filter == "ic" and p.status ~= "ic" then return false end
  if filter == "lfrp" and p.status ~= "lfrp" then return false end
  if filter == "kin" and not K:KinFor(e.name) then return false end
  -- New roleplayers, and those happy to help them
  if filter == "help" and p.rpExp ~= "new" and p.rpExp ~= "mentor" then return false end
  if search ~= "" then
    local hay = K.Lower((p.rpName or "") .. " " .. e.name .. " " .. (p.house or "") .. " " .. (p.group or "") .. " "
      .. (p.epithet or ""))
    if not hay:find(search, 1, true) then return false end
  end
  return true
end

-- How close someone is: a bond, then people you added to your Kin, then
-- the rest of your Kin, then everyone else.
local function Closeness(e)
  if K.RelationKey and K:RelationKey(e.name) then return 3 end
  local kin = K:KinFor(e.name)
  if not kin then return 0 end
  if (kin.rel or "") ~= "" then return 3 end
  return kin.how == "manual" and 2 or 1
end

local function RowMenu(owner, e)
  UI.Menu(owner, function(root)
    root:CreateTitle(DisplayName(e))
    root:CreateButton(Loc["View profile"], function() K.Viewer:ShowName(e.name) end)
    root:CreateButton(Loc["Write a letter"], function() K.Letters:Compose(e.name) end)
    if not K:KinFor(e.name) then
      root:CreateButton(Loc["Add to Kin"], function() K:AddKinByName(e.name) end)
    end
    root:CreateButton(Loc["Whisper"], function() K:Whisper(e.name) end)
    if K.Relations then K.Relations:FillMenu(root:CreateButton(Loc["Relationship"]), e.name) end
    root:CreateDivider()
    if K.Safety then root:CreateButton(Loc["Ignore..."], function() K.Safety:ConfirmIgnore(e.name) end) end
    root:CreateButton(Loc["|cffff6060Forget this profile|r"], function()
      K.db.registry[K.NameKey(e.name) or ""] = nil
      K:Fire("REGISTRY")
    end)
  end)
end

K.DirectoryName, K.DirectoryLine, K.DirectoryMenu = DisplayName, Line, RowMenu   -- for the Overview page

K:RegisterPage({
  id = "directory", trp3 = "hide", title = Loc["Directory"], heading = Loc["Directory"],
  subtitle = Loc["Everyone whose roleplay profile has reached you."],

  build = function(c)
    c.filter, c.search = "all", ""
    function c:Selected() return self.selKey and K.Registry[self.selKey] or nil end
    c.filters = UI.Segments(c, FILTERS, 78, function(key) c.filter = key; K.Journal:RefreshCurrent() end)
    c.filters:FitTo(CW - 176 - 10)
    c.filters:SetPoint("TOPLEFT", 0, 0)
    local search = UI.Search(c, 176, Loc["Names and houses"], function(t) c.search = t; K.Journal:RefreshCurrent() end)
    search:SetPoint("TOPRIGHT", 0, 0)
    c.searchBox = search

    c.list = UI.List(c, LIST_W, CH - 34 - 26, 54,
      Loc["No profiles yet. Mouse over players who use Kinship, Total RP 3, MyRolePlay or XRP and their profiles will gather here."],
      function(row)
        row.dot = UI.Gem(row, 15)
        row.dot:SetPoint("LEFT", 14, 7)
        row.name = UI.Text(row, "", "Header", "heading", 226)
        row.name:SetPoint("TOPLEFT", 32, -10)
        row.name:SetWordWrap(false)
        row.sub = UI.Text(row, "", "Small", "subtle", 240)
        row.sub:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
        row.sub:SetWordWrap(false)
        row.chip = UI.Chip(row)
        row.chip:SetPoint("TOPRIGHT", -10, -9)
        row.ago = UI.Text(row, "", "Small", "subtle")
        row.ago:SetPoint("BOTTOMRIGHT", -10, 10)
        row:SetScript("OnClick", function(self, button)
          if button == "RightButton" then RowMenu(self, self.item)
          else
            c.selKey = K.NameKey(self.item.name)
            K.Comm:Request(self.item.name, true)   -- all of their profile, if they're online
            K.Journal:RefreshCurrent()
          end
        end)
        row:SetScript("OnDoubleClick", function(self) K.Viewer:ShowName(self.item.name) end)
      end, { emptyIcon = K.Art("IconPlace") })
    c.list:SetPoint("TOPLEFT", 0, -34)
    c.count = UI.Text(c, "", "Small", "deskSubtle", LIST_W - 200)
    c.count:SetPoint("BOTTOMLEFT", 2, 4)
    c.sorts = UI.Segments(c, SORTS, 64, function(key)
      K.db.settings.directorySort = key ~= "recent" and key or nil
      K.Journal:RefreshCurrent()
    end)
    c.sorts:SetPoint("BOTTOMLEFT", LIST_W - 3 * 64, 0)
    UI.Tooltip(c.sorts, Loc["Sort"], "Recent: whose profile reached you last. Name: A to Z. "
      .. "Bonds: people you have a bond with first, then your Kin, then everyone else.")

    -- Preview card ---------------------------------------------------------------
    local card = UI.Panel(c)
    card:SetPoint("TOPLEFT", LIST_W + 10, -34)
    card:SetPoint("BOTTOMRIGHT")
    local PW = CW - LIST_W - 10 - 32
    local d = CreateFrame("Frame", nil, card)
    d:SetPoint("TOPLEFT", 16, -16)
    d:SetPoint("BOTTOMRIGHT", -16, 14)
    c.detail = d
    if K.Safety then c.cover = K.Safety:Cover(card) end

    d.ring = UI.Circle(d, 54, "ARTWORK", 0)
    d.ring:SetPoint("TOPLEFT")
    d.crest = d:CreateTexture(nil, "ARTWORK", nil, 1)
    d.crest:SetSize(48, 48)
    d.crest:SetPoint("CENTER", d.ring)
    d.crest:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    UI.Round(d.crest)
    d.name = UI.Text(d, "", "Title", "heading", PW - 66)
    d.name:SetPoint("TOPLEFT", d.ring, "TOPRIGHT", 12, -2)
    d.name:SetMaxLines(2)
    d.epithet = UI.Text(d, "", "Small", "accent", PW - 66)
    d.epithet:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
    d.epithet:SetWordWrap(false)

    d.status = UI.Chip(d)
    d.status:SetPoint("TOPLEFT", 0, -66)
    d.stance = UI.Chip(d)
    d.house = UI.Text(d, "", "Small", "text", PW)
    d.house:SetPoint("TOPLEFT", 0, -92)
    d.house:SetWordWrap(false)

    -- Placed by the refresh, one under another, leaving out what's empty
    d.facts = {}
    for i = 1, 4 do
      local l = UI.Text(d, "", "Label", "subtle")
      l:SetPoint("TOPLEFT")
      local v = UI.Text(d, "", "Small", "text", PW / 2 - 8)
      v:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -2)
      v:SetWordWrap(false)
      d.facts[i] = { label = l, value = v }
    end
    d.currently = UI.Text(d, "", "QuestFont", "subtle", PW)
    d.currently:SetPoint("TOPLEFT")
    d.currently:SetMaxLines(3)
    d.currently:SetSpacing(2)
    UI.HoverFullText(d.currently)
    d.consent = UI.Text(d, "", "Small", "text", PW)
    d.consent:SetPoint("TOPLEFT")
    d.consent:SetSpacing(2)
    d.about = UI.Text(d, "", "Small", "text", PW)
    d.about:SetPoint("TOPLEFT")
    d.about:SetSpacing(2)
    d.half, d.room = PW / 2, CH - 34 - 30 - 122   -- down to your note

    local nl = UI.Text(d, Loc["Your private note"], "Label", "subtle")
    nl:SetPoint("BOTTOMLEFT", 1, 104)
    d.note = UI.TextArea(d, PW, 62, 400, function(text)
      local key = c.selKey
      if key then K.db.notes[key] = text ~= "" and text or nil end
    end)
    d.note:SetPoint("BOTTOMLEFT", 0, 36)

    local bw = math.floor((PW - 12) / 3)
    d.open = UI.Button(d, Loc["Profile"], bw, 26)
    d.open:SetPoint("BOTTOMLEFT", 0, 0)
    d.open:SetScript("OnClick", function() local e = c:Selected(); if e then K.Viewer:ShowName(e.name) end end)
    d.letter = UI.Button(d, Loc["Letter"], bw, 26)
    d.letter:SetPoint("LEFT", d.open, "RIGHT", 6, 0)
    d.letter:SetScript("OnClick", function() local e = c:Selected(); if e then K.Letters:Compose(e.name) end end)
    d.kin = UI.Button(d, Loc["Add to Kin"], bw, 26)
    d.kin:SetPoint("LEFT", d.letter, "RIGHT", 6, 0)
    d.kin:SetScript("OnClick", function() local e = c:Selected(); if e then K:AddKinByName(e.name); K.Journal:RefreshCurrent() end end)

    c.empty = CreateFrame("Frame", nil, card)
    c.empty:SetAllPoints()
    local ei = c.empty:CreateTexture(nil, "ARTWORK")
    ei:SetTexture(K.Art("IconPlace"))
    ei:SetSize(64, 64)
    ei:SetPoint("CENTER", 0, 24)
    ei:SetAlpha(0.75)
    local et = UI.Text(c.empty, Loc["Choose someone to see their profile at a glance. Double-click to open it in full."], "QuestFont", "subtle", 220)
    et:SetPoint("TOP", ei, "BOTTOM", 0, -12)
    et:SetJustifyH("CENTER")
    et:SetSpacing(2)
  end,

  refresh = function(c)
    c.filters:Select(c.filter)
    local items, total = {}, 0
    for _, e in pairs(K.Registry or {}) do
      if e.profile then
        total = total + 1
        if Matches(e, c.filter, c.search) then items[#items + 1] = e end
      end
    end
    local sort = K.db.settings.directorySort or "recent"
    c.sorts:Select(sort)
    if sort == "name" then
      local names = {}
      for _, e in ipairs(items) do names[e] = K.Lower(UI.Clean(DisplayName(e))) end
      table.sort(items, function(a, b) return names[a] < names[b] end)
    elseif sort == "bonds" then
      local close = {}
      for _, e in ipairs(items) do close[e] = Closeness(e) end
      table.sort(items, function(a, b)
        if close[a] ~= close[b] then return close[a] > close[b] end
        return (a.t or 0) > (b.t or 0)
      end)
    else
      table.sort(items, function(a, b) return (a.t or 0) > (b.t or 0) end)
    end
    c.count:SetText(total == 1 and Loc["1 profile"] or (total .. Loc[" profiles"]))

    if not c:Selected() and items[1] then
      c.selKey = K.NameKey(items[1].name)
      if time() - (items[1].t or 0) <= NEARBY then K.Comm:Request(items[1].name, true) end
    end
    c.list:Filtered(total > 0)

    c.list:SetItems(items, function(row, e)
      local p = e.profile
      row.dot:SetStatus(p.status)
      row.name:SetText(DisplayName(e))
      -- Out of character is most people most of the time: the gem says it.
      local st = p.status ~= "ooc" and K.STATUS[p.status] or nil
      row.chip:Set(st and st.label or nil, st and st.color)
      local addon = AddonLabel(p.addon)
      row.ago:SetText((addon and (UI.Escape(addon) .. "  ·  ") or "") .. UI.Ago(e.t))
      row.sub:SetText(Line(e))
      row.sub:SetWidth(math.max(60, LIST_W - 24 - 32 - 10 - 12 - math.ceil(row.ago:GetStringWidth())))
      row.sel:SetShown(c.selKey ~= nil and K.NameKey(e.name) == c.selKey)
    end)

    local e, d = c:Selected(), c.detail
    d:SetShown(e ~= nil)
    c.empty:SetShown(e == nil)
    if c.cover then c.cover:Check(e and e.name or nil) end
    if not e then return end
    if c.shown ~= c.selKey then
      c.shown = c.selKey
      d.note.edit:ClearFocus()   -- so a half-typed note can't follow you to someone else
      d.note.edit:SetText(K.db.notes[c.selKey] or "")
      UI.FadeIn(d, 0.2)
    end
    local p = e.profile
    local t = K:Theme()
    d.ring:SetVertexColor(t.ui[1], t.ui[2], t.ui[3], 1)
    local house, epithet, currently = p.house or "", p.epithet or "", p.currently or ""   -- a profile can arrive in parts
    local h = house ~= "" and K.db.houses[house:lower()]
    d.crest:SetTexture(p.crest or (h and h.crest) or "Interface\\Icons\\INV_Shield_05")
    d.name:SetText(DisplayName(e))
    d.epithet:SetText(epithet ~= "" and UI.Escape(epithet) or "")
    local st = K.STATUS[p.status] or K.STATUS.ooc
    d.status:Set(st.label, st.color)
    local stance = p.stance and K.STANCES[p.stance]
    d.stance:ClearAllPoints()
    d.stance:SetPoint("LEFT", d.status, "RIGHT", 6, 0)
    d.stance:Set(stance and stance.label or nil, stance and stance.color)

    -- From here down, each part takes the room it needs
    local y = -92
    local function Place(fs, text, gap)
      fs:SetText(text)
      fs:SetShown(text ~= "")
      if text == "" then return end
      fs:SetPoint("TOPLEFT", 0, y)
      y = y - math.ceil(fs:GetStringHeight()) - gap
    end
    Place(d.house, house ~= "" and (Loc["of House "] .. UI.Escape(house))
      or (Short(e.name) ~= DisplayName(e) and Short(e.name) or ""), 8)
    local n = 0
    for _, f in ipairs(FACTS) do
      local v = UI.Clean(p[f[1]])
      if v ~= "" and n < #d.facts then
        n = n + 1
        local fact = d.facts[n]
        fact.label:SetText(f[2])
        fact.label:SetPoint("TOPLEFT", (n - 1) % 2 * d.half, y - math.floor((n - 1) / 2) * 30)
        fact.value:SetText(v)
      end
    end
    for i, fact in ipairs(d.facts) do fact.label:SetShown(i <= n); fact.value:SetShown(i <= n) end
    y = y - math.ceil(n / 2) * 30 - (n > 0 and 4 or 0)
    Place(d.currently, currently ~= "" and ("\"" .. UI.Escape(currently) .. "\"") or "", 8)

    local parts = {}
    for _, f in ipairs(K.CONSENT) do
      local v = p.consent and p.consent[f.key]
      for _, cv in ipairs(K.CONSENT_VALUES) do
        if cv.key == v then parts[#parts + 1] = ("%s |cff%s%s|r"):format(f.label, UI.CardHex(cv.color), cv.label) end
      end
    end
    Place(d.consent, table.concat(parts, "   "), 8)

    -- Their own words get what's left above your note
    local about = Excerpt(p)
    local lines = math.floor((d.room + y) / 14)
    d.about:SetMaxLines(math.max(1, lines))
    d.about:SetTextColor(unpack(about and t.text or t.subtle))
    Place(d.about, lines > 0 and (about or Loc["No description yet. It arrives when you target them or pick them here while they're online."]) or "", 0)
    if not d.note.edit:HasFocus() then d.note.edit:SetText(K.db.notes[c.selKey] or "") end
    local isKin = K:KinFor(e.name) ~= nil
    d.kin:SetText(isKin and Loc["In your Kin"] or Loc["Add to Kin"])
    d.kin:SetEnabled(not isKin)
  end,
})

local function Redraw()
  local J = K.Journal
  if J.frame and J.frame:IsShown() and J.current and J.pages[J.current].id == "directory" then J:RefreshCurrent() end
end

-- Profiles can arrive many at a time in a crowd: redraw once for all of them.
-- With no name it's you removing people, so show that at once.
local waiting
K:On("REGISTRY", function(key)
  if not key then Redraw() return end
  if waiting then return end
  waiting = true
  C_Timer.After(0.5, function() waiting = nil; K.Try("directory", Redraw) end)
end)
