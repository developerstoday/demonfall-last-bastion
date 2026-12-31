# Demonfall: Last Bastion — Game Design Document (GDD)

## 1. High Concept
**Demonfall: Last Bastion** is a dark medieval fantasy 2D tower defense game built in Godot 4.7 for Android (landscape). Demons pour out of ancient underworld portals across three corrupted realms; as Commander of the Last Bastion, the player places, upgrades, and coordinates six distinct tower classes plus three active commander spells to hold the line against escalating waves and colossal demon bosses.

## 2. Core Gameplay Loop
1. Preview the upcoming wave composition and boss warnings.
2. Spend **Gold** to construct towers on glowing rune pads along the demon road (pads cannot block paths).
3. Call waves early for bonus Gold.
4. Inspect, re-target (`First`, `Last`, `Strong`, `Close`), upgrade (`Lv.1 → Lv.3`), or sell (`75%` refund) towers dynamically.
5. Cast active **Commander Abilities** (`Holy Explosion`, `Time Freeze`, `Meteor Strike`) when cooldowns are ready.
6. Defeat enemies and clear levels to earn **Soul Crystals** for permanent Royal Armory progression.

## 3. Defensive Towers
| Tower | Type | Anti-Air | Base Cost | Role & Synergy |
| --- | --- | --- | --- | --- |
| **Archer Tower** | Physical | Yes | 65g | Fast arrows, longest baseline range, anti-air backbone. |
| **Fire Tower** | Fire | Yes | 90g | AoE flame bolts + burning damage over time. |
| **Ice Tower** | Ice | Yes | 80g | AoE slow + chance to freeze weaker demons solid. |
| **Cannon Tower** | Physical | **No** | 110g | Heavy parabolic splash shell; devastating vs. ground swarms. |
| **Lightning Tower** | Lightning | Yes | 120g | Instant jagged arcs chaining 3–5 targets; shreds armor (85% pierce). |
| **Holy Tower** | Holy | Yes | 135g | Radiant magic; massive bonus vs. Shadow Demons (+35%) & Bosses (+45% base × +35% holy). |

Unlock progression: Archer, Fire, and Ice start unlocked. Cannon (40 ◆), Lightning (75 ◆), and Holy (110 ◆) unlock via Soul Crystals in the Royal Armory. Each tower has **3 in-battle upgrade tiers** and **3 permanent Armory stat tracks** (Damage, Range, Speed; Lv.0–5 each).

## 4. Demon Species & Bosses
| Species | Speed | Armor | Special Trait |
| --- | --- | --- | --- |
| **Imp** | Fast | 0 | Weak swarm filler; arrives in large packs. |
| **Skeleton Warrior** | Medium | 6 | Balanced armored foot soldier. |
| **Hell Hound** | Very Fast | 2 | Pressures long-range towers; ideal for Ice slows. |
| **Armored Brute** | Slow | 24 | High HP, 25% physical resistance; countered by Lightning/Holy. |
| **Shadow Demon** | Fast | 4 | 55% physical resistance; weak to Holy magic. |
| **Flying Demon** | Fast | 4 | Flies direct toward the Bastion and **bypasses ground-only Cannon**. |
| **Demon Priest** | Slow | 6 | Periodically heals nearby injured demons with emerald pulse. |
| **Baelor the Dread** (L7) | Boss | 20 | Summons Imps mid-march. |
| **Ignis Doomlord** (L14) | Boss | 28 | Generates an absorbable Infernal Shield. |
| **Glacius Archfiend** (L18) | Boss | 32 | Channels Frost Regeneration. |
| **Malakor, Lord of Demonfall** (L20) | Final Boss | 35 | Shadow armor, shield slam & Shadow Demon summons. |

## 5. Worlds & 20-Level Campaign
- **Cursed Forest (Levels 1–7)**: Level 1 serves as an interactive 4-step Tutorial. Concludes with *Baelor the Dread*.
- **Burning Wasteland (Levels 8–14)**: Introduces Flying Demons & Demon Priests. Concludes with *Ignis Doomlord*.
- **Frozen Underworld (Levels 15–20)**: Full combined-arms siege culminating in *Glacius Archfiend* (L18) and *Malakor, Lord of Demonfall* (L20).

Star ratings: **3★** = flawless Bastion HP (20/20), **2★** = ≥65% HP, **1★** = cleared.

## 6. Game Modes
- **Campaign Mode**: 20 handcrafted levels across 3 environments with replayability.
- **Endless Survival Mode**: Infinite escalating waves with milestone boss every 5 waves; tracks Highest Wave, Total Kills, High Score, and Best Survival Time.
- **Daily Challenge Mode**: Deterministic UTC-date seed pairing an environment, map template, and modifier (*Swift Legion*, *Iron Vanguard*, *Arcane Surge*, or *Scarcity*).

## 7. Economy & Achievements
**Soul Crystals (◆)** are earned from every demon kill, level victory bonuses, star bonuses, Daily Challenges, Endless milestones, and **16 claimable Achievements**. All content is fully completable without purchases.
