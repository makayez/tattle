# Recent Updates

### The key is not Tattle's turn either: off in Mythic+ and PvP
**Before**: Tattle was silent in a Mythic+ or PvP instance while you fought - the combat gate -
and announced between pulls, under the client's secrecy rules. That was a design with a reason:
restricted content is where the griefing happens. The reason stopped holding. A key is a
coordinated push where the out-of-combat grabs Tattle announces are not the failure mode, and
restricted content is exactly where the client hands back the fewest answers - so the addon was
most talkative precisely where it could say the least true things.

**Now**: a Mythic+ key, a battleground, or an arena is where Tattle is off. The addon asks the
client's own detectors - the active keystone, `IsInBattleground`, `IsInInstance`'s instance
type - on every world transition, and any yes switches it off until the next one. The watch
list goes away on the way in and comes back on the way out, the same path combat already used.
And the rule the addon is built on still holds at the edge: a build whose detectors cannot be
confirmed runs on the old behavior rather than quietly going silent. Detection that cannot
answer is not evidence of restricted content, and "off in keys" must not become "off
everywhere".

**Also fixed**: a Rescue you were grabbed by no longer reports that you cast it. Rescue is two
spells - the Evoker's cast, and a passenger-side helper that fires on the grabbed player's
client naming the grabbed player as its caster - and both are named "Rescue", so the name-based
filter could not tell them apart. The addon on the grabbed player's machine announced that the
grabbed player had cast the grab on their rescuer: with chat alerts on, the whole group was told
that the person who was picked up had picked themselves up. The passenger-side half is now
identified by its ID and dropped; the Evoker's own event fires for the same flight and carries
the real story.

**What you'll see**: `/tattle status` grows an "In Mythic+/PvP" line - YES (and which kind),
NO, or UNKNOWN, which is what a client that answers none of the detectors gets, printed as
UNKNOWN rather than folded into NO. `/tattle probe` grows a content-gate line printing what
each detector answered: a run where every entry is absent or refused is the fallback the addon
runs on, and it is worth running once in a real key and a real BG to confirm the detector list.

### The fight is not Tattle's turn: what "silent in combat" cost
**Before**: Tattle said nothing while you fought, and the docs said it stayed quiet. Both were
true and both were beside the point. The watch list refreshed from a timer of its own, and a
timer callback never passes through the gate that reads "are we in combat", so a group running
a Mythic+ key spent the whole encounter sweeping the raid's auras twice a second - in the one
context where the client hands those reads back as refusals. That is where the LUA errors came
from, and `/tattle status` said "no reported problems" throughout, because no module had
failed. A timer had, and nothing was listening for a timer

**Now**: Tattle is idle while you fight, not merely silent. Every timer goes through the core,
which owns the combat gate and reports a callback that throws; the watch list goes away when
combat starts and comes back the moment it ends - not on the next tick, on the transition.
The two timers allowed to run mid-fight are the ones that take something away: an alert that
was already on screen still fades out on its own, and a "Saved, now reload" notice still
clears itself, because a promise made out of combat cannot be revoked by pulling

**Also fixed**: unticking the Neural Silencer module now turns it off - it was switching off
its alerts only, while the list stayed on your screen and kept sweeping, so `/tattle status`
could call a live list "off". Closing the options window while repositioning the list or the
alert now puts the demo away instead of leaving sample names on your UI. The watch list says
`Targeting you: none we can see` when your client was told nothing, instead of the same word it
uses when nobody is targeting you. The list can no longer name you as one of your own watchers
after the raid re-indexes mid-fight - the beta's `you and you`, through a second door. A Life
Grip you declined by moving now ends its own cast record, so the spell's next use is not
announced as an interruption of the one you dodged - with its sound missing, because the
declined cast had already spent the noise. And a probe can no longer say two people traded
places using positions from two different casts

**What that found**: three review passes over the same tree, because the first answer was
always "that one is fine" and the next pass found the file next to it. The watch list kept a
private copy of the raid roster, which is the shape that goes stale; it is gone, and the list
now asks the core, which owns that answer and refreshes it on roster changes. And the suite had
never once run on the Lua CI runs: the first `lua5.1` execution could not compile the harness at
all, which is a missing gate wearing a green badge - so there is a `Tools/check_lua51.sh` now,
and it fails when no 5.1 exists to ask rather than skipping. 264 checks became 359, all of them
mutation-tested, all of them green on both interpreters

**What you'll see**: a quiet addon during an encounter. The list appears when you are grouped
and out of combat, disappears on the pull, and returns with current names the instant combat
ends. Alerts behave as before, including fading out if you pull with one on screen. If anything
looks wrong mid-fight, `/tattle status` now counts errors that are not inside a module, so the
number you read there is worth something

### Two betas later: what a name in an alert is worth
**Before**: `Donut used Swapblaster on Pancakes`, where Pancakes was whoever the caster's
target frame pointed at when the cast began. The entry below in this file described that as
the design. It was a guess wearing evidence: a `@mouseover` macro leaves that frame sitting
on whoever the caster last clicked, and the alert printed that member as the victim of a
swap that never touched them

**Now**: the alert says the thing the evidence supports. A name from the client's own
cast-target APIs is named as whom the spell landed on - `used Swapblaster on Maple`. A name
from the caster's interface is named as where they were aiming - `used Swapblaster - aiming
at Pancakes`. Nothing answering says neither. A name the client keeps as a secret value is
asked back through the client's own comparison rather than thrown away, and a name that
belongs to nobody in your group stays unresolved. Every sentence about a cast that did not
land uses the aiming wording whatever the evidence, because a cast that arrived nowhere
arrived on nobody

**Also fixed**: a Neural Silencer aura read that the client *refused* could be counted as a
member who is protected, so the watch list could name someone as protected on the strength
of a value the client forbade this addon to look at. It now says `Unknown (+2 hidden by the
client)`, and an empty group and a refused group are two different sentences

**What that found**: two client APIs were looked up once at load time, which no test could
exercise an absence of, so the "what if this build doesn't have it" guards had quietly
become comments. Everything is asked for at the moment it is called now, and there is a
harness section that takes each API away in turn and runs the same alerts - 240 checks
became 264, and every new one was mutation-tested


### The swap finally says who it was aimed at
**Before**: `Donut used Swapblaster`. Every doc said the victim cannot be named,
because the toy marks nobody and 12.0.0 deleted the one API that reported a spell's
destination

**Now**: `Donut used Swapblaster on Pancakes` - or `on you`, which is the whole
reason to install this. The victim is read from the caster's own target at the
moment the cast starts, which is when the toy requires a target (*Swaps your
location with another party member*). A client that is never told other players'
targets gets the old sentence with nobody named, because the answer to "who was
their target" is "your client was not told", not a guess

**What that found**: the settled cast record - kept so the two halves of one cast
cannot announce it twice - was permanent, so a caster's *next* swap, if it reached
the module only as a completion, matched the old record and was thrown away as a
duplicate. Records now expire after 8 seconds

**Also true of this build**: the whole review pass below, the raid unit-model fix
(the addon was scanning you twice and saying so out loud), and 107 checks became 117


### The review pass: one event frame, and the addon was reading you twice
**Before**: `EventListener.lua` and `Core.lua` each created an event frame and
both registered the same six cast events; Life Grip, Rescue and Swapblaster each
carried their own combat check and their own spell-ID-to-name boilerplate;
`Core.lua` was 1.2k lines and included the probe and the slash command

**Now**: the core owns the one event frame and the cast filter, and spells the
combat rule once (`outOfCombat = "all"` for the grab spells, `"start"` for the
Swapblaster, whose landing still arrives because a swap begun while walking can be
what pulls you into the fight). `EventListener.lua` is deleted, Life Grip and
Rescue are one table-driven file (`Modules/CastSpells.lua`), and the probe, the
slash command and the spell ID editor are their own files. The only globals left
are `TattleDB` and the slash command

**The bug**: in a raid you hold one of the `raidN` indexes *and* you are `player`,
and the core's group token list appended both - so you were scanned twice. The
watch list said `you and you`; a blocked cast said `it failed because you and you
are using a Neural Silencer`; a Life Grip on you read `on you and you`; and an
Evoker who Rescued somebody was reported as their own passenger

**Why it took this long**: the stub harness modelled a raid of two as `raid1` and
`raid2` being other players, which is not a shape the game can produce. Fixing the
model turned the bug into five failing checks, and deleting the core's
double-counting turned them green again - the fix is pinned by checks, not by a
comment. Checks went 97 to 106, and the harness now also fails if a widget setter
is handed `nil` where the client wants a number, which is how `SetSize(700, nil)`
slipped past it once


### 0.2.0-alpha.1 is out
**Before**: the work since the last tag sat in the tree - the rename, the Neural Silencer
module, the performance pass, the LFR chat fix, the icon - and there was no CurseForge
project to put it on

**Now**: tag `v0.2.0-alpha.1` is pushed, and pushing an annotated tag is the whole release
procedure: `BigWigsMods/packager` builds `Tattle-v0.2.0-alpha.1.zip`, creates the GitHub
pre-release and - once a CurseForge token exists as a repository secret - uploads to
CurseForge project 1782380 through `## X-Curse-Project-ID` in `Tattle.toc`. The zip is
verified to contain the 12.x addon and nothing else: four modules, core, config, screen
alert, event listener, the TOC, the TGA and nothing from `Tests` or `Tools`

**Now also true**: the repository secret exists, so the same run uploaded the file to
CurseForge project 1782380 (`Uploading Tattle-v0.2.0-alpha.1.zip (12.0.1,12.0.0 alpha)
to https://wow.curseforge.com/projects/1782380 - Success!`). The first cut of the tag did
not: its workflow read the token from a secret named `CF_API_KEY`, the secret is
`CF_API_TOKEN`, and the packager logged an empty token and skipped CurseForge. Moving the
token-agnostic workflow into the tagged commit and re-cutting the tag fixed it

### Renamed: Snitch -> Tattle
**Before**: the addon, its folder, its chat command (`/snitch`), its global and its
saved variables (`SnitchDB`) were all called Snitch

**Now**: Tattle - `Tattle.toc`, `/tattle`, `Tattle`, `TattleDB`, `TattleConfigPanel`.
`/tattle` is the only command; the old spelling is not registered, so a stale
keybind fails visibly rather than working behind an alias the docs do not teach

**Gotcha**: saved variables are stored per addon folder and one addon cannot read
another's file, so configuration starts fresh. To keep yours, copy
`WTF/Account/<account>/SavedVariables/Snitch.lua` over `Tattle.lua` and rename the
top-level variable inside it

### Supported interface moved to 12.1.x
**Before**: `## Interface: 120001, 120000` - the 12.0 line

**Now**: `## Interface: 120107, 120105` - 12.1.7 and 12.1.5, the same pair the other
addon in this family declares. No Lua changed: a scan of every global the addon calls
came back as cast/aura/target events, `C_Spell` lookups, `C_UnitAuras`, the group
queries, `C_Timer`, `PlaySound`, `SendChatMessage` and the widget/Settings API - none of
which moved between 12.0 and 12.1, and there is no `GetBuildInfo` branch to update

**Why it needs a release, not just a commit**: CurseForge stamps a file's supported game
versions from `## Interface` when the file is uploaded. The alpha.1 file is filed under
12.0.1/12.0.0 for good, so the label only moves by publishing a new file

## Major Changes

### Per-Module Alert Configuration 
**Before**: All modules shared the same alert settings (global console, chat, audio, screen settings)

**Now**: Each module has its own independent alert configuration!

**Benefits**:
- Swapblaster can use screen + audio alerts
- Life Grip can use console output only
- Each module fully customizable

**How It Works**:
1. Global master switch (`/tattle` → "Enable Tattle") - turns entire addon on/off
2. Per-module enable/disable (module checkbox)
3. Per-module alert settings (click "Configure..." button)

### New Life Grip Module 
Detects when a priest uses Life Grip (Leap of Faith) **while out of combat**.

**Features**:
- Alerts on cast start with target identification
- Reports successful grips
- Reports cancelled/interrupted casts
- **Only triggers out of combat** (legitimate in-combat usage is ignored)

**Spell ID**: 73325 (verify in-game, may need adjustment)

## Configuration UI Changes

### Main Config Panel
```
/tattle
├── Global Enable/Disable (master switch)
└── Modules:
    ├── [x] Swapblaster Detector [Configure...]
    └── [x] Life Grip Detector [Configure...]
```

### Per-Module Config Panel
Click "Configure..." next to any module:
```
Module Name - Alert Configuration
├── [ ] Console output
├── [ ] Chat message
│   └── Chat type: [Party ▼]
├── [ ] Audio alert
│   ├── Sound: [Raid Warning ▼]
│   └── [Test] button
└── [ ] Screen warning
    └── [Appearance...] button (global screen settings)
```

### Screen Alert Appearance Panel
Accessed from any module's config:
- Font selection (4 fonts)
- Font size (16-72)
- Display duration (1-10 seconds)
- Background on/off
- [Reposition Alert] button
- [Test Alert] button

**Note**: Screen appearance (font, size, position) is **global** - affects all modules. Each module controls whether to **show** screen alerts.

## Data Structure Changes

### SavedVariables Format

**Before**:
```lua
TattleDB = {
  enabled = true,
  alerts = {  -- Global alerts
    console = true,
    chat = false,
    ...
  },
  modules = {
    swapblaster = {
      enabled = true
    }
  }
}
```

**After**:
```lua
TattleDB = {
  enabled = true,  -- Global master switch
  modules = {
    swapblaster = {
      enabled = true,
      alerts = {  -- Per-module alerts!
        console = true,
        chat = false,
        chatType = "PARTY",
        audio = false,
        audioFile = 8959,
        screen = false
      }
    },
    lifegrip = {
      enabled = true,
      alerts = {
        console = true,
        chat = false,
        ...
      }
    }
  },
  screenAlert = {  -- Global screen appearance
    fontSize = 32,
    font = 1,
    ...
  }
}
```

## Command Changes

### `/tattle status` Output

**Before**:
```
Tattle Status:
  Enabled: ON
  Version: 0.1.0
  ...
Modules:
  [Swapblaster Detector] ON
Alerts:
  Console: ON
  Chat: OFF
  ...
```

**After**:
```
Tattle Status:
  Global Enabled: ON
  Version: 0.1.0
  ...
Modules:
  [Swapblaster Detector] ON
    Alerts: Console=ON, Chat=OFF (PARTY), Audio=OFF, Screen=ON
  [Life Grip Detector] ON
    Alerts: Console=ON, Chat=OFF (PARTY), Audio=OFF, Screen=OFF
```

## Migration / Compatibility

**Good News**: If you have existing settings, the addon will:
1. Initialize per-module alert settings with defaults
2. Keep your existing module enable/disable states
3. Not break or lose any existing configuration

**First Time Opening Config**:
- Each module will have default alerts (console=ON, others=OFF)
- You can customize each module independently
- Settings save automatically

## Testing Checklist

1. **Existing Settings**:
   - [ ] Load addon with existing TattleDB
   - [ ] Verify modules still enabled/disabled correctly
   - [ ] Open config, verify per-module settings initialized

2. **Swapblaster Module**:
   - [ ] Open Swapblaster config
   - [ ] Enable screen + audio
   - [ ] Trigger Swapblaster alert
   - [ ] Verify both screen and audio work

3. **Life Grip Module**:
   - [ ] Open Life Grip config
   - [ ] Enable console only
   - [ ] Have a priest use Life Grip out of combat
   - [ ] Verify console alert appears
   - [ ] Verify no screen/audio (if disabled)

4. **Global Master Switch**:
   - [ ] Disable addon globally
   - [ ] Try to trigger any module
   - [ ] Verify no alerts appear
   - [ ] Re-enable, verify alerts work again

5. **Screen Appearance**:
   - [ ] Open screen config (from any module)
   - [ ] Change font size
   - [ ] Reposition alert
   - [ ] Test alert
   - [ ] Verify changes apply to all modules

## File Changes

### Modified:
- `Core.lua` - Updated to support per-module alerts
- `Config.lua` - Complete UI redesign for per-module config
- `Tattle.toc` - Added Life Grip module

### Added:
- `Modules/LifeGrip.lua` - New Life Grip detection module
- `UPDATES.md` - This file

### Unchanged:
- `ScreenAlert.lua` - No changes needed
- `Modules/Swapblaster.lua` - No changes needed (works with new system)

## Spell IDs

Verified against the live 12.1.5 spell database, so the checking this file used to ask for is already done:

| Ability | Verified ID | What the guess got wrong |
| --- | --- | --- |
| Life Grip | `73325` | Correct. Still named "Leap of Faith" in 12.x, instant, 40 yd |
| Swapblaster | `161399` | `470116` was wrong: it is an internal test spell ("Chasting Strike"). The cast is a spell named **"Swap"**, 1.5 sec channeled |
| Neural Silencer | `156779`, `384129` | `470344` was wrong (a hidden test aura, "Supercharged"), and the buff is **Neural** Silencer |
| Rescue | `370666`, `370667` | New module; `370667` is the passenger-side aura and is a strong candidate rather than a confirmed link |

`/tattle probe` confirms what your own client exposes. Overrides go in the module tab's spell ID editor, not in code.

## Summary

- Per-module alert configuration implemented
- Life Grip detection module added
- Configuration UI redesigned
- Data structure updated
- `/tattle status` enhanced
- Backward compatible
- Documentation updated

**Ready for testing!**
