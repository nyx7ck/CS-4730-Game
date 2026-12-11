# The remembered journey

The active finale is `scenes/levels/level_5/false_sanctuary.tscn`, not the older
root-level `level_5.tscn` prototype. Existing level themes and terrain are retained.

## Playing

- Start the project normally. English dialogue advances with E or Space. Choices
  use keyboard focus and E, Space, Enter, or the mouse.
- Escape opens the journey menu. New Game asks before clearing the current run.
- Closing and reopening the game always starts over at the tutorial; there is no Continue prompt.
- Returning through the sanctuary gate places you beside the selected level's
  sanctuary exit, on a safe platform outside its automatic exit trigger. Normal
  first entry and secret-passage arrivals retain their own spawn points.
- R retries platformer/tutorial rooms. In Level 5, interact (E / controller X / right stick down) retries after defeat; R is unused there. Retrying never rerolls identities or undoes discoveries.
- The existing Programmer Mode toggle remains available for invincible testing.

## World progress within one session

`RunMissions` keeps progress only in memory. A new application process starts
with empty records and freshly randomized prisoner/cage, lab-key and true-hound
assignments. Legacy save files are not read or written.

Pickups, consumed keys, rescued people, individual cave kills, flashlight, stone
sword, lab trap, corpse-cache stages, hound capture/death, Witness defeat, endings,
gold layouts and passage discoveries survive room changes, deaths and R retries
within the same process. Escape > New game also clears these records. Continuing
a lost aftermath battle within the same session does not respawn the Witness.

`--no-story-dialogue` suppresses dialogue for independent movement regressions.

## Quests

- Prison: no keys. The exit works freely. A transparent ward around the chest
  opens after visiting any three distinct main levels among Levels 1–5 (tutorial rooms and repeat visits do not count).
- The cave sign is beside that chest; E reads "You don't have the right."
- The chest awards Watchful Eye, shown in the upper-left relic slot. Within 420
  world pixels it casts golden light and sparkles around the true hound, flashlight,
  unopened corpse cache, stone sword and secret passages. Invisible fake-floor
  entrances and previously discovered routes remain highlighted on return visits.
  Halos render behind item artwork; real local lights reveal targets in the dark
  cave without lighting the entire map.
- Lab: one rescue key at one original key position. It opens either cage by
  choice, consumes one charge, and cannot be collected again. Saving neither
  prisoner is allowed. The lower cage still reveals the lab chute when opened.
- Cave: investigate the high corpse, then open the cache to get a second rescue
  key. All six fixed enemies have persistent individual kill IDs.
- Park: a real capture without a rescued person's scent breaks after two seconds
  of gameplay. With either prisoner's scent, capture is permanent. Leaving
  without a capture is allowed. All four runners have the same dazed eye marks;
  the relic's earned glimmer is the sole added visual distinction for the real one.

## Finale

The rescue/kill outcome is selected at summoning, separately from Witness powers:

| Saved people | Cave | Route |
| --- | --- | --- |
| Neither | Any | Feral hound assists the Witness |
| Friend only | Any | Friend rides the hound and helps |
| Impostor only | Any | Impostor ambushes after the Witness falls |
| Both | All six defeated | Friend helps |
| Both | Enemies remain | Impostor ambushes |

Both riders reuse the people from the lab cage atlas: the friend uses the
current good-cage identity and the betrayer uses the other one. There is no
separate placeholder character model.

Friendly riders teleport directly beside the Witness during a usable exposure
window and immediately launch a shockwave for 1.5 damage. Damage respects the
Ward; recoil is integrated with the hover/descent state machine. Hostile units
telegraph their shockwaves. Strikes first defeat the real hound, triggering its
childhood memory; the impostor then continues on foot. This phase never teleports:
it walks at 28 pixels/second on the floor, casts every 1.2 seconds with a 0.4-second
warning, and sends a 128-pixel wave across 0.32 seconds. Mounted waves use a
75-pixel radius, 0.65-second expansion and a 2.3–3.1-second attack interval.
Expanding hostile rings can hit once per wave and can be avoided by jumping clear or moving beyond their reach. Rolling is no longer available.
Dead hounds never respawn.
Victory only opens the sanctuary gate after the selected encounter is resolved.
The gate then becomes a sparkling golden exit without a sign or interaction label. Walking into it does nothing;
pressing E fades to a black credits scene, and returning to earlier levels is
disabled after victory. Before the fight the gate still offers level travel.
Credits loop upward with Developers, Haolin Chen, Eddie Xiao, and
ChatGPT 6.1 sol. Space quits the game; Escape cannot reopen the journey menu
during the ending. Retrying an already completed sanctuary retains this final
exit behavior for the rest of the current session.

The friendly ending reveals the prisoner's friendship and the hound's original
owner. If the hound has already died, the friend's ending acknowledges that loss.

## Witness powers

- Diagonals: discover 1↔2 (mandatory), either 2↔3 or 2↔4, and either
  3↔4 or 1↔3. Three routes covering these groups are sufficient, in any order.
  Either direction records the same route. Breaking the prison crates records
  1↔2; freeing the right cage records 2↔4, even before using those passages.
  The 2↔3 rescue door counts as an alternative to 2↔4. Extra routes within
  one group cannot replace a missing group; repeated visits do not add progress.
- Doubles: at least five distinct recorded death causes; repeated causes do not
  count. The old unimplemented minion alternative is removed.
- Ward: collect all gold pickups in Levels 1–3.
- Sweep: pick up the lab's stone sword. The old hidden-seals placeholder is removed.

## Validation

Run Godot headlessly with `--fixed-fps 60 --path . --script res://tests/NAME_test.gd`.
The new `story_journey` suite covers session reset, RNG stability, both rescue keys,
three-distinct-level relic unlock, persistence, two-second escape, powers, friendly recoil,
all five endings and dialogue choices. Existing `tutorial`, `level3`, `level4`,
`level_passage`, `level_travel`, `achievements` and `death_achievement` regressions
cover movement, travel, gold and the new five-death threshold. The `eye_sight` suite checks long-range landmark detection, golden lighting,
flashlight registration, lava entrances, return visits and true-hound clues.
The old root-level Lion King test targets the unused prototype rather than the
current Witness.

The `credits` suite tests the pre-fight menu, final gate, guarded destinations,
E interaction, black fade, repeated scrolling, exact names and Space-to-quit.

Power reward popups are suppressed as soon as the Witness is recorded defeated.
Queued rewards are discarded without pausing the ambush. The `betrayer` suite
checks both randomized prisoner sprites, grounded pursuit without teleportation,
wave reach/cadence/dodging and reward suppression.


## Controller and weapons

Xbox button names: left stick moves; Y jumps; X interacts/advances dialogue and
confirms menu choices; A attacks; B cycles acquired weapons in Level 5.
D-pad left/right moves and D-pad up jumps. Right stick up jumps, left/right attacks,
and down interacts (including dialogue and menu confirmation). Right-stick
bindings have a 50% dead zone; a held downward stick never repeats interactions.
Start opens the journey menu; Back retries platformer/tutorial rooms. In Level 5,
E / X / right stick down retries after defeat; R is unused. Keyboard movement, Space/W/Up jump,
E interaction and X attack remain; Q cycles weapons. Shift rolling is removed,
including the combat tutorial's old roll requirement.

Level 3 permits stomps and, after obtaining the flashlight, horizontal golden
light bolts. These bolts defeat cave enemies and preserve their death records.
No fists or sword attacks are available there. The flashlight still lights the
whole cave when collected.

Level 5 permits fists, the acquired stone greatsword and the acquired flashlight.
B/Q cycles them and A/keyboard X attacks. Fists thrust a large clenched hand with four knuckles, a folded thumb and short impact ticks;
the stone blade is taller than Bram and retains the enlarged original slash;
flashlight projectiles share the same implementation as Level 3. Jumping onto
an arena enemy never inflicts damage. Weapon selection persists within the run.


Grounded ranged targets: Level 5 prisoners reuse their cage art at 3x scale
(36 pixels tall) with a matching 24x36 on-foot hurtbox and feet at the floor.
Cave boars render at 1.35x with 30x24 bodies; their spawn centres are raised six
pixels so the feet remain on the same platforms. Standing horizontal flashlight
shots now cross these grounded targets, and shots originating inside a hurtbox
also connect once. `same_floor_shooting_test.gd` covers both boars, both randomized
prisoner identities, both facing directions and point-blank arena shots.


## Weapon tuning and refreshed tutorials

| Campaign weapon | Forward reach | Attack interval | Damage |
| --- | --- | --- | --- |
| Fists | 44 px | 0.22 s | 1.5 |
| Stone greatsword | 82 px | 0.90 s | 3 |
| Flashlight | 372 px projectile travel | 0.45 s | 1 |

Melee starts at the player's body (no gap at touching range). Each target can be
hit once during the active punch/swing window; repeated physics queries cannot
multiply damage. Character recovery and the weapon animation follow each
weapon's timing. `weapon_balance_test.gd` exercises close/outer melee reach in
both directions against the dismounted prisoner, hound and exposed Witness,
range differences and attack cadence. Standing flashlight shots remain unchanged.

All four tutorials keep a separate, persistent English basics panel, so objective
updates never erase the controls. Lesson 1 explains left-stick movement and
right-stick-up jumping, A/D/W and arrow keys. Lesson 2 moves its fake spikes,
warning sign and matching hidden floor to the former right-hand door (cells
32–34); the decorative door is removed and the old central gap is filled.
Lesson 3 explains E/right-stick-down interaction and encourages trying it while
exploring. Lesson 4 teaches right-stick-left/right (keyboard X) attacks and B/Q
switching, with a working practice pistol. The player must land a punch, switch
and hit the dummy with the pistol before progressing. This practice loadout
never unlocks campaign weapons or changes the saved campaign selection.


## Exact hit-count balance

Witness has 30 HP at every power tier. Stone greatsword deals 3 damage,
fists 1.5 and flashlight 1: respectively 10, 20 and 30 unblocked, health-damaging
hits when fighting without allied damage. Attack intervals and reach are unchanged;
power tiers still govern attack patterns, timing, enemy damage and Ward.
Blocked hits are still absorbed by Ward and don't reduce health.

| Weapon | Defeat Witness | Defeat mounted hound | Defeat dismounted betrayer | Whole mounted encounter |
| --- | --- | --- | --- | --- |
| Stone greatsword | 10 | 2 | 3 | 5 |
| Fists | 20 | 4 | 6 | 10 |
| Flashlight | 30 | 6 | 8 | 14 |

Hound HP remains 6 and rider HP remains 8. Killing the hound does not kill the
rider; excess damage from a hound-finishing strike doesn't carry into the next
phase. Float health/damage preserves half-point fist damage through melee,
projectile and HUD paths. `weapon_hit_count_test.gd` verifies every power tier,
real melee/projectile damage routing, both betrayal stages and Ward absorption.


## Directed allied mounted attacks

The rescued friend waits for a usable Witness exposure window, then teleports
42 pixels to its side (alternating sides) at a height centred on the boss and
immediately releases a mounted shockwave. This replaces unrelated random-map
teleports. Range (75 px), ring expansion (0.65 s) and repeat interval (2.3–3.1 s)
match the hostile mounted mechanics; the friend attacks only the boss.
The expanding ring deals 1.5 damage once per wave, equal to fists, and retains
knockback and Ward absorption. Twenty unblocked health-damaging allied waves
can defeat a full-health Witness. The friend waits for at least 0.30 s of
exposure remaining, so its wave can arrive before the next invulnerable phase.
`ally_companion_test.gd` covers both prisoner identities, moving/airborne boss
targets, ring contact, no player damage, Ward, the allied finishing blow, a fully
autonomous fight and unchanged hostile mounted attacks.


## Wordless routes and environmental invitations

Secret entrances never draw destination names, E/X prompts or clue text. The
prison's automatic breach/shaft transitions retain their behavior and relic
beacons remain. The Level 2→1 return uses a plain door after the breach opens.
Level 3→1, 3→4, 4→2 and 4→3 are visible, interactive doors without requiring
Watchful Eye, a prior visit through that tunnel or a flashlight-facing check.
Their discovery contributes to the three required route groups for Diagonals.

The Level 2→4 ground hatch now uses the same upright door as the rescue passage.
Its position is (674,612), shifted 24 pixels right to leave space beside the lower
prisoner. The rescue requirement, destination and matching return arrival remain.

Freeing the left cage (index 0, regardless of randomized allegiance) reveals a
new door at (68,420), beside the cage, leading to Level 3. Its matching return
is at (280,212) on the marked upper cave platform. Both ends stay absent until
the left prisoner is freed, persist across room reloads, and arrive safely on
the matching platform. RESCUE_DOOR counts as the 2↔3 alternative to 2↔4 for
the Witness's diagonal power.

Sanctuary gate signs and interaction labels are removed, as is the weapon-controls
HUD. A floating unshaded blue spirit flame over the altar invites interaction
before summoning; it fades out of view during the encounter. Golden victory-gate
light and E/right-stick-down interaction still lead to the credits. Gate destination
menus and story dialogue remain English. Carnival PLAYWORKS/INDOOR ADVENTURE PARK
and EXIT lettering were removed using the original deterministic asset generator;
its other art, dogs and level geometry remain unchanged.

`wordless_passages_test.gd` covers both prisoner identities and rescue choices,
the two-way new door, safe arrivals, persistence, inaccessible-door relic behavior,
original mission requirements, the blue flame, removed world labels and unchanged
summoning. Screenshots are in `artifacts/wordless-passages/`.


The prison chest now loses its shield upon the third distinct main-level visit,
including the prison itself and the sanctuary if visited. Beating those levels
or the boss is unnecessary. Its English hint now refers to three different
places. `chest_ward_test.gd` verifies all ten three-of-five combinations,
duplicate/non-main exclusions, visible ward removal, the Eye reward and reload
persistence. This does not alter the separate all-gold Boss Ward condition.
