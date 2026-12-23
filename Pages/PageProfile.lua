-- Kinship RP: Profile page (edit your own character).

local _, ns = ...
local Loc = ns.L
local K = ns.K
local UI = K.UI

StaticPopupDialogs["KINSHIPRP_NEW_PROFILE"] = {
  text = Loc["Name your new profile:"],
  button1 = OKAY or "OK", button2 = CANCEL or Loc["Cancel"],
  hasEditBox = true, maxLetters = 24,
  OnAccept = function(self, copy)
    local eb = self.editBox or self.EditBox or (self.GetEditBox and self:GetEditBox())
    if eb and not K:NewProfile(eb:GetText(), copy) then K:Print(Loc["That name is empty or already used."]) end
  end,
  EditBoxOnEnterPressed = function(self)
    local parent = self:GetParent()
    if not K:NewProfile(self:GetText(), parent.data) then K:Print(Loc["That name is empty or already used."]) end
    parent:Hide()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

StaticPopupDialogs["KINSHIPRP_DELETE_PROFILE"] = {
  text = Loc["Delete the profile \"%s\"? This can't be undone."],
  button1 = DELETE or "Delete", button2 = CANCEL or Loc["Cancel"],
  OnAccept = function(_, name) K:DeleteProfile(name) end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

local SECTIONS = {
  { key = "identity",    label = Loc["Identity"],    hint = Loc["Who your character is, beyond the name the game gives them."] },
  { key = "appearance",  label = Loc["Appearance"],  hint = Loc["How others see your character: build, face, clothing, the way they carry themselves."] },
  { key = "personality", label = Loc["Personality"], hint = Loc["Temperament, habits, what they care about, how they treat others."] },
  { key = "history",     label = Loc["History"],     hint = Loc["Where they come from and what brought them here. Write as much or as little as you like."] },
  { key = "boundaries",  label = Loc["Boundaries"],  hint = Loc["What your character can go through in a story with you. \"Ask\" means check with you out of character first."] },
}

-- Other pages open the profile at a section with K:OpenProfileSection("boundaries").
local wantSection
function K:OpenProfileSection(key)
  wantSection = key
  if K.Journal then K.Journal:Open("profile") end
end

K:RegisterPage({
  id = "profile", trp3 = "hide", title = Loc["Profile"], heading = Loc["Your character"],
  subtitle = Loc["What others see when they look closer. Saved as you type."],

  build = function(c)
    local fields = {}
    c.fields = fields

    -- Top strip: name preview, status, profile switcher -------------------
    c.name = UI.Text(c, "", "GameFontNormalHuge", "deskHeading", 290)
    c.name:SetWordWrap(false)
    c.name:SetPoint("TOPLEFT", 4, -2)
    c.epithet = UI.Text(c, "", "GameFontHighlight", "deskAccent")
    c.epithet:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)

    c.gem = UI.Gem(c, 16)
    c.status = UI.Segments(c, {
      { key = "ic", label = Loc["In Character"] }, { key = "lfrp", label = Loc["Looking for RP"] }, { key = "ooc", label = Loc["Out of Character"] },
    }, 106, function(key) K:SetStatus(key) end)
    c.status:Fit(106)   -- "Out of Character" needs a little more than 106
    c.status:SetPoint("TOPRIGHT", 0, 0)
    local statusLabel = UI.Text(c, Loc["Status"], "GameFontNormalSmall", "deskSubtle")
    statusLabel:SetPoint("RIGHT", c.status, "LEFT", -10, 0)
    c.gem:SetPoint("RIGHT", statusLabel, "LEFT", -5, 0)

    c.profileBtn = UI.Button(c, "", 160, 24)
    c.profileBtn:SetPoint("TOPRIGHT", -106, -30)
    c.profileBtn:SetScript("OnClick", function(self)
      UI.Menu(self, function(root)
        root:CreateTitle(Loc["Profiles"])
        local active = K:MyProfiles().active
        for _, name in ipairs(K:ProfileNames()) do
          root:CreateRadio(name, function() return name == K:MyProfiles().active end, function() K:SwitchProfile(name) end)
        end
        root:CreateDivider()
        root:CreateButton(Loc["New blank profile..."], function() StaticPopup_Show("KINSHIPRP_NEW_PROFILE", nil, nil, false) end)
        root:CreateButton(Loc["Copy this profile..."], function() StaticPopup_Show("KINSHIPRP_NEW_PROFILE", nil, nil, true) end)
        root:CreateButton(Loc["Delete \""] .. active .. "\"", function() StaticPopup_Show("KINSHIPRP_DELETE_PROFILE", active, nil, active) end)
      end)
    end)
    UI.Tooltip(c.profileBtn, Loc["Profiles"], Loc["Keep separate profiles for different stories, and switch between them in one click."])

    c.exp = UI.Button(c, "", 140, 24)
    c.exp:SetPoint("TOPRIGHT", -272, -30)
    c.exp:SetScript("OnClick", function(self) if K.Experience then K.Experience:Menu(self) end end)
    UI.Tooltip(c.exp, Loc["Roleplay experience"], "How much you've roleplayed, so others know what to expect. "
      .. "New roleplayers and those happy to help them show it in their tooltips.")

    local preview = UI.Button(c, Loc["Preview"], 100, 24)
    c.preview = preview
    preview:SetPoint("TOPRIGHT", 0, -30)
    preview:SetScript("OnClick", function() K.Viewer:ShowSelf() end)
    UI.Tooltip(preview, Loc["Preview"], Loc["See your profile the way other players will."])

    -- Left: the details ------------------------------------------------------
    local left = UI.Panel(c)
    left:SetPoint("TOPLEFT", 0, -58)
    left:SetSize(318, 408)
    local lh = UI.Section(left, Loc["Details"])
    lh:SetPoint("TOPLEFT", 19, -13)

    local function add(key, label, x, y, w, max)
      local f = UI.Field(left, label, w, max, function(text) K:SetField(key, text) end)
      f:SetPoint("TOPLEFT", x, y)
      fields[key] = f.edit
      return f
    end
    -- A labelled box of a few lines, for fields that may hold line breaks
    -- (Currently and the OOC note: Total RP 3 lets players write several lines).
    local function addLines(parent, key, label, x, y, w, max)
      local l = UI.Text(parent, label, "Label", "subtle")
      l:SetPoint("TOPLEFT", x + 1, y)
      local a = UI.TextArea(parent, w, 62, max, function(text) K:SetField(key, text) end)
      a:SetPoint("TOPLEFT", x, y - 14)
      fields[key] = a.edit
      return a
    end
    local L, R, FW, HW = 12, 162, 294, 144
    add("epithet",   Loc["Epithet  (e.g. \"the Wanderer\")"], L, -38,  FW, 40):Info(Loc["Epithet"],
      "A short line that follows your name, like \"the Wanderer\" or \"Captain of the Watch\". "
      .. "It shows under your name on your tooltip, your profile and roleplay nameplates.")
    add("glance",    "At a glance",                      L, -80,  FW, 255):Info("At a glance",
      Loc["A sentence or two on what people notice first about your character. It sits near the top of your profile."])
    add("pronouns",  Loc["Pronouns"],                         L, -122, HW, 20)
    add("age",       Loc["Age"],                              R, -122, HW, 20)
    add("height",    Loc["Height"],                           L, -164, HW, 20)
    add("home",      Loc["Home"],                             R, -164, HW, 40)
    add("house", Loc["House (family name)"],                  L, -206, FW, 30):Info(Loc["House"],
      "Characters who share a family name can belong to the same house. "
      .. "This starts as your character's last name, but you can change it.")
    add("motto",     Loc["Motto"],                            L, -248, FW, 90)
    addLines(left, "currently", Loc["Currently"],             L, -290, FW, 255)
    local hint = UI.Text(left, Loc["\"Currently\" shows on your tooltip. Use it for what your character is doing right now."],
      "GameFontHighlightSmall", "subtle", 290)
    hint:SetPoint("TOPLEFT", 14, -372)
    hint:SetSpacing(2)

    -- Right: the longer writing ----------------------------------------------
    local right = UI.Panel(c)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 8, 0)
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    c.section = "identity"
    c.sectionTabs = UI.Segments(right, SECTIONS, 68, function(key) c.section = key; c:LoadSection() end)
    c.sectionTabs:FitTo(342)   -- the panel's width inside its margins; five tabs must fit whatever the font
    c.sectionTabs:SetPoint("TOPLEFT", 14, -12)
    c.sectionHint = UI.Text(right, "", "GameFontHighlightSmall", "subtle", 340)
    c.sectionHint:SetPoint("TOPLEFT", 16, -44)
    c.area = UI.TextArea(right, 344, 286, 20000, function(text) K:SetField(c.section, text) end)
    c.area:SetPoint("TOPLEFT", 14, -72)
    c.count = UI.Text(right, "", "GameFontHighlightSmall", "subtle")
    c.count:SetPoint("TOPRIGHT", c.area, "BOTTOMRIGHT", -2, -4)   -- its own line: beside the toolbar there isn't room
    c.area.edit:HookScript("OnTextChanged", function(self)
      c.count:SetText((Loc["%d letters"]):format(self:GetNumLetters()))
    end)
    if K.Markup then
      c.toolbar = K.Markup:Toolbar(right, c.area.edit)
      c.toolbar:SetPoint("BOTTOMLEFT", 14, 8)
    end

    -- Identity: the fields that make up a full roleplay name and background
    local id = CreateFrame("Frame", nil, right)
    id:SetPoint("TOPLEFT", 14, -72)
    id:SetPoint("BOTTOMRIGHT", -14, 12)
    c.identity = id
    local IW, HW2 = 342, 166
    local function addId(key, label, x, y, w, max)
      local f = UI.Field(id, label, w, max, function(text) K:SetField(key, text) end)
      f:SetPoint("TOPLEFT", x, y)
      fields[key] = f.edit
      return f
    end
    addId("rpName",     Loc["Full name  (leave empty to use your character's)"], 0, 0,    IW, 60):Info(Loc["Full name"],
      Loc["The name other players see, surname and all. Leave it empty and your character's own name is used."])
    addId("prefix",     Loc["Title  (e.g. \"Lord\")"],                            0, -42,  HW2, 30):Info(Loc["Title"],
      "A word that goes in front of your name, like \"Lord\" or \"Sergeant\". "
      .. "For a line after your name, use Epithet.")
    addId("nickname",   Loc["Nickname"],                                          176, -42, HW2, 40):Info(Loc["Nickname"],
      Loc["What friends call your character. It shows on your profile and never replaces your name."])
    addId("race",       Loc["Race"],                                              0, -84,  HW2, 40)
    addId("class",      Loc["Class or calling"],                                  176, -84, HW2, 40):Info(Loc["Class or calling"],
      Loc["What your character does in the story, if that isn't their class, like \"Herbalist\" or \"Sellsword\"."])
    addId("eyes",       Loc["Eyes"],                                              0, -126, HW2 - 28, 40)
    -- Eye colour: a round swatch after the Eyes field. Right-click clears it.
    local function SetEyeColor(col)
      K:Profile().eyeColor = col and { col[1], col[2], col[3] } or nil
      K:Fire("PROFILE")
    end
    local eye = CreateFrame("Button", nil, id)
    eye:SetSize(22, 22)
    eye:SetPoint("TOPLEFT", HW2 - 24, -126 - 14)
    eye:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    eye.ring = UI.Circle(eye, 22, "ARTWORK", 0)
    eye.ring:SetPoint("CENTER")
    eye.dot = UI.Circle(eye, 16, "ARTWORK", 1)
    eye.dot:SetPoint("CENTER")
    function eye:Paint()
      local t = K:Theme()
      local r, g, b
      if K.Persona then r, g, b = K.Persona.EyeColor(K:Profile()) end
      local edge = self.hover and t.accent or t.panelEdge
      self.ring:SetVertexColor(edge[1], edge[2], edge[3], self.hover and 1 or 0.6)
      self.dot:SetShown(r ~= nil)
      if r then self.dot:SetVertexColor(r, g, b, 1) end
    end
    eye:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    eye:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    eye:SetScript("OnClick", function(_, button)
      if button == "RightButton" then SetEyeColor(nil); return end
      local p = K:Profile()
      local old = p.eyeColor and CopyTable(p.eyeColor) or nil
      local r, g, b = K.Persona.EyeColor(p)
      if not r then r, g, b = 0.45, 0.55, 0.65 end
      UI.PickColor(r, g, b, function(nr, ng, nb) SetEyeColor({ nr, ng, nb }) end, function() SetEyeColor(old) end)
    end)
    UI.Tooltip(eye, "Eye colour", "Pick a colour for your character's eyes. It shows on your profile, "
      .. "and Total RP 3 users see it too. Right-click to remove it.")
    UI:OnTheme(function() eye:Paint() end)
    c.eyeSwatch = eye
    addId("birthplace", Loc["Birthplace"],                                        176, -126, HW2, 60)
    addLines(id, "ooc", Loc["Out of character note"],                             0, -168, IW, 255)
    local idHint = UI.Text(id, "Race and class only show when you fill them in; otherwise everyone sees your character's own. "
      .. "The out-of-character note sits under \"Currently\" on your tooltip.", "GameFontHighlightSmall", "subtle", IW)
    idHint:SetPoint("TOPLEFT", 2, -250)
    idHint:SetSpacing(2)

    -- Boundaries: consent for injury, death, capture and the rest
    local bd = CreateFrame("Frame", nil, right)
    bd:SetPoint("TOPLEFT", 14, -72)
    bd:SetPoint("BOTTOMRIGHT", -14, 12)
    c.bounds = bd
    c.consent = {}
    local vitems = {}
    for _, v in ipairs(K.CONSENT_VALUES) do vitems[#vitems + 1] = { key = v.key, label = v.label, color = v.color } end
    for i, f in ipairs(K.CONSENT) do
      local y = -4 - (i - 1) * 48
      local l = UI.Text(bd, f.label, "Body", "heading")
      l:SetPoint("TOPLEFT", 2, y)
      local dsc = UI.Text(bd, f.desc, "Small", "subtle", IW - 150)
      dsc:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
      local seg = UI.Segments(bd, vitems, 46, function(v) K:SetConsent(f.key, v) end)
      seg:SetPoint("TOPRIGHT", 0, y + 2)
      if K:Compat() then for _, b in ipairs(seg.buttons) do b:Disable() end end   -- Total RP 3's, shown here
      seg.field = f.key
      c.consent[i] = seg
    end
    local bdFoot = UI.Text(bd, K:Compat()
      and Loc["Total RP 3 shares these as your RP style while it runs, so set them there. Kinship shows what it shares."]
      or ("Wounds and captures from effects follow these, so no one is given what they haven't agreed to. "
      .. "Shared through the standard roleplay fields, so Total RP 3, MyRolePlay and XRP users see them too."),
      "GameFontHighlightSmall", "subtle", IW)
    bdFoot:SetPoint("BOTTOMLEFT", 2, 0)
    bdFoot:SetSpacing(2)

    function c:LoadSection()
      for _, s in ipairs(SECTIONS) do if s.key == self.section then self.sectionHint:SetText(s.hint) end end
      self.sectionTabs:Select(self.section)
      local isId, isBd = self.section == "identity", self.section == "boundaries"
      local writing = not (isId or isBd)
      self.identity:SetShown(isId)
      self.bounds:SetShown(isBd)
      self.area:SetShown(writing)
      self.count:SetShown(writing)
      if self.toolbar then self.toolbar:SetShown(writing) end
      if isBd then
        local consent = K:Profile().consent or {}
        for _, seg in ipairs(self.consent) do seg:Select(consent[seg.field]) end
      end
      if not writing then return end
      self.area.edit:SetText(K:Profile()[self.section] or "")
      self.area.edit:SetCursorPosition(0)
    end
  end,

  refresh = function(c)
    local p = K:Profile()
    c.name:SetText(K:DisplayName(p))
    c.epithet:SetText(p.epithet ~= "" and p.epithet or " ")
    c.status:Select(p.status)
    c.gem:SetStatus(p.status)
    c.profileBtn:SetText(Loc["Profile: "] .. K:MyProfiles().active)
    c.exp:SetText(K.Experience and K.Experience.ButtonText(p) or "")
    for key, eb in pairs(c.fields) do
      if not eb:HasFocus() then eb:SetText(p[key] or ""); eb:SetCursorPosition(0) end
    end
    if c.eyeSwatch then c.eyeSwatch:Paint() end
    if wantSection then c.section, wantSection = wantSection, nil end
    if not c.area.edit:HasFocus() then c:LoadSection() end
  end,
})
