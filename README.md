# Tattle

A World of Warcraft addon (retail 12.x) that alerts when a group member uses a movement ability you can be griefed with: Swapblaster, Life Grip, or Rescue.

## Features

### Current Modules

- **Swapblaster Detector** (spell `161399` "Swap", from the Swapblaster item 111820):
  - Alerts when a group member begins the 1.5 second cast, and when it completes
  - Reports a cast that was cut short, failed, or interrupted
  - Names the caster, and the other half of the swap when your client can see who the caster had targeted: `Donut used Swapblaster on Pancakes`. The swap leaves no aura on either player, so that name is a read of the caster's target rather than proof - and where your client has not been told, the alert names the caster and says nothing about the rest
  - Notes who in the group is wearing a **Neural Silencer** (12-hour "Immune to some annoyances" aura, spells `156779` / `384129`), which blocks the swap

- **Life Grip Detector** (spell `73325` - the game names it "Leap of Faith"):
  - Alerts when a Priest yanks someone while out of combat
  - Names the victim from the 4-second "Leap of Faith" aura the pull leaves on them: `Pancakes used Life Grip on Donut!`, or `Pancakes used Life Grip on you!`
  - Ignores in-combat usage, which is a legitimate emergency heal

- **Rescue Detector** (spell `370666`, Evoker):
  - Alerts when an Evoker scoops someone up out of combat
  - Names the passenger from the 3-second "Rescue" aura, excluding the Evoker who cast it
  - Ignores in-combat usage

- **Neural Silencer Watch** (auras `156779` / `384129`):
  - Scans the group for the aura that blocks Swapblaster and Leap of Faith
  - **Never announces that somebody is wearing one.** Joining must not produce a roll call of who is protected - a wearer surfaces only when they are involved in a cast (below), or in the list you switched on yourself
  - Optional **on-screen watch list** (off by default, drag-positioned from the config panel): the group's Neural Silencer wearers, and which group members currently have **you** targeted. Where the client refuses the aura reads - normal inside a key or a raid encounter - the list says `Unknown (+2 hidden by the client)` instead of claiming nobody is protected
  - Every other module reads the same scan, which is what lets them explain a blocked cast (below)

### Protected Players Are Called Out

A **Neural Silencer** makes its wearer immune to exactly the toys this addon watches for, so Tattle says so instead of going quiet:

- A grab or swap that resolved but marked nobody is reported as a blocked attempt: `Pancakes attempted a Life Grip on Donut, but it failed because Donut is using a Neural Silencer`. When the group has several protected members it says `on a protected group member` rather than guessing which one
- A Swapblaster that backfires (`182081`) is reported the same way - that spell is the only evidence a blocked swap exists, since a swap that lands marks nobody either
- A caster who fires a Swapblaster out of combat *while wearing one themselves* gets named for it: `Pancakes used Swapblaster, but Pancakes is using a Neural Silencer - that's not fair!`

### Whom an Alert Names

A movement toy's victim is the person a raid wants to know about, so the name in that sentence is the part Tattle is most careful about. It asks the client's own cast-target APIs first (`PlayerIsSpellTarget`, then `UnitSpellTargetName` behind its display gate) and the caster's target frame last - because those are different facts, and the alert says the one the evidence supports:

- `Donut used Swapblaster on Maple` - the client named the spell's target
- `Donut used Swapblaster - aiming at Pancakes` - all it would say is who the caster's interface was pointed at, which a @mouseover macro can leave sitting on somebody who was never involved
- `Donut used Swapblaster` - nothing answered, so nobody is named, and the gap is not filled in with the nearest group member

A name the client keeps as a secret value is still usable: where the build offers a sanctioned comparison, Tattle asks the client whether the hidden name belongs to each member in turn. A name belonging to somebody outside your group stays unresolved. And `/tattle probe` prints what your client will and will not answer here, which is worth knowing before trusting any of these sentences.

### Planned Modules

- Hunter pet not present or set to passive
- Low durability warnings
- Additional behavior monitoring

## Alert Options

Tattle provides **per-module** alert configuration. Each module can have its own alert preferences:

- **Monitor scope**: `Whole group` (any group member's cast) or `Only me` (drop a cast only when it can be proven it missed you)
- **Screen Warnings are the alert**: on by default, because the big text in the middle of your own screen interrupts without putting words in somebody else's chat window
- **Console Output**: prints the same line in your chat window, and is treated as *debugging*. `/tattle debug` turns it on for every module whatever is ticked; with debug off it is off unless you tick a module's own box (it is off for a new install — it used to be on, which is how a beta ended up with a chat window full of `[Tattle]` lines and no on-screen warning)
- **Chat Messages**: Send alerts to /say, /yell, /party, /raid or instance chat (configurable per module, off by default, defaulting to `/say` when you switch them on). `Raid` and `Party` are resolved against the group you are actually in, so announcements land in a **Looking for Raid** raid as well - a plain `RAID` send there goes nowhere. The dropdown's first option is now honestly called `None (no chat message)`: it used to read "console only", which was quietly untrue whenever console output was off. Chat is also the one output with gates on it: a client that has locked addon chat down (what a restricted raid or key looks like from an addon's side) is not offered sends it will refuse - your **screen warning still fires**, because what gets locked down is chat traffic and not your interface - and a message carrying a name the client would not let an addon print is kept off a channel other people are reading
- **Silent while you fight**: while *you* are in combat the addon does nothing at all - no module runs, no alert is sent, nothing is asked of the client. Everything it watches is an out-of-combat act, and `/tattle status` prints `In combat: YES - Tattle is silent while you fight` so the quiet is explainable rather than mysterious. The one exception is `/tattle probe`, which exists to ask what a client sends and withholds during a fight
- **Off in Mythic+ and PvP**: a Mythic+ key or a PvP match is where the addon is silent by design, and the same explainability rule applies - `/tattle status` prints `In Mythic+/PvP: YES - Tattle is off in Mythic+ keys` (or `... in PvP`). Detection asks the client's own candidates at call time (`C_ChallengeMode.GetActiveKeystoneInfo`, `IsInBattleground`, `IsInInstance`'s type), caches the answer, and re-reads it on every world transition. A build where no candidate answers gets `UNKNOWN` in the status and keeps running on the behavior it always had: being off in keys must never become off wherever detection fails. `/tattle probe` prints what each detector answered, which is how the list gets checked against a live key
- **Combat awareness for the caster too**: nothing is announced while the *caster* is fighting either - a mid-fight Life Grip or Rescue is somebody's emergency cooldown doing its job, and a group member who is fighting is not griefing anybody. Each module declares which of its events that rule applies to - `outOfCombat = "all"` for the instant grab spells, `outOfCombat = "start"` for the Swapblaster, whose *landing* is still announced because a swap you began while walking can pull you into the fight (as long as you are still out of combat yourself) - and the core applies the rule, so no module carries its own combat check
- **Audio Alerts**: Play customizable sound effects when events occur (5 sounds to choose from), once per cast rather than once per line about it
- **Screen Warnings**: Fully customizable on-screen alerts with:
  - Adjustable font and font size
  - Custom positioning (drag to move, via *Reposition Screen Alerts* on the Screen Alerts tab)
  - Configurable display duration
  - Optional background
  - Screen appearance is global, but whether a module shows them at all is per module - the Screen Alerts tab has no master on/off, and "I positioned it and never saw one" is that tab's most common misreading: the drag preview always shows the frame, and the per-module tick on the Swapblaster / Life Grip / Rescue tab is what makes an alert use it
- **Spell ID editor**: override the built-in spell IDs in-game, per module

**Example**: You can configure Swapblaster to use screen + audio alerts, while Life Grip only uses console output.

## Usage

### Installation

**From CurseForge** (recommended): install Tattle from the addon manager, and it lands in `Interface/AddOns/Tattle` already spelled the way the game expects.

**From this repository**:

1. Download the zip from the latest GitHub Release - it contains a `Tattle` folder
2. Put that folder in `World of Warcraft/_retail_/Interface/AddOns/`, so the addon is at `Interface/AddOns/Tattle/Tattle.toc`
3. Restart WoW or reload your UI with `/reload`

Cloning the repository gives you the repo layout, not the package: the addon files sit at the top level, so either copy them into a folder named `Tattle`, or let `.pkgmeta` / the release workflow build the zip.

### Configuration

Open the configuration panel with:
```
/tattle
```

### Commands

```
/tattle          - Open configuration panel
/tattle version  - Show addon version
/tattle on       - Enable the addon
/tattle off      - Disable the addon
/tattle debug    - Toggle debug mode
/tattle probe    - Toggle event probe (verify spell IDs + target visibility)
/tattle status   - Show current status and settings
```

## Module Architecture

Tattle uses a modular architecture to make adding new detection modules easy. Each module:

- Registers itself with the core addon
- Subscribes to the events it cares about (`UNIT_SPELLCAST_START`, `_SUCCEEDED`, `_FAILED`, `_INTERRUPTED`, `_CHANNEL_START` / `_CHANNEL_STOP`, and for non-cast modules `UNIT_AURA` / `UNIT_TARGET` / `GROUP_ROSTER_UPDATE`)
- Tells the core which spell names it watches (`Tattle.WatchSpellNames`, from `Initialize`), which is how the core knows to drop every other cast event before waking anyone; a cast handler then receives that name as its fifth argument (`onEvent(event, unitToken, castGUID, spellID, spellName)`)
- Provides detection logic for specific behaviors
- Sends alerts through the unified alert system
- Gets its own tab in the config panel automatically

Registration also accepts three flags the core honours:

- `outOfCombat` - `"all"` to drop every event of the cast while its caster is fighting (what an instant spell wants), or `"start"` to drop only the cast/channel *starts* (what a spell with a travel time wants, because its completion can arrive after combat began). The core asks the caster's combat state at most once per event, and only if some listening module asked for the rule.
- `noScope` - this module filters no casts, so its tab omits the Monitor control it would ignore.
- `extraContent` - a function that adds the module's own options below the shared alert controls on its tab.

`allCasters` is the fourth, and you probably do not want it: it opts the module out of the core's group-member filter, so casts by pets, minions and NPCs reach it too.

What the core guarantees about the *values* it hands over, because 12.x hands some of them to you in a form you are not allowed to look at:

- `unitToken` is a group slot Tattle resolved itself (`player`, `partyN`, `raidN`), so the same player cannot reach a module under two tokens and a module's per-cast state can be keyed on it. A group member the client hands over as a secret value it will not identify is reported and dropped rather than passed through: a module keys its state on this value, and keying a table with a secret is an error, not a miss. The exception is a module that registered `allCasters` (pets, minions, nameplates), which is asking about casters that have no group slot to resolve to in the first place. Names come from `Tattle.GetUnitShortName` / `Tattle.CasterLabel`, never from the token
- spell identity is a name, matched by the core. Comparing a client-supplied name, GUID or unit token with a literal is what crashed alpha.3 inside restricted content - a secret string reports as a string and then refuses to be compared - so modules go through `Tattle.NameMatches`, `Tattle.ResolveSpellName`, `Tattle.GetUnitShortName` and `Tattle.CasterLabel` instead of `UnitName`, `UnitDisplayName` or `C_Spell.GetSpellName`. The harness audits for exactly that
- a cast the client would not let Tattle classify is not passed to modules as "not our spell". It is dropped, said once in chat, and counted in `/tattle status`
- anything the core had to swallow - a module that threw, a refusal it could not resolve - is counted in `Tattle.ReportProblem` and listed by `/tattle status`, so a silent run is not an undiagnosable one

### Creating a New Module

To add a new detection module:

1. Create a new file in `Modules/YourModule.lua`
2. Register the module with `Tattle:RegisterModule()` (declared `events` are registered for you)
3. Implement detection logic in the event handler
4. Add the file to `Tattle.toc`

See `Modules/CastSpells.lua` for the two cast detectors - Life Grip and Rescue are the same shape, so one table-driven factory registers both - and `Modules/Silencer.lua` for a module that reads auras instead of casts.

## Technical Details

### Working around the 12.0 addon restrictions

Midnight 12.0.0 removed `COMBAT_LOG_EVENT_UNFILTERED` (registering it now raises `ADDON_ACTION_FORBIDDEN`), and that was the only API that carried a spell's **destination**. Two techniques replace it:

- **Secret spell IDs**: inside restricted content the `spellID` from cast events is a secret value - it cannot be compared with `==`, printed, or used as a table key. Tattle resolves its own known IDs to spell names once at startup and compares against the name the core resolves for each event (`C_Spell.GetSpellName`, falling back to `C_Spell.GetSpellInfo`).
- **Auras as destinations**: Life Grip and Rescue mark the player they grabbed with a short aura, so the victim is named by scanning group auras (`C_UnitAuras.GetAuraDataBySpellName`), which 12.1.0 made readable out of combat again.
- **The caster's target as the fallback**: the Swapblaster marks nobody, so its other half comes from `<caster>target`, read when the cast starts. The toy requires a target - its own tooltip says *Swaps your location with another party member* - and that token is group data of the same family raid frames read. Where the client does not sync it, the alert leaves the victim out rather than guessing.

### Performance

There is no `OnUpdate` anywhere in the addon, so nothing runs per frame and there is no GPU work beyond the two text frames (`TattleScreenAlertFrame` while an alert is up, and the optional watch list). Everything the addon does is event-driven. What that costs:

- **Cast events are the only noisy input.** In a fight the client reports every raid member's every cast, plus their pets, minions and totems. The core asks is-this-caster-one-of-our-players first and then resolves the spell name **once per event** with `C_Spell.GetSpellName` (a plain string - no table allocated), dropping the event unless a module registered that name. The caster is asked first not because it is cheaper but because it is the safe question: a spell name derived from a secret spell ID cannot be used as a table key in restricted content, while the unit queries are documented to accept secret values. Three modules used to each call `C_Spell.GetSpellInfo` on every cast, which is three API calls and three thrown-away tables per cast; the harness asserts exactly one resolution per cast event, and that a pet or NPC cast costs none at all.
- **Four gates run before any module code**: addon enabled, grouped, spell name watched by somebody, caster is a group member. Out of a group the addon does nothing at all.
- **Aura and target scans are cached and throttled.** The group's unit token lists (`Tattle.GroupUnitTokens` / `GroupTargetEntries`) are built once and dropped on `GROUP_ROSTER_UPDATE`, so a watch-list sweep allocates nothing. Scans are driven by `UNIT_AURA` / `UNIT_TARGET` plus a 0.5 s ticker, throttled to no faster than every 0.25 s - about four sweeps of ~25 aura lookups a second at the ceiling, and only while the watch list is switched on. The frame is re-measured only when its text actually changed.
- **Nothing is created until it is needed.** The config panel (~200 widgets) is built the first time you open `/tattle`, not at login; the watch list frame and its timer are created when you tick them and the timer is cancelled when you untick them.
- **Localised globals, early returns, and `pcall` around anything that may receive a secret value**, so a restricted context cannot error a module.

If you want the addon to cost nothing: untick the watch list on the Silencers tab, and the only work left is one name lookup per cast event and an immediate return.

### When alerts fire

The addon only processes cast events when:
- The addon is enabled
- You are in a party or a raid (these abilities require a group, so out of one there is nothing to watch - `/tattle probe` follows the same rule)
- The caster is one of your group's **players**. Nothing Tattle watches can come from anything else - the Swapblaster is a toy and Life Grip, Leap of Faith and Rescue are player spells - so a hunter's pet, a warlock's minion, a totem and every NPC are rejected before their spell is even named. Membership includes you, which the `partyN` / `raidN` tokens do not
- The cast is a spell some module registered (`Tattle.WatchSpellNames`)
- The module's `Monitor` scope allows the cast
- **You are not fighting** (`Tattle.IAmInCombat()`, kept current by `PLAYER_REGEN_DISABLED`/`PLAYER_REGEN_ENABLED`). While you are, nothing downstream is evaluated at all
- The module's combat policy allows the *caster* (`outOfCombat`). Both grab spells are judged at every phase - one that resolves mid-fight is a raid tool, not a mugging. The Swapblaster is judged only at its **start**, so a swap you began out of combat is still announced even if landing it is what started the fight - provided you are still out of combat yourself when it lands
- Nothing Tattle watches is announced for a caster who is not one of your group's players, which is why `allCasters` exists but is off by default

### Verifying spell IDs

The shipped IDs were checked against the live 12.1.5 spell database, but the API behaviour that *delivers* them is best confirmed on your own client:

1. `/tattle debug` then `/tattle probe`, then use each ability on yourself and on a friend
2. The probe prints every cast event it sees (including the channeled `CHANNEL_START` / `CHANNEL_STOP` the Swapblaster uses), whether the caster argument can be named, whether any destination argument is exposed, and which group auras are visible - which is what the "on Donut" half of an alert depends on
3. It also prints the group's Neural Silencer wearers and what it can read from other players' target tokens - which is all the optional watch list has to work with, and also where the Swapblaster's victim name comes from
4. If an ID is wrong for your build, enter the right one in the module tab's spell ID editor and `/reload`

## The Tattle Turtle (icon and artwork)

![Tattle Turtle](TattleTurtle.png)

| File | What it is for |
|---|---|
| `TattleTurtle.tga` | The in-game icon: 128×128, 32-bit uncompressed, bottom-left origin. Referenced by `## IconTexture` in `Tattle.toc`, so it shows in the addon list |
| `TattleTurtle.png` | The same 128×128 picture, for the README (excluded from the packaged addon) |
| `Tools/tattle-turtle-512.png` | 512×512 upload for the CurseForge project icon |
| `Tools/tattle-turtle-32.png` | What it looks like at addon-list size - the readability check |

It is not a hand-drawn asset, it is **generated**: `Tools/make_icon.py` renders the
scene (plaque, turtle, speech bubble) with no third-party dependencies and writes
every size from one design, so the TGA and the PNGs can never drift apart.

```bash
python3 Tools/make_icon.py     # rewrites the .tga and all three .png files
```

The layout lives in the constants at the top of that file (`SHELL`, `HEAD`, `BUB`,
`SCUTE_SIZE` and the palette), in 128-unit design coordinates - move the turtle by
editing numbers and re-running, not by pushing pixels.

## Requirements

- World of Warcraft retail 12.1.x. `Tattle.toc` declares the interface values `120107` (12.1.7) and `120105` (12.1.5). The 12.0 line was dropped, so a client still on 12.0.x will list Tattle as out of date
- No dependencies, no saved-game addons, no extra libraries

## Releases & CI

Two GitHub Actions workflows:

- **Test** (`.github/workflows/test.yml`) runs on every push to `main` and on pull requests. It installs `lua5.1` and runs `Tests/wow_stub.lua`, a stub WoW client that loads the addon in TOC order and asserts alert routing, instant-cast handling, scope gating, silent joining, non-player cast rejection, the config panel tabs and the spell-ID editor. Locally: `lua Tests/wow_stub.lua` (exit 0 = pass).
- **Release** (`.github/workflows/release.yml`) runs on an **annotated tag push** (`v*`). `BigWigsMods/packager` builds the addon zip from `.pkgmeta`, names it `Tattle-<version>` using the `## Version` in `Tattle.toc`, creates the GitHub release for the tag, attaches the zip, and uploads to CurseForge using `## X-Curse-Project-ID: 1782380`.

To ship a version:

1. Bump `## Version` in `Tattle.toc`, and turn the `## [Unreleased]` heading in `CHANGELOG.md` into `## [<version>] - <date>`
2. Run the harness: `lua Tests/wow_stub.lua`
3. Tag and push: `git tag -a v0.2.0-alpha.3 -m "Tattle 0.2.0-alpha.3"` then `git push origin main v0.2.0-alpha.3`

The tag must be **annotated** (`git tag -a`), because the packager reads the version from the tag and builds the changelog from the commits between tags.

CurseForge publishing needs a CurseForge API token (created at authors.curseforge.com, account settings -> API tokens) stored as a repository secret named `CF_API_TOKEN` (the packager's own name for it; `CF_API_KEY` is accepted too). Without that secret the CurseForge upload is skipped and everything else still runs - in which case download `Tattle-v<version>.zip` from the GitHub release and upload it on the project's files page by hand.

## Development

The repository, not the packaged addon: the release zip ships the files above the
`Tests/` line and nothing below it.

```
Tattle.toc              load order, interface versions, saved variables, CurseForge project ID
Core.lua                settings, the event frame, the cast-event filter, alert routing,
                        group/aura/silencer helpers - everything more than one module needs
Probe.lua               /tattle probe: what your client actually exposes
Commands.lua            the /tattle slash command
ScreenAlert.lua         the on-screen alert frame (created on first use)
Config.lua              the config panel, its shared controls, one tab per module
ConfigSpellIDs.lua      the per-module spell ID editor
Modules/Swapblaster.lua Swapblaster detection
Modules/CastSpells.lua  Life Grip and Rescue, from one factory
Modules/Silencer.lua    Neural Silencer: the shared protection lookup + watch list
Tests/wow_stub.lua      a stub WoW client and 359 checks; loads the addon in TOC order
Tools/                  check_lua51.sh (both Lua floors), make_icon.py (the turtle icon)
```

Every file opens with `local _, Tattle = ...` and receives the same table the core
created, so the only globals the addon leaves behind are `TattleDB` (saved
variables) and the slash command. Load order in `Tattle.toc` is the dependency
list: Core first, everything else after it.

Run the checks with `lua Tests/wow_stub.lua` (Lua 5.1; CI installs `lua5.1`). It
is a real harness, not a mock of what the code should do: it models raid tokens
the way the client numbers them, counts API calls so a claim about cost is
asserted rather than asserted, and fails if a widget is handed a `nil` where the
client demands a number. If you change what an alert says, change the check that
quotes it.

## Version

Current version is defined in `Tattle.toc`

## License

MIT (`LICENSE`), the same terms as tarballs-dadabase. `LICENSE` is not in the
`.pkgmeta` ignore list, so it ships inside the addon folder: the repository, the
CurseForge project's license field and the zip somebody installs all agree.
