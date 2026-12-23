-- Kinship RP: Settings page. A scrolling stack of cards, one per section,
-- with a search box that finds settings by what they do: whole words, the
-- start of a word, small typos, plurals, and everyday names for things
-- ("pvp" finds the Warfront, "mature" finds Safety). Matching cards come
-- first and the matching lines are lit, their matching letters coloured;
-- "on" or "off" in a search narrows it to switches in that state. While you
-- type, a list under the box offers the best-matching settings themselves:
-- arrows and Enter (or a click) jump straight to one.
-- Features add their own section with K:RegisterSettings({ id, title, order, shown, keywords, build = fn(card) }).
-- shown = fn() -> false hides the whole card (a switched-off feature).
-- keywords = "words people might search for" (optional; titles and labels are searched anyway).
-- Inside build, a card offers:
--   card:Toggle(label, desc, key | { get = fn, set = fn })   two per row
--   card:Note(text [, reserve])                              full width
--   card:Button(label, onClick [, width])                    full width row
--   card:Segments(label, items, get, set [, width])          a labelled segmented choice
--   card:Space(px)
-- The card is refreshed whenever the page is shown.

local _, ns = ...
local Loc = ns.L
local K = ns.K
local UI = K.UI

local CW = 696
local CARD_W = CW - 14
local INNER = CARD_W - 32
local HALF = (INNER - 24) / 2

local S = K.Settings

---------------------------------------------------------------------------
-- Search: words, synonyms, typos
---------------------------------------------------------------------------
-- Everyday words for things, and what they're called here.
local SYNONYMS = {
  pvp = "warfront stance consent rival honour duel enemy faction parley wound",
  war = "warfront stance rival", fight = "warfront duel rival stance", enemy = "warfront rival sighted",
  consent = "consent boundaries injury capture", boundary = "consent injury capture",
  name = "roleplay names titles nameplates unit frames", title = "titles window names",
  nameplate = "nameplates", plate = "nameplates", frame = "unit frames target bar character sheet",
  portrait = "unit frames", tooltip = "tooltips tooltip",
  map = "map scan markers pins minimap stash", minimap = "minimap markers", pin = "markers pins map",
  waypoint = "markers quest map", location = "share my location map scan markers",
  mature = "safety mature filter", nsfw = "safety mature filter", adult = "safety mature filter",
  block = "ignore safety", mute = "ignore safety", hide = "ignore hidden off",
  chat = "roleplay chat emote speech languages links", emote = "emotes chat parley",
  ooc = "out of character oocs dim", say = "chat speech", language = "chat languages",
  sound = "music theme", music = "theme music",
  bar = "effects bar target bar status button", hud = "effects bar target bar",
  tour = "guides", help = "guides", tutorial = "guides", guide = "guides",
  trade = "items offers give", give = "items offers", bag = "items stashes", stash = "stashes items",
  dice = "dice rolls", roll = "dice rolls",
  trp = "extended import total rp move", trp3 = "extended import total rp move", totalrp = "extended import move",
  extended = "extended features", import = "move import profiles", export = "profiles share code",
  aura = "effects", buff = "effects boons", debuff = "effects afflictions", wound = "effects injury wounds",
  injury = "effects wounds injury", effect = "effects",
  rp = "roleplay", roleplay = "roleplay",
  event = "gatherings", guild = "gatherings guild", house = "gatherings house", public = "gatherings public",
  quest = "quests tracker markers", tracker = "objective tracker quests", objective = "objective tracker",
  letter = "letters", mail = "letters", status = "status button ic lfrp ooc",
  automatic = "automation", auto = "automation", rule = "automation",
  friend = "relationships", relationship = "relationships", kin = "kin relationships letters",
  link = "profile links chat", share = "share profile links code",
  backup = "back up everything restore", restore = "restore back up", lost = "back up restore",
  save = "back up everything", data = "back up everything restore",
}

-- Lowercase words, plurals folded ("nameplates" -> "nameplate").
local function Words(text)
  local out = {}
  text = K.Lower(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  text = text:gsub("\226[\128-\191][\128-\191]", " "):gsub("\194[\128-\191]", " ")   -- dashes, dots and quotes
  for w in text:gmatch("[%w'\128-\255]+") do
    w = w:gsub("'s$", ""):gsub("'", "")
    if #w > 3 and w:sub(-1) == "s" and w:sub(-2) ~= "ss" then w = w:sub(1, -2) end
    if w ~= "" then out[#out + 1] = w end
  end
  return out
end

-- Edit distance, giving up past `max`.
local function Near(a, b, max)
  local la, lb = #a, #b
  if math.abs(la - lb) > max then return false end
  local prev = {}
  for j = 0, lb do prev[j] = j end
  for i = 1, la do
    local cur, best = { [0] = i }, i
    local ca = a:byte(i)
    for j = 1, lb do
      local cost = (ca == b:byte(j)) and 0 or 1
      cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
      if cur[j] < best then best = cur[j] end
    end
    if best > max then return false end
    prev = cur
  end
  return prev[lb] <= max
end

-- How well one query word matches a list of words: 3 whole word, 2 start of
-- a word, 1 inside a word, 0.8 a near miss (a typo), 0 no match.
local function WordScore(q, words)
  local best = 0
  local fuzz = (#q >= 7 and 2) or (#q >= 4 and 1) or 0
  for _, w in ipairs(words) do
    if w == q then return 3 end
    if #q >= 2 and w:sub(1, #q) == q then best = math.max(best, 2)
    elseif #q >= 3 and w:find(q, 1, true) then best = math.max(best, 1)
    elseif fuzz > 0 and best < 0.8 and Near(q, w, fuzz) then best = 0.8 end
  end
  return best
end

-- A query word, or one of its everyday stand-ins, against some text.
local function TermScore(q, words)
  local best = WordScore(q, words)
  local syn = SYNONYMS[q]
  if syn and best < 3 then
    for _, alt in ipairs(Words(syn)) do
      local sc = WordScore(alt, words) * 0.8
      if sc > best then best = sc end
    end
  end
  return best
end

-- Text with the parts that match the search coloured: each search word at the
-- start of a word (or anywhere inside one, for three letters or more).
local function Mark(text, terms, hex)
  text = tostring(text or "")
  local lower = K.Lower(text)
  local marks = {}
  for _, q in ipairs(terms) do
    local from = 1
    while #q > 0 do
      local a, b = lower:find(q, from, true)
      if not a then break end
      if #q >= 3 or a == 1 or not lower:sub(a - 1, a - 1):find("%w") then marks[#marks + 1] = { a, b } end
      from = b + 1
    end
  end
  if #marks == 0 then return UI.Escape(text) end
  table.sort(marks, function(x, y) return x[1] < y[1] end)
  local out, at = {}, 1
  for _, m in ipairs(marks) do
    if m[2] >= at then
      local a = math.max(m[1], at)
      out[#out + 1] = UI.Escape(text:sub(at, a - 1))
      out[#out + 1] = "|cff" .. hex .. UI.Escape(text:sub(a, m[2])) .. "|r"
      at = m[2] + 1
    end
  end
  out[#out + 1] = UI.Escape(text:sub(at))
  return table.concat(out)
end

local function NewCard(parent, def)
  local card = UI.Panel(parent)
  card:SetWidth(CARD_W)
  local title = UI.Section(card, def.title)
  title:SetPoint("TOPLEFT", 21, -15)
  card.y, card.col, card.rowH = -42, 0, 0
  card.refreshers = {}
  card.items = {}      -- what search looks through: { widget, text = fn() or string, get = toggle state }
  card.titleText = def.title

  local function EndRow()
    if card.col > 0 then
      card.y = card.y - card.rowH - 12
      card.col, card.rowH = 0, 0
    end
  end
  card.EndRow = EndRow

  function card:Toggle(label, desc, key)
    local get = type(key) == "table" and key.get or function() return S()[key] and true or false end
    local set = type(key) == "table" and key.set or function(v) S()[key] = v end
    local t = UI.Toggle(self, label, desc, get, set, HALF, true)
    t:SetPoint("TOPLEFT", 16 + self.col * (HALF + 24), self.y)
    self.items[#self.items + 1] = { widget = t, text = (label or "") .. " " .. (desc or ""), label = label, get = get, fs = t.label }
    t:Refresh()
    self.rowH = math.max(self.rowH, t:GetHeight())
    self.refreshers[#self.refreshers + 1] = function() t:Refresh() end
    self.col = self.col + 1
    if self.col == 2 then EndRow() end
    return t
  end

  function card:Note(text, reserve)
    EndRow()
    local n = UI.Text(self, text, "Small", "subtle", INNER)
    n:SetPoint("TOPLEFT", 16, self.y)
    self.items[#self.items + 1] = { widget = n, text = function() return n:GetText() end }
    n:SetSpacing(2)
    self.y = self.y - math.max(n:GetStringHeight(), reserve or 0) - 12
    return n
  end

  function card:Button(label, onClick, width)
    EndRow()
    local b = UI.Button(self, label, width or 160, 26)
    b:SetPoint("TOPLEFT", 16, self.y)
    self.items[#self.items + 1] = { widget = b, text = function() return b:GetText() end, button = true }
    b:SetScript("OnClick", onClick)
    self.y = self.y - 26 - 12
    return b
  end

  function card:Segments(label, items, get, set, width)
    EndRow()
    local l = UI.Text(self, label, "Body", "text")
    l:SetPoint("TOPLEFT", 16, self.y - 5)
    local seg = UI.Segments(self, items, width or 100, function(key) set(key) end)
    seg:SetPoint("TOPRIGHT", -16, self.y)
    local words = { label }
    for _, it in ipairs(items) do words[#words + 1] = it.label end
    self.items[#self.items + 1] = { widget = l, wide = seg, text = table.concat(words, " "), label = label, fs = l }
    self.refreshers[#self.refreshers + 1] = function() seg:Select(get()) end
    seg:Select(get())
    self.y = self.y - 24 - 14
    return seg
  end

  function card:Space(px) EndRow(); self.y = self.y - (px or 8) end

  function card:OnRefresh(fn) self.refreshers[#self.refreshers + 1] = fn end

  local ok, err = pcall(def.build, card)
  if not ok then K:CaughtError("settings " .. tostring(def.id), err) end
  EndRow()
  card:SetHeight(-card.y + 6)

  -- A soft light behind each line, lit when a search matches it.
  for _, it in ipairs(card.items) do
    local hl = card:CreateTexture(nil, "BACKGROUND", nil, 2)
    hl:SetPoint("TOPLEFT", it.widget, "TOPLEFT", -8, 5)
    hl:SetPoint("BOTTOMRIGHT", it.wide or it.widget, "BOTTOMRIGHT", 8, -5)
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:Hide()
    it.hl = hl
  end
  card.keywords = def.keywords

  -- Score this card for a search: every query word must match somewhere
  -- (title, keywords or a line). Returns score, or 0; lights matching lines.
  -- state: "on" / "off" narrows matches to switches in that state.
  function card:Score(terms, state)
    local heading = Words(self.titleText .. " " .. (self.keywords or "") .. " " .. (def.id or ""))
    local total = 0
    for _, it in ipairs(self.items) do
      local t = it.text
      if type(t) == "function" then local ok2, v = K.Try("settings", t); t = ok2 and v or "" end
      if not it.widget:IsShown() then t = "" end   -- not there right now: nothing to find
      it.words = Words(t)
      it.hit = 0
    end
    for _, q in ipairs(terms) do
      local best = TermScore(q, heading) * 1.6
      for _, it in ipairs(self.items) do
        local sc = TermScore(q, it.words) * (it.label and 1.2 or 1)
        if sc > 0 then it.hit = it.hit + sc end
        if sc > best then best = sc end
      end
      if best == 0 then
        for _, it in ipairs(self.items) do it.hit = 0 end
        return 0
      end
      total = total + best
    end
    local any = false
    for _, it in ipairs(self.items) do
      local on = it.hit > 0 or (#terms == 0 and it.get ~= nil)
      if state and it.get then
        local okg, v = K.Try("settings", it.get)
        local isOn = okg and v and true or false
        on = (#terms == 0 or it.hit > 0) and (isOn == (state == "on"))
      elseif state then
        on = false
      end
      it.lit = on
      if on then any = true end
    end
    if state and not any then return 0 end
    return total + (any and 0.5 or 0)
  end

  function card:Light(on, terms)
    local a = K:Theme().accent
    local hex = UI.CardHex(a)
    for _, it in ipairs(self.items) do
      it.hl:SetVertexColor(a[1], a[2], a[3], 0.12)
      local lit = on and it.lit and true or false
      it.hl:SetShown(lit)
      if it.fs and it.label then
        it.fs:SetText(lit and terms and #terms > 0 and Mark(it.label, terms, hex) or it.label)
      end
    end
  end
  return card
end

K:RegisterPage({
  id = "settings", title = Loc["Settings"], heading = Loc["Settings"], hidden = true,
  subtitle = Loc["Choose what Kinship does for you."],

  build = function(c)
    c.query = ""
    c.search = UI.Search(c, 300, Loc["Search settings: nameplates, pvp, map pins..."], function(text)
      c.query = text
      c.token = (c.token or 0) + 1
      local token = c.token
      C_Timer.After(0.12, function() if c.token == token then K.Journal:RefreshCurrent(); c.sf:SetVerticalScroll(0) end end)
    end)
    c.search:SetPoint("TOPLEFT", 0, 0)
    c.search:HookScript("OnEnterPressed", function(self)
      local pick = c.suggest:IsShown() and c.suggestions and c.suggestions[c.sel or 1]
      self:ClearFocus()
      if pick then c:Jump(pick) elseif c.firstMatch then c.sf:SetVerticalScroll(0) end
    end)
    c.search:HookScript("OnArrowPressed", function(_, key)
      local list = c.suggestions
      if not (list and #list > 0 and c.suggest:IsShown()) then return end
      if key == "DOWN" then c.sel = (c.sel or 1) % #list + 1
      elseif key == "UP" then c.sel = ((c.sel or 1) - 2) % #list + 1 end
      c:PaintSuggestions()
    end)
    c.search:HookScript("OnEditFocusGained", function() c:ShowSuggestions() end)
    c.search:HookScript("OnEditFocusLost", function()
      C_Timer.After(0.15, function() if not c.search:HasFocus() then c.suggest:Hide() end end)
    end)

    -- Up to eight best-matching settings, under the box
    local SW, SH = 460, 26
    local sug = UI.Panel(c)
    c.suggest = sug
    sug:SetWidth(SW)
    sug:SetPoint("TOPLEFT", c.search, "BOTTOMLEFT", 0, -4)
    sug:SetFrameLevel(c:GetFrameLevel() + 60)
    sug:EnableMouse(true)
    sug:Hide()
    sug.rows = {}
    for i = 1, 8 do
      local r = CreateFrame("Button", nil, sug)
      r:SetSize(SW - 8, SH)
      r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * SH)
      r.hl = r:CreateTexture(nil, "BACKGROUND")
      r.hl:SetAllPoints()
      r.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
      r.bar = r:CreateTexture(nil, "BORDER")
      r.bar:SetTexture("Interface\\Buttons\\WHITE8X8")
      r.bar:SetWidth(2)
      r.bar:SetPoint("TOPLEFT"); r.bar:SetPoint("BOTTOMLEFT")
      r.text = UI.Text(r, "", "Body", "text", SW - 170)
      r.text:SetPoint("LEFT", 10, 0)
      r.text:SetWordWrap(false)
      r.where = UI.Text(r, "", "Small", "subtle", 140)
      r.where:SetPoint("RIGHT", -10, 0)
      r.where:SetJustifyH("RIGHT")
      r.where:SetWordWrap(false)
      r:SetScript("OnEnter", function(self) c.sel = self.index; c:PaintSuggestions() end)
      -- On press, not release: the box loses focus (and the list) as the mouse goes down.
      r:SetScript("OnMouseDown", function(self) local pick = c.suggestions and c.suggestions[self.index]; if pick then c:Jump(pick) end end)
      sug.rows[i] = r
    end

    function c:PaintSuggestions()
      local t = K:Theme()
      for i, r in ipairs(sug.rows) do
        local on = i == self.sel
        r.hl:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], on and 0.16 or 0)
        r.bar:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], on and 1 or 0)
      end
    end

    function c:ShowSuggestions()
      local list = self.suggestions or {}
      if #list == 0 or not self.search:HasFocus() then sug:Hide() return end
      local hex = UI.CardHex(K:Theme().accent)
      for i, r in ipairs(sug.rows) do
        local it = list[i]
        r:SetShown(it ~= nil)
        if it then
          r.index = i
          r.text:SetText(Mark(it.label, self.terms or {}, hex))
          local state = ""
          if it.get then
            local ok, v = K.Try("settings", it.get)
            if ok then state = v and Loc["  ·  On"] or Loc["  ·  Off"] end
          end
          r.where:SetText(UI.Escape(it.card.titleText) .. state)
        end
      end
      if not self.sel or self.sel > #list then self.sel = 1 end
      sug:SetHeight(8 + math.min(#list, #sug.rows) * SH)
      self:PaintSuggestions()
      sug:Show()
    end

    -- Bring a setting into view and flash it.
    function c:Jump(pick)
      sug:Hide()
      self.search:ClearFocus()
      local card, it = pick.card, pick.item
      local within = (card:GetTop() or 0) - (it.widget:GetTop() or 0)
      local range = math.max(0, self.child:GetHeight() - self.sf:GetHeight())
      self.sf:SetVerticalScroll(math.max(0, math.min(range, (card.layoutY or 0) + within - 40)))
      local a = K:Theme().accent
      it.hl:Show()
      UI.SetProgress(it, 1)
      UI.Tween(it, 0, 1.2, function(p)
        it.hl:SetVertexColor(a[1], a[2], a[3], 0.12 + 0.30 * p)
        if p == 0 and not it.lit then it.hl:Hide() end
      end)
    end
    c.found = UI.Text(c, "", "Small", "deskSubtle", 360)
    c.found:SetPoint("LEFT", c.search, "RIGHT", 12, 0)
    c.found:SetWordWrap(false)
    c.jump = UI.Button(c, Loc["Jump to a section"], 160, 24)
    c.jump:SetPoint("TOPRIGHT", 0, 0)
    c.jump:SetScript("OnClick", function(self)
      UI.Menu(self, function(root)
        if root.SetScrollMode then root:SetScrollMode(420) end
        local list = {}
        for _, card in ipairs(c.cards) do if card:IsShown() then list[#list + 1] = card end end
        table.sort(list, function(a, b) return K.Lower(a.titleText) < K.Lower(b.titleText) end)
        for _, card in ipairs(list) do
          root:CreateButton(card.titleText, function()
            local range = math.max(0, c.child:GetHeight() - c.sf:GetHeight())
            c.sf:SetVerticalScroll(math.min(range, card.layoutY or 0))
          end)
        end
      end)
    end)
    c.none = UI.Text(c, "", "Read", "deskSubtle", 420)
    c.none:SetPoint("TOP", 0, -110)
    c.none:SetJustifyH("CENTER")
    c.none:SetSpacing(3)

    local sf = CreateFrame("ScrollFrame", nil, c)
    c.sf = sf
    sf:SetPoint("TOPLEFT", 0, -34)
    sf:SetPoint("BOTTOMRIGHT", -12, 0)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(CARD_W, 1)
    sf:SetScrollChild(child)
    UI.ScrollBar(sf, "desk", 60)
    c.child = child
    c.cards = {}
    for _, def in ipairs(K.settingsSections) do
      local card = NewCard(child, def)
      card.def = def
      c.cards[#c.cards + 1] = card
    end
  end,

  refresh = function(c)
    -- What's being searched for: words, and "on" / "off" for switch state.
    local terms, state = {}, nil
    for _, w in ipairs(Words(c.query or "")) do
      if w == "on" or w == "enabled" then state = "on"
      elseif w == "off" or w == "disabled" then state = "off"
      elseif w ~= "the" and w ~= "a" and w ~= "my" and w ~= "of" and w ~= "to" and w ~= "and" then terms[#terms + 1] = w end
    end
    local searching = #terms > 0 or state ~= nil

    local order = {}
    for i, card in ipairs(c.cards) do
      local shown = true
      if card.def.shown then
        local ok, v = K.Try("settings", card.def.shown)
        shown = not ok or v ~= false
      end
      if card.def.trp3 == "hide" and K:Compat() then shown = false end   -- Total RP 3 does this while it runs
      if shown then for _, fn in ipairs(card.refreshers) do K.Try("settings", fn) end end
      local score = 1
      if shown and searching then score = card:Score(terms, state) end
      card:Light(searching and score > 0, terms)
      card.searchScore = score
      card.listIndex = i
      if shown and score > 0 then order[#order + 1] = card else card:Hide() end
    end
    if searching then
      table.sort(order, function(a, b)
        if a.searchScore ~= b.searchScore then return a.searchScore > b.searchScore end
        return a.listIndex < b.listIndex
      end)
    end
    local y = 0
    for _, card in ipairs(order) do
      card:Show()
      card:ClearAllPoints()
      card:SetPoint("TOPLEFT", 0, -y)
      card.layoutY = y
      y = y + card:GetHeight() + 10
    end

    -- The settings themselves that match best, for the list under the box
    local picks = {}
    if #terms > 0 then
      for _, card in ipairs(order) do
        for _, it in ipairs(card.items) do
          local label = it.label or (it.button and it.widget:GetText()) or nil
          if it.lit and label and label ~= "" then
            -- A setting named for what you typed comes before one that only mentions it
            local named, words = 0, Words(label)
            for _, q in ipairs(terms) do named = named + TermScore(q, words) end
            picks[#picks + 1] = { card = card, item = it, label = label, get = it.get, order = #picks,
                                  score = it.hit + named + card.searchScore * 0.1 }
          end
        end
      end
      table.sort(picks, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.order < b.order
      end)
      for i = #picks, 9, -1 do picks[i] = nil end
    end
    c.suggestions, c.terms, c.sel = picks, terms, 1
    c:ShowSuggestions()
    c.child:SetHeight(math.max(1, y))
    c.firstMatch = order[1]

    c.jump:SetShown(not searching)   -- what was found shows there instead
    if searching then
      c.found:SetText(#order == 0 and "" or ((#order == 1 and Loc["1 section"] or (#order .. Loc[" sections"]))
        .. (#picks > 0 and Loc["  ·  arrows and Enter to jump to one"] or "")))
      c.none:SetShown(#order == 0)
      c.none:SetText((Loc["Nothing matches \"%s\".\nTry a word like nameplates, effects, chat or map."]):format(UI.Escape(c.query or "")))
    else
      c.found:SetText("")
      c.none:Hide()
    end
  end,
})

---------------------------------------------------------------------------
-- Kinship's own sections
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Choosing a colour (asked once, the first time the journal opens, and once
-- more for players who chose a style before there were colours). Picking a
-- swatch recolours Kinship straight away, so you see it before you go on;
-- Settings > Look changes it any time.
---------------------------------------------------------------------------
local Look = {}
K.LookChoice = Look

local WHITE = "Interface\\Buttons\\WHITE8X8"

-- Colour changes from the picker arrive many times a second while dragging;
-- the whole addon is repainted at most every tenth of a second.
local colorPending
local function SetColor(choice)
  S().uiColor = choice
  if colorPending then return end
  colorPending = true
  C_Timer.After(0.1, function()
    colorPending = nil
    UI:ApplyTheme()
  end)
end

-- A row of colour swatches: Default, your class colour, a few set colours
-- and one from the game's colour picker. Returns the row (with :Paint()).
local SWATCH = 22
local function ColorRow(parent)
  local row = CreateFrame("Frame", nil, parent)
  local swatches, x = {}, 0
  local function Add(isOn, rgb, onClick, label, body)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(SWATCH, SWATCH)
    b:SetPoint("TOPLEFT", x, 0)
    x = x + SWATCH + 6
    b.fill = b:CreateTexture(nil, "ARTWORK")
    b.fill:SetTexture(WHITE)
    b.fill:SetPoint("TOPLEFT", 3, -3); b.fill:SetPoint("BOTTOMRIGHT", -3, 3)
    b.edge = UI.Border(b)
    function b:Paint()
      local c = rgb()
      self.fill:SetVertexColor(c[1], c[2], c[3], 1)
      local u = K:Theme().ui
      self.edge:SetColor(u[1], u[2], u[3], isOn() and 1 or (self.hover and 0.6 or 0.2))
    end
    b:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    b:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    b:SetScript("OnClick", function()
      if SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
      onClick()
    end)
    UI.Tooltip(b, label, body)
    UI:OnTheme(function() b:Paint() end)
    swatches[#swatches + 1] = b
    return b
  end

  Add(function() return S().uiColor == nil end,
    function() return S().uiStyle == "kinship" and UI.KINSHIP_COLOR or UI.DEFAULT_COLOR end,
    function() SetColor(nil) end,
    Loc["Default"], Loc["The style's own colours."])
  for _, c in ipairs(UI.LOOK_COLORS) do
    Add(function() return S().uiColor == c.key end,
      function() return UI.ColorOf(c.key) end,
      function() SetColor(c.key) end,
      c.label)
  end
  local custom = Add(function() return type(S().uiColor) == "table" end,
    function()
      local saved = S().uiColor
      return type(saved) == "table" and saved or { 0.35, 0.35, 0.35 }
    end,
    function()
      local old = S().uiColor
      local c = UI.ColorOf(old) or UI.DEFAULT_COLOR
      UI.PickColor(c[1], c[2], c[3], function(r, g, b) SetColor({ r, g, b }) end, function() SetColor(old) end)
    end,
    Loc["Your own"], Loc["Choose any colour."])
  custom.plus = UI.Text(custom, "+", "Body", "fixed")
  custom.plus:SetPoint("CENTER", 0, 0)
  UI:OnTheme(function() custom.plus:SetShown(type(S().uiColor) ~= "table") end)

  row:SetSize(x - 6, SWATCH)
  function row:Paint() for _, b in ipairs(swatches) do b:Paint() end end
  return row
end

-- Blizzard (nil) is the default; "kinship" is the teal and cream style.
local STYLES = {
  { key = "blizzard", label = "Blizzard" },
  { key = "kinship", label = "Kinship" },
}
local function CurrentStyle() return S().uiStyle == "kinship" and "kinship" or "blizzard" end
local function SetStyle(key)
  S().uiStyle = key == "kinship" and "kinship" or nil
  UI:ApplyTheme()
end

local function BuildLook(host)
  local m = UI.Modal(host, 540, 290, function() Look.asker:Done() end)
  Look.asker = m
  local card = m.card
  local head = UI.Section(card, Loc["Before you begin"])
  head:SetPoint("TOPLEFT", 21, -15)
  local title = UI.Text(card, Loc["How should Kinship look?"], "Title", "text", 500)
  title:SetPoint("TOPLEFT", 20, -42)
  local sub = UI.Text(card, Loc["Pick one to see how it looks. You can change it later in Settings > Look."], "Small", "subtle", 500)
  sub:SetPoint("TOPLEFT", 20, -68)
  sub:SetSpacing(2)

  local styleLabel = UI.Text(card, Loc["Style"], "Body", "text")
  styleLabel:SetPoint("TOPLEFT", 20, -105)
  m.style = UI.Segments(card, STYLES, 100, SetStyle)
  m.style:SetPoint("TOPLEFT", 90, -100)
  local colorLabel = UI.Text(card, Loc["Colour"], "Body", "text")
  colorLabel:SetPoint("TOPLEFT", 20, -141)
  m.colors = ColorRow(card)
  m.colors:SetPoint("TOPLEFT", 90, -138)
  -- What's new is off unless wanted; asked here, once.
  m.news = UI.Toggle(card, Loc["Show what's new after big updates"],
    Loc["A short note listing the main changes. You can change this in Settings > Guides."],
    function() return K.WhatsNew ~= nil and K.WhatsNew:Enabled() end,
    function(v) if K.WhatsNew then K.WhatsNew:SetEnabled(v) end end, 500, true)
  m.news:SetPoint("TOPLEFT", 20, -180)

  local go = UI.Button(card, Loc["Continue"], 120, 26)
  go:SetPoint("BOTTOMRIGHT", -16, 14)
  go:SetScript("OnClick", function() m:Done() end)

  function m:Done()
    S().lookAsked, S().colorAsked = true, true
    self:Hide()
    local after = self.after
    self.after = nil
    if after then C_Timer.After(0.2, after) end
  end
  return m
end

function Look:NeedsAsking() return K.db ~= nil and not S().colorAsked end

-- host: the frame to cover (the journal); after(): what to do next.
function Look:Ask(host, after)
  local m = self.asker or BuildLook(host)
  m.after = after
  m.style:Select(CurrentStyle()); m.colors:Paint(); m.news:Refresh()
  m:Show()
end

K:RegisterSettings({ id = "look", title = Loc["Look"], order = 3,
    keywords = "theme style skin blizzard kinship teal cream colours color appearance window horde alliance faction class tint",
    build = function(card)
  card:Segments(Loc["Style"], STYLES, CurrentStyle, SetStyle)
  card:Note(Loc["Blizzard matches the game's own windows. Kinship uses teal and gold with cream pages."])
  card.EndRow()
  local label = UI.Text(card, Loc["Colour"], "Body", "text")
  label:SetPoint("TOPLEFT", 16, card.y - 4)
  local colors = ColorRow(card)
  colors:SetPoint("TOPLEFT", 100, card.y)
  local words = { Loc["Colour"], Loc["Default"], Loc["Your own"] }
  for _, c in ipairs(UI.LOOK_COLORS) do words[#words + 1] = c.label end
  card.items[#card.items + 1] = { widget = label, wide = colors, text = table.concat(words, " "), label = Loc["Colour"], fs = label }
  card.y = card.y - SWATCH - 14

  card:OnRefresh(function() colors:Paint() end)
  card:Note(Loc["Tints the window, its frame and the highlights."])
end })

-- How roleplay names look out in the world: chat, tooltips, nameplates,
-- unit frames, the target bar and the character window.
local function RefreshNames()
  if K.Plates then K.Plates:RefreshAll() end
  if K.UnitNames then K.UnitNames:Refresh() end
  if K.TargetBar and K.TargetBar.Update then K.TargetBar:Update() end
  if K.CharacterPanel and K.CharacterPanel.ApplyTitles then K.CharacterPanel:ApplyTitles() end
end

K:RegisterSettings({ id = "names", title = Loc["Names"], order = 8, keywords = "name names colour color character brackets",
    build = function(card)
  card:Toggle(Loc["Players' own name colours"], Loc["Shows roleplay names in the colour each player picked. Very dark colours are lightened. When off, or when a player picked none, names keep the game's colours."], {
    get = function() return S().ownNameColors ~= false end,
    set = function(v) S().ownNameColors = v; RefreshNames() end,
  })
  card:Toggle(Loc["Character name after roleplay names"], Loc["Shows the character name in grey brackets after roleplay names in chat, on unit frames, the target bar and the character window."], {
    get = function() return S().charNameBeside ~= false end,
    set = function(v) S().charNameBeside = v; RefreshNames() end,
  })
  card:Note(Loc["Tooltips always show the character name. Nameplates have their own setting under Nameplates."])
end })

K:RegisterSettings({ id = "chat", trp3 = "hide", title = Loc["Roleplay chat"], order = 10, build = function(card)
  card:Toggle(Loc["Roleplay names"], Loc["Shows roleplay names in chat."], "chatNames")
  card:Toggle(Loc["Colour emotes and speech"], Loc["Colours \"quotes\" in emotes and *actions* in speech."], "chatEmotes")
  card:Toggle(Loc["Dim (( out of character ))"], Loc["Greys out text inside (( double brackets ))."], "chatOOC")
  card:Toggle(Loc["NPC speech"], Loc["Type /e || Guard says: Halt! to speak as someone else."], "chatNPC")
  local note = card:Note("", 14)
  card:OnRefresh(function()
    local other = K.Comm:OtherRPAddon()
    note:SetText(other and (Loc["|cffe6a04c%s is also changing chat.|r You can turn it off under General."])
      :format(K.Import.Label(other)) or Loc["Works in say, yell, emote, party, raid, guild and whispers."])
  end)
end })

K:RegisterSettings({ id = "warfront", title = Loc["Warfront"], order = 20, build = function(card)
  card:Toggle(Loc["Battle toasts"], Loc["Shows a message after a win or loss in world PvP, and asks who killed you when you die. Not shown for duels or battlegrounds."], "warToasts")
  card:Toggle(Loc["Record battles in your Chronicle"], Loc["Adds world PvP wins and losses to your Chronicle."], "warChronicle")
  card:Toggle(Loc["Remember enemies you meet"], Loc["Saves enemy players you target or mouse over in your Sighted list."], "warSightings")
  card:Toggle(Loc["Rival line in tooltips"], Loc["Shows your score with a rival when you mouse over them."], "warTooltip")
  card:Toggle(Loc["Beside the PvP window"], Loc["Shows your record and recent rivals next to the PvP window."], "pvpCard")
  card:Toggle(Loc["Narrate parley for your side"], Loc["Adds a short emote of your own to each Parley emote."], "parleyNarrate")
end })

K:RegisterSettings({ id = "letters", title = Loc["Letters"], order = 30, build = function(card)
  card:Toggle(Loc["Only accept letters from my Kin"], Loc["Letters from anyone else are declined."], {
    get = function() return S().lettersFrom == "kin" end,
    set = function(v) S().lettersFrom = v and "kin" or "anyone" end,
  })
  card:Toggle(Loc["Show Kinship's boxes at the mailbox"], Loc["The Kinship letters box beside the mail window, and Keep it beside an open mail. When off, the box only shows while you have letters waiting to be posted."], {
    get = function() return S().mailBoxes ~= false end,
    set = function(v)
      S().mailBoxes = v
      if K.Post and K.Post.ApplyBoxes then K.Try("post boxes", K.Post.ApplyBoxes, K.Post) end
    end,
  })
end })

-- The game's Key Bindings, opened where Kinship's keys are (AddOns > Kinship RP).
local function OpenKeyBindings()
  if InCombatLockdown() then K:Print(Loc["Key bindings can't be opened in combat."]) return end
  local GS = rawget(_G, "Settings")
  if GS and GS.OpenToCategory and GS.KEYBINDINGS_CATEGORY_ID and pcall(GS.OpenToCategory, GS.KEYBINDINGS_CATEGORY_ID) then return end
  local load = (C_AddOns and C_AddOns.LoadAddOn) or rawget(_G, "LoadAddOn")
  if load then pcall(load, "Blizzard_BindingUI") end
  local kb = rawget(_G, "KeyBindingFrame")
  if kb then pcall(ShowUIPanel, kb) else K:Print(Loc["Open Key Bindings from the game menu, under AddOns > Kinship RP."]) end
end

K:RegisterSettings({ id = "general", title = Loc["General"], order = 90, keywords = "backup restore saved data key bindings keys",
    build = function(card)
  card:Toggle(Loc["Status button"], Loc["A small IC / LFRP / OOC button. Shift-drag to move it."], {
    get = function() return K.db.statusButton.shown and true or false end,
    set = function(v) K.db.statusButton.shown = v; K.StatusButton:Update() end,
  })
  card:Toggle(Loc["Minimap button"], Loc["Click to open the journal. Right-click for Settings."], {
    get = function() return not (K.db.minimap and K.db.minimap.hide) end,
    set = function(v) K:SetMinimapButton(v) end,
  })
  card:EndRow()
  local keys = card:Button(Loc["Key bindings"], OpenKeyBindings, 130)
  UI.Tooltip(keys, Loc["Key bindings"], Loc["Set keys for the journal, Parley wheel, dice, satchel, status and target profile. They're under AddOns > Kinship RP."])
  local kofi = UI.Button(card, Loc["Support Kinship on Ko-fi"], 200, 26)
  kofi:SetPoint("LEFT", keys, "RIGHT", 8, 0)
  kofi:SetScript("OnClick", function() if K.Support then K.Support:Show() end end)
  card.items[#card.items + 1] = { widget = kofi, text = function() return kofi:GetText() end, button = true }
  if K.Backup then K.Backup:AddSettings(card) end

  -- Other roleplay addons, last: their buttons only show while one is running
  local note = card:Note("", 28)
  local move = card:Button(Loc["Move to Kinship"], function() K.Import:Show(true) end, 160)
  local adds = UI.Button(card, Loc["What Kinship adds"], 170, 26)
  adds:SetScript("OnClick", function() if K.TRP3 then K.TRP3:Show() end end)
  card.items[#card.items + 1] = { widget = adds, text = function() return adds:GetText() end, button = true }
  card:OnRefresh(function()
    local other = K.Comm:OtherRPAddon()
    if K:Compat() then
      note:SetText((Loc["Running alongside Total RP 3, which handles %s. Move to Kinship to copy your profiles over and use Kinship on its own."])
        :format(K.TRP3 and K.TRP3.KEEPS or "your profile"))
    else
      note:SetText(other and (Loc["%s is still running. Copy your profiles into Kinship and turn it off."]):format(K.Import.Label(other))
        or Loc["Kinship is your only roleplay addon."])
    end
    move:SetShown(other ~= nil)
    adds:SetShown(K:Compat())
    adds:ClearAllPoints()
    if move:IsShown() then adds:SetPoint("LEFT", move, "RIGHT", 8, 0)
    else adds:SetPoint("TOPLEFT", move, "TOPLEFT") end
    -- Without either button, the card ends at the line above them
    card.fullH = card.fullH or card:GetHeight()
    card:SetHeight(card.fullH - ((move:IsShown() or adds:IsShown()) and 0 or (26 + 12)))
  end)
end })
