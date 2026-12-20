-- =============================================================================
-- Ability Icons Framework (AIF) - Dynamic Scribing & Grimoire Subsystem
-- =============================================================================
-- Solves one of Scribing's greatest visual disappointments: by default, Zenimax
-- gives every Grimoire a single generic icon. Whether your Banner Bearer rains
-- fiery doom, frostbite, shock storms, or healing buffs, vanilla ESO shows the
-- exact same banner texture.
--
-- This subsystem inspects the player's slotted Focus Script ID (language-independent
-- O(1) lookup across all client languages), and dynamically swaps
-- the generic grimoire texture for an icon that actually tells you what your spell does.
-- =============================================================================

--- @class (partial) AbilityIconsFramework
AbilityIconsFramework = AbilityIconsFramework or {}
local AbilityIconsFramework = AbilityIconsFramework

local pairs                            = pairs
local IsCraftedAbilityScribed          = IsCraftedAbilityScribed
local GetCraftedAbilityActiveScriptIds = GetCraftedAbilityActiveScriptIds

local DEFAULT_ICONS = AbilityIconsFramework.DEFAULT_ICONS
local EFFECT        = AbilityIconsFramework.EFFECT
local esoIcon       = AbilityIconsFramework.esoIcon

--------------------------------------------------------------------------------
-- Scribed Skills Configuration & Texture Mapping Matrix
--------------------------------------------------------------------------------

-- Precomputed vanilla ESO icon paths for all 12 Grimoires and their Focus Scripts.
-- Computed once at file load so GenerateScribedSkillsIcons() performs pure table
-- lookups instead of ~115 string concatenations per rebuild.
local GRIMOIRE_ICON_KEYS = {
    [DEFAULT_ICONS.BANNER_BEARER] = {
        id = 12,
        effects = {
            [EFFECT.FLAME]       = esoIcon("ability_grimoire_support_flame.dds"),
            [EFFECT.SHOCK]       = esoIcon("ability_grimoire_support_shock.dds"),
            [EFFECT.MAGIC]       = esoIcon("ability_grimoire_support_magic.dds"),
            [EFFECT.RESOURCES]   = esoIcon("ability_grimoire_support_resources.dds"),
            [EFFECT.MULTITARGET] = esoIcon("ability_grimoire_support_multitarget.dds"),
            [EFFECT.MITIGATION]  = esoIcon("ability_grimoire_support_mitigation.dds"),
            [EFFECT.PHYSICAL]    = esoIcon("ability_grimoire_support_physical.dds"),
            [EFFECT.IMMOBILIZE]  = esoIcon("ability_grimoire_support_immobilize.dds"),
            [EFFECT.DEFAULT]     = esoIcon("ability_grimoire_support.dds"),
        },
    },
    [DEFAULT_ICONS.ELEMENTAL_EXPLOSION] = {
        id = 5,
        effects = {
            [EFFECT.FLAME]     = esoIcon("ability_grimoire_staffdestro_flame.dds"),
            [EFFECT.FROST]     = esoIcon("ability_grimoire_staffdestro_frost.dds"),
            [EFFECT.SHOCK]     = esoIcon("ability_grimoire_staffdestro_shock.dds"),
            [EFFECT.MAGIC]     = esoIcon("ability_grimoire_staffdestro_magic.dds"),
            [EFFECT.DISPEL]    = esoIcon("ability_grimoire_staffdestro_dispel.dds"),
            [EFFECT.TRAUMA]    = esoIcon("ability_grimoire_staffdestro_trauma.dds"),
            [EFFECT.PHYSICAL]  = esoIcon("ability_grimoire_staffdestro_physical.dds"),
            [EFFECT.KNOCKBACK] = esoIcon("ability_grimoire_staffdestro_knockback.dds"),
            [EFFECT.STUN]      = esoIcon("ability_grimoire_staffdestro_stun.dds"),
            [EFFECT.DEFAULT]   = esoIcon("ability_grimoire_staffdestro.dds"),
        },
    },
    [DEFAULT_ICONS.MENDERS_BOND] = {
        id = 6,
        effects = {
            [EFFECT.MAGIC]      = esoIcon("ability_grimoire_staffresto_magic.dds"),
            [EFFECT.RESOURCES]  = esoIcon("ability_grimoire_staffresto_resources.dds"),
            [EFFECT.SHIELD]     = esoIcon("ability_grimoire_staffresto_shield.dds"),
            [EFFECT.IMMOBILIZE] = esoIcon("ability_grimoire_staffresto_immobilize.dds"),
            [EFFECT.HEAL]       = esoIcon("ability_grimoire_staffresto_heal.dds"),
            [EFFECT.ULTIMATE]   = esoIcon("ability_grimoire_staffresto_ultimate.dds"),
            [EFFECT.MITIGATION] = esoIcon("ability_grimoire_staffresto_mitigation.dds"),
            [EFFECT.DEFAULT]    = esoIcon("ability_grimoire_staffresto.dds"),
        },
    },
    [DEFAULT_ICONS.SHIELD_THROW] = {
        id = 3,
        effects = {
            [EFFECT.FROST]       = esoIcon("ability_grimoire_1handed_frost.dds"),
            [EFFECT.MAGIC]       = esoIcon("ability_grimoire_1handed_magic.dds"),
            [EFFECT.IMMOBILIZE]  = esoIcon("ability_grimoire_1handed_immobilize.dds"),
            [EFFECT.PHYSICAL]    = esoIcon("ability_grimoire_1handed_physical.dds"),
            [EFFECT.MULTITARGET] = esoIcon("ability_grimoire_1handed_multitarget.dds"),
            [EFFECT.TAUNT]       = esoIcon("ability_grimoire_1handed_taunt.dds"),
            [EFFECT.KNOCKBACK]   = esoIcon("ability_grimoire_1handed_knockback.dds"),
            [EFFECT.PULL]        = esoIcon("ability_grimoire_1handed_pull.dds"),
            [EFFECT.DEFAULT]     = esoIcon("ability_grimoire_1handed.dds"),
        },
    },
    [DEFAULT_ICONS.SMASH] = {
        id = 4,
        effects = {
            [EFFECT.MAGIC]     = esoIcon("ability_grimoire_2handed_magic.dds"),
            [EFFECT.HEAL]      = esoIcon("ability_grimoire_2handed_heal.dds"),
            [EFFECT.SHIELD]    = esoIcon("ability_grimoire_2handed_shield.dds"),
            [EFFECT.BLEED]     = esoIcon("ability_grimoire_2handed_bleed.dds"),
            [EFFECT.POISON]    = esoIcon("ability_grimoire_2handed_poison.dds"),
            [EFFECT.PHYSICAL]  = esoIcon("ability_grimoire_2handed_physical.dds"),
            [EFFECT.TAUNT]     = esoIcon("ability_grimoire_2handed_taunt.dds"),
            [EFFECT.KNOCKBACK] = esoIcon("ability_grimoire_2handed_knockback.dds"),
            [EFFECT.STUN]      = esoIcon("ability_grimoire_2handed_stun.dds"),
            [EFFECT.DEFAULT]   = esoIcon("ability_grimoire_2handed.dds"),
        },
    },
    [DEFAULT_ICONS.SOUL_BURST] = {
        id = 8,
        effects = {
            [EFFECT.FLAME]      = esoIcon("ability_grimoire_soulmagic2_flame.dds"),
            [EFFECT.FROST]      = esoIcon("ability_grimoire_soulmagic2_frost.dds"),
            [EFFECT.SHOCK]      = esoIcon("ability_grimoire_soulmagic2_shock.dds"),
            [EFFECT.MAGIC]      = esoIcon("ability_grimoire_soulmagic2_magic.dds"),
            [EFFECT.HEAL]       = esoIcon("ability_grimoire_soulmagic2_heal.dds"),
            [EFFECT.IMMOBILIZE] = esoIcon("ability_grimoire_soulmagic2_immobilize.dds"),
            [EFFECT.SHIELD]     = esoIcon("ability_grimoire_soulmagic2_shield.dds"),
            [EFFECT.BLEED]      = esoIcon("ability_grimoire_soulmagic2_bleed.dds"),
            [EFFECT.DISEASE]    = esoIcon("ability_grimoire_soulmagic2_disease.dds"),
            [EFFECT.PHYSICAL]   = esoIcon("ability_grimoire_soulmagic2_physical.dds"),
            [EFFECT.PULL]       = esoIcon("ability_grimoire_soulmagic2_pull.dds"),
            [EFFECT.DEFAULT]    = esoIcon("ability_grimoire_soulmagic2.dds"),
        },
    },
    [DEFAULT_ICONS.TORCHBEARER] = {
        id = 10,
        effects = {
            [EFFECT.FLAME]     = esoIcon("ability_grimoire_fightersguild_flame.dds"),
            [EFFECT.FROST]     = esoIcon("ability_grimoire_fightersguild_frost.dds"),
            [EFFECT.HEAL]      = esoIcon("ability_grimoire_fightersguild_heal.dds"),
            [EFFECT.ULTIMATE]  = esoIcon("ability_grimoire_fightersguild_ultimate.dds"),
            [EFFECT.BLEED]     = esoIcon("ability_grimoire_fightersguild_bleed.dds"),
            [EFFECT.PHYSICAL]  = esoIcon("ability_grimoire_fightersguild_physical.dds"),
            [EFFECT.KNOCKBACK] = esoIcon("ability_grimoire_fightersguild_knockback.dds"),
            [EFFECT.STUN]      = esoIcon("ability_grimoire_fightersguild_stun.dds"),
            [EFFECT.DEFAULT]   = esoIcon("ability_grimoire_fightersguild.dds"),
        },
    },
    [DEFAULT_ICONS.TRAMPLE] = {
        id = 11,
        effects = {
            [EFFECT.FROST]     = esoIcon("ability_grimoire_assault_frost.dds"),
            [EFFECT.MAGIC]     = esoIcon("ability_grimoire_assault_magic.dds"),
            [EFFECT.STUN]      = esoIcon("ability_grimoire_assault_stun.dds"),
            [EFFECT.DISPEL]    = esoIcon("ability_grimoire_assault_dispel.dds"),
            [EFFECT.PHYSICAL]  = esoIcon("ability_grimoire_assault_physical.dds"),
            [EFFECT.TRAUMA]    = esoIcon("ability_grimoire_assault_trauma.dds"),
            [EFFECT.DISEASE]   = esoIcon("ability_grimoire_assault_disease.dds"),
            [EFFECT.KNOCKBACK] = esoIcon("ability_grimoire_assault_knockback.dds"),
            [EFFECT.DEFAULT]   = esoIcon("ability_grimoire_assault.dds"),
        },
    },
    [DEFAULT_ICONS.TRAVELING_KNIFE] = {
        id = 7,
        effects = {
            [EFFECT.FROST]       = esoIcon("ability_grimoire_dualwield_frost.dds"),
            [EFFECT.MAGIC]       = esoIcon("ability_grimoire_dualwield_magic.dds"),
            [EFFECT.BLEED]       = esoIcon("ability_grimoire_dualwield_bleed.dds"),
            [EFFECT.POISON]      = esoIcon("ability_grimoire_dualwield_poison.dds"),
            [EFFECT.PHYSICAL]    = esoIcon("ability_grimoire_dualwield_physical.dds"),
            [EFFECT.MULTITARGET] = esoIcon("ability_grimoire_dualwield_multitarget.dds"),
            [EFFECT.PULL]        = esoIcon("ability_grimoire_dualwield_pull.dds"),
            [EFFECT.STUN]        = esoIcon("ability_grimoire_dualwield_stun.dds"),
            [EFFECT.DEFAULT]     = esoIcon("ability_grimoire_dualwield.dds"),
        },
    },
    [DEFAULT_ICONS.ULFSILDS_CONTINGENCY] = {
        id = 9,
        effects = {
            [EFFECT.FLAME]      = esoIcon("ability_grimoire_magesguild_flame.dds"),
            [EFFECT.FROST]      = esoIcon("ability_grimoire_magesguild_frost.dds"),
            [EFFECT.SHOCK]      = esoIcon("ability_grimoire_magesguild_shock.dds"),
            [EFFECT.MAGIC]      = esoIcon("ability_grimoire_magesguild_magic.dds"),
            [EFFECT.BLEED]      = esoIcon("ability_grimoire_magesguild_bleed.dds"),
            [EFFECT.HEAL]       = esoIcon("ability_grimoire_magesguild_heal.dds"),
            [EFFECT.KNOCKBACK]  = esoIcon("ability_grimoire_magesguild_knockback.dds"),
            [EFFECT.SHIELD]     = esoIcon("ability_grimoire_magesguild_shield.dds"),
            [EFFECT.IMMOBILIZE] = esoIcon("ability_grimoire_magesguild_immobilize.dds"),
            [EFFECT.DEFAULT]    = esoIcon("ability_grimoire_magesguild.dds"),
        },
    },
    [DEFAULT_ICONS.VAULT] = {
        id = 1,
        effects = {
            [EFFECT.FLAME]      = esoIcon("ability_grimoire_bow_flame.dds"),
            [EFFECT.HEAL]       = esoIcon("ability_grimoire_bow_heal.dds"),
            [EFFECT.BLEED]      = esoIcon("ability_grimoire_bow_bleed.dds"),
            [EFFECT.POISON]     = esoIcon("ability_grimoire_bow_poison.dds"),
            [EFFECT.DISEASE]    = esoIcon("ability_grimoire_bow_disease.dds"),
            [EFFECT.PHYSICAL]   = esoIcon("ability_grimoire_bow_physical.dds"),
            [EFFECT.TAUNT]      = esoIcon("ability_grimoire_bow_taunt.dds"),
            [EFFECT.IMMOBILIZE] = esoIcon("ability_grimoire_bow_immobilize.dds"),
            [EFFECT.DEFAULT]    = esoIcon("ability_grimoire_bow.dds"),
        },
    },
    [DEFAULT_ICONS.WIELD_SOUL] = {
        id = 2,
        effects = {
            [EFFECT.FLAME]    = esoIcon("ability_grimoire_soulmagic1_flame.dds"),
            [EFFECT.FROST]    = esoIcon("ability_grimoire_soulmagic1_frost.dds"),
            [EFFECT.SHOCK]    = esoIcon("ability_grimoire_soulmagic1_shock.dds"),
            [EFFECT.PHYSICAL] = esoIcon("ability_grimoire_soulmagic1_physical.dds"),
            [EFFECT.MAGIC]    = esoIcon("ability_grimoire_soulmagic1_magic.dds"),
            [EFFECT.HEAL]     = esoIcon("ability_grimoire_soulmagic1_heal.dds"),
            [EFFECT.STUN]     = esoIcon("ability_grimoire_soulmagic1_stun.dds"),
            [EFFECT.SHIELD]   = esoIcon("ability_grimoire_soulmagic1_shield.dds"),
            [EFFECT.BLEED]    = esoIcon("ability_grimoire_soulmagic1_bleed.dds"),
            [EFFECT.DISEASE]  = esoIcon("ability_grimoire_soulmagic1_disease.dds"),
            [EFFECT.PULL]     = esoIcon("ability_grimoire_soulmagic1_pull.dds"),
            [EFFECT.DEFAULT]  = esoIcon("ability_grimoire_soulmagic1.dds"),
        },
    },
}

--- Builds the master lookup matrix for all 12 player-craftable Grimoires.
--- Each Grimoire entry pairs its vanilla base texture with:
---   1. SCRIBING_ID_KEY: The numeric craftedAbilityId used by ESO's Scribing engine.
---   2. EFFECT.<TYPE>: High-resolution replacement textures for each viable Focus Script.
---   3. EFFECT.DEFAULT: Fallback texture if no Focus Script is chosen or unrecognized.
function AbilityIconsFramework.GenerateScribedSkillsIcons()
    local baseIcons = AbilityIconsFramework.BASE_GAME_ICONS_TO_REPLACE
    local customIcons = AbilityIconsFramework.CUSTOM_ABILITY_ICONS
    local idKey = AbilityIconsFramework.SCRIBING_ID_KEY

    for defaultIcon, def in pairs(GRIMOIRE_ICON_KEYS) do
        local entry = customIcons[defaultIcon]
        if not entry then
            entry = { [idKey] = def.id }
            customIcons[defaultIcon] = entry
        end
        for effectKey, iconKey in pairs(def.effects) do
            entry[effectKey] = baseIcons[iconKey]
        end
    end
end

--------------------------------------------------------------------------------
-- Dynamic Scribing Script-to-Icon Mapping Engine
--------------------------------------------------------------------------------

-- Verified live (101051) primary Focus Script ID -> canonical EFFECT key.
-- Language-independent O(1) lookup across all client languages.
local SCRIPT_ID_TO_EFFECT = {
    [1]  = EFFECT.PHYSICAL,    -- Physical Damage
    [2]  = EFFECT.POISON,      -- Poison Damage
    [3]  = EFFECT.DISEASE,     -- Disease Damage
    [4]  = EFFECT.BLEED,       -- Bleed Damage
    [5]  = EFFECT.MAGIC,       -- Magic Damage
    [6]  = EFFECT.SHOCK,       -- Shock Damage
    [7]  = EFFECT.FROST,       -- Frost Damage
    [8]  = EFFECT.FLAME,       -- Flame Damage
    [9]  = EFFECT.TRAUMA,      -- Trauma
    [10] = EFFECT.MULTITARGET, -- Multi-Target
    [12] = EFFECT.TAUNT,       -- Taunt
    [13] = EFFECT.KNOCKBACK,   -- Knockback
    [14] = EFFECT.PULL,        -- Pull
    [15] = EFFECT.IMMOBILIZE,  -- Immobilize
    [16] = EFFECT.STUN,        -- Stun
    [17] = EFFECT.DISPEL,      -- Dispel
    [18] = EFFECT.HEAL,        -- Healing
    [19] = EFFECT.RESOURCES,   -- Restore Resources
    [20] = EFFECT.SHIELD,      -- Damage Shield
    [22] = EFFECT.ULTIMATE,    -- Generate Ultimate
    [23] = EFFECT.MITIGATION,  -- Mitigation
}

--- Maps a Grimoire base icon and primary Focus Script ID to its custom icon.
--- Keeps the leading scriptName parameter for backwards compatibility.
---
--- @param scriptName string? Unused (kept for caller compatibility).
--- @param defaultIcon string The vanilla base icon path of the Grimoire.
--- @param primaryScriptId number? The unique numeric ID of the active Focus Script.
--- @return string? replacementTexture The redirected texture path, or default icon if unmapped.
function AbilityIconsFramework.MapScriptToIcon(scriptName, defaultIcon, primaryScriptId)
    local customIcons = AbilityIconsFramework.CUSTOM_ABILITY_ICONS[defaultIcon]
    if not customIcons then
        return nil
    end

    if primaryScriptId and primaryScriptId > 0 then
        local effectKey = SCRIPT_ID_TO_EFFECT[primaryScriptId]
        if effectKey and customIcons[effectKey] then
            return customIcons[effectKey]
        end
    end

    return customIcons[EFFECT.DEFAULT]
end

--- Iterates through all 12 Scribing Grimoires and updates texture redirection.
---
--- For each Grimoire:
---   - If scribing icons are enabled and the ability is unlocked/crafted on this character,
---     queries GetCraftedAbilityActiveScriptIds to find the slotted Focus Script.
---   - Redirects the Grimoire's base icon to the matching elemental/utility texture.
---   - If custom scribing is disabled in settings, cleanly resets the texture back to vanilla.
function AbilityIconsFramework.UpdateDefaultScribingIcons()
    local settings = AbilityIconsFramework.GetSettings()
    if not settings then return end

    local showCustom = settings.showCustomScribeIcons

    for BaseIcon, IconDataList in pairs(AbilityIconsFramework.CUSTOM_ABILITY_ICONS) do
        if showCustom then
            local CustomScribedIcon = nil
            local scribingId = IconDataList[AbilityIconsFramework.SCRIBING_ID_KEY]

            if scribingId and IsCraftedAbilityScribed(scribingId) then
                local primaryScriptId = GetCraftedAbilityActiveScriptIds(scribingId)
                CustomScribedIcon = AbilityIconsFramework.MapScriptToIcon(nil, BaseIcon, primaryScriptId)
            end

            local CustomDefaultIcon = IconDataList[EFFECT.DEFAULT]
            if CustomScribedIcon ~= nil then
                AbilityIconsFramework.RedirectTexture(BaseIcon, CustomScribedIcon)
            elseif CustomDefaultIcon ~= nil then
                AbilityIconsFramework.RedirectTexture(BaseIcon, CustomDefaultIcon)
            else
                AbilityIconsFramework.RedirectTexture(BaseIcon, BaseIcon)
            end
        else
            local fallbackIcon = (settings.replaceMismatchedBaseIcons and IconDataList[EFFECT.DEFAULT]) or BaseIcon
            AbilityIconsFramework.RedirectTexture(BaseIcon, fallbackIcon)
        end
    end
end

--- Callback triggered once crafting animations stop; only refreshes action bars
--- when a Scribing altar craft actually completed and custom scribing is enabled (A12).
--- Uses GetLastCraftingResultAbilityId() (already set before CraftingAnimationsStopped fires)
--- plus SYSTEMS:IsShowing("scribing") so updates happen immediately on the first scribe.
function AbilityIconsFramework.OnScribingUpdate()
    local settings = AbilityIconsFramework.GetSettings()
    if not (settings and settings.showCustomScribeIcons) then return end

    local craftedAbilityId = GetLastCraftingResultAbilityId()
    if (not craftedAbilityId or craftedAbilityId <= 0) and not SYSTEMS:IsShowing("scribing") then
        return
    end

    AbilityIconsFramework.UpdateDefaultScribingIcons()
    AbilityIconsFramework.UpdateAllSlots()
end
