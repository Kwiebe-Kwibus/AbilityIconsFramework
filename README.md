# Ability Icons Framework (AIF)

[![Version](https://img.shields.io/badge/version-2.1.7-blue.svg)](https://github.com/Kwiebe-Kwibus/AbilityIconsFramework)
[![Author](https://img.shields.io/badge/author-Kwiebe--Kwibus%20%26%20Asquart-e6202d.svg)](https://github.com/Kwiebe-Kwibus)
[![Game](https://img.shields.io/badge/ESO-APIVersion%20101051%20101052-gold.svg)](https://www.esoui.com/downloads/info4061-AbilityIconsFramework.html)
[![License: Artistic-2.0](https://img.shields.io/badge/License-Artistic--2.0-yellow.svg)](LICENSE)

An Elder Scrolls Online addon that replaces ability icons with higher-resolution textures, updates Scribing Grimoire icons to match their active Focus Script, and lets external icon packs register custom replacements with a configurable load order.

ESOUI page: [Ability Icons Framework](https://www.esoui.com/downloads/info4061-AbilityIconsFramework.html)

## Features

- Bundled icon sets in `64`, `128`, and `256` px resolutions (default `256`), selectable in settings.
- Replaces mismatched base-game ability icons.
- Resource-specific icons for Update 51 Power and Critical potions (Magicka = blue, Stamina = green, matching bottle style, tied to the base-game icon toggle).
- Dynamic Scribing icons that match each slotted Grimoire's active Focus Script and refresh automatically after crafting at the Scribing altar.
- External icon pack support with drag-and-drop priority ordering in settings, so higher-priority packs win when two packs replace the same icon.
- Account-wide or per-character settings (saved by Character ID so renames do not reset your config).
- Action bar sync for vanilla front/back bars, quickslots, `FancyActionBar`, and `FancyActionBar+`.
- Clamps the Veteran Asylum Sanctorium (vAS) combat tip icon (`ZO_ActiveCombatTipsTipIcon`) to `64x64`.
- Translations included for English, German, Spanish, French, Japanese, Russian, and Chinese.

## Requirements

Required libraries:
- `LibAddonMenu-2.0` (`>=43`)
- `LibAddonMenuOrderListBox` (`>=15`)

Optional compatibility:
- `FancyActionBar` / `FancyActionBar+`

## Installation

1. Install via Minion (search for Ability Icons Framework) or place the `AbilityIconsFramework` folder in:
   `Documents/Elder Scrolls Online/live/AddOns/`
2. Make sure `LibAddonMenu-2.0` and `LibAddonMenuOrderListBox` are installed and enabled.
3. Open the settings panel in-game under Addon Settings or with `/aifgb`.

## Slash commands

- `/aifgb`: open the addon settings panel.
- `/aif details [slot] [inactive]`: print base and active ability IDs (plus Focus, Signature, and Affix scripts for Scribed skills). `slot` defaults to `3`; pass `1` for `inactive` to inspect the backbar.
- `/aif icons [slot] [inactive]`: print the base texture path and active redirect target for a slot.
- `/aif vars` (or `/aif savedvars`): print active SavedVariables keys in chat.
- `/aif global [on|off]`: switch between account-wide and per-character settings.
- `/aif scribing [on|off]` (or `/aif custom [on|off]`): toggle dynamic Scribing icons.
- `/aif mismatched [on|off]`: toggle mismatched base-game icon replacements.
- `/aif reload` (or `/aif rl`): reload the UI.

## Creating an icon pack

Add `AbilityIconsFramework` to `## DependsOn:` in your addon manifest, then register your icon folder and `.dds` filenames:

```lua
AbilityIconsFramework.AddCustomIconPack("/MyPack/icons/", {
    "ability_mage_001.dds",
    "ability_dragonknight_001.dds",
})
```

Once registered, the pack appears in the AIF settings panel where users can drag it to set its priority relative to other packs. See [Capybara-icons](https://github.com/Kwiebe-Kwibus/Capybara-icons) for a working example.

## Authors and license

Maintained by [Kwiebe-Kwibus](https://github.com/Kwiebe-Kwibus) and Asquart. Licensed under the [Artistic License 2.0](LICENSE).
