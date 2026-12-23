# Kinship RP changelog

## 1.5.6

A new first page, clearer pages throughout, and saved profiles that keep their
details. This update adds a file, so restart the game rather than /reload.

### Added
- Overview, a new first page. It has your status and "Currently" ready to
  change, the people around you with anyone in character or looking for
  roleplay at the top, and what's waiting for you: unread letters, quests
  and gatherings. It also suggests one part of your profile to fill in at a
  time, which you can close.
- Tab moves to the next box in every form, and Shift+Tab goes back.
- Settings has a "Jump to a section" button.

### Fixed
- Saved profiles kept losing their details. Mousing over someone in a new
  session wiped their description, history, age and more until you opened
  their profile again.
- Lua errors in open-world PvP when targeting or mousing over players. The
  game hides their details in a fight, and Kinship no longer trips over it.
  The same fix covers the guild list, trading, companions, dice, parleys,
  effects and quests.
- Letters, documents, items, quests and effects written in Russian or with
  accented letters are no longer cut short. The box counted letters but
  saving counted bytes, so a full page in Russian lost about half its text.
  A long letter in Russian now takes more mails to post. Players on an older
  version still see long text cut short until they update.
- Searching for people, items and settings, and answering quest riddles,
  ignores capitals in Russian and accented letters too. Settings search
  finds Russian words; before, it ignored them.
- Settings search lists the setting named for what you typed first. Typing
  "nameplate" used to put a setting about typing at the top.
- A "Currently" that starts or ends with a digit no longer loses it in the
  tooltip.
- Links to your own items work when the name is long and not in English.
- The letter count on the profile page no longer runs into the formatting
  buttons.
- A profile that arrived incomplete could stop the Directory from showing
  it.

### Changed
- Directory rows show whether someone is in character or looking for
  roleplay in words, and what they're currently doing. The addon they use
  is now a small note beside the time.
- Kinship fetches someone's whole profile when you keep them targeted for a
  couple of seconds, or pick them in the Directory while they're online.
  Before, only opening their profile did.
- The Directory preview shows race, class and the start of their
  description, and leaves out what they haven't filled in.
- The Directory and the Chronicle open with the first entry selected rather
  than an empty page.
- Removing a Chronicle entry, a quest, a glance, a gathering or a Warfront
  record asks first.
- A list that's empty because of a filter or a search says so.
- Bonds on the Kin page are plain text. Click one to change it.
- The Directory redraws once when many profiles arrive together, so it's
  smoother in a crowd.

## 1.5.5

Fixes Lua errors when searching the icon picker. No files were added, so a
/reload is enough.

### Fixed
- Searching the icon picker (for example "orc") no longer throws Lua
  errors. Some icons in the name list have IDs the game can't show, and
  they're now left out.

## 1.5.4

Fixes Lua errors in open-world PvP and lets you hide Kinship's boxes at the
mailbox. No files were added, so a /reload is enough.

### Added
- Settings > Letters can turn off Kinship's boxes at the mailbox: the
  Kinship letters box beside the mail window and Keep it beside an open
  mail. The box still shows while you have letters waiting to be posted.

### Fixed
- Lua errors in combat, such as open-world PvP, from Kinship's roleplay
  names on nameplates.

## 1.5.3

Get copies of items from chat links, and give an item to your whole group
at once. This update adds a file, so restart the game rather than /reload.

### Added
- Get a copy from a chat link. When you link an item you designed, other
  Kinship users can click the link and then Get a copy. One new copy goes
  straight into their bags, and nothing leaves yours. Each design has a
  "Link copies" setting in the Workshop: allowed (the default), ask me each
  time, or off. Each person can get one copy of a design a day, and a burst
  of requests is sent a couple of seconds apart. Items made by someone else
  can't be copied this way.
- Give to group. In the Workshop, Give to group offers the chosen number of
  new copies of your design to every Kinship user in your party or raid. In
  the Give window, My group does the same with an item from your bags. Each
  person accepts or declines as usual, and you get a summary in chat of who
  took it, who turned it down, who had no room, who didn't answer, who has
  no Kinship and who is offline.
- Both sides need this version. Group members on an older version are
  listed with those who have no Kinship.

### Fixed
- Worn items in someone's profile showed only the first 140 characters of
  their description. Up to 400 now travel, with "..." when there's more.
  Both players need this version to see the longer text.

## 1.5.2

The first-run look question asks for a style again. A /reload is enough.

### Changed
- The question new players see the first time Kinship opens now offers
  Blizzard (selected) or the Kinship style, as well as a colour.

## 1.5.1

The teal and cream Kinship style is back as an option. No files were
added, so a /reload is enough.

### Added
- Settings > Look > Style switches between Blizzard (the default) and
  Kinship's own teal and cream style. Your colour works with both.

## 1.5.0

A new look: Kinship now wears the game's own window frame, in a colour you
choose. This update adds a file, so restart the game rather than /reload.

### Changed
- Kinship now always uses the game's own window frame, with dark pages and
  gold headings. The teal and cream style is gone.

### Added
- Settings > Look has a colour for Kinship's windows: your class colour,
  Horde red, Alliance blue, a few others, or any colour from the game's
  colour picker. It tints the metal frame, the stone behind it and the
  accents. Default keeps the game's bronze. Players who chose a style before
  are asked for a colour once.
- A short "What's new" window the first time the addon opens after a big
  update, listing the main changes. It's off unless you turn it on: the
  colour question asks, and Settings > Guides has the switch.

### Fixed
- A long "Currently" that was cut off with "..." under a profile's name can
  now be read in full: it's written out at the top of the About tab, and
  hovering the cut-off line shows all of it. The same hover works in the
  Directory.

## 1.4.19

Roomier Currently and OOC fields, and a Roleplay tab that fits in with
EllesmereUI's character window. No files were added, so a /reload is enough.

### Changed
- "Currently" and the out-of-character note on the Profile page are now
  boxes of three lines, and Enter starts a new line. Line breaks written in
  Total RP 3 were kept before but hard to see or edit in Kinship.

### Fixed
- The Roleplay tab on the character window no longer drops below the window
  when its tabs run along the bottom (EllesmereUI's character sheet does this
  unless "Use Side Tabs" is on). It stands at the window's right edge instead.
- With EllesmereUI's side tabs, the Roleplay tab now takes their look: the
  same size and spacing, no brown ring, a thin border that turns gold while
  the Roleplay pane is open.

## 1.4.18

Guild gatherings now reach your guild. Everyone in the guild needs this
version. No files were added, so a /reload is enough.

### Fixed
- Guild gatherings now reach your guild. Kinship was setting aside every
  gathering, answer and update that came over the guild channel, so each
  member only ever saw their own. Everyone in the guild needs this version
  for it to work.

## 1.4.17

Theme music that stops on its own, web links you can copy, and a profile
window that keeps your place. No files were added, so a /reload is enough.

### Changed
- "Play their theme" on the target bar stops after 10 seconds instead of
  repeating until you click it again.
- A theme you preview on the Persona page stops when you close the window or
  leave the Look tab.
- Web links in profile text show as a short label instead of the whole
  address. Hover to see where one goes, and click to copy it. This works
  for links written for Total RP 3 ({link*url*text} or [text](url)) and for
  plain addresses.

### Fixed
- Reading a long profile no longer jumps back to the top when the profile,
  your auras or your worn items update while it's open.
- Icons and pictures in Total RP 3 players' descriptions show again, instead
  of disappearing or showing as a line of code like "|TInterface\...".
  Kinship checks each one exists and sizes it to fit, as it does for image
  tags.

## 1.4.16

Name colours that follow the game, a choice about the character name, and a
window you can resize. No files were added, so a /reload is enough.

### New
- Settings > Names. "Character name after roleplay names" turns off the grey
  (Character Name) after roleplay names in chat, on unit frames, on the
  target bar and in the character window. Tooltips still show it, and
  nameplates keep their own setting.
- Resize the Kinship window. Drag the grip in its bottom-right corner to make
  it bigger or smaller. Right-click the grip to go back to the normal size.
  The size is kept for all your characters.

### Changed
- "Players' own name colours" has moved from Nameplates to the new Names
  card, as it also covers chat, tooltips and unit frames.

### Fixed
- Roleplay names no longer turn gold when a player hasn't picked a name
  colour, or when players' own colours are off. They keep the game's colour
  instead: class colour in chat, and the usual colour on tooltips,
  nameplates and unit frames.

## 1.4.15

Kinship can now be translated. New files were added, so restart the game
rather than /reload.

### New
- Russian. Kinship shows in Russian on a Russian game client. Thanks to
  gaonestar-dot for the translation.

## 1.4.14

Ready for retail 12.1.7. No files were added, so a /reload is enough.

### Changed
- Up to date for retail 12.1.7.

## 1.4.13

Dark paper for letters, and game mail you can keep with them. No files were
added, so a /reload is enough.

### New
- Dark paper for letters. Choose Light or Dark paper under The paper when
  you write one. The person you send it to sees it on the same paper, if
  they have this version of Kinship. With the Blizzard look, letters start
  on dark paper until you choose.
- Keep ordinary game mail with your letters. Open a mail at the mailbox and
  press Keep it on the Kinship card beside it. A copy goes into your
  Received letters and stays there after the mail is deleted.

### Fixed
- The window that asks about Total RP 3 no longer runs its list into the
  "Or move to Kinship" note below it.
- Settings > General no longer leaves empty space for the Total RP 3 buttons
  when Kinship is your only roleplay addon, and searching no longer lights
  up a button that isn't there.

## 1.4.12

Total RP 3: Extended campaigns now play in Kinship. There are new files, so
restart the game after updating (a /reload isn't enough).

### New
- Total RP 3: Extended campaigns now play in Kinship. Bring one into the
  Database tab on the Inventory page (paste its export string, or, with Total
  RP 3: Extended loaded, copy all your campaigns across), then press Play.
  Its quests show in your quest journal, tracker and quest log tab, its
  cutscenes and documents open, and its NPCs get their names and titles.
  A small bar gives you Look, Listen, Talk and Interact while it plays (or
  type /kin look, /kin listen, /kin talk or /kin interact). Pause it and
  carry on later, or start it over.
- Campaigns that use Total RP 3: Extended items or auras play without those
  parts for now, and Kinship never runs a campaign's raw scripts or macros.
  A campaign someone else made asks the first time it plays before it may
  speak, emote or play sounds for the people around you.

### Fixed
- The quest editor no longer cuts off the objective buttons, the level range
  and the reward items label at its right edge.

## 1.4.11

Eye colour, and images in descriptions. There's a new file, so restart the
game after updating (a /reload isn't enough).

### New
- Eye colour. Pick one with the round swatch next to Eyes on your Profile
  page (right-click it to remove it). It shows on your profile, and Total RP
  3 users see it too. Eye colours picked in Total RP 3 now show in Kinship,
  and come across when you import a Total RP 3 profile.
- Images in descriptions. The new image button in the writing toolbar (the
  map icon) opens a picker with the game's images that your client has, in
  three sizes. Images show on their own line, scaled to fit the page.
  Total RP 3's {img:...} tags now show the image instead of being removed,
  and importing from Total RP 3 keeps them. Only images from the game, or
  from an addon you have loaded, are shown.

## 1.4.10

No files were added, so a /reload is enough.

### Changed
- Roleplay names in chat now show in the colour each player picked, as they
  already do on nameplates and unit frames. Settings > Nameplates >
  "Players' own name colours" turns this off for all of them.

## 1.4.9

Kinship now runs on retail too, with the same download. On WoW Forever no
files were added, so a /reload is enough.

### New
- Retail support. Install it into retail's AddOns folder the same way as on
  Forever. It runs alongside Total RP 3 there too.
- On retail's character sheet, a Roleplay tab after Stats, Titles and
  Equipment Manager opens the Roleplay pane.
- Pets with a companion profile show their companion name on your pet frame,
  and on your target and focus frames.
- Kinship's entries now also appear in the focus, chat roster, guild and
  community member, and recent allies right-click menus.

### Changed
- The Roleplay quests list ticks a checkbox for tracked quests, instead of a
  dot.
- The language button no longer changes your chat language inside
  instances, so your own messages are never held up there.

### Fixed
- The language button didn't recognise your default language, so cycling
  could start from the wrong one.
- The Roleplay pane on the character sheet now stays above other frames
  that share its space.
- Imported Extended creations are always filed as received, never as your
  own, whoever the string says made them.
- Parley no longer records a parley when the game refused the emote.
- Rival marks on enemy nameplates no longer go missing when the game hides
  the name's width.
- On retail: the typing indicator, money on letters and the post card,
  PvP-zone automation rules, the Satchel's bag-bar button and icon, the
  Find roleplayers button on the map, the Warfront card by the PvP window,
  and the Roleplay quests tab in the quest log all work as they do on
  Forever.

## 1.4.8

A nameplate fix. No new files, so a /reload is enough.

### Fixed
- The IC / LFRP / OOC dot on nameplates could sit far to the left of a short
  name. It now stays beside the name.

## 1.4.7

Fixes for controller play. No new files, so a /reload is enough.

### Fixed
- The controller shortcuts (View + D-pad up or down) no longer also cast
  the spell you have on that D-pad button. While View is held, those two
  buttons go to Kinship; let go and they're the game's again. In combat
  the game still gets the press, since Kinship can't change buttons then.
- Linking a profile in chat with a controller no longer brings up the
  "blocked from an action" warning. Kinship can't open the controller's
  chat box itself, so it now keeps the link and adds it when you open chat.
- Closing a window with the controller no longer leaves the highlighted
  item's tooltip stuck on screen.
- Worn items on a profile no longer say where they're worn twice.

## 1.4.6

Controller support. There's a new file, so restart the game after updating
(a /reload isn't enough).

### Added
- Controller support. With a controller turned on, Kinship's windows can be
  used without a mouse while they're open: the D-pad moves between buttons,
  A presses, B goes back or closes, LB and RB change tab, and a trigger with
  the D-pad scrolls. A short guide under the window shows the buttons. They
  go back to the game as soon as the window closes, and when combat starts.
- Two controller shortcuts that work from the start: hold View and press
  D-pad up to open or close Kinship, or D-pad down to go to your target's
  bar. On the bar, the D-pad moves across their glances (showing each
  tooltip) and actions, and B steps back out. With no bar showing, it
  opens their profile. Both buttons keep their usual jobs in the game.
- The tours work with a controller: A for Next, B to skip.
- The first time Kinship sees a controller turned on, it shows a short
  window with the shortcuts and buttons. Settings > Controller shows it
  again.
- Settings > Controller: turn controller support off, hide the button
  guide, or choose different buttons for either shortcut.
- New key bindings under Key Bindings > AddOns > Kinship RP: next and
  previous journal page, next and previous tab, scroll up and down, and close
  the Kinship window in front.

## 1.4.5

A fix for the gamepad interface. No new files, so a /reload is enough.

### Fixed
- With a gamepad turned on, Kinship no longer adds its entries to players'
  right-click menus. Addon entries there can freeze the gamepad interface.
  Settings > Right-click menus can put them back (On) or keep them out
  always (Off). Profiles still open from the target bar, or with the key
  under Key Bindings > AddOns > Kinship RP.

## 1.4.4

A tidier journal, search for icons and music, and a typing indicator. This version adds new files, so restart the game rather than using /reload.

### New
- A typing indicator. While a Kinship user near you writes in say, emote
  or yell, three small dots appear over their nameplate, and on your target
  bar if they're your target. Only "writing" is shared, never a word of what
  you write. Settings > Typing indicator turns showing and sharing on or off.

### Changed
- A tidier journal: the sidebar has 10 pages instead of 12. House is now
  Community, with three tabs: House, Group and Gatherings. Companions is a
  tab on the Persona page. `/kin gatherings`, `/kin companions` and the new
  `/kin community` open them where they now live.
- Finding an icon is easier. Type part of a name, like "sword", "book" or
  "fire bolt", and the icon grid narrows as you type. Enter takes the first
  match. A full name or a file ID still works. This works in the icon picker
  and in the formatting bar's icon picker.
- Clicking your crest on the House or Group tab opens the same icon picker,
  with every icon to search. It replaces the old crest pop-over and its
  themed sets.
- Theme music on the Persona page can be searched. Type part of a name, like
  "tavern", "forest" or "darkmoon", to search every track in the game,
  not only the suggestions.
- Grouping no longer fills your Kin with everyone from a dungeon run. By
  default only people with a roleplay profile join, from Kinship or any other
  RP addon. Settings > Kin lets you choose RP players, Everyone or Nobody.
- Your Chronicle no longer gets a "Travelled with" entry for everyone you
  group with. It notes the bonds you make instead, like "Became friends with
  Vivou" or "Made a rival of Zito". The Kin page still keeps who you met,
  where and when. Old "Travelled with" entries are cleared once, except any
  you've written in.
- Warfront is quieter. Duels and battleground kills still count towards
  your tally with someone, but no longer add a Chronicle entry or a toast.
  Battleground kills only count for people already in your Warfront, and
  the "You have fallen" prompt doesn't appear in battlegrounds. Fights out
  in the world work as before.
- Warfront marks someone a Rival on its own only after three fights. Before,
  it happened after one. Duels with your Kin, or anyone you have a bond
  with, never do it. You can still mark anyone yourself.
- The mature filter's word list in Settings > Safety is hidden until you
  click "Show words", so the words don't scroll past while you look through
  Settings. It's hidden again each time you open Settings.
- The wording in Settings and the page tours is plainer and shorter. The tours
  for Kin and Chronicle match how they work now.
- "Bind current pet" on Companions works for companion pets too: target
  your companion pet and click it. Before, only hunter and warlock pets
  could be bound with the button.
- Pet tooltips are tidier. The name shows once, the game's "<owner>'s
  Companion" line uses the owner's roleplay name, and the pet's title sits
  under it with a small icon.
- Settings > Kin has a "Tidy Kin" button. It removes the people you only
  grouped with: no bond with you, not added by you, and no roleplay profile.
- Kin lists the people you have a bond with first, then the people you
  added, then everyone else.
- Directory can sort by Recent, Name or Bonds. Bonds puts the people you have
  a bond with first, then your Kin. The choice is under the list.

### Fixed
- Entering a dungeon or raid adds one Chronicle entry, "Entered", not a
  "Set foot in" beside it. Old doubles are cleared once, except any you've
  written in.
- Typing an icon's full name (INV_Misc_Book_09) now finds it. Before, some
  names were turned down and only the file ID worked.

## 1.4.3

Tidier names and titles. No new files, so a /reload is enough.

### Changed
- Nameplates give longer names and epithets more room before they trail off
  with "...". Epithets get the most, since they're in smaller letters.

### Fixed
- A title with "of" in it now goes after the name: "Lion Brightblade, Son of
  the Forest" rather than "Son of the Forest Lion Brightblade". Titles such as
  "Lady" still go in front.
- An epithet that repeats the player's name or title no longer says them
  twice. Kinship takes those parts out, and leaves the line off if nothing
  else is left. This applies on the target bar, tooltips, nameplates, the
  profile window and the character sheet.

## 1.4.2

Profiles for people nearby, and two-part names. No new files, so a /reload is enough.

### Changed
- A profile shows the player's model whenever they're nearby, not only when
  they're your target, mouseover or focus. Kinship also looks through
  nameplates and your party or raid, so a profile opened from chat or the
  directory shows them if they're close. An open profile picks up their model
  as soon as they come into view.
- A player with no RP addon no longer gets an empty profile. It shows their
  level, race, class and guild from the game, without the blank Pronouns,
  Age, Height and Home rows.

### Fixed
- A profile opened from a right-click menu or a chat name could carry only a
  first name ("Matilda" for Matilda Mortred). It then showed no surname, no
  model, and asked the wrong name for a profile. A first name now matches the
  player nearby, and the profile switches to their full name.

## 1.4.1

A shorter target bar. No new files, so a /reload is enough.

### Changed
- The target bar is shorter. It shows four actions (profile, letter,
  relationship, effect) and puts the rest behind a "..." button; long names
  stop sooner; and a roleplay name that already holds the character's
  ("Gorwan Ironwill, Son of Smith") no longer repeats it in grey, here or
  on unit frames and in chat.

## 1.4.0

A Blizzard look for Kinship's windows, calmer tooltips, and titles that show even without a roleplay name. No new files, so a /reload is enough.

### Added
- A second look for Kinship's windows. Settings > Look > Blizzard dresses
  them like the game's own: the metal frame, red buttons, gold headings and
  dark pages. Kinship's teal and cream stays the default, and you can switch
  back and forth without a /reload. The first time you open the journal
  after updating, Kinship asks which you'd like, with a small picture of
  each; picking one changes the journal there and then so you can compare.

### Changed
- Player tooltips are shorter and easier to read. They show who someone
  is, how they're playing (status, war stance and experience on one line)
  and what they're up to. Hold Shift over them for everything else (house,
  group, consent, OOC notes, effects, mounts and your own notes) on a wider
  tooltip. Prefer it all at once? Settings > Tooltips > Everything.
- The target bar leaves war stance to the tooltip, so its line under the
  name has room for the rest.

### Fixed
- Playing under your character's own name with a title ("Operative"
  with Full name left empty) showed nothing on unit frames, in window
  titles, in the inspect panel, on tooltips or on the target bar. They now
  show "Operative Brennan Black", as nameplates already did.

## 1.3.2

Fixes, and Total RP 3 profiles read more clearly. No new files, so a /reload is enough.

### Fixed
- Levelling up (and other tracker updates) could raise "Auras cannot be
  accessed when secret while tainted by 'KinshipRP'" from the game's
  objective tracker. Roleplay Quests is now Kinship's own section just below
  the tracker, in the same fonts and colours, so nothing Kinship does reaches
  the game's own sections. Click its heading to fold it.
- Releases no longer include an empty luacheck.txt.
- The satchel didn't close with your bags if you'd opened it before them
  (with its button or key). Opening the bags now ties it to them.
- Some players' titles showed twice ("Lady Lady Darkwhisper"), on
  nameplates, tooltips and elsewhere. Some RP addons share the title inside
  the name as well as on its own; Kinship now leaves it out when the name
  already starts with it.
- Roleplay experience was crossed with Total RP 3: its newcomers showed in
  Kinship as experienced, and Kinship's newcomers showed in Total RP 3 as
  happy to guide newcomers. Kinship now reads and sends it the way Total RP 3
  and MyRolePlay do (1 newcomer, 2 casual, 3 veteran, 4 happy to help).

### Changed
- Long profiles were easy to miss: other RP addons' descriptions arrive in
  History, but the profile viewer opens on About. About now ends with a line
  pointing to Looks or History when they have writing in them, and tabs with
  nothing in them are dimmed.
- For players of other RP addons, the Looks tab is called Description, since
  that's where their main writing (Total RP 3's "About") arrives.
- Roleplay names on nameplates, tooltips and unit frames are in the colour
  each player chose for theirs (in Kinship or Total RP 3), lightened if too
  dark to read, instead of always gold. Gold is still used when they haven't
  chosen one; "Players' own name colours" under Nameplates turns it back to
  gold for everyone.
- The satchel no longer opens with your bags unless you ask it to: turn on
  "Open the satchel with your bags" under Items & stashes. Its button by your
  bags and the key binding open it as before.

### Added
- More of what Total RP 3 players share now shows on their profile: weight,
  relationship status and voice in Identity, and their in-character guild
  and rank under Guild. Bare-number heights and weights get their units.

## 1.3.1

A fix after 1.3.0. No new files, so a /reload is enough.

### Fixed
- The Profile page's writing tabs ran past the edge of the panel once
  Boundaries joined them, with some fonts. They now always fit.

## 1.3.0

There's a new file (Groups), so restart the game rather than /reload.

### Added
- Groups, alongside Houses. A house is a family on a shared surname; a group
  is anything else you belong to: a company, an order, an RP guild. Found or
  join one on the new Group tab of the House page, then give it a banner,
  motto and story, and say what you are in it ("Sergeant", "Founder"). Members
  and claims work as they do for houses, and the group shows on your tooltip,
  your profile and in Directory search.
- Saved glances. Save any glance for reuse and add it to any profile on any
  character from Saved glances (the button above, which also still keeps
  whole sets of glances).
- Letters remember how you sign them. Whatever you last signed with on a
  profile is where your next letter starts; clear it to send one unsigned.

### Changed
- Boundaries (consent) now live on your Profile page, in a Boundaries tab
  beside Identity, since they cover every story and decide what effects
  others can give you. The Warfront's Stance tab shows them at a glance with
  a button to change them.
- The glance description box is smaller, with a nudge to keep it to a
  sentence or two.

## 1.2.5

A small fix and some help text. No new files, so a /reload is enough.

### Fixed
- Every /reload raised a "Binding header KINSHIPRP was attempted to be loaded
  more than once" warning (five of them). The Kinship key bindings now set
  their header once.

### Changed
- Profile fields that weren't obvious now have a small (i) beside them. Hover
  it to see what the field is for and where it shows: Epithet, At a glance,
  House, Full name, Title, Nickname, and Class or calling.

## 1.2.4

A fix after 1.2.3. No new files, so a /reload is enough.

### Fixed
- Looting could raise an error in the quest checks when the game kept your
  target's details hidden from addons. Kinship now leaves those alone.

## 1.2.3

Fixes after 1.2.2. No new files, so a /reload is enough.

### Fixed
- Logging out from the game menu (Esc) no longer says Kinship was blocked
  from an action. The Kinship button in the game menu is gone: open Kinship
  with /kin, the minimap button or a key binding.
- The satchel opens with your bags at once, instead of a moment after, and
  its button by the bag bar comes back as soon as the bar does.

## 1.2.2

Fixes after 1.2.1. No new files, so a /reload is enough.

### Fixed
- With no roleplay name set, your profile, tooltips and nameplates now use
  your whole character name, surname and all, not just the first name. New
  profiles also take your surname as the house again. (#1)
- The Kinship button in the game menu is now one of the menu's own buttons,
  so UI overhauls like GW2 UI, ElvUI and EllesmereUI style and place it like
  the rest, and nothing else in the menu moves. (#2)

### Under the hood
- A tidy-up: unused code removed, and small helpers that were copied into
  many files now live in one place.
- Quest checks and quest map pins no longer tick in the background while
  Quests are switched off.

## 1.2.1

Small fixes after 1.2.0. No new files, so a /reload is enough.

### Fixed
- The nameplate setting "Show titles" is now "Show epithets": it's the
  epithet line, like "the Wandering Blade". Titles like "Lord" always show
  as part of the name.
- Times under effect icons (the effects bar and the character sheet) no
  longer run into each other: they show one unit, like "23h" or "47m", as
  the game's own buffs do. Hover for the exact time.
- The note under Settings > Nameplates describes the plates as they are now,
  on EllesmereUI's plates or the game's own.
- New switches for features that had none: the Kinship button in the game
  menu (Settings > General), and Kinship items in the trade window and the
  vault at the bank (Settings > Items & stashes).
- The tours cover what's new in 1.2.0: posting letters and enclosing items,
  trades, chat links and the vault, rest and the effects that come on their
  own, the PvP card, and Kin and rival marks on nameplates. Press ? on a page
  to see its tour again.

## 1.2.0

**After updating, restart the game fully** (not just /reload): there are new
files, and the game only picks up new files when it starts.

### Letters by post
- Letters go by post. Seal a letter anywhere and it waits in your Sent
  letters until you next open a mailbox, where Kinship posts it as game mail,
  so it reaches people even when they're offline, and your own characters
  too. Kinship letters wear the Kinship seal in the mailbox, and Kinship
  keeps them on your Letters page, sealed until you open them. People without
  Kinship get an ordinary, readable mail. Long letters go in parts and are
  joined back together.
- Write in your character's hand (plain, fine or a rough scrawl), on paper
  that arrives pristine, aged or singed.
- Ciphers: scramble a letter with a key word you tell them in character.
  Without it, the letter is nonsense; with it, Decipher reveals the words.
- Name suggestions: typing a name in a letter's To box, Give an item or Add
  to Kin offers your own characters, your Kin, the people you've written to
  and your Directory. It matches either of a character's names, or their
  roleplay name.
- Enclose Kinship items in a letter, up to three kinds: they leave your bags
  when you seal it and go into theirs when they break the seal. Real gold and
  game items on the Send Mail tab can go with a letter too.

### Kinship in the game's own windows
- Trade: trading with another Kinship player opens a Kinship card beside the
  trade window. Right-click a Kinship item in your bags to put it in. Both of
  you see what's offered, and the items move when the trade goes through.
- Link Kinship items in chat: shift-click one while typing, the same as a
  real item. Hover the link to see the item, click to pin it. Without
  Kinship it reads as plain words.
- A Kinship vault at the bank: thirty slots that open beside the bank.
  Right-click to put an item in, click to take it out.
- Friends, the guild roster and /who show roleplay names beside character
  names, once their profile has arrived.
- Your Warfront record and latest rivals sit beside the PvP window.
- A Kinship button in the game menu (Esc).
- Dice results in chat look like the game's own /roll.

### Effects
- Resting at an inn or in a city: wounds, Exhausted and Soaked pass twice as
  fast. Switch it off with Rest speeds healing in Settings > Effects.
- Effects that come on their own, from what happens in the game: Drunk when
  the game says you're tipsy, Soaked after a long swim, Bandaged when a real
  bandage goes on a wound (halving it), Hungry after hours without food,
  Exhausted after hours without rest, and Well rested after half an hour's
  rest. Only light ones, each toast has Not now to take it off, and each has
  its own switch in Settings > Effects that come on their own.

### Nameplates
- The character's name now sits under the roleplay name as
  "(Name)" in a softer grey, and your Kin and rivals get a small mark after
  their name. Rivals are marked on enemy players' plates too, in combat as
  well. Both can be switched off in Settings > Nameplates.
- Nameplates no longer need a roleplay name: players who go by their
  character's name get it in roleplay gold, with any title like "Lord", and
  their status dot, epithet and marks.
- `/kin plates` previews nameplates with your settings, no one else needed,
  with a key for the status dots and the Kin and rival marks.

### Fixed
- The satchel closes with your bags (B) again after you close and reopen it
  while the bags are open.
- The status dot on the target bar no longer hides under the portrait.
- The Kinship button in the game menu matches EllesmereUI's skinned menu.

## 1.1.1

**After updating, restart the game fully** (not just /reload): Kinship's
files have moved into folders, and the game only picks up new files when it
starts.

### Fixes
- The quest editor no longer throws errors when the theme changes before a
  quest is open.

### Behind the scenes
- Kinship's files are organised into folders, and every release is checked
  for mistakes before it goes out.
- New releases go to CurseForge and GitHub at the same time.

## 1.1.0

### New
- Kinship works alongside Total RP 3. When both are running, Kinship asks
  once: keep both, or move to Kinship.
  - Keep both: Total RP 3 looks after your profile, tooltips, nameplates,
    chat names, status and target bar. Kinship hides its own versions and
    keeps everything Total RP 3 doesn't have: quests you write, worn items
    and outfits, your stage, houses, Warfront, letters, the satchel and the
    rest. Your name, house and RP style come from Total RP 3, and your
    Kinship profiles are left as they were.
  - Move to Kinship: your Total RP 3 profiles come across, Total RP 3 and
    its add-ons are switched off, and the game reloads. Their saved data
    isn't touched, so you can switch back any time.
- With Total RP 3: Extended running too, Kinship asks who looks after items,
  documents and effects: Kinship (and Extended can be switched off), or
  Extended (and Kinship switches its own off, keeping quests and the rest).
- Total RP 3's target bar gets a Kinship button: what someone wears, their
  house and their stage.
- When keeping both, Preview and View profile open Total RP 3's profile
  window.
- Switching Total RP 3 profiles changes your outfit too, if you've tied
  one to it.
- A Kinship minimap button: click for your journal, right-click for
  Settings. It can be hidden under Settings > General.
- Change your mind any time under Settings > General.

### Fixes
- If the game ever blocks something Kinship asked for, it's noted for
  /kin bug, to help track it down.

## 1.0.9

- Fixed: members' names on a house card were hard to read (gold on the
  light card) and could be cut short. They're now in the card's own ink,
  with the character's name softer beside them, and use the whole row.

## 1.0.8

### New
- Wear your roleplay items. Mark a Workshop design as something you wear
  ("Worn on") and put it on: a hood, a ring, a charm, the blade at your hip.
  There's a slot for every piece of gear on the character screen, nineteen
  in all, from head and shoulders to two rings, a charm and what you carry.
- A new Worn tab on the Inventory page shows your character with their
  slots around them, laid out like the character screen, and lists what in
  your bags can be worn.
- Drag items from your bags or satchel onto a slot to put them on, and drag
  them back to take them off. Right-click a slot to take its item off.
- On the character screen's Roleplay tab, the gear slots show your
  roleplay items instead of your real gear.
- Other Kinship users see what you wear on your profile, as a neat column
  of items beside your character, each ringed in its quality colour.
- Outfits: save what you have on under a name, then change into it with one
  click, or from a macro with /kin outfit and its name. Tie an outfit to a
  profile and switching to that profile changes your clothes too. Saving
  under a name you already use warns you first.
- The Worn tab has a short tour of its own.

### Fixes
- The character window keeps your portrait on the Roleplay tab, instead of
  showing Kinship's icon.
- Stat text from some character screen skins no longer shows faintly
  through the Roleplay pane.

### New
- Houses have their own card. Click "of House ..." on any profile to see the
  house's crest, motto, history and the members you know of, and click a
  member to open their profile.
- A house's history now travels with your profile, so other Kinship users
  can read it.
- Profiles are easier to read: a new Nature tab holds personality and traits,
  and About keeps the essentials, with identity and boundaries on one line
  each.
- Settings > General has a Key bindings button.

### Fixes
- Kinship's key bindings now show up, under Key Bindings > AddOns > Kinship RP.
- Trait bars on profiles line up, each under its two traits.
- The value you see while dragging a trait slider no longer overlaps the
  next trait.
- Search box hints stay inside their boxes.
- Preview brings your profile back to the front if it was behind the journal.
- Window titles keep the character's name beside the roleplay name, as
  everywhere else.
- The tours are updated for all of the above.

## 1.0.6

- New look for Kinship's icon: a simple gold K, in the same gold as
  Kinship's headings.
- Icons throughout Kinship (notes, Kin, gatherings, places, milestones,
  battles) now use the game's own icons.
- Panels and documents lose their leather and paper textures for plain
  colours, which keeps the look cleaner.
- Removed artwork that wasn't used any more, so the download is smaller.

## 1.0.5

- Fixed: the Whisper option on the Directory and Kin pages now works on
  newer clients too. If the client can't start a whisper directly, it opens
  "/w Name" in your chat box instead.
- The satchel button checks the bag bar a little less often, for a touch
  less work each frame.
- Tidied the code and removed internal developer notes from the download.

## 1.0.4

### New
- Set the stage for your profile. The palette button on your own profile
  picks a backdrop (seven scenes, or a colour of your own), an optional
  spotlight, and what's under your character's feet: a shadow, a pool of
  light, or nothing. Other Kinship users see the stage you chose.
- Gatherings can go on the game's calendar. A gathering with a date has an
  "Add to calendar" button, and saying you're going adds it too (switch that
  off under Settings > Gatherings). It goes on your own calendar only.

### Fixes
- Clicking a profile link in chat now opens the profile.
- In the theme music list, a track's name no longer runs under the "Your
  theme" tag.

### Tidied
- The Kin page's "Shared a fire" tab is gone: nothing ever filled it.
- Three Extended switches that didn't do anything yet (Cutscenes, Workflows
  and Total RP 3 users) are hidden until they do.

## 1.0.3

- Fixed: a quest kill could count twice when you clicked the corpse to loot
  it. Each enemy now counts once.
- Fixed: on the profile viewer, the roleplay experience tag (such as "Happy to
  help newcomers") could run off the edge of the card. It now moves to the
  house line when there isn't room.

## 1.0.2

- Fixed: with EllesmereUI unit frames, a 2D portrait (often your own) could
  stay blank after loading in. Kinship now redraws it once the art is ready.

## 1.0.1

### A satchel by your bags
- Your Kinship items now have a bag of their own: a satchel button at the end
  of your bag bar, and a satchel window that opens and closes with your bags,
  docked beside them.
- It takes on the look of the bags you use: EllesmereUI Bags, or the game's
  own bags, where it stands as tall as they do. Your bags' search box searches
  it too.
- Hover for the tooltip, right-click to use, drag to move or stack, and
  shift-click to split.
- Search and Stashes open a small stash pane beside the satchel: stashes
  found nearby, or your own, and what's in them to take.
- Minimise it to a thin strip when you're not roleplaying. It still comes up
  with your bags, out of the way, until you click it.
- The bag-bar button matches the bag bar's own buttons (EllesmereUI's skin
  included) and follows its visibility settings, fading and hiding with it.
- New settings under Items & stashes, a key binding, and `/kin satchel`.

### Roleplay names you can always read
- Roleplay names are the same gold everywhere: tooltips, nameplates, unit
  frames and chat.
- The character's real name is always shown beside them, so whispers,
  invites and /who are never a guess. On nameplates the roleplay name now sits
  above the character name instead of replacing it.
- Your own chat lines now show your roleplay name too.
- Someone who speaks before their profile has arrived now has it asked for,
  so their next line shows their roleplay name.
- "Colour by relationship" on nameplates now colours the ring round the
  status dot.

## 1.0.0 (first public release)

Kinship is a roleplay addon for World of Warcraft Forever. This is the first
version released to everyone.

### Profiles and persona
- A full roleplay profile: name and title, pronouns, age, home, appearance,
  personality and history.
- Keep several profiles per character and switch between them.
- In Character, Looking for RP and Out of Character status, set from the
  journal, the character sheet or a small status button.
- Glances, personality traits and short-term effects such as wounds and boons.
- Share any profile as a block of text (`/kin share`, `/kin import`).

### Houses
- Characters who share a family name can form a house with a crest, motto and
  history.

### Directory and tooltips
- Every roleplay profile you come across is kept in the directory, whichever
  addon the other player uses (Mary Sue Protocol).
- Filter by in character, looking for roleplay, your Kin, and players new to
  roleplay or offering to help them.
- Tooltips show roleplay name, house, status, war stance, boundaries and what
  someone is up to.

### Roleplay quests
- Write your own quests and offer them to the players around you, or run one
  as its storyteller.
- Automatic objectives: reach a place or keep watch, talk to someone or emote
  at them, carry, gather or wear items, find a stash, pass a dice roll, answer
  a riddle, defeat enemies, win a duel, take on an effect, read a document,
  turn up at a certain hour, with extra conditions on top.
- Optional and hidden objectives.
- Failure options: try again, carry on, open a backup objective, or fail the
  whole quest.
- Item rewards, fixed or chosen by the player, sent on completion and retried
  later if someone is offline.
- A section in the objective tracker, a tab in the quest log, and pins on the
  world map and minimap.

### Items, documents and stashes
- Design your own items, write letters and documents, and seal them with wax.
- Hand items to other players, and hide them in stashes for someone to find.

### Character sheet
- A Roleplay tab on the character sheet with your status, notes, glances,
  effects and boundaries.
- Optional roleplay names in window titles and on unit frames.

### RP-PvP
- War stances: Open war, Honour first or Non-combatant.
- Boundaries for injury, death, capture, crime and romance, each set to yes,
  ask first or no.
- The Warfront page: enemies you've met, rivals and past battles, recorded in
  your Chronicle if you like.
- Parley, a wheel of the game's own emotes the other faction can see.

### Settings
- A search box that finds settings by what they do, with suggestions as you
  type.
- Back up everything: one copyable text holding all of Kinship's saved data
  for your account, and a way to restore it (Settings > General).

### Moving from Total RP 3
- Copy your Total RP 3 profiles into Kinship: names, descriptions, glances,
  traits, status and more. Total RP 3's own saved data is left untouched.

### Other
- `/kin bug` opens a report to copy into a bug report: Kinship's version, the
  game build, recent errors Kinship caught and your loaded addons.
- Saved data now carries a version number, so later updates can upgrade older
  saves safely.
