-- =============================================================================
-- Ability Icons Framework (AIF) - Resource-Specific Power & Critical Potion Icons
-- =============================================================================
-- ESO Update 51 unified Spell/Weapon Power and Spell/Weapon Critical potions
-- into shared yellow bottle icons across two distinct bottle styles:
--   - Classic yellow (005, e.g. Essence of Power 30145 / 44714):
--       Restore Magicka only -> Classic Blue  (002)
--       Restore Stamina only -> Classic Green (003)
--       Both or neither      -> Keep Classic Yellow (005)
--   - Ornate yellow (012, e.g. Essence of Critical 30141 / 30146):
--       Restore Magicka only -> Ornate Blue   (009)
--       Restore Stamina only -> Ornate Green  (010)
--       Both or neither      -> Keep Ornate Yellow  (012)
--
-- All other potion families (Speed, Immovability, Heroism, Detection, Health,
-- etc.) are left untouched. Matching uses ITEMTYPE_POTION + the original
-- base-game icon family/tier (not hardcoded itemIds), so every variant and
-- level tier keeps its exact style automatically while safely ignoring poisons
-- and writs.
--
-- Returning canonical /esoui/art/icons/... paths allows ESO's RedirectTexture
-- engine to automatically apply AIF's active resolution (64/128/256) and any
-- third-party icon packs. Respects the `replaceMismatchedBaseIcons` setting.
-- =============================================================================

--- @class (partial) AbilityIconsFramework
AbilityIconsFramework = AbilityIconsFramework or {}
local AbilityIconsFramework = AbilityIconsFramework

local math_floor                          = math.floor
local pairs                               = pairs
local select                              = select
local tonumber                            = tonumber
local zo_strsplit                         = zo_strsplit
local GetAlchemyResultingItemLink         = GetAlchemyResultingItemLink
local GetAttachedItemLink                 = GetAttachedItemLink
local GetBuybackItemLink                  = GetBuybackItemLink
local GetGuildSpecificItemLink            = GetGuildSpecificItemLink
local GetItemLink                         = GetItemLink
local GetItemLinkItemType                 = GetItemLinkItemType
local GetLastCraftingResultItemLink       = GetLastCraftingResultItemLink
local GetLootItemLink                     = GetLootItemLink
local GetSlotItemLink                     = GetSlotItemLink
local GetStoreItemLink                    = GetStoreItemLink
local GetTradeItemLink                    = GetTradeItemLink
local GetTradingHouseListingItemLink      = GetTradingHouseListingItemLink
local GetTradingHouseSearchResultItemLink = GetTradingHouseSearchResultItemLink

--------------------------------------------------------------------------------
-- Constants & Cache
--------------------------------------------------------------------------------

local EFFECT_RESTORE_MAGICKA = 3
local EFFECT_RESTORE_STAMINA = 5

local FAMILY_MAP = {
    ["005"] = { magicka = "002", stamina = "003" }, -- Classic: Power
    ["012"] = { magicka = "009", stamina = "010" }, -- Ornate:  Critical
}

local VALID_TIERS = {
    ["001"] = true,
    ["002"] = true,
    ["003"] = true,
    ["004"] = true,
    ["005"] = true,
}

-- Captured original engine APIs (populated in InitializePowerPotions)
local ZO_GetItemInfo
local ZO_GetItemLinkInfo

-- Fast lookup cache: itemLink -> canonical icon path string, or false if not overridden
local linkIconCache = {}

--------------------------------------------------------------------------------
-- Helpers & Potion Effect Inspection
--------------------------------------------------------------------------------

local function IsEnabled()
    local settings = AbilityIconsFramework.GetSettings()
    return settings ~= nil and settings.replaceMismatchedBaseIcons == true
end

--- Checks whether an icon path belongs to a recolorable potion family (005 or 012)
--- and returns its normalized family ("005"|"012") and tier ("001".."005").
--- @param origIcon string?
--- @return string? family
--- @return string? tier
local function MatchPotionFamilyAndTier(origIcon)
    if not origIcon or origIcon == "" then return nil, nil end
    local family, tier = origIcon:lower():match("consumable_potion_(%d+)_type_(%d+)%.dds")
    if family and FAMILY_MAP[family] and VALID_TIERS[tier] then
        return family, tier
    end
    return nil, nil
end

--- Extracts the 21st colon-delimited field (alchemy potionData) from an ESO itemLink.
--- @param itemLink string
--- @return number potionData
local function GetPotionDataFromItemLink(itemLink)
    local data = itemLink:match("|H.:item:(.-)|h")
    if not data then return 0 end
    local result = select(21, zo_strsplit(":", data))
    return tonumber(result) or 0
end

--- Resolves the resource-specific icon path for a Power (005) or Critical (012)
--- potion itemLink. Returns nil when disabled, non-matching, or restoring both/neither.
--- @param itemLink string?
--- @param origIcon string? Optional pre-fetched unmodified base-game icon path.
--- @return string? iconPath
function AbilityIconsFramework.GetPowerPotionIcon(itemLink, origIcon)
    if not IsEnabled() then return nil end
    if not itemLink or itemLink == "" then return nil end

    local cached = linkIconCache[itemLink]
    if cached ~= nil then
        return cached or nil
    end

    if GetItemLinkItemType(itemLink) ~= ITEMTYPE_POTION then
        linkIconCache[itemLink] = false
        return nil
    end

    if not origIcon then
        local getLinkInfo = ZO_GetItemLinkInfo or GetItemLinkInfo
        origIcon = getLinkInfo(itemLink)
    end

    local family, tier = MatchPotionFamilyAndTier(origIcon)
    if not family then
        linkIconCache[itemLink] = false
        return nil
    end

    local potionData = GetPotionDataFromItemLink(itemLink)
    if potionData == 0 then
        linkIconCache[itemLink] = false
        return nil
    end

    -- Mask each byte with % 128 to strip ESO's 0x80 high-bit effect flag
    local e1 = potionData % 128
    local e2 = math_floor(potionData / 256) % 128
    local e3 = math_floor(potionData / 65536) % 128

    local hasMagicka = (e1 == EFFECT_RESTORE_MAGICKA or e2 == EFFECT_RESTORE_MAGICKA or e3 == EFFECT_RESTORE_MAGICKA)
    local hasStamina = (e1 == EFFECT_RESTORE_STAMINA or e2 == EFFECT_RESTORE_STAMINA or e3 == EFFECT_RESTORE_STAMINA)

    local mapping = FAMILY_MAP[family]
    local targetFamily
    if hasMagicka and not hasStamina then
        targetFamily = mapping.magicka
    elseif hasStamina and not hasMagicka then
        targetFamily = mapping.stamina
    else
        linkIconCache[itemLink] = false
        return nil
    end

    local iconPath = AbilityIconsFramework.esoIcon("consumable_potion_" .. targetFamily .. "_type_" .. tier .. ".dds")
    linkIconCache[itemLink] = iconPath
    return iconPath
end

--------------------------------------------------------------------------------
-- Tooltip & Inventory Hooks
--------------------------------------------------------------------------------

local tooltipFunctions = {
    ["SetBagItem"]                = GetItemLink,
    ["SetTradeItem"]              = GetTradeItemLink,
    ["SetBuybackItem"]            = GetBuybackItemLink,
    ["SetStoreItem"]              = GetStoreItemLink,
    ["SetAttachedMailItem"]       = GetAttachedItemLink,
    ["SetLootItem"]               = GetLootItemLink,
    ["SetTradingHouseItem"]       = GetTradingHouseSearchResultItemLink,
    ["SetTradingHouseListing"]    = GetTradingHouseListingItemLink,
    ["SetGuildSpecificItem"]      = GetGuildSpecificItemLink,
    ["SetPendingAlchemyItem"]     = GetAlchemyResultingItemLink,
    ["SetLastCraftingResultItem"] = GetLastCraftingResultItemLink,
}

local function ReturnItemLink(itemLink)
    return itemLink
end

local function HookTooltipMethod(tooltipControl, method, linkFunc)
    if not tooltipControl or not linkFunc then return end
    local origMethod = tooltipControl[method]
    if not origMethod then return end

    tooltipControl[method] = function(self, ...)
        origMethod(self, ...)
        if not IsEnabled() then return end
        local link = linkFunc(...)
        local icon = AbilityIconsFramework.GetPowerPotionIcon(link)
        if icon then
            ZO_ItemIconTooltip_OnAddGameData(self, TOOLTIP_GAME_DATA_ITEM_ICON, icon)
        end
    end
end

local function InitializeTooltipHooks()
    for method, linkFunc in pairs(tooltipFunctions) do
        HookTooltipMethod(ItemTooltip, method, linkFunc)
    end
    HookTooltipMethod(ItemTooltip, "SetLink", ReturnItemLink)
    HookTooltipMethod(PopupTooltip, "SetLink", ReturnItemLink)
end

--- Updates or restores already-cached SHARED_INVENTORY slots so inventory/bank
--- UIs immediately reflect Power & Critical potion overrides when initialized
--- or when `replaceMismatchedBaseIcons` is toggled.
function AbilityIconsFramework.RefreshInventoryPowerPotions()
    if not (SHARED_INVENTORY and SHARED_INVENTORY.bagCache and ZO_GetItemInfo) then return end

    local enabled = IsEnabled()
    for bagId, bagSlots in pairs(SHARED_INVENTORY.bagCache) do
        local dirty = false
        for slotIndex, slotData in pairs(bagSlots) do
            if slotData then
                local origIcon = ZO_GetItemInfo(bagId, slotIndex)
                if MatchPotionFamilyAndTier(origIcon) then
                    local targetIcon = origIcon
                    if enabled then
                        local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetItemLink(bagId, slotIndex), origIcon)
                        if newIcon then
                            targetIcon = newIcon
                        end
                    end
                    if slotData.iconFile ~= targetIcon then
                        slotData.iconFile = targetIcon
                        dirty = true
                    end
                end
            end
        end

        if dirty and SHARED_INVENTORY.FireCallbacks then
            SHARED_INVENTORY:FireCallbacks("FullInventoryUpdate", bagId)
        end
    end
end

--- Installs lightweight hooks on item, slot, crafting, and tooltip APIs so
--- Power (005) and Critical (012) potions display Magicka (blue) or Stamina
--- (green) icons in their matching bottle style everywhere in the UI.
function AbilityIconsFramework.InitializePowerPotions()
    if AbilityIconsFramework._powerPotionsInitialized then return end
    AbilityIconsFramework._powerPotionsInitialized = true

    ZO_GetItemInfo                               = GetItemInfo
    ZO_GetItemLinkInfo                           = GetItemLinkInfo
    local ZO_GetSlotTexture                      = GetSlotTexture
    local ZO_GetTradingHouseListingItemInfo      = GetTradingHouseListingItemInfo
    local ZO_GetTradingHouseSearchResultItemInfo = GetTradingHouseSearchResultItemInfo
    local ZO_GetStoreEntryInfo                   = GetStoreEntryInfo
    local ZO_GetBuybackItemInfo                  = GetBuybackItemInfo
    local ZO_GetLootItemInfo                     = GetLootItemInfo
    local ZO_GetAttachedItemInfo                 = GetAttachedItemInfo
    local ZO_GetTradeItemInfo                    = GetTradeItemInfo
    local ZO_GetLastCraftingResultItemInfo       = GetLastCraftingResultItemInfo
    local ZO_GetAlchemyResultingItemInfo         = GetAlchemyResultingItemInfo

    GetItemInfo = function(bagId, slotIndex)
        local icon, stack, sellPrice, meetsUsageRequirement, locked, equipType, itemStyleId, functionalQuality, displayQuality =
            ZO_GetItemInfo(bagId, slotIndex)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetItemLink(bagId, slotIndex), icon)
            if newIcon then icon = newIcon end
        end
        return icon, stack, sellPrice, meetsUsageRequirement, locked, equipType, itemStyleId, functionalQuality,
            displayQuality
    end

    GetItemLinkInfo = function(itemLink)
        local icon, sellPrice, meetsUsageRequirement, equipType, itemStyleId = ZO_GetItemLinkInfo(itemLink)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(itemLink, icon)
            if newIcon then icon = newIcon end
        end
        return icon, sellPrice, meetsUsageRequirement, equipType, itemStyleId
    end

    GetSlotTexture = function(slotIndex, hotbarCategory)
        local texture, weaponTexture, activationAnimation = ZO_GetSlotTexture(slotIndex, hotbarCategory)
        if IsEnabled() and MatchPotionFamilyAndTier(texture) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetSlotItemLink(slotIndex, hotbarCategory), texture)
            if newIcon then texture = newIcon end
        end
        return texture, weaponTexture, activationAnimation
    end

    GetTradingHouseListingItemInfo = function(index)
        local icon, itemName, displayQuality, stackCount, sellerName, timeRemaining, salePrice, currencyType, itemUniqueId, salePricePerUnit =
            ZO_GetTradingHouseListingItemInfo(index)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetTradingHouseListingItemLink(index), icon)
            if newIcon then icon = newIcon end
        end
        return icon, itemName, displayQuality, stackCount, sellerName, timeRemaining, salePrice, currencyType,
            itemUniqueId, salePricePerUnit
    end

    GetTradingHouseSearchResultItemInfo = function(index)
        local icon, name, displayQuality, stackCount, sellerName, timeRemaining, purchasePrice, currencyType, itemUniqueId, purchasePricePerUnit =
            ZO_GetTradingHouseSearchResultItemInfo(index)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetTradingHouseSearchResultItemLink(index), icon)
            if newIcon then icon = newIcon end
        end
        return icon, name, displayQuality, stackCount, sellerName, timeRemaining, purchasePrice, currencyType,
            itemUniqueId, purchasePricePerUnit
    end

    GetStoreEntryInfo = function(entryIndex)
        local icon, name, stack, price, sellPrice, meetsRequirementsToBuy, meetsRequirementsToUse, quality, questNameColor, currencyType1, currencyQuantity1, currencyType2, currencyQuantity2, entryType, buyStoreFailure, buyErrorStringId, actorCategory =
            ZO_GetStoreEntryInfo(entryIndex)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetStoreItemLink(entryIndex), icon)
            if newIcon then icon = newIcon end
        end
        return icon, name, stack, price, sellPrice, meetsRequirementsToBuy, meetsRequirementsToUse, quality,
            questNameColor, currencyType1, currencyQuantity1, currencyType2, currencyQuantity2, entryType,
            buyStoreFailure, buyErrorStringId, actorCategory
    end

    GetBuybackItemInfo = function(entryIndex)
        local icon, name, stack, price, functionalQuality, meetsRequirementsToEquip, displayQuality =
            ZO_GetBuybackItemInfo(entryIndex)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetBuybackItemLink(entryIndex), icon)
            if newIcon then icon = newIcon end
        end
        return icon, name, stack, price, functionalQuality, meetsRequirementsToEquip, displayQuality
    end

    GetLootItemInfo = function(lootIndex)
        local lootId, name, icon, count, quality, value, isQuest, stolen, lootType, isLockedSetPiece, canBeUsedToLearn =
            ZO_GetLootItemInfo(lootIndex)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetLootItemLink(lootId), icon)
            if newIcon then icon = newIcon end
        end
        return lootId, name, icon, count, quality, value, isQuest, stolen, lootType, isLockedSetPiece, canBeUsedToLearn
    end

    GetAttachedItemInfo = function(mailId, attachIndex)
        local icon, stack, creatorName, sellPrice, meetsUsageRequirement, equipType, itemStyleId, displayQuality =
            ZO_GetAttachedItemInfo(mailId, attachIndex)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetAttachedItemLink(mailId, attachIndex), icon)
            if newIcon then icon = newIcon end
        end
        return icon, stack, creatorName, sellPrice, meetsUsageRequirement, equipType, itemStyleId, displayQuality
    end

    GetTradeItemInfo = function(who, tradeIndex)
        local name, icon, stack, displayQuality, creatorName, sellPrice, meetsUsageRequirement, equipType, itemStyleId =
            ZO_GetTradeItemInfo(who, tradeIndex)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetTradeItemLink(who, tradeIndex), icon)
            if newIcon then icon = newIcon end
        end
        return name, icon, stack, displayQuality, creatorName, sellPrice, meetsUsageRequirement, equipType, itemStyleId
    end

    GetLastCraftingResultItemInfo = function(resultIndex)
        local name, icon, stack, sellPrice, meetsUsageRequirement, equipType, itemType, itemStyleId, displayQuality, soundCategory, itemInstanceId =
            ZO_GetLastCraftingResultItemInfo(resultIndex)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(GetLastCraftingResultItemLink(resultIndex), icon)
            if newIcon then icon = newIcon end
        end
        return name, icon, stack, sellPrice, meetsUsageRequirement, equipType, itemType, itemStyleId, displayQuality,
            soundCategory, itemInstanceId
    end

    GetAlchemyResultingItemInfo = function(solventBagId, solventSlotIndex, r1Bag, r1Slot, r2Bag, r2Slot, r3Bag, r3Slot)
        local name, icon, stack, sellPrice, meetsUsageRequirement, equipType, itemStyleId, displayQuality, prospectiveAlchemyResult =
            ZO_GetAlchemyResultingItemInfo(solventBagId, solventSlotIndex, r1Bag, r1Slot, r2Bag, r2Slot, r3Bag, r3Slot)
        if IsEnabled() and MatchPotionFamilyAndTier(icon) then
            local itemLink = GetAlchemyResultingItemLink(solventBagId, solventSlotIndex, r1Bag, r1Slot, r2Bag, r2Slot, r3Bag, r3Slot)
            local newIcon = AbilityIconsFramework.GetPowerPotionIcon(itemLink, icon)
            if newIcon then icon = newIcon end
        end
        return name, icon, stack, sellPrice, meetsUsageRequirement, equipType, itemStyleId, displayQuality,
            prospectiveAlchemyResult
    end

    InitializeTooltipHooks()
end
