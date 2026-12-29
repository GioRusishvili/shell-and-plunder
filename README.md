# Shell & Plunder

A cute, colorful, top-down naval action roguelite where **the pirates are turtles**.

You are **Captain Snap**, commanding **Old Barnacle**: a huge, sleepy sea turtle with a
wooden pirate deck, a mast and cannons built on its shell. Sail an archipelago, trade
broadsides with the **crab navy**, dodge the dive-bombing **seagull air force**, outgun rival
**frog pirates**, and face the **kraken**.

**Run loop:** sail out → fight ships and raid islands → collect gold → sail home with all of it,
or sink and lose a part → buy permanent upgrades and new turtle crew at the **home cove** → sail
out again, stronger.

Built with **Godot 4.7** and GDScript.

## Status

**Current version: 0.9.0**, a roguelite loop in an archipelago that is new every run. Sail with
momentum and a shifting wind, fight waves of crab navy ships, plunder islands, storm crab forts,
go ashore as Captain Snap to raid crab camps with a cutlass, and decide when to turn for home. Hide in your shell or dive when a volley comes, and watch out for the
seagulls that join the later waves. Every beaten wave brings a find that changes how your ship fights until the voyage ends, frog pirates are after your gold, and their captain has a find to lose. Follow a torn sea chart to the Crab Admiral, beat the flagship and win the duel for the crown. Then find out what lives in the whirlpool: a kraken with six arms, ink, a wave that throws your cannonballs back, and a story of its own. Rescue stranded turtles, and they join your crew with abilities of
their own. Gold buys permanent upgrades at the home cove that carry you further next time. See the
[devlog](docs/devlog.md) for how each step was built.

## How to play

- The game opens in your **home cove**. Spend gold there on permanent upgrades (health, sailing
  speed, reload time and cannon damage; once you have beaten the Crab Admiral, also for Captain Snap), then press **Set sail!** to start a run.
- Raise the sails to pick up speed, and steer. Old Barnacle is big and heavy: it takes time
  to speed up, slow down and turn.
- Cannons only fire **sideways**. Turn side-on to a target, then fire the left (Q) or right
  (E) broadside. Each side reloads on its own, shown at the bottom of the screen.
- **Hide in the shell** when a volley is about to hit: for a second and a half, cannonballs bounce off.
  Meanwhile you can't steer or fire, and afterwards Old Barnacle needs eight seconds of rest.
- **Dive** for as long as the air lasts, about four seconds. Cannonballs and crab ships pass overhead, but
  the crabs still see your shadow. Under water you are slower and can't fire or pick up gold, and islands
  are as solid as ever. Even a short dive costs half of the air, so don't waste it on a single cannonball.
- The **wind** (top right) speeds you up when it is behind you and slows you down when you
  sail into it.
- **Crab navy ships** attack in **waves**, each bigger than the last. They circle you, then
  turn side-on to fire their own broadsides. Keep moving and turn hard to make them miss.
- From wave 3 on, a **seagull** helps them, from wave 5 two, and from wave 7 three. They attack one at a time. A
  seagull circles out of reach of your cannons, then marks a spot on the
  water: white while it takes aim, red once the spot is fixed. Then change course hard, dive, or hide in the shell.
  Sailing on or slowing down is not enough, and neither is going on in a circle: it aims along your curve.
- **Hide in the shell just before it hits**, and the seagull bumps into it and lands on the water ahead of you,
  dizzy. You have six seconds to shoot it for its gold.
- Clearing a wave repairs part of the hull and gives you a break of 25 seconds, enough to visit an
  island. From wave 4 on, the crabs also get tougher and hit harder.
- After every wave you may also choose one of three **finds**, such as an extra cannon on each side, long barrels or whale
  lungs for longer dives. Taking the treasure of a crab fort or of the big crab camp brings one as well. Finds make Old
  Barnacle better until the voyage ends, and most can be taken twice. Next time you start without any
- Three of the finds are **special shots**. You can have one kind per voyage, and a second one of the same kind makes it stronger:
  - **chain shot** hits harder and wraps ships in chains, so they sail and turn at half speed for a moment
  - **grapeshot** is a cloud of small balls, deadly up close and weak from afar
  - **fire shot** sets ships and crab forts on fire, and they go on burning
- Four other finds are **tricks**, and they get better together with the right finds. The pause screen lists what you have:
  - **mirror shell**: cannonballs that hit your shell fly back to whoever fired them, with your special shot
  - **big splash**: coming up from a dive hurts the ships around you and shoves them away
  - **ambush**: after hiding or a dive, your cannons are loaded, and the next volley on each side hits harder
  - **powder keg**: ships that sink blow up and hurt the others around them, with your special shot
- From wave 4 on, **rams** join in: dark red crabs with an iron horn and no cannons. A pale red lane follows you. When it turns
  bright, it stays where it is: *now* turn away. In the shell, you even stun the ram
- From wave 5 on, **bomb ketches** keep their distance and lob bombs onto red circles. Turn away from the circles, then get
  close to the ketch
- From wave 3 on, a **frog pirate** comes once the first crab of a wave has sunk, from wave 9 on two. It doesn't fight: it collects
  the gold on the water. If there is none, it comes alongside and snatches some of what you carry, but never any that is safe at home.
  Then it flees
  - It **leaps over cannonballs**, and then has to rest: fire your second broadside when it lands
  - From very close it can't leap in time, and chain shot keeps it on the water
  - The more gold it carries, the slower it is. Sink it, and everything it took floats on the water again
- On some voyages, **Captain Longleap** turns up after a wave (the third at the earliest): a golden frog who has been looking for
  treasure, too, and fights with one of the finds. The picture above the captain shows which one. The next wave waits until it is settled
  - Sink the captain, and the find is yours. After 75 seconds the captain has had enough and leaves with it
  - A mark on the water shows where the captain will **pounce**: white while it follows you, red once it is fixed. Steer away or dive, or
    hide in the shell just before the landing, and the captain gets dizzy
  - A leap or a pounce takes the captain's breath away: that is the moment for your broadside
- Special shots work on you as well: fire goes on burning and chains slow you down. A **dive** gets rid of both
- The more upgrades you own, the better the crab navy knows you: for every four levels, the waves start one wave later, and the
  admiral's flagship gets stronger as well
- Sunken crabs scatter **gold** on the water. Sail close and the coins jump aboard, but be
  quick: they blink and then sink after about 30 seconds.
- **Islands** hold something worth stopping for, once per run. Lower the sails beside one and lie
  still for three seconds to dock:
  - a **treasure chest**, with more gold the farther it is from the start
  - a **shipwright**, who repairs half of your hull
  - a **crab fort**, which fires at you until you shoot it to pieces, and guards the most gold
  - a **castaway**: a turtle who wants to join your crew. Smoke marks the island with a **!** on the
    map from the start. Crab ships lie at anchor around it and wake up when you come near, more of
    them for each turtle you have already rescued. Take the castaway aboard and sail home: if you sink
    or give up, the turtle is stranded again
  - a **crab camp**, marked with a red **X** once you have found it. Here you go ashore yourself: Old Barnacle drops
    anchor, and you walk over the gangplank as Captain Snap to fetch the treasure. Nothing happens at sea
    meanwhile, but you can only land while no crab ships are after you. Cross the plank again to sail on.
    Swing your **cutlass** to smash the crates and barrels: there is gold in them. A barrel takes two blows.
    Every camp is built differently, with **palisades** and huts that stop blades, coconuts and curious eyes.
    The treasure chest is in **chains** until you have beaten every crab in the camp.
    Each map has a small camp and a big one with twice the treasure. The sign tells how many crabs are waiting,
    before you land
  - The big camp's chest also holds a **piece of a sea chart**. A piece is yours for good as soon as you find it, even if you sink
    afterwards. Three pieces make the chart complete, and from the next run on a **crown** on the map marks the
    island of the **Crab Admiral**
  - **crab sailors** guard the camp. When one winds up, the sand in front of it turns red: get out of there, then
    strike back. Three blows beat a sailor, but nothing stops one that has started to swing. Captain Snap has three
    **hearts**. Without any left, your crew hauls you back aboard, and the camp's treasure is lost
  - **coconut throwers** guard the camp from a distance. Step aside, or **hide in the shell**: a coconut that hits it
    flies straight back. A sailor's blow glances off as well, and the sailor staggers. Then you need a moment before
    you can hide again
- The admiral's flagship, the **Royal Pincer**, lies at anchor off that island. It is slow, but five heavy cannons
  look out of each side and none out of the bow or the stern. Come close and it attacks. Its health is shown at the top of the
  screen, and no more waves come while you fight. If you get away, it sails back and its crew mends the hull. If you sink, you
  keep the chart
- Two notches in its health bar show when it changes how it fights. At the first it loads a **mortar**: red circles on the
  water mark where the shots will land in a moment, right where you are heading. Turn hard, dive, or hide in the shell;
  slowing down is not enough. At the second it fires bigger volleys and calls two crab ships to help
- Beaten, the flagship limps to the island and runs aground, and the Crab Admiral flees ashore. Drop anchor there for a
  **duel**, one against one. The admiral's shell is as hard as yours: only while the admiral is **dizzy**, with stars over the
  head, do your blows count. Every attack is a chance, if you know the answer:
  - three mighty **blows**: hide in the shell, and the first one that glances off makes the admiral dizzy. Or keep out of
    reach until the admiral is out of breath
  - a **charge** along a red lane: step aside. The admiral needs room for it, and never charges with the water right ahead
  - **bombs** that fall on red circles: keep moving
  - a **spin** that comes after you: run, because it lasts longer than you can stay in the shell

  At half health the admiral gets furious: two charges in a row, and more bombs. If you are knocked out, you can land again
  in the same run, but by then the admiral has recovered
- **Win the duel**, and the admiral's **crown** is yours for good. The crab navy gives up, so no more waves come on this voyage:
  sail home and celebrate. In the cove, the crown gets a place of honour, and the shop starts selling upgrades for
  **Captain Snap**: a fourth heart, and a cutlass that counts double
- The chart is used up then. Three new pieces lead to a rematch against a tougher admiral, up to the third one. And word gets
  around: with every crown, the waves start one wave later, and two more sailors guard every camp (at most four), so
  their chests hold more gold as well
- Once you have won a crown, there is a **whirlpool** on every map, far from the start. The water pulls ships in and carries
  them around, yours and those of the crabs. Full sails always take you out again, and a **dive** passes below the current.
  Close to the middle, the **kraken** wakes up. As long as it is after you, no new wave comes, but finish the crabs that follow you first
- The kraken's six **arms** come up beside you, up to three at a time. Shoot them off for their gold. They have three attacks:
  - a **slam** onto a round mark: it follows you while it is white. When it turns red, change course. Afterwards the arm lies on the water,
    an easy target. If it hits your closed shell, it even gets dizzy
  - a **sweep** over a red fan: get out of the fan, dive or hide
  - a **grab**, on a smaller mark: the arm holds you and squeezes. Dive, hide in the shell or shoot it, and it lets go
- Once the arms have lost half of their health, the **head** comes up in the middle, with a health bar of its own. The dots below the bar are the
  arms that are left. You win when the head has had enough, with or without its arms:
  - it spits **ink** that hides the marks of the arms for a few seconds. Sail out of it, or watch the arms themselves
  - it draws a deep breath and sends a **wave** as far as the red circle. The wave throws your cannonballs back at you, so hold your fire. Dive below it or hide
    in the shell
  - at the notch in its bar it gets **furious**: everything comes faster, and two lost arms grow back
- Sail out of the whirlpool to flee. Then the kraken falls asleep, and in half a minute everything has healed. Come back sooner, and the fight goes on where it stopped
- The more upgrades your ship has, the stronger the kraken is. Even so, every upgrade helps, and so does every find: with four or five of them on board, a ship with all upgrades has a good chance
- What happens when the kraken has had enough? Find out yourself. Only so much: it isn't as wicked as it looks, somebody may want to come along, and after that no crab
  dares to come near you for the rest of the voyage. On later voyages the whirlpool is back, and the kraken is a bit tougher every time, up to the third rematch
- The **map** (bottom right) shows an island as a question mark until you have been close to it.
  Islands stop ships and cannonballs, so they also make good cover.
- **Sail home** to the harbour where you started, marked with a flag on the map, and lower the
  sails there to end the run with all your gold. If Old Barnacle sinks or you give up, a quarter
  of the run's gold is lost. The treasure from earlier runs is always safe.
- Your **crew** helps when you call. Of everyone you have brought home, choose two in the cove, under
  **Crew**. They stand on deck, cheer at good news and duck when you are hit. At sea, the badges beside
  the cannons show when they are ready again:
  - **Boomer**, the gunner, loads both broadsides at once
  - **Patch**, the carpenter, patches up 20 health over a few seconds
  - **Gale**, the navigator, brings a strong wind from behind, whichever way you sail
  - **Misty**, the smoke maker, hides the ship in smoke: crabs and forts lose sight of you until it
    clears or you fire
  - somebody else, whom no crab has ever stranded anywhere
- Three floating **practice barrels** near the start are there to try your aim on.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Raise sails (more speed) | W / ↑ | D-pad up |
| Lower sails (less speed) | S / ↓ | D-pad down |
| Steer left / right | A / D or ← / → | Left stick, D-pad left/right |
| Fire left broadside | Q | LB / LT |
| Fire right broadside | E | RB / RT |
| Return to the cove (after a run) / give up (pause screen) | R | Back / Select |
| Hide in the shell | Space | A |
| Dive (hold) | Shift | B |
| Call a crew member | 1 / 2 | X / Y |
| Walk (ashore) | W A S D or arrow keys | Left stick, D-pad |
| Swing the cutlass (ashore) | Q or E | LB / LT / RB / RT |
| Pause | Esc | Start |
| Sound and music on / off | M | |
| Settings | the button in the cove or on the pause screen | the same button, with A |
| In the cove, and for finds: choose / press a button | Arrow keys, Enter (or the mouse) | D-pad, A |

Letter keys are bound by physical position, so they stay in the same place on any keyboard
layout.

The settings have the volume of music and sounds, how much the screen shakes, and full screen. In the cove, they also let
you start from the beginning. Your old game is kept, and you can switch between the two.

## How to open and run

1. Install [Godot 4.7](https://godotengine.org/download) (standard version, not .NET).
2. Clone the repo:
   ```bash
   git clone https://github.com/GioRusishvili/shell-and-plunder.git
   ```
3. In the Godot Project Manager, click **Import**, select the cloned folder's
   `project.godot`, then open the project.
4. Press **F5** (or the ▶ button) to play.

From a terminal:

```bash
godot --path .        # play the game
godot -e --path .     # open the editor
```

## Roadmap

- **v0.1 (done):** sailing with momentum, wind, left/right broadsides, a crab ship enemy, HP
  and hit feedback, HUD, game over / restart / pause
- **v0.2 (done):** enemy waves, gold drops, saving, and a home cove with an upgrade shop
- **v0.3 (done):** a random archipelago with treasure, shipwrights and crab forts, a minimap, and
  a harbour to sail home to
- **v0.4 (done):** sound, and turtle crew members with abilities, rescued from the islands
- **v0.5 (done):** hiding in the shell, diving, and seagulls that dive-bomb you
- **v0.6 (done):** on-foot island raids: crab camps with palisades and a chained chest, crab sailors and
  coconut throwers, a cutlass, and a shell to hide in
- **v0.7 (done):** harder opponents with new attacks, and the Crab Admiral: a sea chart that leads to the
  hideout, a flagship with tricks of its own, a duel ashore, a crown to keep, and upgrades for Captain Snap
- **v0.8 (done):** finds that make every voyage different (stronger cannons, special shots, and tricks that work together),
  frog pirates that steal gold, and Captain Longleap, a rival who fights with a find of their own
- **v0.9 (done):** the kraken: a whirlpool, tentacles that slam, sweep and grab, a head with ink and waves, an ending
  with credits, a new friend for the crew, and rematches
- **v1.0 (next):** music, a short tutorial, a settings screen, and a game file to download

## Project layout

```
scenes/    one folder per feature: cove, player, raid, crew, enemies, landmarks, projectiles, pickups, ui, world, effects, music
scripts/   shared scripts that don't belong to a single scene (components/ = reusable nodes)
data/      what things cost and do, as resource files (upgrades/, crew/)
assets/    sprites, audio, music, fonts (sounds and music are made by tools/make_sounds.gd and tools/make_music.gd)
tools/     editor/dev helpers, not part of the game
docs/      devlog.md, the learning log for each development step
```
