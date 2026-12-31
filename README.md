<img src="mods/scripts/engine-pop/support.png" align="right" width="112" height="112" alt="Scan to copy the author's EVM wallet address">

**Support the author** · Won a race with Gold Lap? You can leave an optional tip on any EVM network supported by both wallets.

`0x2ef42d1272dec1b774646cf5299b84bc498cf785`

The QR contains only the address. Verify the asset, network and address before sending.

<br clear="right">

![Gold Lap for GTA 6 story mode. Hold RT + A.](gold-lap.png)

<h1 align="center">GTA 6 · Gold Lap v1.3.0 Mod</h1>

<p align="center">
  <a href="https://github.com/cryptobesikairdrops01/GTA-6-Gold-Lap-v1.2.0-Mod/releases/download/v1.3.0/Gold-Lap-1.3.0.zip"><strong>⬇ Download Gold Lap v1.3.0 (.zip)</strong></a> &nbsp; · &nbsp;
  <a href="#challenge-timers">Challenge timers</a> &nbsp; · &nbsp;
  <a href="#install">Install guide</a> &nbsp; · &nbsp;
  <a href="https://github.com/0x000NULL/vicehook/releases/tag/v0.38.1">Get ViceHook</a>
</p>

**Last corner. Three cars ahead. Hold RT + A.** The engines around you blow while your own keeps pulling. Stay on the throttle, take the gap and go for gold. Release either button to stop new bursts.

Gold Lap now targets cars, motorcycles and ATVs. Chasing a medal on foot? Tap **LT + A** to freeze supported challenge timers. Tap it again to keep going from the time you had. You still have to hit the checkpoints and meet each event's medal requirements.

**Windows** · GTA VI 1.0.2.1 · VODKA Continued · ViceHook 0.38.1 · English / Русский

## Controls

| Input | What happens |
| --- | --- |
| Hold **RT + A** | Disable other engines while you hold both controls. RT stays available for acceleration. |
| Release **RT** or **A** | Stop new bursts immediately. Already disabled engines stay off. |
| Press **LT + A** | Pause or resume script timers. Works on foot and in a vehicle. Release A between presses. |
| **Page Up** | Trigger one wave. You can switch the keyboard to toggle mode in Settings. |
| **Page Down** | Assign a new key or gamepad combination without opening Settings. |

## Install

1. Close the game. In VODKA Continued, make sure native mods are enabled.
2. Use [ViceHook 0.38.1 for Windows x64](https://github.com/0x000NULL/vicehook/releases/tag/v0.38.1). For a minimal setup, copy `ViceHook.dll` and `ViceLua.asi` from its `bin` folder into the launcher's `mods` folder. If you already run Lua mods through a compatible ViceMenu or ViceLua, keep your existing loader.
3. Extract [Gold-Lap-1.3.0.zip](https://github.com/cryptobesikairdrops01/GTA-6-Gold-Lap-v1.2.0-Mod/releases/download/v1.3.0/Gold-Lap-1.3.0.zip). Place `GoldLapTimer.asi` next to `ViceHook.dll` in the launcher's `mods` folder. Copy the entire [engine-pop folder](mods/scripts/engine-pop) into `mods/scripts/`. Keep your existing `config.ini` when upgrading.
4. Start story mode and open **Settings → Gold Lap → Show controls**. Return to gameplay to see your bindings. Get in a vehicle for engine bursts. The timer control also works on foot.

The installed folder should look like this.

```text
VODKA/
├── vodka-continued-launcher.exe
└── mods/
    ├── ViceHook.dll
    ├── ViceLua.asi
    ├── GoldLapTimer.asi
    └── scripts/
        └── engine-pop/
            ├── config.ini
            ├── language.lua
            ├── main.lua
            ├── manifest.ini
            ├── support.lua
            ├── support.png
            ├── timer.lua
            └── traffic.lua
```

**Upgrading from 1.2.0?** Back up `config.ini` before updating. Keep the same `engine-pop` folder and add the new ASI file. GitHub's automatic source archives omit the compiled ASI. To roll back, close the game, remove `GoldLapTimer.asi` and replace `engine-pop` with the copy from [v1.2.0](https://github.com/cryptobesikairdrops01/GTA-6-Gold-Lap-v1.2.0-Mod/releases/tag/v1.2.0).

## Challenge timers

Start the timed part of the challenge first. Hold **LT**, tap **A** and look for the gold **TIMER PAUSED** label. Tap **A** again with **LT** held to resume. **Settings → Gold Lap → Resume timers** is a backup if you disconnect the controller. If you already bound LT + A to engine bursts, the timer uses RT + A instead.

The experimental timer module targets the two game clocks used by scripts across story mode, including races and on-foot activities. It leaves driving, shooting and physics running. It can also hold up scripted delays, objective transitions and starting lights. Resume before crossing the finish line or if a checkpoint stops responding. The label confirms the clock mode. Events using independent clocks or accumulated frame time may still count down.

Timers resume on a detected mission end, death, loading, character switch or Lua reload. A lost controller script cannot hold the clocks indefinitely. Reloading all ASI plugins or restarting the game clears any stored time offset. Avoid using another timer mod at the same time.

## Settings

Open **Settings → Gold Lap** and select an action. ViceHook runs Lua after you leave the pause screen.

- Select **Bind controller combo** and release the controls. Hold LT or RT with A, B, X, Y, a bumper, a stick click or a D-pad direction. Release the new combination before using it.
- Select **Bind keyboard key** and press a letter, number, function key or numpad key. Pick a key you don't already use for driving. Cancel with Esc or the controller's Back button.
- **Keyboard · one wave** and **Keyboard · toggle** change how the keyboard behaves. The gamepad always uses hold-to-activate.
- **Support the author · QR** opens a local card after you return to the game. Press **B** or **Esc** to close it. It also closes after one minute. Opening the card stops the engine effect. The game continues while the card is visible, so park first.

Settings are saved in `mods/scripts/engine-pop/config.ini`. Choose `Language=en` for English or `Language=ru` for Russian, then restart the game.

## What to expect

- The mod targets cars, motorcycles and quad bikes in small batches, including parked vehicles. It checks which vehicle you're using before each burst. You can still take damage from collisions.
- If you take over a vehicle disabled by Gold Lap, the mod tries to restore its previous engine health during the same session. Your previous ride becomes eligible once you switch.
- On foot, new bursts stop. Bicycles, aircraft and boats are excluded. [ViceHook can only list vehicles the game exposes to scripts](https://github.com/0x000NULL/vicehook/blob/v0.38.1/docs/wiki/lua-spawning.md). Gold Lap also looks for vehicles through their occupants, but some traffic may be missed.
- Mission vehicles can be affected. Use the mod in free roam or races where stopping another vehicle won't break an objective. Gold Lap leaves medals and save files untouched.

## Troubleshooting and removal

If the tab is missing, look for `Gold Lap ready` in `mods/ViceHook.log`. Check that the loader and Lua host are enabled, that the folder contains `main.lua` directly, and that there is only one copy. If the QR is missing, keep `support.png` next to `support.lua`.

If the timer command gets no reply, check for `GoldLapTimer 1.3.0 ready` in the same log. The ASI checks the game build and both clock handlers before the first pause. A mismatch or conflict disables the timer feature. Engine bursts work without the ASI.

To uninstall, close the game and move `mods/GoldLapTimer.asi` and `mods/scripts/engine-pop` out of the mods folder. Leave shared loaders in place for other mods.

## Development

The source is in [mods/scripts/engine-pop](mods/scripts/engine-pop). To run the [offline tests](tests/test.lua), use Lua 5.4 and the unmodified `templates/lua/tools` directory from the linked ViceHook release. From the repository root, adjust the path to your copy of the test runner.

```sh
lua /path/to/ViceHook/templates/lua/tools/test.lua tests/test.lua
```

The suite uses a simulated game world. It covers targeting, vehicle changes, controller input, rebinding, localization, timer events and the support card. It cannot verify race results in the game.

To build the ASI from source, use an x64 Visual Studio developer prompt and set `VICE_SDK` to the SDK folder of ViceHook 0.38.1.

```bat
cl /std:c++17 /EHsc /O2 /MT /W4 /WX /LD /I"%VICE_SDK%\inc" native\GoldLapTimer.cpp "%VICE_SDK%\lib\ViceHook.lib" /link /INCREMENTAL:NO /OUT:GoldLapTimer.asi
cl /std:c++17 /EHsc /O2 /MT /W4 /WX tests\clock_test.cpp /Fe:clock-test.exe
clock-test.exe
```

The module uses the [ViceHook plugin API](https://github.com/0x000NULL/vicehook/blob/v0.38.1/sdk/inc/main.h). Build-specific clock behavior and handler locations are documented by maqrashi in [Kerosene PR 536](https://github.com/ACDevkit/Kerosene/pull/536). The timer implementation here uses independent atomic rules, a Lua heartbeat and ViceHook events. Native names and IDs come from GTA VI NativeDB via [ViceHook](https://github.com/0x000NULL/vicehook/blob/v0.38.1/NOTICE.md), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
