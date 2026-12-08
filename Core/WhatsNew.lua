-- Kinship RP: What's new. A short window, shown once when the journal opens
-- after a big update, listing the changes written below. Only what's listed
-- here is shown, not the whole changelog. Off unless the player turns it on:
-- the colour question in onboarding asks, and Settings > Guides has the switch.
--
-- Only big features get an entry (controller support, say), not every
-- release. Add one at the end of NOTES with the next id:
--   { id = 1, title = Loc["Controller support"], lines = { Loc["..."], Loc["..."] } },
-- Players see every entry they haven't seen yet (the newest three at most);
-- someone installing Kinship for the first time sees none.

local _, ns = ...
local Loc = ns.L
local K = ns.K
local UI = K.UI

local NOTES = {
}

local W, PAD, MAX_SHOWN = 460, 20, 3

local N = {}
K.WhatsNew = N

local function S() return K.db.settings end

local function Latest()
  local id = 0
  for _, note in ipairs(NOTES) do id = math.max(id, note.id) end
  return id
end

-- First login with this code: someone who already used Kinship sees the
-- notes; a new install starts with them all marked as seen.
K:On("LOGIN", function()
  local s = S()
  if s.notesSeen == nil then
    s.notesSeen = s.lookAsked and 0 or Latest()
  end
end)

local function Unseen()
  local list, seen = {}, S().notesSeen or Latest()
  for _, note in ipairs(NOTES) do
    if note.id > seen then list[#list + 1] = note end
  end
  table.sort(list, function(a, b) return a.id > b.id end)
  while #list > MAX_SHOWN do table.remove(list) end
  return list
end

function N:Enabled() return K.db ~= nil and S().whatsNew == true end

-- Turned on from Settings, only later updates are shown; turned on from the
-- onboarding question, this update's notes follow straight after.
function N:SetEnabled(on, onlyLater)
  S().whatsNew = on and true or nil
  if on and onlyLater then S().notesSeen = Latest() end
end

function N:NeedsShowing() return self:Enabled() and #Unseen() > 0 end

-- host: the frame to cover (the journal); after(): what to do next.
function N:Show(host, after)
  local notes = Unseen()
  if #notes == 0 then
    if after then after() end
    return
  end
  local m
  local function Done()
    S().notesSeen = Latest()
    m:Hide()
    if after then C_Timer.After(0.2, after) end
  end
  m = UI.Modal(host, W, 200, Done)
  local card = m.card
  local head = UI.Section(card, Loc["What's new"])
  head:SetPoint("TOPLEFT", PAD + 1, -15)

  local y = -44
  for i, note in ipairs(notes) do
    if i > 1 then y = y - 12 end
    local title = UI.Text(card, note.title, "Title", "text", W - PAD * 2)
    title:SetPoint("TOPLEFT", PAD, y)
    y = y - title:GetStringHeight() - 10
    for _, line in ipairs(note.lines) do
      local dot = card:CreateTexture(nil, "ARTWORK")
      dot:SetTexture("Interface\\Buttons\\WHITE8X8")
      dot:SetSize(4, 4)
      dot:SetPoint("TOPLEFT", PAD + 2, y - 6)
      UI:OnTheme(function(t) dot:SetVertexColor(unpack(t.heading)) end)
      local text = UI.Text(card, line, "Body", "text", W - PAD * 2 - 14)
      text:SetPoint("TOPLEFT", PAD + 14, y)
      text:SetSpacing(2)
      y = y - text:GetStringHeight() - 8
    end
  end

  local ok = UI.Button(card, Loc["Got it"], 120, 26)
  ok:SetPoint("BOTTOMRIGHT", -16, 14)
  ok:SetScript("OnClick", Done)
  card:SetHeight(-y + 14 + 26 + 14)
  m:Show()
end
