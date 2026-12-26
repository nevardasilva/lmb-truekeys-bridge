# TrueKeys bridge for Larp More Better 0.9

Makes [TrueKeys](https://github.com/FiveNine/truekeys) work with **Larp More Better (LMB) 0.9.0 "Moonshot"**.

In 0.9 the game runs from a converted `larp.exe`. It no longer loads the DLL TrueKeys lives in, while LMB still sees the TrueKeys files and turns its own keyboard and mouse off. The result: nothing reacts. This small DLL starts TrueKeys again. Your `truekeys.ini` and key layout stay as they are.

**Only need keyboard and mouse back, without TrueKeys?** You don't need this. Close the game and the launcher and put this in `lmb.toml`:

```toml
[overrides]
LARP_NATIVE_KBM_PASSTHROUGH = "0"
LARP_TRUEKEYS = "0"
```

## What you need

- LMB 0.9.0 with Native Setup finished (there is a `larp.exe` beside `larp-launcher.exe`)
- TrueKeys installed in the game folder you picked in LMB's Native Setup
- Game build 1.0.2.1

LMB 0.8 and older don't need this.

## Install

1. Close the game and the LMB launcher.
2. Download `LMB-0.9-TrueKeys-Bridge.zip` from [Releases](https://github.com/nevardasilva/lmb-truekeys-bridge/releases/latest) and extract all of it.
3. Run `install.bat`. If it doesn't find LMB, drag `larp-launcher.exe` onto the window and press Enter.
4. Start the game from `larp-launcher.exe` and click into the game window once.

The installer copies `tk_bridge.dll` into LMB's `mods` folder and sets the two overrides above to `"1"`. It saves your old settings as `lmb.toml.before-tk-bridge.bak`.

**By hand:** copy `tk_bridge.dll` into a `mods` folder beside `larp-launcher.exe` and set both overrides to `"1"`.

**Remove:** run `uninstall.bat`. LMB's own controls are on again afterwards.

## It doesn't work

Open `mods\tk_bridge.log`.

| Log | What to do |
|---|---|
| No log | The DLL wasn't loaded, or `LARP_TRUEKEYS` isn't `"1"`. Run `install.bat` again. |
| `amd_fidelityfx_loader_xbox.dll not in the game folder` | Install TrueKeys in the game folder LMB uses. |
| `the DLL in the game folder is the original, not truekeys` | Same: install TrueKeys again. |
| `not the converted build 1.0.2.1` | Another game build or LMB version. Not supported. |
| `truekeys started`, but keys are wrong | Set `vodka = off` in `truekeys.ini`, then check TrueKeys' own log in the game folder. |

## How it works

1. LMB loads `tk_bridge.dll` after its own changes and before game code runs.
2. The bridge checks the build by the time stamp in the exe header.
3. LMB turned three call sites into jumps for its own mouse. TrueKeys needs them too, so they get their original calls back:

   | Site | Calls | Used for |
   |---|---|---|
   | `0x7C5EE1` | `0xB69900` | vehicle camera auto-center |
   | `0x2322EC3` | `0x2324020` | world map camera |
   | `0x2323392` | `0x23246D0` | world map cursor |

4. TrueKeys only starts if the header shows the original image size. The converted exe is larger, so the bridge shows `0x0B06D000` while TrueKeys loads and restores the real value right after.
5. It loads the TrueKeys DLL from the game folder. TrueKeys does the rest.

All of this happens in memory. No game file and no TrueKeys file is changed. The bridge uses no network.

## Limits

- Made for LMB 0.9.0. A later version may need an update, or may not need the bridge at all.
- Confirmed in game on one Windows 11 PC with an NVIDIA card so far. Reports are welcome: add `tk_bridge.log` to the issue.
- The DLL is not signed, so Windows may warn you. You can build it yourself.

## Build

```sh
pip install ziglang==0.17.1
sh build.sh
```

Release files are built by GitHub Actions from this source.

## Credits

TrueKeys is by FiveNine and contributors, Larp More Better by its own team. This project is not affiliated with either. Written with help from Claude.

This is not affiliated with Rockstar Games or Take-Two. It contains no game files.

License: GPL-3.0-or-later
