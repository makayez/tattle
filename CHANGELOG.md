# Changelog

All notable changes to Tattle will be documented in this file.

## [0.2.0-beta.5] - 2026-12-13

### Fixed

- **A Rescue you were grabbed by reported that you cast it.** Rescue is two spells: the Evoker
  casts 370666, and the grabbed player's client fires the passenger-side helper 370667 - as a
  cast event naming the passenger as its caster. The Rescue Detector matched its spells by
  name, and both halves are named "Rescue", so the name filter could not tell them apart: the
  addon on the grabbed player's machine announced that the grabbed player had cast the grab on
  their rescuer - "you used Rescue on Pancakes", when Pancakes was the one who flew. With chat
  alerts on, that false accusation went to the whole group; the addon itself became the accuser
  of the wrong person, in the content it exists to police. The Evoker's own event fires for the
  same flight on the same client and carries the real story, so the passenger-side half is now
  identified by its ID and dropped before it can arm anything or speak. In restricted content a
  spell ID arrives as a secret value, so the identification goes through the core's safe
  matcher, whose type gate now takes numbers as well as strings; a client refusal is not
  evidence of either half, and the event continues through the normal path rather than being
  dropped on a question the client would not answer.

### Changed

- **Mythic+ keys and PvP matches switch the addon off.** The combat gate had already silenced
  the addon while a key's bosses were being fought, and the docs called the between-pulls
  alerts a deliberate design ("restricted content is where the griefing happens"). That is
  reversed: a Mythic+ key or a PvP match is where Tattle is off. Detection asks the client's
  own candidates at call time - `C_ChallengeMode.GetActiveKeystoneInfo`, `IsInBattleground`,
  and `IsInInstance`'s instance type - each under `pcall`, each answering yes / no / "would not
  say", cached like the combat flag and re-read on every world transition. Any yes is quiet;
  every answered no runs; and nothing answering at all runs on the fallback the addon has
  always run on, because "off in keys" must not become "off wherever detection fails": a build
  whose detectors cannot be confirmed is a build that would silently stop announcing for
  everyone whose client refuses them. The watch list goes away on the way into a key and comes
  back on the way out, the same transition path combat uses. `/tattle status` prints the
  verdict - `UNKNOWN` included rather than folded into NO - and `/tattle probe` grows a line
  printing what each detector answered. One gap is documented rather than guessed at: a
  keystone started after the group has entered the instance does not re-fire
  `PLAYER_ENTERING_WORLD`, so that key runs until the next transition.

### Harness

- 359 checks became 379. The five new Rescue checks pin the drop at both ends: the full flight
  alerts once, correctly attributed; the passenger-side half alone alerts nothing, even when the
  Evoker was fighting (it must not smuggle a combat-gated alert back in through the grabbed
  player); and the same drop holds under restricted content with every argument secret. The
  fifteen content-gate checks pin the verdict table in both directions - silence in a simulated
  key, battleground, and arena, an ordinary dungeon still watched, and the no-detector and
  refusing-detector fallbacks still announcing - plus the watch list's way in and out. The
  content checks also caught a harness bug of their own: a scenario that rewound the client
  clock to fake a stale record broke the forward-only rule the rest of the file relies on, and
  now ages forward instead.

## [0.2.0-beta.4] - 2026-12-07

### Fixed

- **Tattle did real work in the middle of your fight, and could throw there.** The addon has
  always promised to be silent while you are fighting, and the promise was kept in exactly
  one place: the event dispatcher. The watch list refreshed from a `C_Timer` ticker, and a
  timer callback never passes through the dispatcher - so a group with the watch list on
  spent every Mythic+ key and rated PvP match sweeping the raid's auras and rewriting the
  list twice a second. Mid-encounter is precisely where those reads arrive as refusals, and
  the ticker callback was not wrapped in anything, so a single line that raised produced an
  error bag every half second for the rest of the fight and never once appeared in
  `/tattle status` - no module had failed, so nothing was counting it. The on-screen list is
  now hidden during combat and nothing at all is asked of the client; it is back the moment
  combat ends, on the transition rather than on the next tick.
  Cost of the fix: the watch list is *gone* during a fight instead of stale. That is the
  honest state - inside a key it could not have told you anything it was allowed to say - and
  it is what "Tattle is idle while you fight" was always meant to cover.
- **A refused unit read could shrink the group instead of being reported as refused.**
  `UnitExists` was called bare and tested for truthiness, so a client that refused it dropped
  that member from the group list entirely - out of the aura sweep *and* out of the "hidden by
  the client" count, which is how a watch list ends up quietly shorter than the raid. A member
  whose existence is refused is now kept (so a later refusal is counted as withheld, not as
  absent), and a group snapshot taken over a refusal is not cached: a member count that came
  back unanswered once used to be able to freeze "just me" until the next roster change.
- **Clicking "Reposition" could be interrupted by the alert you were repositioning.** An
  alert already on screen kept its fade timer armed when drag mode started, so three seconds
  into moving the box the timer fired and hid the frame under your cursor - a preview vanishing
  mid-drag, followed by a save that wrote a position nobody was looking at. Drag mode now takes
  the alert down first, which is also what cancels its timer.
- **A module switched off at its own tab kept working.** The Silencers tab's "Enable module"
  checkbox wrote the saved field and nothing else, and nothing in that module ever read the
  field: the core consults it before delivering a cast or an alert, but the watch list is
  repainted by the *module's own* timer, and a field write cannot reach a timer. So unticking a
  module left its list on screen - and that list kept reading the raid's auras twice a second,
  in every room of every instance, for a feature `/tattle status` was reporting as OFF. A module
  now treats its own switch as part of being off: the list disappears when the box is unticked,
  the sweep stops, and the tick is cancelled rather than left to wake up and do nothing 120
  times a minute. The panel also tells a module when its settings changed, and the core carries
  that hook instead of dropping it at registration. A module switched off without the panel -
  last night's saved variables, a profile swap - now stops painting too, which is reached and
  checked through the reposition teardown: the only way left into the draw path of a module
  nobody is listening for.
- **Closing the config window during "Reposition" could leave the demonstration names on
  screen.** Both reposition previews are built to stay up until "Done Repositioning" is
  clicked, and closing the window by its own X never left reposition mode. The watch list kept
  the sample `Neural Silencer: Donut, Pancakes` painted over the UI permanently - it cannot
  repaint itself while it believes a player is holding it - naming people who were never in the
  group, and the screen alert's preview stayed up with its mouse enabled, swallowing clicks
  inside its rectangle until somebody reopened the panel and pressed the button. Closing the
  window now leaves reposition mode wherever it finds it, and asks before hiding anything, so a
  warning that is genuinely on screen stays on the screen.
- **The wearer sweep ran for a wearers line nobody drew.** The list asks the client about every
  group member's aura to build the "wearing a silencer" line, and did it whether or not that
  line was switched on - so a player who switched the line off was still paying five to
  twenty-five aura reads twice a second for a table the draw function then discarded.
- **The probe could describe a swap that never happened.** Its position samples are keyed by the
  caster, because the probe cannot identify a cast, and only the comparison path dropped them: a
  channel that ended without a readable stop left its start snapshot filed under that caster's
  slot, and the next stop the probe saw for the same caster - one whose own start it had missed -
  printed "traded places" naming a member on the strength of two moments taken from two
  different casts. Out of a beta that is worse than a missing line, because it sends the reading
  after a move nobody performed. Samples are now stamped with the clock reading they were taken
  at and a comparison refuses a sample older than any channel Tattle watches could run - and
  what the guard deliberately does *not* do is drop an interrupted cast's sample, because the
  client sends `INTERRUPTED` and `CHANNEL_STOP` together for a backfire, in the same second.
  Both halves are checked.
- **Login could be ended by a client-owned helper.** Three places assumed an API exists at
  `ADDON_LOADED`, which is before the event dispatcher opens: reading the version out of the
  TOC, and `Settings.RegisterCanvasLayoutCategory` / `RegisterAddOnCategory` when the Interface
  Options entry is built. An error in any of them left an addon that had its settings, answered
  `/tattle status` with "no reported problems", and never said a word about a cast again - the
  same class of bug as beta.2's `Settings.Close` crash, one level further up, and with much more
  lost. All three are now asked for rather than assumed, and each login step is isolated: a
  step that still throws costs that one feature and names itself in `/tattle status`.
- **The watch list could name you as somebody targeting you.** It kept its own copy of the
  group's target tokens, rebuilt on a roster event - and a roster event that arrives while you
  are fighting is dropped by the idle gate, while the core drops *its* cache for that event
  ahead of the gate. So the module was left holding the roster as it was before the pull. That
  matters when the raid re-indexes during a fight (somebody disconnects and everyone above them
  moves up): the stale copy still listed your previous index as a member, and a token in that
  list means "ask whether `<index>target` is you" - so with raid2 now being you, a healer who
  had self-targeted was drawn as somebody targeting them. Measured on the broken tree, the line
  a healer reads to know whether they are about to be gripped was `Targeting you: Me and Syrup`.
  Cost of the fix: none, and one fewer list; the core already owns that answer and already
  invalidates it correctly, so the module's copy was a second, strictly less correct opinion.
  Two checks hold it, including *never names you as somebody targeting you*.
- **A client that would not answer "is that index me?" put you in the group twice.** The group
  list tracked whether the member count, the raid flag and every `UnitExists` had answered - but
  not `IsYou`, which is its own `UnitIsUnit` call, and `UnitIsUnit` is documented as returning
  secret values, so "would not say" is the *ordinary* answer inside a key. A refusal was read as
  "not me", your raid index was appended, and every group list ends with a `player` entry: one
  list, you twice, and cached for the rest of the instance because every call that did answer,
  answered. That is beta's `Neural Silencer: you and you` report arriving by a second route,
  through the function that had already been fixed for the first one. `IsYou` keeps its two
  answers (a sentence about who you are should not stall on a refusal); the roster builders ask
  a new `IsYouAnswer`, skip you for that one sweep when it refuses, and refuse to cache what
  they built. The same blind spot in the watcher list was the worse half: there, your own index
  is an entry asking about your own target.
- **`Targeting you: nobody` was printed when the client had been told nothing.** The line said
  "nobody" both when no member was looking at you and when this client was told no group targets
  at all - two opposite worlds, one sentence, on the one line a player reads as "I am safe".
  The core already says, in the comment above the lookup that feeds it, that those may not share
  a sentence; the watchers line just did not implement it, and the checkbox label's "(needs group
  target syncing)" was carrying the whole weight. Telling them apart costs a query per member per
  sweep, which is not a trade worth making twice a second, so the sentence changed instead: it
  now says **"Targeting you: none we can see"**, which is true in both worlds, and the one case
  that can be counted for free - the client *refusing* the watcher question - reads "Unknown (+2
  hidden by the client)" the way the wearers line already does. A named member is still just a
  name, with no hedge.
- **A grab this addon declined to report could speak for the next cast.** A Life Grip or Rescue
  this module heard begin and end, but did not report - your scope is "only me" and it provably
  landed on someone else, which is the normal shape of a Priest gripping a player outside your
  group - left its cast record armed, because the record was read and cleared *below* the scope
  decision. Seconds later the same caster was interrupted on a cast this module never saw begin:
  the record said "this cast already made its noise", so the message went out **without the
  sound**, naming a person, about a cast nothing can evidence - and saying "was interrupted" for
  a spell that had succeeded. The record is now consumed above the scope decision, so dropping a
  landing ends the cast. Checked both ways: a dropped landing says nothing about what follows,
  and a grab that really was cut short is still reported.

### Hardened

- **Timers go through the core now.** `Tattle.After` and `Tattle.NewTicker` apply the idle
  gate and wrap the callback in the same report-a-problem pcall that module event handlers
  already had, so a timer cannot be both ungated and unreported. One exception exists and it
  is written out at the call site: the screen alert's fade-out runs during combat, because it
  removes UI rather than asking the client a question. A new audit fails any shipped file
  outside the core that reaches for `C_Timer` directly, with the usual "the audit actually
  opened the files" half.
- **A module can now be woken for events that arrive while the addon is idle** (`quietEvents`)
  - which is the only way a module whose job is *putting its frame away* during combat can
  learn that combat started. The core's own `TATTLE_IDLE_CHANGED` goes to the same list, so
  `/tattle off` and the master checkbox put things away immediately instead of relying on a
  tick that the switch had just stopped.
- **`UnitInRaid`/`UnitInParty` answer with an index, not a boolean** - a rewrite that routed
  every unit query through a boolean-only reader turned every "yes" (the number 3, not `true`)
  into "nobody answered", and the addon stopped recognising its own group. The harness caught
  it on the first run, which is the argument for the check existing; the three-outcome readers
  are now split by the shape the API actually returns (`AskYesNo` for yes/no, `PlainNumber` for
  counts, `PlainText` for names) rather than by wishful typing.
- **Discarded events cost nothing.** `UNIT_AURA` and `UNIT_TARGET` are this addon's two
  loudest events - a raid-wide aura burst is one event per member per change - and every one of
  them used to pay for a group-membership test before reaching a throttle check that is a
  `GetTime` and a subtraction. Nothing about what you see changed; 24 discarded events stopped
  costing 24 `UnitInRaid` calls and 14 `UnitIsUnit` calls, which is the difference between a
  sweep limit of about four a second and a burst of client traffic every time somebody's aura
  changes. Measured, not asserted-as-obvious: a check counts the calls and fails if the cheap
  question stops being asked first.
- **The rest of the shipped files stopped scheduling their own work.** The spell-ID editor's
  "Saved 3 spell ID(s)" notice was a bare `C_Timer.After`, and the timer audit only policed
  the modules and the slash command. Both are fixed together: the editor goes through
  `Tattle.After`, and the audit now covers `Config`, `ConfigSpellIDs` and `ScreenAlert` too,
  because "who may schedule work around the idle gate" is not a question only modules can ask.
- **The Swapblaster's cast window is asked for when it is read, not when the file loads.**
  With the API captured at load, the branch for "this build has no cast-window API" could not
  be executed by any test, and that branch decides a player-visible sentence: a channel with no
  window to measure says the cast *ended*, rather than telling the group the griefer failed when
  the griefer succeeded. Beta.1 shipped the wrong sentence for exactly this reason.
- **Less surface that nothing reads.** Nine core exports no file in the repository called (one
  of them commented "the probe and the test harness read this", which is true of neither), seven
  locals that were assigned and never read - including the spell-ID editor's height constant,
  which is why that box has never once had the height the constant says - one alias in the probe
  for a function the probe does not call, and two comments moved onto the functions they actually
  describe. The one with teeth is the lying comment: a reader who believes `Tattle.CAST_EVENTS`
  is the probe's contract will keep it, edit it, and wonder why the probe disagrees. The
  misplaced block sat above a phrase builder while documenting the millisecond/slack arithmetic
  of a function fifty lines further down, in the file AGENTS.md already flags for having two cast
  records that start identically. Nothing here changes what you see, and deleting all of it is
  invisible to the suite - which is the point of writing it down.

### Harness

- **A stub that lied about the client.** `C_Timer.NewTimer` handed back a `Cancel` that did
  nothing, while the client's `Cancel` removes a pending callback. So "this alert's fade timer
  was taken over" was not expressible in here at all, and any check that armed an alert and ran
  timers watched the frame get hidden anyway - which is how the reposition bug above looked
  like an addon bug for as long as this stub stood in for the client. Handles now hold a
  cancelled flag and `runTimers` drops a cancelled callback. Nothing that passes today depended
  on the old behaviour (every check re-ran green), which is the reassuring half; the interesting
  half is that no check could have told the difference either.
- **A check that could not fail was deleted rather than kept.** It is worth asserting that a
  protected member is asked about once per sweep instead of once per watched aura - but not in
  this harness, and the reason is a fact about the client: the crafted and uncrafted Mk3 apply
  one aura under one spell name, so the watched name set holds a single key and the walk has
  nothing left to skip. Deleting the early return from the aura reader changed the cost of a
  sweep by zero, so the equivalent-mutation is documented and the *fact* is asserted instead
  ("both silencer IDs resolve to the one watched aura name"). If a client ever splits those
  names, or a player types a second watched aura into the spell-ID editor, that check goes red -
  and at that point the cost claim becomes measurable and earns a real check.
- **The stub can refuse unit queries**, which it never could before: `refuseUnitReads()` makes
  `UnitExists` / `UnitIsUnit` / `UnitName` / `IsInRaid` / `GetNumGroupMembers` /
  `UnitAffectingCombat` raise the way a restricted client does. Until now the harness refused
  aura reads and could return secret spell names, but every unit question answered
  cooperatively - so "the sweep crashed on a refusal" had no shape to happen in. New checks
  cover a client that refuses them mid-sweep, and all of them were mutation-tested: ten
  mutations were run against the new checks - a module taking its `C_Timer` back, the
  wrapper's gate deleted, the module's own quiet guard deleted, the dispatcher stopped
  delivering `quietEvents`, `SetEnabled` not announcing itself, the alert fade losing its
  exemption, a refusal collapsing into "no", a group snapshot cached over a refusal, a timer
  callback neither gated nor wrapped, and the idle gate ignoring the master switch - and each
  one is now caught by a check that names it. Two of the ten initially survived, and both
  survived for the same reason: the counters were sampled after the transition that the check
  was about, so the transition's own work hid the mutation.
- **The second batch of mutations.** Eight more ran, against the checks this pass added: drag
  mode not taking the alert down, the stub's `Cancel` reverted to a no-op, `Config` assuming the
  Settings category API, the core's login-step isolation removed, the throttle moved back behind
  the group test, the cast-window API captured at load again, the spell-ID editor taking
  `C_Timer.After` back, and the aura walk continuing after a hit. Seven are caught by a check
  that names them; the eighth is the equivalent mutation described above, and is documented as
  one instead of counted as coverage.

- **Six guards that no check reached, and now all do.** An independent reviewer ran a
  guard-deletion sweep over this exact tree and was right about every one of them: a module's
  own enable switch, both reposition teardowns, the numeric filter in the spell-ID box, the
  dispatcher's per-module pcall, the watcher list cached over a refusal, the screen alert's fade
  timer being taken over by a fresh alert, the printable-name guard in front of a watched-spell
  key, and the wearers sweep's cost. Each has a check now and each check was mutation-tested.
  One deletion cannot be observed and is documented rather than counted: taking the "is it being
  dragged?" test out of the watch list's teardown changes nothing a player can see, because
  leaving reposition mode outside a drag re-paints what was already there - while the same test
  on the *alert* side, where an unconditional teardown really would take a live warning off the
  screen, is checked.
- **Cost checks need a live baseline in the same scenario.** The reviewer's first version of the
  wearers-line cost check passed, and passed because a scenario before it had left a frame in
  reposition mode, which turns every later refresh into a no-op. That is the harness's own
  "state is stickier than it looks" rule biting inside a single file, and it is the same reason
  the throttle checks sample their counters first: assert the feature works, immediately before
  asserting that switching half of it off costs nothing.
- **A mutation runner has to prove the mutation landed.** Two "no check catches this" results
  this round came from an anchor that spanned a line break and matched nothing: a mutation that
  silently fails to apply is the most misleading kind of green there is. The runner now counts
  matches and refuses to run the suite unless the edit landed exactly once - and both phantom
  results turned out to be already covered.

- **Three of this round's findings were wrong, and the corrections are the useful part.** The
  stale-copy bug was real but its symptom was guessed: the claim was "prints nobody or someone",
  the measurement was `Targeting you: Me and Syrup`, and the difference matters because the shape
  that reproduces is *your own index moving*, not the watcher changing - the first version of the
  scenario passed against the broken tree and would have been filed as a false alarm. The claim
  that `WatcherNames`' "ask the core" path was unreachable was false: no *shipped* caller used it,
  but this file has called it directly ever since it was written to catch a different bug, which
  is also why deleting the module's copy is safe rather than hopeful. And two `type()` guards that
  "no check can see" are equivalents in here, not gaps: a secret spell name in this harness is a
  proxy whose `== nil` answers the same way `type() == "nil"` does, so no check could tell them
  apart even in principle - which is a fact to record, not a check to write.
- **A mutation runner has to prove its anchor is not a substring of a longer line.** "Delete the
  two `if exists == nil then answered = false end` lines in `GroupTargetEntries`" matched *four*
  times: the same statement appears in two functions at 12 spaces of indentation and two at 16,
  and the 12-space pattern is a substring of the 16-space line. The runner's count assertion caught
  it by refusing to run; without it, a mutation that hit four guards would have been reported as
  coverage for one. Anchor on the newline, count the matches, refuse to run on a mismatch - the
  same lesson as last round's anchor that spanned a line break and matched zero.
- **A reviewer's proposed fix is a hypothesis about the code, not a patch.** The fix written for
  the double-`you` bug was to test `you == nil` on `IsYou` - and `IsYou` cannot answer `nil`: it
  runs through `IsSameUnit`, which ends in `== true`, the exact three-outcome collapse this file
  has been bitten by four times, sitting one call upstream of the guard being fixed. The check went
  red on the *fixed* tree, which is the only reason anybody noticed. Written into the fix: `x ==
  true` collapses refused/no/yes just as `x and x or nil` does, and a caller that needs three
  answers has to go to the reader that can express three answers.

- **The suite had never once run on the Lua that CI runs.** Every count quoted in this file came
  from a newer interpreter on a dev box, and the first time this tree was compiled with `lua5.1`
  it did not compile at all: `main function has more than 200 local variables`, because the harness
  keeps every scenario in the main chunk and 5.1 enforces a cap that 5.4/5.5 lift. Nothing about
  the addon was wrong — the *gate* was missing, and a missing gate looks exactly like a passing
  one, right up to the moment you tag a release with it. Fixed by promoting scenario scratch values
  to globals (the convention this file's counters already followed) and by adding
  `Tools/check_lua51.sh`: it compiles every shipped file on 5.1, runs the suite on both floors, and
  **fails when no 5.1 exists to ask** instead of skipping. "I could not run it" is not a green.

264 checks became 359, and for the first time in this release cycle all 359 ran on both
interpreters CI uses — Lua 5.1.5, the client's floor, and 5.5.1.

## [0.2.0-beta.3] - 2026-11-23

### Fixed

- **A Neural Silencer aura read that the client refused could be counted as a member who is
  protected.** `ValueIsReadable` asked the client's sanctioned secrecy predicate and then
  threw away a `false` answer: `(pcall(...)) and answer or nil` is `nil` when the answer is
  `false`, so "this value is not readable" was indistinguishable from "the predicate would
  not answer", and the stringification fallback underneath got the decision instead. The
  player-visible version is the watch list naming someone as protected on the strength of a
  value it was not allowed to look at - the exact thing this addon's rules are written
  against, arriving through the function whose only job is telling a refusal from an answer.
  This is the fourth time that idiom has bitten this codebase; beta.2's entry describes the
  previous three, and the harness only saw this one once two *different* client secrecy
  surfaces were made to disagree with each other - against a value that refuses both, the
  sanctioned path and the fallback answer the same way and a check cannot tell which one ran.

### Hardened

- **Every client API the addon asks for is now looked up at the moment it asks**, not
  captured while the addon loaded. Two were: `C_SecretComparisons.Equal` and `canaccessvalue`
  (and this addon's `C_UnitAuras` reads went through a file-level alias, which is a
  load-time capture by another name). Behaviour on a client that has them is identical; what
  changed is that their *absence* can now be tested, because a harness that loads the addon
  once into one client cannot exercise a load-time capture at all.
- **A harness section for builds that do not have the API**, taking away each of the four
  12.1.x cast-target APIs, `C_SecretComparisons`, `canaccessvalue`, `C_UnitAuras` and
  `C_ChatInfo` in turn and running the same sentences. Each one asserts two things: nothing
  raises, and what comes back is degraded rather than confident - an alert on a build with no
  target API still fires and still says "aiming at", never "on"; a build with no aura reader
  leaves every member *unanswered* rather than reporting a group with nobody protected; and
  chat's printability gate still holds on a client that cannot answer the lockdown question.
  `C_SecretComparisons` is the one worth worrying about, since it is not named anywhere in the
  generated 12.1.5 or 12.1.7 documentation.
- Two checks were rewritten after mutation testing showed they could not fail: a
  predicate-vs-fallback pair that passed with the predicate's use deleted outright, and a
  chat-gate pair that measured one attempt counter across two scenarios. 240 -> 264 checks.

## [0.2.0-beta.2] - 2026-11-22

Two things, both from the first live beta. One half is what that beta reported: two error
bags and a wording rule that was naming a bystander on purpose. The other half is what
reading that beta's data *wrong* turned up — a completed Swapblaster that this addon
described as cut short, a probe that reported "the client exposed nothing" about a payload
that had exposed everything, and a sentence about whom a swap landed on that was built on
the caster's target frame, which is not the same fact. That half is the reason this is
another beta rather than a release: the fixes rest on the generated 12.1.x API
documentation, and what they need now is other people's clients saying whether the
documentation is being honest about what an addon is allowed to ask.

Read `/tattle probe` output off a key or a raid if you can — see [TESTING.md](TESTING.md).

### Fixed
- **`FontString:SetPoint(): Couldn't find region named 'TOPRIGHT'`, six times, and the Neural Silencer watch list never appearing at all.** These were one bug, and the symptom hid it: the list *was* switched on, and its own anchor call threw before the code that shows it ever ran. `frame.text:SetPoint(point, point)` reads like "anchor my TOPRIGHT to the TOPRIGHT point" and is nothing of the kind — a string in that slot of `SetPoint` is a **region name**, and the `(point, relativePoint)` form it looks like has not existed since the 1.x client. So the client went looking for a region called TOPRIGHT, refused, and took the rest of the refresh with it: `ApplySettings` died before `ApplyVisibility`, and the 0.5 s ticker threw again every sweep, which is what "six times" was. The text is now anchored to its own frame. Two things the harness had no way to see, and now does: the stub accepted any arguments `SetPoint` was handed, and it had no concept of a region name — a stub that answers a call is not the same as a stub that answers it *the way the client would*. While here, "Reposition List" anchors its preview frame before showing it, instead of letting an unanchored frame appear wherever a frame with no points appears and asking you to correct that
- **`Config.lua:833: attempt to call a nil value` when clicking Open Configuration.** `Settings.Close()` was assumed to exist; on the client the beta ran, it does not. The click opened Tattle's panel and *then* threw, which is the worst shape of this bug: the button visibly worked and an error bag said it had not. The close entry point the client owns is now asked for rather than called, with the settings frame itself as the fallback. The stub has been changed to stop supplying a `Settings.Close` the tested client does not have — it is what made this line look fine for its whole life

- **A completed Swapblaster was announced as "was cut short", on every cast, on a real client.** `UnitCastingInfo` and `UnitChannelInfo` return their start and end times in **milliseconds** — the generated docs name the returns `startTimeMs` and `endTimeMs`, and Blizzard's own `CastingBarFrame.lua` divides both by 1000 before comparing them to `GetTime()`. Tattle's cast-window helper subtracted them and called the result seconds. On a 1.5 s channel that is a 1500-second cast, so `FinishedAsExpected` could never decide the channel had run its length and every swap that finished normally took the "cut short" wording. The harness could not see this because its own stub answered those calls in seconds — a fixture agreeing with the bug is worse than no fixture, and this is the second time this project has been bitten by one. Both sides are fixed: the module converts, guards against the pair arriving secret, and the stub answers in milliseconds like the client. Putting the missing conversion back now fails nine checks
- **`/tattle probe` printed "none exposed" for a target the client had actually sent.** `UNIT_SPELLCAST_SENT` is `unitToken, target, castGUID, spellID`: the destination is **argument 2** (a name, conditionally secret) and the spell ID is **argument 4**. The probe read the spell from argument 3 like every other cast event and then hunted arguments 4-6 for something unit-shaped, so it printed `dest: none exposed` and `arg4=none` about a payload carrying both — and every conclusion drawn from that output about what your client will tell an addon was built on a indexing bug rather than on the client. The probe now reads `SENT` the way its payload is documented, prints the whole argument list verbatim, resolves a plain destination name to a group member, and says *present but unreadable* where it used to say none. While here: plain numbers print as numbers, because in that output "none" means absent and a spell ID of `161399` is not absent
- **The Neural Silencer list said "nobody" when the client had refused to look.** `C_UnitAuras.GetAuraDataBySpellName` carries `SecretWhenUnitAuraRestricted`, and the spells Tattle watches carry no per-spell secrecy exemption (`156779` and `384129` are not among the ~70 spells in the client's always/never-secret table) — so inside a key or a raid encounter, a refusal is the ordinary answer for another player's auras, and that list redraws on a timer for the whole run. An empty sweep and a refused sweep used to draw the same line. Now a refusal counts: `Neural Silencer: Unknown (+2 hidden by the client)`, and a partially readable group is named with the unreadable members counted (`Donut (+1 hidden by the client)`). An aura handed back as a value the addon may not read counts as no answer rather than as presence — naming somebody as a wearer on an unreadable signal is the other way this could be wrong

### Changed
- **An alert names a Neural Silencer only when the cast's target is the one wearing one.** The note used to be built by sweeping the group, so a single protected member was enough to append `(Neural Silencer worn by Donut)` to every Swapblaster, Life Grip and Rescue alert the group produced — including the ones about somebody else entirely. That was a statement about a bystander stapled to a sentence about a different player, and with one wearer in the raid it was on screen all evening. Now: `Donut is casting Swapblaster at Pancakes (Pancakes is using a Neural Silencer)` when the target is protected, and no mention of protection at all when it is not or cannot be read. Three consequences worth knowing:
  - a passenger-less Life Grip or Rescue says `(target unknown)` instead of blaming the raid's only protected member, because "the aura never appeared" plus "somebody in here is protected" is not evidence about a target — naming one needs the caster's target read to land on them
  - the exception is the Swapblaster's backfire, which nothing except a protected target causes. That alert may still name the group's lone protected member, and still refuses to pick one when there are several
  - a swap that *completed* says nothing about protection either, because a swap that landed is a swap a silencer did not stop. The call-out for a protected **caster** (`... but Pancakes is using a Neural Silencer - that's not fair!`) is unchanged: that one has always been about the player who fired it, read off their own aura
- **What the four outputs do by default, and which one is actually the alert.** A fresh install had **console output on and the screen warning off** — the inverse of an alert. The on-screen warning is now on by default for every module; console output is treated as *debugging*, printed whenever `/tattle debug` is on and otherwise only for a module whose own box is ticked; chat stays opt-in but its chat type now defaults to `/say`, so ticking "Chat message" does something. Two related honesty fixes: the chat type dropdown's first option is now `None (no chat message)` instead of "Private (console only)" — with console output off, that combination sends nothing anywhere and always did — and the Console output checkbox says `/tattle debug` turns it on. Existing installs keep every choice already made: these are defaults and migrations for keys a save file has never carried, so if your own `console = true` is in there, it stays until you untick it
- **One cast, one sound.** The audio alert fires on the first alert a cast produces and not on the ones that follow it, so a Swapblaster is one beep rather than a start, a landing and a failure line all making noise. This is keyed on "has this cast already been announced" rather than on the event kind, because Life Grip and Rescue have no cast time: for those the landing *is* the first alert, and it should still be loud. Same for a swap whose start your client never reported. The chat, console and screen outputs are unchanged — they still carry every sentence

- **Whom a swap landed on is now read from the client's cast-target APIs, and where the caster's own target is all there is, the alert says "aiming at" instead of "on".** This is the wording change with the most consequence in this release, because it is the difference between two named group members. `<caster>target` is a fact about the caster's interface; a @mouseover macro — which is how somebody grieves with this toy without disturbing their own UI — leaves that reading sitting on whoever they last clicked, and the alert used to print that member as the victim of a swap that never touched them. The order is now: `PlayerIsSpellTarget` (the one target question a player is always allowed to have answered about themselves), then `UnitSpellTargetName` behind its `UnitShouldDisplaySpellTargetName` gate, then the caster's own target as a last resort. A victim learned from the spell may be named as the member it arrived on; a victim learned from the caster's interface is described as where they were pointed — `Donut used Swapblaster - aiming at Pancakes` — and every sentence about a cast that did not land (cut short, failed, interrupted, backfired) uses the aiming wording whatever the evidence, because a cast that landed nowhere landed on nobody. Three details inside that:
  - a name the client returns as a **secret value** is not treated as no name. Where the build has a sanctioned comparison, the client is asked whether the hidden name is each member's in turn, and a match earns the full sentence; a secret on its own no longer downgrades a real answer to "aiming"
  - a name that resolves to nobody in your group stays unresolved. It is not attached to the nearest member, and it is not printed as "somebody"
  - and where nothing answers at all the sentence says nothing about a victim, which is a different claim from the two above and is not allowed to collapse into either
- **Chat output goes through two gates the console and screen do not.** `C_ChatInfo.InChatMessagingLockdown` is asked first, so a client that has locked addon chat down (which is what a restricted raid or key looks like from an addon's side) is not offered sends it will refuse — and the on-screen warning is untouched, because what gets locked down is chat traffic rather than your own interface, and the restricted content is exactly where a griefer's casts land. Then the message has to prove itself printable: anything carrying a value the client would not let an addon print is kept off a channel other people are reading. Both gates suppress the *attempt*, which is what makes them observable in a log
- **A Life Grip or Rescue's "blocked attempt" claim follows the spell's target too.** The bounce-off-a-Neural-Silencer sentence and the failed-cast's protection note both used to read the caster's target frame. Now they read the spell's own target where the client names it, which cuts both ways: a readable target that is *not* protected stops the blocked-attempt claim and returns the alert to `(target unknown)`, instead of the protected member still sitting in the caster's frame being described as the reason a grab failed
- **`/tattle probe` grew the telemetry this release's design is waiting on.** While armed it reports what this build can even be asked — the cast-target APIs under both historical spellings, the secret predicates and `SecretUtil` queries, whether `restrictRelativeTargetUnits` exists at all (Tattle does not branch on it: it is not in the 12.x docs, and it is not in two independent generated CVar tables either), which add-on restrictions are active, chat lockdown, and the per-spell secrecy answers for Neural Silencer and the swap. For watched casts it asks the sanctioned target APIs about each group member's cast and says *absent / refused / no answer / secret / yes / no* rather than a boolean. And it samples `UnitPosition` at channel start, mid-channel and stop, then reports what it measured: how far the group drifted before the swap resolved (so the movement assumption is a number rather than a guess about mounts), whether exactly one member ended up where the caster began, and — the part that matters for the wording above — whether the caster's own target read **agrees** with the measured exchange, printing the disagreement in full instead of picking a winner

### Harness
172 checks → 240. The first half was 172 → 193: both crashes were stub fidelity problems, and the fix in both cases was to make the stub less forgiving rather than to add a check:

- `SetPoint` now enforces the client's argument rules — valid point names, and a string in the region slot resolved against the set of named regions — and *raises* on a refusal, like the client does. Putting the old anchor line back fails seven checks, including `the list is visible while grouped`, which is the bug as a player saw it
- `Settings.Close` is deliberately not stubbed any more. Putting the unguarded call back fails the new check on the Settings page's own button
- timer and ticker callbacks are run under `pcall`, the way the client runs them (one bad sweep is an error bag, not a dead addon), and the run asserts none threw. The same for the display calls this file drives by hand, so one throw can no longer abort the file and silently delete every check that came after it — which is what it was doing
- the screen alert had **never** been asserted anywhere in this file: no reference to `TattleScreenAlertFrame` in 2900 lines. That is how "I positioned it in settings but I don't think it ever fired" was not a bug report anyone could check. Five checks now cover the routing — an alert with the screen warning on puts that exact message on the frame, the frame hides itself when the display duration is up, a module with it off never shows anything (with a baseline assertion that the frame *was* up first, so the negative can't pass by nobody having drawn it), debug prints for every module, and an unticked box with debug off prints nothing
- the shipped defaults are asserted too, read off the `latecomer` module because it is the only one in this file whose settings nobody has edited by the time the check runs
- new checks for the wording rule (protected target named; unprotected bystander left out; unreadable target names nobody; the failure line names whose buff it hit), for one-sound-per-cast across seven alert sequences, and for the Interface Options button. Putting the group-wide guess back fails the two checks that pin it

The second half, 193 → 240, is the target work, and it mostly consisted of teaching the harness to *refuse* things:

- `UnitCastingInfo` / `UnitChannelInfo` answer in milliseconds now, because that is what the client does, and the nine checks that the missing `/1000` fails are only reachable because of it
- the cast-target APIs are stubbed with the flags the docs give them — `UnitSpellTargetName` returns a secret for another player's cast by default — behind switches that let one check take the name away and another put it back, because the fallback chain *is* the behaviour under test
- positions: units no longer all start at the origin, `moveUnit` / `unpositionUnit` exist, and a check can set up a swap whose partner is somebody the caster was not looking at
- five paths through the target lookup are pinned individually: readable name wins over the caster's frame; no name at all falls back, *labelled as the weaker kind of evidence*; a secret name resolves through the client's comparison; a build that will not compare falls back; a display gate answered-false is honoured rather than overridden; and nothing answering comes back as nothing, not as a placeholder
- the @mouseover case is checked twice on purpose — the spell's target is named, **and** the bystander is asserted absent. Naming the bystander is the failure this design exists to prevent, so its absence is its own check rather than a condition on another one
- the two chat gates assert that no *attempt* was made. Their first version counted arrivals, which stayed at zero either way because this file's own `SendChatMessage` refuses a locked-down send — a check that cannot fail, discovered by deleting the code it was supposed to be watching and watching it stay green
- the watch list's withheld-vs-none line is checked in both refusal shapes: the client raising, and the client handing back a value that cannot be read
- the clock-rewind audit earned its keep again: the new "heard only at its end" scenario silently inherited a live cast record from the probe scenarios a few hundred lines above it, and passed for one run by reading whichever messages happened to be in the log — so it now asserts its own alert count too

One clock note for whoever edits this file next: the watch-list scenario's clock anchors moved from `setClock(7000..7500)` to `setClock(8000..8500)`, because the new alert checks sit in front of them and the clock may not go backwards.

## [0.2.0-beta.1] - 2026-11-13

The two bugs that came back from alpha.3 with a traceback attached, plus the review of
the fix for them. Both reports were the same underlying thing seen from two sides: a 12.x
client hands over Mythic+ and rated-PvP values in a form an addon is not allowed to look
at, and this addon looked. One new rule about when the addon is allowed to speak at all,
and three checks in the harness that were passing while reading no code at all.

### Added
- **Tattle says nothing while you are fighting.** While *you* are in combat no module runs, no alert is sent, and nothing is asked of the client; `/tattle status` prints `In combat: YES - Tattle is silent while you fight`, so a quiet raid is explainable instead of mysterious. Everything this addon watches is an out-of-combat act - the Swapblaster says "Cannot be used in combat" on its own tooltip - and this is a separate question from the existing rule about the *caster*, which stays: you can be standing still while a group member is fighting, and a group member who is fighting is not griefing anybody. The one part of the addon the rule lets through is `/tattle probe`, on purpose: the question that instrument exists to answer is what a client sends and withholds during a fight. It is disarmed by `/tattle off` with everything else. One consequence worth knowing before you call it a regression: a swap that *began* out of combat and lands after you are fighting is no longer announced - the Swapblaster's `outOfCombat = "start"` policy still applies to the caster, and your own combat state now outranks it
- **`/tattle status` lists "Problems this session"** with a count for each kind. A module that threw on a cast event, a module that threw while initializing, a cast the client would not let Tattle classify, a spell name that came back unreadable, a group member the client would not identify: all of them used to be debug-printed and therefore invisible, which is what made "no Swapblaster alerts in my M+ key" indistinguishable from "the gate decided not to fire". The first of each kind is printed when it happens; the count is how you notice it afterwards
- Five helpers modules are now required to use instead of the client's own APIs: `Tattle.NameMatches`, `Tattle.PlainText`, `Tattle.GroupSlotOf`, `Tattle.CasterLabel`, `Tattle.GetUnitShortName`. The harness audits the modules and `Commands.lua` for going around them
- **The harness can model restricted content.** Spell IDs, cast GUIDs, caster tokens and unit names are handed to the real dispatch path as proxy values whose every operation - index, compare, concatenate, lengthen, convert, test for truthiness - refuses, the way a client refuses. `type()` still answers `"string"` for them, which is exactly the property that made the original bug invisible to a plausible-looking guard

### Fixed
- **`attempt to compare local 'name' (a secret string value, while execution tainted by 'Tattle')`.** The crash a Mythic+ run produced within moments of a Swapblaster going off. A `pcall` wrapped the call to `C_Spell.GetSpellName` and the very next line compared what came back with an empty string - outside the protection - and a secret string reports as a string and then refuses to be compared. That line was the visible one; the same unreadable value was also being used as a table key in three places, which fails the same way. Nothing that came from the client is inspected any more: spell identity is matched by the core, names are printed only after the core has proved they are printable, and a cast the client would not classify is reported as a refusal instead of quietly answered "not one of ours". Restricted content is not an edge case for this addon; it is where all the griefing happens, so the fix had to be in the identification path rather than in a guard at one call site
- **`Malloc is casting Swapblaster` and `Malloc's Swapblaster was interupted`, each of them twice.** Three separate causes of the same symptom, all of them now checked: state keyed on whichever unit token an event happened to carry, so a raid client that reports your own casts once as your `raidN` index and once as `player` got one record per token; late-arriving halves of a cast that the settled record of the first half no longer suppressed; and the plain and channeled halves of one Swapblaster cast arriving with *different* cast GUIDs, which no identity-based dedupe can see through. Cast state is now keyed on a group slot this addon resolved itself, and deduped by the record a cast left rather than by the identity an event carried
- **A second Swapblaster could go unreported entirely**, which is what the fix above cost at first and is worth reading as the actual trade. Suppressing every cast start while a fresh record existed meant somebody who was refused, retargeted and fired again two seconds later was reported not at all, for up to eight seconds. Seconds cannot separate a late half of one cast from a second attempt at another - both are two seconds apart - but the *event family* can, because one cast sends at most one plain start and one channeled start. Two swaps two seconds apart are now announced as the two swaps they were. What still cannot be told apart, and is not pretended otherwise: a second attempt whose first event happens to arrive as the other family reads as the late half of the first, and stays unannounced
- **`the client would not say whether a cast was one Tattle watches` counted against ordinary casting.** The comparison helper ended in `answered and false or nil`, an idiom that cannot produce `false` (`true and false` is `false`, `false or nil` is `nil`), so "the client compared it and said no" was filed as "the client refused to answer" - which turns every spell the raid is casting in a key into a reported refusal and makes the one line that distinguishes a real restriction from ordinary casting unreadable. `false` and `nil` mean different things again, and a secret cast of a spell Tattle does not watch now neither announces nor reports anything
- **The in-combat start gate gated nothing in alpha.3.** `OUT_OF_COMBAT_EVENTS.start` was built from a table of cast-start events that had not been defined yet, so the Swapblaster's `outOfCombat = "start"` policy matched no event, and the only notice was a harness line about an unknown policy that nothing was asserting. Both cast-start families are named explicitly now, and the harness proves the gate *drops* as well as allows - the half of a gate that no positive alert can detect
- **A module that throws while initializing took the addon down with it.** Its `initialize` was called unguarded inside `ADDON_LOADED`, after the module registry was filled but before the listener lists, the module settings and the config tabs existed: an addon that had registered its modules and then silently did nothing, noticed as one taint line. Failures are caught and reported per module now, and the module registered behind a broken one still initializes
- **A raw client token could reach a module's state as a table key.** Where the client hands over a group member it will not identify, the core now reports it and drops the cast rather than passing the client's own value through: a module keys per-cast state on that token, and keying a table with a secret is an error rather than a miss

### Harness
Three checks were passing while reading no code, all three found by reading the harness as hard as the addon:

- the audit that keeps modules off the client's raw value-APIS selected its files with `file:find("^Modules/", 1, true)` - with plain find the second argument is a start index, not a pattern, so it searched source lines for the nine literal characters `^Modules/`, matched nothing, and reported clean over the three modules it exists to police. Proper patterns now, with frontier anchors so the `Tattle.` wrappers it wants modules to *call* are not flagged, and every source audit asserts how many files it actually opened
- the audit for Lua constructs newer than the game's Lua read a hand-written file list that had silently dropped `Config.lua`, `ScreenAlert.lua` and `ConfigSpellIDs.lua`; it is driven from the TOC now, and reads-every-shipped-file is asserted
- the stub fed the addon a hand-typed `"0.2.0"` while `Tattle.toc` said `0.2.0-alpha.3`. It reads the TOC now, and a check asserts the two agree - the tag, the TOC and the line `/tattle version` prints are how a bug report says which build somebody is holding

The stub also states, per interpreter, how faithfully its fake secret values model a client: `__len` on a table does not exist before Lua 5.2, so on CI's `lua5.1` a fake secret answers `#` instead of refusing. 172 checks pass; every one of the fixes above was verified by putting the old code back and watching the specific check fail.

## [0.2.0-alpha.3] - 2026-11-04

A review pass over the whole addon - what the code claims, what it costs, and what
was still in it that nothing calls - plus the one feature it kept describing as a
limitation and never tried to work around. And one user-visible bug that the
harness could not see until the harness was made to model a raid correctly.

### Added
- **Swapblaster now names the other half of the swap.** The toy leaves no aura on either player, and `COMBAT_LOG_EVENT_UNFILTERED` - the only API that ever reported where a spell was aimed - was removed in 12.0.0. So the victim is read from the caster's own target at the moment the cast starts, which is the instant the toy requires a target ("Swaps your location with another party member"): `Donut is casting Swapblaster at Pancakes`, then `Donut used Swapblaster on Pancakes` - or `at you` / `on you`, which is the sentence this addon exists to produce. Where your client is not told other players' targets the alert says what it always said and names nobody: `Tattle.GroupMemberTargetOf` answers "your client was not told" with nothing, and the module will not guess. A backfire whose target is readable names the protected player who set it off instead of hedging about "a protected group member"
- That read is deliberately **not** fed to the `Only me` scope. It is strong evidence of intent and good enough to put a name in a sentence, but suppressing an alert on it would mean a swap you never saw coming went unreported because a target field was momentarily pointing elsewhere

### Fixed
- **Swapblaster's other half, part two: a caster's second swap could be silenced by their first.** One cast's record is kept after it settles so the two halves of the same cast (START with CHANNEL_START, SUCCEEDED with CHANNEL_STOP) cannot announce it twice - but the record was permanent, so a *later* cast by the same unit that reached the module only as a completion (out of range, a `/reload` mid-channel, a client that reports the toy only once it resolves) matched the old settled record and was discarded as a duplicate. Settled records now expire after 8 seconds: far longer than one cast's own events take to arrive, far shorter than any gap between two casts a player can make
- **The addon read you twice in a raid.** In a raid you hold one of the `raidN` indexes and `GetNumGroupMembers()` counts you; a party calls you `player` and numbers only the other four. `GroupUnitTokens` enumerated `raidN` up to the member count *and* appended `player`, so inside a raid you were scanned twice, and every group-wide sentence gained a second copy of you: the watch list said `you and you`, a blocked cast said `because you and you are using a Neural Silencer`, a Life Grip that landed on you read `used Life Grip on you and you`, and an Evoker who Rescued Pancakes was reported as also having been rescued by themselves. Unit tokens that might name you are now compared with `UnitIsUnit` (`Tattle.IsYou`, `Tattle.IsSameUnit`) rather than with `==`, which is also the safe way to compare a token that could be a secret value
- **A module registered after `ADDON_LOADED` was left half wired**: no settings, and its declared events were never installed as listeners, because the core registers events once at start-up and had no second chance. `RegisterModule` now initialises its settings and rebuilds the listener table, so a late module works or is loudly broken rather than quietly doing nothing
- **The config panel's height was a constant** (`700`) picked when the addon had fewer options in it, and tabs are not clipped - the next option added to the tallest tab would have spilled its spell ID editor over the bottom of the window. Each tab builder now reports the depth it used and the window is built around the deepest one
- **The two sliders on the Screen Alerts tab indexed a widget that was never there.** `OptionsSliderTemplate` supplies its low/high labels as `$parentLow` / `$parentHigh`, which only exist as reachable widgets when the slider is created *named* - Tattle's sliders are anonymous, so `slider.Low:SetText(...)` reads a nil field and indexing it aborts the panel build. The end labels are now created by `AddSlider` itself, which also means they are positioned by the same code that positions the value readout. A stub that answers every unknown key with a no-op cannot catch this class of mistake, which is why it survived until the widget audit was tightened

- `PlaySound` behind the Screen Alerts tab's *Test Sound* button is now guarded like the real alert path, so a `SOUNDKIT` constant that a patch renames prints a line instead of raising an error dialog

### Changed
- **One event owner.** `EventListener.lua` is gone. `Core.lua` creates the single event frame, registers `ADDON_LOADED`, `GROUP_ROSTER_UPDATE` and the cast events its modules ask for, and does the cast filtering there. Two frames used to register the same six cast events, and a module's own event list was registered by a third file's loop over a table it did not own
- **Combat policy belongs to the core and is spelled once.** Registration takes `outOfCombat = "all"` (drop every event of a cast whose caster is fighting - what an instant spell wants) or `"start"` (drop only the cast/channel starts, so a swap begun out of combat is still announced when it lands). The old boolean `outOfCombatOnly` meant the second and could only mean the second, which is why Life Grip and Rescue each carried a private copy of the first. The core asks the caster's combat state at most once per event, and only when a listening module asked for the rule at all
- **Life Grip and Rescue are one file**: `Modules/CastSpells.lua` registers both from one table-driven factory. They differ in their spell IDs and in the word that goes in the sentence, and the two files differed in nothing else for 300 lines
- **`Core.lua` shed three files' worth of work**: `/tattle probe` is now `Probe.lua`, the chat command is `Commands.lua`, and the spell ID editor is `ConfigSpellIDs.lua`. What is left in the core is what more than one module needs
- **`Tattle.ShouldReport` became `Tattle.ScopeDrops`.** It answered a three-valued question with a boolean whose polarity each caller had to remember; now the name says what `true` means, and "we cannot prove who it hit" is written as `nil` and documented as never being a reason to stay quiet
- **The per-module spell boilerplate moved into the core**: `Tattle.MakeSpellIDs` (what the player typed, or what ships), `Tattle.ResolveSpellNames` (IDs to names, registered with the dispatcher), `Tattle.MakeSpellMatcher` (the name-or-ID test every handler started with). Three copies of each came out
- Module and listener order comes from `Tattle.moduleOrder` everywhere, so `pairs()` cannot reshuffle initialisation or alert order between sessions
- `Config:GetSlider` - a method that used no state - is the plain function `AddSlider`; the row rhythm the shared controls assume is published as `Config.CHECKBOX_ROW` / `Config.DROPDOWN_ROW` so a module laying out its own tab extras steps by the same amount; `Modules/Silencer.lua` measures its wrapped notes with `GetStringHeight` instead of guessing row counts
- **Alerts stopped paying twice for the same words.** The grab spells built a `TargetPhrase` for the alert and then built it again one line later for a debug line that usually prints nothing. Every Swapblaster alert for one cast now uses the silencer list recorded when that cast started - the "cut short" alert was sweeping the group again in the same breath. And `(Neural Silencer worn by %s)` was written out in two files; the core exports the list-taking form (`Tattle.SilencerNoteList`) and the token-taking form is a call to it, so the two halves of the addon cannot word the same fact differently

- **Dead code removed**: `Config:RegisterModuleTab` and the per-module `buildContent` hook (no module ever supplied one, so tabs were built by one function through an indirection), `ScreenAlert:RegisterEditMode` (never called - and `FEATURES.md` was telling people it existed), the `Tattle.WatchedSpellNames` mutable export, `Tattle.IsInRaidGroup` / `Tattle.IsRaidMemberToken` aliases, `Silencer.GetWatchedSpellIDs`, `module.buildContent` in the registration shape
- Every addon file now opens with `local _, Tattle = ...` and receives the namespace table the core created, so the only globals the addon leaves in the client are `TattleDB` and the slash command entry

### Notes
- **The stub now models a raid the way the client numbers one**: you hold a raid index, `GetNumGroupMembers()` counts you, and an aura on you is readable through either of your tokens. That is what made the double-count fix testable - with the self-exclusion removed from `GroupUnitTokens`, five checks fail, one of which reads `it failed because you and you are using a Neural Silencer`
- **The stub's `UnitIsUnit` now resolves `<unit>target` tokens** to whoever they point at, and treats your raid index and `player` as the same person on either side of the question. Comparing them as strings, which it did, let it agree that `raid1target` was "not raid3" and "was player" in the same breath - the same mistake the addon was making
- **Checks went from 97 to 117.** New coverage: the unit-token list and the watcher sweep's own entry, protected-person naming, Rescue's self-mark, late module registration, the `allCasters` opt-out (which had none), Swapblaster victim naming in both directions (a readable target names the player, an unreadable or non-player target names nobody), `at you` / `on you`, a backfire that names the immune player behind it, that a target lookup spends one `UnitExists` before it is allowed to spend any `UnitIsUnit`, that a target who is you resolves to `player` rather than to your raid index, and that a second swap from one caster is not muted by the first one's record while the two halves of a single cast are still announced once
- **The harness now fails when a widget setter is handed `nil`** where the client demands a number. It previously shrugged at `panel:SetSize(700, nil)` - an error on a real client - because its setters type-checked and dropped what they did not understand
- `README.md` gained the file layout and what each file is for; `PROJECT_SUMMARY.md`, `FEATURES.md` and the config panel's own About text no longer describe the pre-review addon

## [0.2.0-alpha.2] - 2026-11-04

### Changed
- **Supported interface is now 12.1.x: `## Interface: 120107, 120105`** (12.1.7 and 12.1.5). The 12.0 line is dropped, matching the other addon in this family; a client still on 12.0.x will list Tattle as out of date rather than load an unsupported build
- **No Lua changed.** Everything the addon touches is stable across the 12.0 to 12.1 point releases: `UNIT_SPELLCAST_*` / `UNIT_AURA` / `UNIT_TARGET` events, `C_Spell.GetSpellName` and `C_Spell.GetSpellInfo`, `C_UnitAuras.GetAuraDataBySpellName`, `UnitCastingInfo` / `UnitChannelInfo`, the group and membership queries, `C_Timer`, `PlaySound`, `SendChatMessage`, the widget API, `C_AddOns.GetAddOnMetadata` and the two `Settings.Register*Category` calls. Nothing version-gated, and no `GetBuildInfo` branch anywhere in the addon - so this is a compatibility declaration, not a port

### Notes
- **Why a version bump for one TOC line.** CurseForge takes a file's supported game versions from `## Interface` at upload time; the alpha.1 file is filed under 12.0.1 and 12.0.0 and cannot be relabelled. A new file is the only way a 12.1 player sees a supported version, and the packager reads the version from the tag, so the tag is how the metadata moves
- Also in this build, from commits after the alpha.1 tag: the `## License` section and corrected requirement in `README.md`, the license line in `DESCRIPTION.md` and `CURSEFORGE.md`, and the devlog's account of how the CurseForge upload came to work

## [0.2.0-alpha.1] - 2026-11-03

### Added
- **MIT license** (`LICENSE`), the same terms as tarballs-dadabase. `LICENSE` is not in the `.pkgmeta` ignore list, so it ships inside the packaged addon folder too - the repository, the CurseForge project's license field and the zip a user installs all say the same thing
- **`CURSEFORGE.md`**: the project page copy, kept in the repo so it stays true to the code. Every claim in it was checked against the source - alert strings against the tests, chat channels against `CHAT_TYPE_OPTIONS`, sounds against `SOUND_OPTIONS`, the combat behaviour against each module's own `UnitAffectingCombat` check. Excluded from the packaged addon via `.pkgmeta`
- **`DESCRIPTION.md`**: the short, image-free summary of what Tattle is for, written for someone deciding whether to install it rather than for someone maintaining the repo
- **CurseForge publishing is wired up.** `Tattle.toc` now carries `## X-Curse-Project-ID: 1782380`, `release.yml` triggers on an annotated tag push instead of waiting for a hand-made GitHub Release, and one run builds the zip, publishes the GitHub release and uploads to CurseForge. The CurseForge half needs a CurseForge API token stored as the `CF_API_TOKEN` repository secret (the packager calls the variable `CF_API_TOKEN`; `CF_API_KEY` is accepted as well); without it the upload is skipped and the release asset can be dragged onto the CurseForge files page by hand. That secret is in place, and this release's file reached CurseForge project 1782380 from the workflow
- **The Tattle Turtle.** `TattleTurtle.tga` (128×128, 32-bit uncompressed, bottom-left origin) is now the addon icon via `## IconTexture` in `Tattle.toc`, with `Tools/tattle-turtle-512.png` sized for the CurseForge project icon upload, `TattleTurtle.png` for the README and `Tools/tattle-turtle-32.png` as the small-size readability check. All four are generated from one design by `Tools/make_icon.py`, which depends on nothing but the standard library, so the TGA and the PNGs cannot disagree - edit the layout constants and re-run rather than editing pixels

### Renamed
- **Snitch is now Tattle.** Everything moved with it: the folder and `.toc` (`Tattle.toc`), the global (`Tattle`), the saved variables (`SnitchDB` → `TattleDB`), the chat command (`/tattle`), the frame names (`TattleConfigPanel`, `TattleScreenAlertFrame`, `TattleWatchFrame`) and the packaging name (`package-as: Tattle`). **`/tattle` is the only command** - the old spelling is not registered at all, so a stale `/snitch` macro fails visibly instead of half-working behind an alias the docs no longer teach. **Settings do not carry over** - saved variables live per addon folder and one addon cannot read another's file - so either re-tick what you had, or copy `WTF/Account/<account>/SavedVariables/Snitch.lua` to `Tattle.lua` and rename the variable inside it

### Added
- **Neural Silencer Watch module** (`Modules/Silencer.lua`, auras `156779` / `384129`): scans the group for the aura that blocks Swapblaster and Leap of Faith, and owns the spell IDs every other module reads through `Tattle.silencerNames`. It is display-only - the module contains no `SendAlert` call at all (see *Changed* below)
- **Optional on-screen watch list** (off by default, drag-positioned from the module tab): the group's Neural Silencer wearers, plus which group members currently have you targeted. Refreshes from `UNIT_AURA` / `UNIT_TARGET` plus a 0.5 second timer, throttled to 0.25 s, with no per-frame work; it hides itself when you leave the group or disable the addon and cancels its timer when you untick it
- **Blocked attempts are explained** instead of reported as a mystery: `Pancakes attempted a Life Grip on Donut, but it failed because Donut is using a Neural Silencer`, for Life Grip, Rescue and Swapblaster. Where more than one member is protected the alert says `on a protected group member` rather than guessing a victim
- **Swapblaster backfire detection** (`182081`, "Swapblaster Explosion"): the one event that proves a blocked swap attempt exists, since a swap that lands marks nobody either way. Announced once per attempt even when the cast events also arrive
- **Cheating call-out**: a caster who fires a Swapblaster out of combat while wearing a Neural Silencer themselves is named for it - `Pancakes used Swapblaster, but Pancakes is using a Neural Silencer - that's not fair!`
- `Instance` chat channel option, and `outOfCombatOnly` / `noScope` / `extraContent` module registration flags so a module can ask the core to skip combat cast starts, drop the Monitor control it would ignore, and add its own options to its config tab
- `/tattle` is checked as the single chat command: it works, and the pre-rebrand command is asserted absent from `SlashCmdList`
- The stub harness gained mutable group/combat/target state, `C_Timer.NewTicker`, `GetStringHeight`, and checks for all of the above (45 checks to 97 - five announcement checks came out with the feature, and checks for silent joining, pet/NPC rejection, self-casts and per-event spell resolution went in)

### Changed
- **Wearing a Neural Silencer is never announced.** The "X put up a Neural Silencer" announcement (and its config option) is gone: wearing the thing is not an event, and joining a raid should not read out who is protected. A wearer surfaces in two places only - the opt-in watch list you switched on and positioned yourself, and the cast alerts raised by the module that saw the attempt, which is where the protection actually matters. The Silencers tab now says so in one line of grey text where the checkbox used to be
- **Only players are considered as casters.** Nothing Tattle watches can come from anything else - the Swapblaster is a toy, and Life Grip, Leap of Faith and Rescue are player spells - so the dispatcher now rejects casts by pets, minions, totems and NPCs *before* resolving the spell name, which is the cheapest place to drop them. A module that ever needs a non-player caster opts out with the new `allCasters` registration flag; because that widens the event for everybody listening to it, the per-module membership checks stay as guards
- **`Raid` chat now works in Looking for Raid groups.** An LFR group is a raid but not a `LE_GROUP_TYPE_RAID` one, and a plain `RAID` send there is dropped silently. `Tattle.ResolveChatChannel` now resolves `Raid` / `Party` requests against the group you are actually in (`Raid` in a party is delivered on `PARTY`), and `/tattle status` shows the channel a message would really use. Same class of bug fixed in tarballs-dadabase
- The Swapblaster's cast *start* events are not evaluated while its caster is in combat (the toy cannot be used in combat). Cast completions are still processed, because landing a swap can be exactly what starts the fight - gating those would drop the alert that matters most. Life Grip and Rescue are deliberately not gated: a grip or a rescue is still worth seeing in combat
- `/tattle probe` prints nothing while you are solo, now reports the channeled `CHANNEL_START` / `CHANNEL_STOP` events the Swapblaster actually uses, and reports the group's Neural Silencer wearers and what it can read from other players' target tokens
- Module tabs are assembled from shared sections (warning, enable, scope, alerts, module extras, spell IDs) so the Silencer tab reuses the same controls instead of forking the tab
- The Neural Silencer spell IDs moved from `Modules/Swapblaster.lua` to the module that owns them

### Performance

Audited the hot paths, because "does this cost anything in a raid?" deserves a real answer rather than a shrug:

- **One spell-name resolution per cast event instead of one per module.** The core now resolves the spell name itself, prefers `C_Spell.GetSpellName` (a plain string, so no `SpellInfo` table is allocated per cast), and drops any cast event whose name no module registered before waking anybody. Three modules used to each call `C_Spell.GetSpellInfo` on every cast the raid produces, watching spells nobody cared about. Modules receive the resolved name as an extra `onEvent` argument
- **The group's unit token lists are cached** (`Tattle.GroupUnitTokens` / `Tattle.GroupTargetEntries`) and dropped on `GROUP_ROSTER_UPDATE`, so repeated aura and target sweeps no longer rebuild a 25-entry table and 50 `"raid"..i` strings per sweep
- **The Silencer module's settings migration runs when a saved entry is actually incomplete**, not on every `GetSettings` call, which sits on a path that runs several times a second
- **The watch list re-measures itself only when its text changed** (`SetText` and `SetPoint` both invalidate layout; the refresh runs up to four times a second)
- **`/tattle probe`'s group context lines are all behind its one-second throttle now**, including the three aura sweeps, which used to run on every cast event while the probe was armed
- Cheaper first checks in Life Grip and Rescue (group membership before spell matching), and `EventListener.lua` now registers `GROUP_ROSTER_UPDATE` for the core's own cache rather than relying on a module to subscribe to it

The addon has no `OnUpdate` anywhere, so there was and is no per-frame or GPU cost; the config panel is still built on first open, not at login.

### Fixed
- **Membership now includes you.** The `partyN` / `raidN` tokens exclude yourself and membership was decided by `UnitInRaid` / `UnitInParty` alone, so your own Swapblaster or Life Grip could be filtered out before any module ever saw it. `IsGroupMemberToken` also asks `UnitIsUnit(token, "player")` now - secret-safe, unlike comparing the token directly - and there is a check that a self-cast alerts
- The stub harness called a frame's `OnEvent` once per `RegisterEvent` call for the same event, so any event registered from two places (the core list plus a module's declared `events`) produced duplicate alerts in the checks. Real WoW registers an event once per frame; the stub now does too - this was harness noise, not an addon bug
- The spell ID editor could be given a zero or negative height on a tall tab; it now floors at a usable size

### Notes
- Whether your client is told other players' targets at all is a patch and context question. "Targeting you" reports what it can read and `/tattle probe` shows the raw reads, so an empty list is never silently mistaken for "nobody is looking"
- A Neural Silencer is documented to block Swapblaster and Leap of Faith. The Rescue call-out is inference from a flight that marked nobody, and says "attempted" for that reason
- **Why `0.2.0-alpha.1`.** The last tag was `v0.1.0-alpha.1`, dated after `0.1.0`, which inverts the series: a pre-release of a version that already shipped. This release reopens it in order - `0.2.0` is the next feature line, and `-alpha.1` says it is still being tested in a raid, which an alpha is supposed to mean. Two things are deliberately *not* in it: naming a Swapblaster's victim (the swap marks nobody, so there is nothing to prove), and a scrollable event history window
- **The tag was re-cut from `v0.2.0-alpha.1` once.** The first cut had 0 asset downloads and no CurseForge file, and it pointed at a commit whose `release.yml` read the token from a secret named `CF_API_KEY` while the repository secret is `CF_API_TOKEN`, so the packager saw an empty token and skipped CurseForge. The tag now points at a commit whose workflow accepts either name, and the re-cut build also carries `LICENSE`

## [0.1.0-alpha.1] - 2026-10-31

First packaged release: the first version built by the CI pipeline and the first tag in this repository.

### Added
- **Rescue Detector** module (Evoker `Rescue`, spell `370666`), the third griefing movement ability
- **Target naming from auras**: Life Grip and Rescue mark the player they grab, so alerts can now say `Pancakes used Life Grip on Donut!` or `... on you!` - the combat log is gone, so the victim's aura is the only remaining destination information
- **Channeled cast handling**: `UNIT_SPELLCAST_CHANNEL_START` / `_CHANNEL_STOP` are tracked, and one cast is never announced twice even if both event families arrive
- **Tabbed configuration panel**: one window (`/tattle`) with **About**, **General**, **Screen Alerts**, and one tab per module. The separate per-module and screen-appearance windows are gone
- **Chat channel options**: `Private (console only)`, `Say`, `Yell`, `Party`, `Raid` - configurable per module
- **Monitoring scope per module**: `Whole group` or `Only me`
- **Spell ID editor per module**: enter spell IDs in-game (comma or newline separated) with Save / Reset to Defaults, so IDs can be verified without editing code
- `/tattle probe`: dumps what the cast events actually expose in the current build, including which group auras are visible (that visibility is what target naming depends on)
- Color swatches for screen alert text
- GitHub Actions: release workflow (`BigWigsMods/packager` on release publish) and a test workflow running a stub-client harness under `lua5.1`

### Changed
- **Spell IDs verified against the live 12.1.5 spell database**: Swapblaster's cast is spell `161399` (named "Swap", a 1.5 second channeled item effect from item 111820), Life Grip is `73325` (still named "Leap of Faith", not renamed in 12.x), Rescue is `370666` with the passenger-side aura `370667`
- The anti-Swapblaster buff is **Neural Silencer** (`156779`, `384129`), not "Neurosilencer"
- `Monitor: Only me` now means "it involved me": a cast by someone else that can be *proven* to have missed you is dropped, an unresolvable target is still reported. A cast by another player used to be suppressed outright, which discarded the exact warning the addon exists to give
- Works in parties as well as raids (previously raid-only), which is where Swapblaster/Life Grip griefing actually happens
- `chatType` is now honored; previously the chat channel was hardcoded to raid
- Spell IDs are matched by resolved spell name so secret spell values never have to be compared directly
- A Swapblaster whose channel ends early is reported as "cut short" instead of a completed swap

### Fixed
- The addon crashed on load: `EventListener.lua` was missing from the TOC, so the event frame did not exist yet
- Swapblaster watched spell `470116`, which is an unrelated internal test spell ("Chasting Strike"); the watched aura `470344` likewise resolved to a hidden test aura ("Supercharged")
- Swapblaster watched only `UNIT_SPELLCAST_START`, but its real cast is channeled, so the warning could have been missed entirely
- Aura scanning only looked at `raidN` tokens, silently skipping parties
- Life Grip alerts never fired: the success alert required a preceding cast-start event, which an instant cast never sends
- `/tattle status` listed modules in `pairs()` order, so the order changed between runs

### Notes
- CurseForge publishing is commented out in the release workflow until Tattle has a CurseForge project
- Swapblaster applies no aura to either side, so no 12.x API can name its victim; its alerts stop at the caster
- 12.1.0 relaxed the out-of-combat private-aura restriction, which is what makes the Life Grip and Rescue target naming possible. `/tattle probe` prints whether auras are actually visible on your client

## [0.1.0] - 2026-02-15

Development milestone only - this version was never tagged or packaged, and several
claims below were later corrected against the live 12.1.5 spell database.

### Added
- Initial release
- Core addon framework with modular architecture

- **Per-Module Alert Configuration**:
  - Each module has independent alert settings
  - Global master switch to enable/disable entire addon
  - Configure console, chat, audio, and screen alerts separately for each module
  - Example: Swapblaster can use audio + screen, Life Grip can use console only

- **Swapblaster Detection Module**:
  - Alerts when someone starts casting Swapblaster
  - Alerts on successful cast
  - Alerts on cancelled or interrupted cast
  - Identifies cast target
  - **Detects Neurosilencer buff on target** (warns if swap will be blocked)
  - Reports block status on successful cast completion

- **Life Grip Detection Module**:
  - Alerts when a priest uses Life Grip (Leap of Faith) while out of combat
  - Identifies who is being gripped
  - Only triggers for out-of-combat usage
  - Reports cast start, success, and cancellation

- **Alert System**:
  - Console output
  - Chat messages (/say, /party, /raid) - configurable per module
  - Audio alerts with 5 customizable sounds - configurable per module
  - **Fully customizable screen warnings**:
    - Adjustable font (4 font options)
    - Adjustable font size (16-72)
    - Custom positioning via drag-and-drop
    - Configurable display duration (1-10 seconds)
    - Optional background
    - Screen appearance is global, per-module on/off control
    - Settings saved per character
- Configuration UI
  - Enable/disable addon globally
  - Enable/disable individual modules
  - Configure alert preferences
  - Test audio alerts
- Slash commands:
  - `/tattle` - Open configuration
  - `/tattle version` - Show version
  - `/tattle on/off` - Enable/disable
  - `/tattle debug` - Toggle debug mode
  - `/tattle status` - Show detailed status
- Performance optimizations:
  - Localized globals
  - Efficient combat log filtering
  - Protected calls for error handling
  - Name caching to reduce string operations
- Only active when in a party or raid group
- Debug mode for troubleshooting

### Technical
- Modular architecture for easy addition of new detection modules
- Single source of truth for version (reads from .toc)
- Best practices for WoW addon development
- Clean separation of core logic, config UI, and modules
