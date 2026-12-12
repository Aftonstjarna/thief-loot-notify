# Loot Notification (`ae_ln.kpf`)

**Author:** Aftonstjarna

Displays a brief stacked HUD notification right above the equipped weapon slot showing what was looted or picked up whenever **Auto Equip** is disabled in *Thief: The Dark Project Remastered*.

## Features

- **Auto Equip aware:** Watches the live `auto_equip` setting in **Options → Game → Auto Equip** and shows pickup lines automatically whenever Auto Equip is turned off (with an option to show even when Auto Equip is on).
- **Anchored above the equipped weapon (with screen position & split presets):** Defaults to sitting directly above the bottom-left weapon box using the game's HUD layout metrics across resolutions and aspect ratios, with options for Above Item, Above Lightgem, Top-Left, Top-Center, Top-Right, or **Split by Slot** (weapons above the left weapon box, loot and tools/items above the right item box).
- **Localized item & loot names:** Resolves object display names through the game's `objnames` string table (including Thief Gold and Fan Mission overrides) and shows loot values (`Gold`, `Gems`, `Goods`, or combined `Loot`), stack counts (`+5 Broadhead Arrow`), and keys/items.
- **Stacked feed & consecutive merging:** Stacks recent pickups upward, merges consecutive identical stackable pickups (such as picking up multiple arrows), and automatically hides alongside the native HUD (`HideInterface` / `inv_enabled 0`).
- **Save-safe & mission-wide:** Works across all base missions, *Thief Gold* missions, Fan Missions, and existing savegames without modifying mission files or triggering false alerts on mission start or save reload.
- **Optional MCM settings:** Configure visibility, loot value display, line duration, max lines, screen position, preview mode, and pixel offsets under **Extras → Mod Config → Loot Notification**.

## Installation

1. Open your *Thief: The Dark Project Remastered* install folder (`$GAME_DIR`)
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Extract `ae_ln-<version>.zip` directly into `$GAME_DIR/` so
   `mods/ae_ln.kpf` goes into `$GAME_DIR/mods/`.
3. Launch the game, open **Extras** → **Mods**, enable **Loot Notification**, and
   click **Apply**.
   *(Alternatively, add `kpf:/mods/ae_ln` to `mod_path` in `cam_user.cfg`.)*

No `local/` folder setup or `-local` launch option is needed.

## Configuration (Optional)

If you have **[Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm)**
installed, all options appear automatically under **Extras** → **Mod Config** →
**Loot Notification**.

You can also set options manually in `cam_user.cfg` inside your Saved Games config
folder:

- **Windows:**
  ```text
  %USERPROFILE%\Saved Games\Nightdive Studios\Thief Remastered\
  ```
- **Linux / SteamOS (Proton):**
  ```text
  ~/.local/share/Steam/steamapps/compatdata/4200960/pfx/drive_c/users/steamuser/Saved Games/Nightdive Studios/Thief Remastered/
  ```

### Settings (`cam_user.cfg`)

| Setting | Default | Description |
|---|---|---|
| `ln_enabled <0\|1>` | `1` | Enable pickup notifications above the equipped weapon. |
| `ln_always_show <0\|1>` | `0` | Show notifications even when **Auto Equip** is enabled. |
| `ln_show_value <0\|1>` | `1` | Append loot value in parentheses (for example, `+ Goblet (25 Gold)`). |
| `ln_duration <int>` | `3000` | How long each notification line stays visible in milliseconds (clamped `500`–`10000`). |
| `ln_max_lines <int>` | `4` | Maximum number of stacked pickup lines visible at once (clamped `1`–`8`). |
| `ln_position <0\|1\|2\|3\|4\|5\|6>` | `0` | Screen anchor (`0`: Above Weapon, `1`: Above Item, `2`: Above Lightgem, `3`: Top-Left, `4`: Top-Center, `5`: Top-Right, `6`: Split by Slot — weapons on the left, loot and tools/items on the right). |
| `ln_preview <0\|1>` | `0` | Always display sample lines at the selected screen position (both left and right in Split by Slot) to help tune alignment. |
| `ln_offset_x <int>` | `0` | Horizontal pixel offset from the selected screen position (clamped `-200`–`200`; mirrored inward on the right side in Split by Slot). |
| `ln_offset_y <int>` | `0` | Vertical pixel offset from the selected screen position (clamped `-200`–`200`; negative moves higher). |

## Changelog

### v1.0.0-beta.1
- Initial beta release (implemented, pending human playtesting): added stacked HUD pickup notifications above the bottom-left equipped weapon slot when `auto_equip` is disabled, localized `objnames` resolution, loot value formatting, stack merging, save/reload suppression, screen position presets, and optional MCM settings (`ln_enabled`, `ln_always_show`, `ln_show_value`, `ln_duration`, `ln_max_lines`, `ln_position`, `ln_preview`, `ln_offset_x`, `ln_offset_y`).

## AI Notice

This mod and its documentation were created with AI assistance; the maintainer reviews and playtests all output.
