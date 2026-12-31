<img src="mods/scripts/engine-pop/support.png" align="right" width="112" height="112" alt="Scan to copy the author's EVM wallet address">

**Support the author** · Won a race with Gold Lap? You can leave an optional tip on any EVM network supported by both wallets.

`0x2ef42d1272dec1b774646cf5299b84bc498cf785`

The QR contains only the address. Verify the asset, network and address before sending.

<br clear="right">

![Gold Lap for GTA 6 story mode. Hold RT + A.](gold-lap.png)

<h1 align="center">GTA 6 · Gold Lap v1.2.0 Mod</h1>

<p align="center">
  <a href="https://github.com/cryptobesikairdrops01/GTA-6-Gold-Lap-v1.2.0-Mod/releases/download/v1.2.0/Gold-Lap-1.2.0.zip"><strong>⬇ Download Gold Lap v1.2.0 (.zip)</strong></a> &nbsp; · &nbsp;
  <a href="#install">Install guide</a> &nbsp; · &nbsp;
  <a href="https://github.com/0x000NULL/vicehook/releases/tag/v0.38.1">Get ViceHook</a>
</p>

**Last corner. Three cars ahead. Hold RT + A.** The engines around you blow while your own keeps pulling. Stay on the throttle, take the gap and go for gold. Release either button to stop new bursts.

Gold Lap gives you an edge in the chase for gold across GTA VI's story-mode races. It affects other cars and motorcycles, including traffic. You still have to hit the checkpoints, beat the clock and meet each race's medal requirements.

**Windows** · GTA VI 1.0.2.1 · VODKA Continued · ViceHook 0.38.1 · English / Русский

## Controls

| Input | What happens |
| --- | --- |
| Hold **RT + A** | Disable other engines while you hold both controls. RT stays available for acceleration. |
| Release **RT** or **A** | Stop new bursts immediately. Already disabled engines stay off. |
| **Page Up** | Trigger one wave. You can switch the keyboard to toggle mode in Settings. |
| **Page Down** | Assign a new key or gamepad combination without opening Settings. |

## Install

1. Close the game. In VODKA Continued, make sure native mods are enabled.
2. Use [ViceHook 0.38.1 for Windows x64](https://github.com/0x000NULL/vicehook/releases/tag/v0.38.1). For a minimal setup, copy `ViceHook.dll` and `ViceLua.asi` from its `bin` folder into the launcher's `mods` folder. If you already run Lua mods through a compatible ViceMenu or ViceLua, keep your existing loader.
3. Extract [Gold-Lap-1.2.0.zip](https://github.com/cryptobesikairdrops01/GTA-6-Gold-Lap-v1.2.0-Mod/releases/download/v1.2.0/Gold-Lap-1.2.0.zip). Copy the entire [engine-pop folder](mods/scripts/engine-pop) from the archive into `mods/scripts/` next to the launcher. Keep the folder name and include `support.png`.
4. Start story mode and open **Settings → Gold Lap → Show controls**. Return to gameplay to see your bindings. Get in a car or on a motorcycle before using the mod.

The installed folder should look like this.

```text
VODKA/
├── vodka-continued-launcher.exe
└── mods/
    ├── ViceHook.dll
    ├── ViceLua.asi
    └── scripts/
        └── engine-pop/
            ├── config.ini
            ├── language.lua
            ├── main.lua
            ├── manifest.ini
            ├── support.lua
            ├── support.png
            └── traffic.lua
```

**Upgrading from Engine Pop?** Gold Lap uses the same folder and configuration section. Update the existing copy. To keep custom bindings, save your `config.ini` first. Set `Pad=RT+A` to use the new default, or select **Reset controls** to restore both defaults.

## Settings

Open **Settings → Gold Lap** and select an action. ViceHook runs Lua after you leave the pause screen.

- Select **Bind controller combo** and release the controls. Hold LT or RT with A, B, X, Y, a bumper, a stick click or a D-pad direction. Release the new combination before using it.
- Select **Bind keyboard key** and press a letter, number, function key or numpad key. Pick a key you don't already use for driving. Cancel with Esc or the controller's Back button.
- **Keyboard · one wave** and **Keyboard · toggle** change how the keyboard behaves. The gamepad always uses hold-to-activate.
- **Support the author · QR** opens a local card after you return to the game. Press **B** or **Esc** to close it. It also closes after one minute. Opening the card stops the engine effect. The game continues while the card is visible, so park first.

Settings are saved in `mods/scripts/engine-pop/config.ini`. Choose `Language=en` for English or `Language=ru` for Russian, then restart the game.

## What to expect

- The mod targets cars and motorcycles in small batches, including parked vehicles. It checks which vehicle you're using before each burst. You can still take damage from collisions.
- If you take over a vehicle disabled by Gold Lap, the mod tries to restore its previous engine health during the same session. Your previous ride becomes eligible once you switch.
- On foot, new bursts stop. Bicycles, aircraft and boats are excluded. [ViceHook can only list vehicles the game exposes to scripts](https://github.com/0x000NULL/vicehook/blob/v0.38.1/docs/wiki/lua-spawning.md). Gold Lap also looks for vehicles through their occupants, but some traffic may be missed.
- Mission vehicles can be affected. Use the mod in free roam or races where stopping another vehicle won't break an objective. Gold Lap does not edit medals, timers or save files.

## Troubleshooting and removal

If the tab is missing, look for `Gold Lap ready` in `mods/ViceHook.log`. Check that the loader and Lua host are enabled, that the folder contains `main.lua` directly, and that there is only one copy. If the QR is missing, keep `support.png` next to `support.lua`.

To uninstall, close the game and move `mods/scripts/engine-pop` out of `scripts`. Leave shared loaders in place for other mods.

## Development

The source is in [mods/scripts/engine-pop](mods/scripts/engine-pop). To run the [offline tests](tests/test.lua), use Lua 5.4 and the unmodified `templates/lua/tools` directory from the linked ViceHook release. From the repository root, adjust the path to your copy of the test runner.

```sh
lua /path/to/ViceHook/templates/lua/tools/test.lua tests/test.lua
```

The suite uses a simulated game world. It covers targeting, vehicle changes, controller input, rebinding, localization and the support card. It cannot verify race results in the game.
