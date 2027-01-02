# Better call Raul

![Better call Raul](images/1-cover.png)

**Better call Raul** adds Raul as a fixer you can phone when the police are after you, with a menu like Lester's in GTA V.

- **Clear wanted level**: Raul wipes your stars once the cops have lost sight of you, and the PD forgets you
- **Forget features**: you got away, but the stars stay red? The PD forgets your clothes, looks and vehicle
- **Full package**: clears your stars, then the cops look away for two minutes
- **Make the cops look away**: the police ignore you for two minutes, with a timer on screen
- **Ammo drop**: a wooden crate falls from the sky near you; break it open to refill the ammo of your weapons
- Paid from your Buck Me bank account, money back if a job is lost or there was nothing left to clear
- A small timer shows what Raul is working on
- English or German, after your game language

## Requirements

- GTA VI build 1.0.2.1 (Xbox version) on PC
- VODKA with VISE (tested with the VISE Runner Bundle 0.6.0)

## How to use

Call Raul with the **Raul app** on the phone or with **F3**.

In the menu: **Up / Down** to choose, **Enter** to pick, **Backspace** to hang up (pad: D-pad, A, B).

Prices: $500 per star, $3,000 to forget features, $3,500 to make the cops look away, $1,000 for an ammo drop.

Raul clears stars only when the cops can't see you (your stars blink), and he refuses from five stars on. He is also annoyed if you call him too often.

## Good to know

- Tested only with build 1.0.2.1 and VODKA.
- Raul can also call you by himself when you have stars. This is off by default: set `raul_calls = true` in the `CONFIG` block at the top of `raul.luau`. Prices and keys are set in the same place.
- Raul also shows up in the phone's contacts, but VISE does not report calls to a contact, so call him with the app or F3.
- The ammo crate refills the ammo types of every weapon you have held in your hand since the mod was installed.
- Raul's lines are the game's own subtitles, shown as text. There is no voice.
- `vise.log` in your VODKA folder shows every step as `raul: ...`.

## Credits

Mod by Detrix - https://www.twitch.tv/detrixkeisuke  
Raul's contact picture is cut from an in-game screenshot.

Unofficial fan mod, not affiliated with Rockstar Games or Take-Two.

## Installation

Download this repository with **Code > Download ZIP**.

### Install

1. Extract the whole ZIP file.
2. Run install.bat.
3. Enter your VODKA folder (the one with vodka.exe).
4. Start the game, or wait a moment if it is already running: VISE loads new scripts by itself.

To install by hand, copy `scripts\raul.luau` and the folder `scripts\raul` into the `scripts` folder of VODKA.

### Uninstall

Run uninstall.bat and enter the same folder, or delete `scripts\raul.luau` and `scripts\raul` from your VODKA folder.
