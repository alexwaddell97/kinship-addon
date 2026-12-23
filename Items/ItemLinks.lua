-- Kinship RP: item links in chat.
-- Like a real item link: shift-click a Kinship item (in your bags, the
-- satchel or the Workshop) while typing and "[Kinship item: Silver Locket]"
-- goes into the chat box. Everyone with Kinship sees it as a link in the
-- item's quality colour; hovering shows the item, clicking pins it like the
-- game's own item links, shift-clicking passes it on. Everyone else reads the
-- plain words.
-- The words carry no details, so the first time you hover someone's link your
-- client asks them for it by addon whisper (itemAsk / itemTell) and keeps the
-- answer, exactly as a design arrives with a traded item.
-- A link to a design the linker made can also hand out copies: see "Getting
-- a copy from a link" below.

local ADDON, ns = ...
local Loc = ns.L
local K = ns.K
local UI = K.UI
local Safe = K.Safe
local I = K.Items
local IL = { asked = {}, hooked = {}, copyReq = {}, queue = {}, sending = {} }
K.ItemLinks = IL
K.Net:Gate({ "itemAsk", "itemTell", "itemCopyAsk", "itemCopyAns" }, "inventory")

local LINK = "addon:" .. ADDON .. ":item:"
local FIND = "%[Kinship item: ([^%]|\n]+)%]"
local UNKNOWN_HEX = "5fc4b8"
local ASK_AGAIN = 30          -- seconds before asking the same person again
local KEEP_LINKED = 40        -- your most recent links remembered by name

local CHANNELS = {
  "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
  "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
  "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_INSTANCE_CHAT",
  "CHAT_MSG_INSTANCE_CHAT_LEADER",
}

local function On() return K.db and K.db.settings.chatLinks ~= false and K:ExtOn("inventory") end

-- An item name as it can travel in a token: no brackets, codes or line breaks.
local function CleanName(n)
  n = strtrim((tostring(n or ""):gsub("|", ""):gsub("[%[%]:]", ""):gsub("%c", "")))
  if n == "" or K.Cut(n, 60) ~= n then return nil end
  return n
end

local function Key(name) return (CleanName(name) or ""):lower() end

function IL.Token(name) return ("[Kinship item: %s]"):format(CleanName(name) or "?") end

---------------------------------------------------------------------------
-- Knowing which item a link means
---------------------------------------------------------------------------
-- Your recent links by name, so a question about one is answered with the
-- very item you linked even when two of yours share a name.
local function Linked()
  local key = K:CharKey()
  K.db.itemLinksOut = K.db.itemLinksOut or {}
  local box = K.db.itemLinksOut[key]
  if type(box) ~= "table" then box = {}; K.db.itemLinksOut[key] = box end
  return box
end

-- What others' links turned out to be: "sender\001name" -> item id.
local function Seen()
  K.db.itemLinksSeen = K.db.itemLinksSeen or {}
  return K.db.itemLinksSeen
end

local function ByName(list, key)
  for _, def in pairs(list or {}) do
    if type(def) == "table" and Key(def.name) == key then return def end
  end
end

-- One of yours by name: a link you made, a design, something in your bags,
-- then anything you've come to know (passing on someone else's link).
function IL:Mine(name)
  local key = Key(name)
  if key == "" then return nil end
  local id = Linked()[key]
  local def = id and I:Get(id.id)
  if def then return def end
  def = ByName(K.db.itemDefs, key)
  if def then return def end
  for _, slot in pairs(I:Bag()) do
    local d = slot and I:Get(slot.def)
    if d and Key(d.name) == key then return d end
  end
  return ByName(K.db.itemCache, key)
end

function IL:Resolve(sender, name)
  if not sender or K:IsMe(sender) then return self:Mine(name) end
  local id = Seen()[sender .. "\001" .. Key(name)]
  return id and I:Get(id) or nil
end

---------------------------------------------------------------------------
-- Making a link
---------------------------------------------------------------------------
local function ActiveEditBox()
  return K.ChatLinks and K.ChatLinks.ActiveEditBox and K.ChatLinks.ActiveEditBox()
end

-- Shift-click on an item: if you're typing, link it and return true (the
-- click is then used up, as with the game's own items).
function IL:TryLink(item)
  if not On() or not IsShiftKeyDown() then return false end
  local def = type(item) == "table" and item or I:Get(item)
  local eb = ActiveEditBox()
  if not (def and eb and eb.Insert) then return false end
  local name = CleanName(def.name)
  if not name then return false end
  local box = Linked()
  box[name:lower()] = { id = def.id, t = time() }
  -- Keep only the most recent few
  local n, oldest, oldKey = 0, math.huge, nil
  for k, v in pairs(box) do
    n = n + 1
    if (v.t or 0) < oldest then oldest, oldKey = v.t or 0, k end
  end
  if n > KEEP_LINKED and oldKey then box[oldKey] = nil end
  eb:Insert(IL.Token(name))
  return true
end

---------------------------------------------------------------------------
-- Asking for an item you haven't seen
---------------------------------------------------------------------------
function IL:Ask(sender, name)
  local k = sender .. "\001" .. Key(name)
  local at = self.asked[k]
  if at and GetTime() - at < ASK_AGAIN then return at end
  self.asked[k] = GetTime()
  K.Net:Send("itemAsk", { name = CleanName(name) }, "WHISPER", sender)
  return self.asked[k]
end

K.Net:On("itemAsk", function(msg, sender)
  if not On() or type(msg.name) ~= "string" then return end
  local def = IL:Mine(msg.name)
  K.Net:Send("itemTell", { name = CleanName(msg.name), d = def and I:Pack(def.id) or nil }, "WHISPER", sender)
end)

K.Net:On("itemTell", function(msg, sender)
  if not On() or type(msg.name) ~= "string" then return end
  local k = sender .. "\001" .. Key(msg.name)
  IL.asked[k] = nil
  local def = msg.d and I:Learn(msg.d)
  if def then Seen()[k] = def.id else IL.missing = IL.missing or {}; IL.missing[k] = true end
  IL:Repaint(sender, msg.name)
end)

---------------------------------------------------------------------------
-- Getting a copy from a link
---------------------------------------------------------------------------
-- When the item behind a link is the linker's own design, the pinned link
-- has a "Get a copy" button. Your client asks theirs (itemCopyAsk). Theirs
-- makes one fresh copy and offers it through Trade.lua (from "mint", so
-- nothing leaves their bags), and yours takes it without a prompt because
-- you asked. Each design says whether that's allowed: def.copies is nil
-- (anyone may), "ask" (the creator says yes or no each time) or "off".
-- One copy per person per design a day. A burst of asks waits in a queue
-- and the copies go out a couple of seconds apart.
--   itemCopyAsk  viewer -> linker  { id, r }       r = the viewer's request id
--   itemCopyAns  linker -> viewer  { id, r, st }   st = "wait", "ask", or why not
local COPY_GAP = 2          -- seconds between copies sent from the queue
local COPY_QUEUE = 40       -- asks waiting at once; more are turned away
local COPY_ASK_WAIT = 45    -- how long an ask waits for the creator's answer
local COPY_DAY = 86400      -- one copy per person per design in this time
local COPY_GIVE_UP = 120    -- the viewer stops waiting after this long without news
local COPY_RETRY = 10       -- tries while they're still answering another offer from you

local COPY_NO = {
  off = Loc["%s doesn't hand out copies of that item."],
  limit = Loc["You've already had a copy of that from %s today."],
  busy = Loc["%s is handing out a lot of copies. Try again in a minute."],
  refused = Loc["%s said no to a copy."],
  noanswer = Loc["%s didn't answer."],
  gone = Loc["%s can't hand out copies of that item."],
}

local function CopyKey(sender, id) return (K.NameKey(sender) or "") .. "\001" .. id end

-- Can you ask for a copy? Only of the linker's own design, while they allow it.
local function CanCopy(sender, def)
  if not def or K:IsMe(sender) or def.copies == "off" or I:IsMine(def.id) then return false end
  local made = def.creator ~= "" and K.NameKey(def.creator)
  return made ~= nil and made == K.NameKey(sender)
end

-- The creator's side ------------------------------------------------------
-- One of your designs, made by this character and linked in chat lately.
local function Copyable(id)
  local def = I:IsMine(id) and I:Get(id)
  if not def or K.NameKey(def.creator) ~= K.NameKey(K:MyName()) then return nil end
  for _, v in pairs(Linked()) do
    if type(v) == "table" and v.id == id then return def end
  end
end

-- Copies handed out: [design id][name key] = when.
local function Given()
  K.db.linkCopies = K.db.linkCopies or {}
  return K.db.linkCopies
end

local function GivenToday(id, who)
  local t = Given()[id] and Given()[id][who]
  return t ~= nil and time() - t < COPY_DAY
end

local function Answer(q, st)
  K.Net:Send("itemCopyAns", { id = q.id, r = q.r, st = st }, "WHISPER", q.sender)
end

-- Ask the creator about a design set to "ask".
local function AskMe(q)
  local def = I:Get(q.id)
  UI.Toast({
    icon = def and I.IconTexture(def.icon) or I.DEFAULT_ICON, iconCoords = { 0.08, 0.92, 0.08, 0.92 },
    title = (Loc["%s asks for a copy"]):format(I.Short(q.sender)),
    text = I:Label(def) .. "\n" .. Loc["From your chat link. A new copy is made for them, so your bags don't change."],
    color = def and I.Quality(def.quality).color or nil, duration = COPY_ASK_WAIT - 2, sound = "TELL_MESSAGE",
    actions = { { label = Loc["Refuse"], fn = function() q.ok = false; IL:Pump() end },
                { label = Loc["Allow"], fn = function() q.ok = true; IL:Pump() end } },
  })
  C_Timer.After(COPY_ASK_WAIT, function()
    if q.ok == nil then q.ok, q.why = false, "noanswer"; IL:Pump() end
  end)
end

local function Drop(q)
  for i, x in ipairs(IL.queue) do
    if x == q then table.remove(IL.queue, i) return end
  end
end

local function Later()
  IL.nextAt = GetTime() + COPY_GAP
  C_Timer.After(COPY_GAP, function() IL:Pump() end)
end

-- Send the next copy in the queue, if it's time.
function IL:Pump()
  if self.nextAt and GetTime() < self.nextAt then return end
  local q = self.queue[1]
  if not q then return end
  if q.ask and q.ok == nil then
    if not q.asked then q.asked = true; AskMe(q) end
    return
  end
  Drop(q)
  local def = Copyable(q.id)
  if q.ok == false then
    Answer(q, q.why or "refused")
  elseif not def or not On() then
    Answer(q, "gone")
  elseif def.copies == "off" then
    Answer(q, "off")
  elseif K.Trade:PendingTo(q.sender) and (q.tries or 0) < COPY_RETRY then
    -- They're still answering another offer from you: back of the queue.
    q.tries = (q.tries or 0) + 1
    self.queue[#self.queue + 1] = q
    return Later()
  else
    local o = K.Trade:Offer(q.sender, { { id = q.id, n = 1 } }, { src = "mint", req = q.r, quiet = true, batch = true })
    if o then
      o.copy = true
      self.sending[q.k] = o
      return Later()
    end
    Answer(q, "busy")
  end
  return self:Pump()
end

K.Net:On("itemCopyAsk", function(msg, sender, channel)
  if channel ~= "WHISPER" or not On() or K:IsIgnored(sender) then return end
  if type(msg.id) ~= "string" or #msg.id > I.MAX.id or type(msg.r) ~= "string" or #msg.r > 24 then return end
  local who = K.NameKey(sender)
  if not who then return end
  local q = { id = msg.id, r = msg.r, sender = sender, who = who, k = who .. "\001" .. msg.id }
  local def = Copyable(msg.id)
  if not def then Answer(q, "gone") return end
  if def.copies == "off" then Answer(q, "off") return end
  if GivenToday(def.id, who) then Answer(q, "limit") return end
  local out = IL.sending[q.k]
  if out and out.state == "pending" then return end   -- one is on its way already
  for _, old in ipairs(IL.queue) do
    if old.k == q.k then
      -- Asked again: keep its place in the queue
      old.r, old.sender = msg.r, sender
      Answer(old, (old.ask and old.ok == nil) and "ask" or "wait")
      return
    end
  end
  if #IL.queue >= COPY_QUEUE then Answer(q, "busy") return end
  q.ask = def.copies == "ask"
  IL.queue[#IL.queue + 1] = q
  Answer(q, q.ask and "ask" or "wait")
  IL:Pump()
end)

-- A copy went (or didn't): count it towards their one a day.
K:On("TRADE", function(o)
  if not (o and o.copy) or o.state == "pending" then return end
  for k, out in pairs(IL.sending) do
    if out == o then IL.sending[k] = nil end
  end
  if o.state == "done" and not o.counted then
    o.counted = true
    local id = o.items[1] and o.items[1].id
    if not id then return end
    local g = Given()
    g[id] = g[id] or {}
    g[id][o.key] = time()
    K:Print((Loc["Sent a copy of %s to %s."]):format(I:Label(I:Get(id)), I.Short(o.to)))
  end
end)

-- The viewer's side -------------------------------------------------------
function IL:AskCopy(sender, def)
  if not CanCopy(sender, def) then return end
  local k = CopyKey(sender, def.id)
  if self.copyReq[k] then return end
  if not K.Net:Ready() then I.Error(Loc["Kinship can't send messages right now."]) return end
  local p = { r = ("%d%04d"):format(time() % 1000000, math.random(0, 9999)), at = GetTime(), st = "sent",
              sender = sender, id = def.id }
  self.copyReq[k] = p
  K.Net:Send("itemCopyAsk", { id = def.id, r = p.r }, "WHISPER", sender)
  local function check()
    if self.copyReq[k] ~= p or p.st == "got" or p.st == "limit" then return end
    local quiet = GetTime() - p.at
    if quiet < COPY_GIVE_UP then C_Timer.After(COPY_GIVE_UP - quiet, check) return end
    self.copyReq[k] = nil
    I.Error(COPY_NO.noanswer:format(I.Short(sender)))
    self:RepaintCopy()
  end
  C_Timer.After(COPY_GIVE_UP, check)
  self:RepaintCopy()
end

-- Is this offer the copy you asked for? Exactly one of that design.
function IL:ExpectsCopy(sender, req, entries)
  local from = K.NameKey(sender)
  for _, p in pairs(self.copyReq) do
    if p.r == req and (p.st == "sent" or p.st == "wait" or p.st == "ask") and K.NameKey(p.sender) == from then
      local e = entries[1]
      return #entries == 1 and e.n == 1 and e.def.id == p.id
    end
  end
  return false
end

function IL:CopyReceived(sender, req, r)
  local from = K.NameKey(sender)
  for k, p in pairs(self.copyReq) do
    if p.r == req and K.NameKey(p.sender) == from then
      if r.state == "accepted" then
        p.st = "got"
        K:Print((Loc["You got a copy of %s from %s."]):format(I:Label(I:Get(p.id)), I.Short(sender)))
      else
        self.copyReq[k] = nil   -- no room: Trade has said so, and you can ask again
      end
    end
  end
  self:RepaintCopy()
end

K.Net:On("itemCopyAns", function(msg, sender, channel)
  if channel ~= "WHISPER" or type(msg.id) ~= "string" or type(msg.st) ~= "string" then return end
  local k = CopyKey(sender, msg.id)
  local p = IL.copyReq[k]
  if not p or p.r ~= msg.r or p.st == "got" then return end
  if msg.st == "wait" or msg.st == "ask" then
    p.st, p.at = msg.st, GetTime()
  elseif msg.st == "limit" then
    p.st = "limit"
    I.Error(COPY_NO.limit:format(I.Short(sender)))
  else
    IL.copyReq[k] = nil
    I.Error((COPY_NO[msg.st] or COPY_NO.gone):format(I.Short(sender)))
  end
  IL:RepaintCopy()
end)

-- The button on a pinned link: its words, and whether it can be clicked.
local function CopyLabel(p, def)
  if not p then return def.copies == "ask" and Loc["Ask for a copy"] or Loc["Get a copy"], true end
  if p.st == "got" then return Loc["You have a copy"], false end
  if p.st == "limit" then return Loc["One copy a day"], false end
  if p.st == "ask" then return Loc["Waiting for an answer..."], false end
  return Loc["Asking..."], false
end

local function HideCopyButton()
  local b = IL.copyBtn
  if not b or not b:IsShown() then return end
  b:Hide()
  if ItemRefTooltip and ItemRefTooltip.SetMinimumWidth then ItemRefTooltip:SetMinimumWidth(0) end
end

-- After filling a pinned link's tooltip: add the button when a copy can be had.
function IL:CopyButton(tt, sender, name)
  local def = self:Resolve(sender, name)
  if not (On() and CanCopy(sender, def)) then HideCopyButton() return end
  local b = self.copyBtn
  if not b then
    b = UI.Button(tt, "", 160, 22)
    b:SetScript("OnClick", function(btn) IL:AskCopy(btn.sender, btn.def) end)
    UI.Tooltip(b, Loc["Get a copy"], Loc["Asks them for a copy of their item. It goes straight into your bags."])
    tt:HookScript("OnHide", HideCopyButton)
    if tt:HasScript("OnTooltipCleared") then tt:HookScript("OnTooltipCleared", HideCopyButton) end
    self.copyBtn = b
  end
  b.sender, b.def = sender, def
  local text, enabled = CopyLabel(self.copyReq[CopyKey(sender, def.id)], def)
  b:SetText(text)
  b:SetEnabled(enabled)
  if tt.SetMinimumWidth then tt:SetMinimumWidth(180) end
  tt:AddLine(" ")
  tt:AddLine(" ")
  b:ClearAllPoints()
  b:SetPoint("BOTTOMLEFT", tt, "BOTTOMLEFT", 10, 10)
  b:SetPoint("BOTTOMRIGHT", tt, "BOTTOMRIGHT", -10, 10)
  b:Show()
end

---------------------------------------------------------------------------
-- In chat
---------------------------------------------------------------------------
local function Format(name, sender)
  name = CleanName(name)
  if not name or not sender then return nil end
  local def = IL:Resolve(sender, name)
  local hex = def and UI.Hex(I.Quality(def.quality).color) or UNKNOWN_HEX
  return ("|cff%s|H%s%s:%s|h[%s]|h|r"):format(hex, LINK, sender, name, name)
end

local function Filter(_, event, msg, sender, ...)
  if not On() then return false end
  if not Safe(msg) or type(msg) ~= "string" or not msg:find("[Kinship item:", 1, true) then return false end
  if not Safe(sender) or type(sender) ~= "string" then return false end
  -- A whisper you sent names who it went to; the item is yours
  local owner = event == "CHAT_MSG_WHISPER_INFORM" and K:MyName() or sender
  msg = msg:gsub(FIND, function(name) return Format(name, owner) end)
  return false, msg, sender, ...
end

-- sender, name from one of our links, or nil when it's someone else's link.
local function Parse(link)
  if type(link) ~= "string" or not Safe(link) or link:sub(1, #LINK) ~= LINK then return nil end
  local sender, name = link:sub(#LINK + 1):match("^([^:]+):(.+)$")
  if sender and CleanName(name) then return sender, CleanName(name) end
end

local function Fill(tt, sender, name)
  local def = IL:Resolve(sender, name)
  if def then
    I:FillTooltip(tt, def)
    return
  end
  tt:SetText(name, 0.37, 0.77, 0.72)
  local k = sender .. "\001" .. Key(name)
  if IL.missing and IL.missing[k] then
    tt:AddLine(I.Short(sender) .. Loc[" no longer has this item."], 0.62, 0.62, 0.62, true)
  elseif not K.Net:Ready() then
    tt:AddLine(Loc["Its details haven't reached you."], 0.62, 0.62, 0.62, true)
  else
    local at = IL:Ask(sender, name)
    tt:AddLine(GetTime() - at < 8 and (Loc["Asking "] .. I.Short(sender) .. Loc[" about it…"])
      or (I.Short(sender) .. Loc[" hasn't answered. They may be away."]), 0.62, 0.62, 0.62, true)
  end
end

-- An answer arrived: redraw whichever tooltip is showing that link.
function IL:Repaint(sender, name)
  local k = sender .. "\001" .. Key(name)
  if self.hover and self.hover.k == k and GameTooltip:IsOwned(self.hover.frame) then
    GameTooltip:ClearLines()
    Fill(GameTooltip, sender, name)
    GameTooltip:Show()
  end
  if self.pinned == k and ItemRefTooltip and ItemRefTooltip:IsShown() then
    ItemRefTooltip:ClearLines()
    Fill(ItemRefTooltip, sender, name)
    self:CopyButton(ItemRefTooltip, sender, name)
    ItemRefTooltip:Show()
  end
end

-- Where a copy you asked for stands changed: redraw the pinned link's button.
function IL:RepaintCopy()
  local at = self.pinnedAt
  if at then self:Repaint(at.sender, at.name) end
end

local function Hover(frame, link)
  local sender, name = Parse(link)
  if not sender or K:IsIgnored(sender) then return end
  GameTooltip:SetOwner(frame, "ANCHOR_CURSOR")
  Fill(GameTooltip, sender, name)
  if On() and CanCopy(sender, IL:Resolve(sender, name)) then
    GameTooltip:AddLine(Loc["Click the link to get a copy."], 0.55, 0.80, 1, true)
  end
  GameTooltip:Show()
  IL.hover = { k = sender .. "\001" .. Key(name), frame = frame }
end

local lastLink, lastAt
local function OnLink(link)
  local sender, name = Parse(link)
  if not sender then return end
  if lastLink == link and lastAt and GetTime() - lastAt < 0.3 then return end
  lastLink, lastAt = link, GetTime()
  if IsShiftKeyDown() then
    -- Pass it on: swap any raw hyperlink the game dropped in for the plain words.
    C_Timer.After(0, function()
      local eb = ActiveEditBox()
      if not eb then return end
      local text = eb:GetText() or ""
      local fixed, n = text:gsub("|c%x%x%x%x%x%x%x%x|Haddon:[^|]*:item:[^|]*|h.-|h|r", IL.Token(name))
      if n > 0 then eb:SetText(fixed) else eb:Insert(IL.Token(name)) end
      local def = IL:Resolve(sender, name)
      if def then Linked()[Key(name)] = { id = def.id, t = time() } end
    end)
    return
  end
  if K:IsIgnored(sender) or not ItemRefTooltip then return end
  local k = sender .. "\001" .. Key(name)
  if IL.pinned == k and ItemRefTooltip:IsShown() then ItemRefTooltip:Hide() return end
  ShowUIPanel(ItemRefTooltip)
  if not ItemRefTooltip:IsShown() then ItemRefTooltip:SetOwner(UIParent, "ANCHOR_PRESERVE") end
  ItemRefTooltip:ClearLines()
  Fill(ItemRefTooltip, sender, name)
  IL:CopyButton(ItemRefTooltip, sender, name)
  ItemRefTooltip:Show()
  IL.pinned = k
  IL.pinnedAt = { sender = sender, name = name }
end

local function HookFrames()
  for i = 1, (NUM_CHAT_WINDOWS or 10) do
    local f = _G["ChatFrame" .. i]
    if f and not IL.hooked[f] then
      IL.hooked[f] = true
      f:HookScript("OnHyperlinkEnter", function(self, link) K.Try("item links", Hover, self, link) end)
      f:HookScript("OnHyperlinkLeave", function()
        if IL.hover then IL.hover = nil; GameTooltip:Hide() end
      end)
    end
  end
end

K:On("LOGIN", function()
  -- Others' links are only remembered to save asking again; let a big pile go
  local n = 0
  for _ in pairs(Seen()) do n = n + 1 end
  if n > 400 then K.db.itemLinksSeen = {} end
  -- Copies handed out more than a day ago no longer count
  for id, list in pairs(Given()) do
    if type(list) == "table" then
      for who, t in pairs(list) do
        if type(t) ~= "number" or time() - t >= COPY_DAY then list[who] = nil end
      end
    end
    if type(list) ~= "table" or next(list) == nil then Given()[id] = nil end
  end
  local util = type(ChatFrameUtil) == "table" and ChatFrameUtil or nil
  local add = (util and util.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
  if type(add) == "function" then
    for _, e in ipairs(CHANNELS) do pcall(add, e, Filter) end
  end
  if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("SetItemRef", function(_, link) K.Try("item links", OnLink, link) end, IL)
  end
  if type(SetItemRef) == "function" then
    hooksecurefunc("SetItemRef", function(link) K.Try("item links", OnLink, link) end)
  end
  -- The game pinned one of its own links: ours (and its copy button) is gone.
  if ItemRefTooltip and ItemRefTooltip.SetHyperlink then
    hooksecurefunc(ItemRefTooltip, "SetHyperlink", function() IL.pinned = nil; HideCopyButton() end)
  end
  K.Try("item links", HookFrames)
end)
