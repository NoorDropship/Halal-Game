# City of Barakah

A wholesome GTA-style action sandbox set in a living Muslim city. A young hero
fights injustice through courage, speed and wisdom — never through killing.

Built with **Godot 4.3**.

## Running the game

1. Install Godot 4.3+ (standard build): https://godotengine.org/download
2. Open Godot → **Import** → select this folder's `project.godot`
3. Press **F5** to play

## Controls (vertical slice)

| Input | Action |
|---|---|
| `W A S D` | Move |
| `Shift` | Sprint |
| `Space` | Jump |
| Mouse | Look |
| `E` | Interact |
| `P` | Pray (on time during a prayer window = Barakah + Noor) |
| `Esc` | Release / capture mouse |

## What's in the vertical slice

- **Barakah Meter** (`scripts/game_state.gd`) — rises with good deeds, falls
  with wrongdoing; secret deeds count double (Intention System)
- **Noor bar** — grows with on-time prayers, decays with missed ones
- **Hajj fund** — the long-term goal; kept in a persistent save
  (`user://barakah_save.cfg`)
- **Prayer clock** (`scripts/prayer_clock.gd`) — one in-game day per 12 real
  minutes; the adhan sounds at Fajr, Dhuhr, Asr, Maghrib and Isha; the sun
  follows the city time
- **Lost Wallet quest** — the first deed with a real choice: return it (+
  Barakah, small halal reward) or keep it (fast coins, lost Barakah). The game
  remembers.

## Roadmap (vertical slice first)

1. Old Town block: streets, buildings, one mosque with adhan sphere
2. Bicycle with arcade driving physics
3. Pedestrian NPCs with daily routines
4. Wudu + guided prayer sequence at the mosque
5. First three quests: Lost Wallet, Buy Bread "For the Shelf", The Kite
6. English + Bangla localization

## Design pillars

- No killing, no blood, no romance, no alcohol/gambling
- Non-lethal combat: takedowns, blocks, disarms — enemies can be redeemed
- Conflict resolves through courage, speed, wisdom, or generosity
- Every woman and girl wears hijab; modesty in all animations and states
- Music: vocals/percussion only (nasheed-style)

## Workflow

Development happens on GitHub: `NoorDropship/Halal-Game`. The game design
document is tracked in GitHub issues; each feature lands via pull request.
