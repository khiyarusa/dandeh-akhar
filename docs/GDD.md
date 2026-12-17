# Dandeh Akhar — game design (as built)

## Loop
Garage → inspect/repair → buy & install parts → tune → test lane → race local AI → rewards → unlock events/leagues → back to garage.

## Simulation (`scripts/core/drag_sim.gd`, `scripts/core/build_calc.gd`)
- Pure deterministic fixed-step (60 Hz) simulation; no RNG inside the sim (AI shift jitter is a deterministic sine of seeded phase); `advance(frame_dt, throttle)` accumulates fixed steps so 30/60/120 fps runs match.
- Engine torque curve per car (rpm → Nm); power scale, boost bar/lag, rev limiter at redline+max.
- Traction: rear-bias weight + speed-dependent transfer, tire grip, launch grip, perfect-launch bonus, wheelspin grip cut, bog torque cut.
- Shift: shift time (improved by precision), power interruption, early-shift penalty/bog, over-rev shift penalty and limiter cut.
- Heat: rises with throttle/rpm/boost, falls under coasting, reduced by cooling scale; over limit reduces torque.
- Aero drag (Cd·A·v²), rolling resistance, rotating/effective mass, drivetrain efficiency, acceleration bonus.
- Finish ET is interpolated inside the final step; trap speed recorded. Result carries why-key + args (wheelspin/bog/early/overrev/heat/launch).
- AI: same sim, throttle 1.0 after reaction delay, auto shift at trait shift fraction with deterministic jitter, launch RPM offset, reaction delay. No rubber-banding or hidden result fixing.

## Cars
| id | name | mass | torque peak | redline | gears | price |
|---|---|---|---|---|---|---|
| coupe_01 | کوپهٔ آرمان | 1180 kg | 280 Nm @ 4200 | 7200 | 6 | owned starter |
| hatch_01 | هاچ‌بک چابک | 940 kg | 196 Nm @ 4600 | 7000 | 5 | 1600 |
| muscle_01 | رعد کلاسیک | 1390 kg | 420 Nm @ 3800 | 6500 | 5 | 3400 |

Exact curves, ratios and drag values live in `data/cars.json` (authored in `tools/data/build_data.py`).

## Parts (32)
12 categories: body (3), wheels & tires (4), engine (3), intake/fuel (2), turbo (3), cooling (2), exhaust (3), drivetrain (4), suspension (2), ECU (3), brakes (1), cosmetics (2). Each has Persian name/description/trade-off, price, rarity, icon, prerequisites, `requires_any`, conflicts, modifiers and optional visual layer. Prerequisites must be installed on the same car; tire upgrades and turbo kits conflict within their family; cosmetics affect appearance only (stripes, midnight paint).

## Wear & restoration
Systems: engine, gearbox, tires, body (0–100 wear). Starter begins used; bought cars are cheaper used projects. Wear reduces power, grip, gearbox speed and drag. Repair cost = ceil(wear × per-system rate). Races add wear; test lane adds 25%. Early shifts add gearbox wear; over-revs add engine wear.

## Economy
Start 1500. Events: entry fee deducted on start (not refunded on quit/loss), first-win full reward, repeat-win smaller reward, loss participation reward, league bonus once when all events in a league are won. Failure never erases owned cars/parts or progress.

## Events & leagues
3 leagues × 4 events = 12 (rookie 201/402 m, street 402 m, legend 402/804 m). An event unlocks when its previous event is won (first event needs its league unlocked); street needs 2 rookie wins, legend needs 3 street wins. Best ET and top trap speed stored per event; personal best ET/402 m in stats.

## Tuning
- Final drive 3.20–4.90.
- Tire pressure 0.85–1.15 bar: lower gives more grip but more rolling drag; higher reduces drag but loses grip.
- Boost 0–100% only when a turbo kit is installed.
- Live dyno graph (torque & power), weights/power, grip, 0–100, 402 m ET/trap, top speed, launch window, shift time, cooling factor.

## Save
Version 3 JSON at `user://save.json`, written to `save.tmp` → verified by parsing → previous save rotated to `save.bak` → atomic rename. Corrupt/unreadable save is copied to `save.corrupt.json`, then backup is tried; if backup is valid it is restored; otherwise a fresh profile starts and the UI reports exactly what happened. Migration fills defaults for v1/v2-style saves.

## Offline
No network calls, no analytics, no ads, no IAP, no accounts. All data, art and audio are bundled in the APK.
