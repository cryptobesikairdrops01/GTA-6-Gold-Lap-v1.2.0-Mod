# Gold Lap 1.3.1

- Fixed a startup conflict that could make LT + A report that the timer was unavailable after a long VODKA Continued load. Restart the game after replacing the ASI.
- Added specific messages for unsupported versions, busy game states and timer conflicts. The log now identifies the affected clock and records script reads during a pause.
- Added **Language / Язык** in **Settings → Gold Lap**. New installs start in English. Switching to Russian or back updates the menu, notifications, timer badge and support card without changing any controls.
- Combined the two keyboard actions into one switch to keep all controls within the eight available menu rows.
- Confirmed pause and resume in story mode after a long load. Both clocks were read by game scripts. Some challenges may use independent timers.

## Gold Lap 1.3.0

- Hold RT + A to disable other quad bikes as well as cars and motorcycles. Your current vehicle remains excluded.
- Press LT + A once to pause supported story-mode timers and again to resume, even on foot. The new GoldLapTimer.asi module is required for this feature.
- Added a bilingual pause indicator and a manual resume option in Settings. Existing LT + A engine bindings keep their function and move the timer to RT + A.
- Verified with simulated gameplay, independent clock tests and an offline ASI host. In-game verification is pending.

## Gold Lap 1.2.0

Hold **RT + A** to cut rival engines while you accelerate. Release either control to stop new bursts. Gold Lap can help you chase gold across GTA VI's story-mode races while leaving the actual race objectives to you.

- Renamed Engine Pop to Gold Lap. The original `engine-pop` folder stays in place for upgrades.
- Changed the default controller combination from LT + A to RT + A. Existing custom bindings still work.
- Added English and Russian settings and notifications.
- Added an optional support QR card under **Settings → Gold Lap**. It uses a local image and opens when you return to the game.

For installation and upgrade instructions, see the [README](README.md).
