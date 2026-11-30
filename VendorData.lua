local addonName, ns = ...
local Jukahama = Jukahama

local C_MerchantFrame = C_MerchantFrame
local C_Item = C_Item
local C_Heirloom = C_Heirloom
local C_CurrencyInfo = C_CurrencyInfo
local CanAffordMerchantItem = CanAffordMerchantItem
local GetMerchantNumItems = GetMerchantNumItems
local GetMerchantItemLink = GetMerchantItemLink
local GetMerchantItemID = GetMerchantItemID
local GetMerchantItemCostItem = GetMerchantItemCostItem
local GetNumBuybackItems = GetNumBuybackItems
local GetBuybackItemInfo = GetBuybackItemInfo
local GetBuybackItemLink = GetBuybackItemLink
local table_concat = table.concat
local AcquireEntry = Jukahama.Browser.AcquireEntry

local Data = {}
ns.Data = Data

-- Entry tables, reused across refreshes; Data.entries lists this refresh's.
local entryPool = {}
Data.entries = {}
-- Reused buffer for building one item's alternate cost text.
local costParts = {}

-- Returns the quality of an item link, or nil while the item is not cached yet.
local function GetQuality(link)
  if not link then
    return nil
  end
  return (select(3, C_Item.GetItemInfo(link)))
end

-- Returns an item's type for the list, such as "Cloth" or "Potion"; "" for non-items.
-- The instant lookup needs no item cache, so the column never waits for data.
local function GetTypeText(link)
  if not link then
    return ""
  end
  local _, itemType, itemSubType = C_Item.GetItemInfoInstant(link)
  if itemSubType and itemSubType ~= "" then
    return itemSubType
  end
  return itemType or ""
end

-- Builds "12 [icon] 3 [icon]" for an item bought with currencies or other items.
local function BuildCostText(index)
  local fontSize = Jukahama.Style.ItemGrid.COIN_SIZE
  for i = #costParts, 1, -1 do
    costParts[i] = nil
  end
  for i = 1, MAX_ITEM_COST do
    local texture, value = GetMerchantItemCostItem(index, i)
    if texture then
      costParts[#costParts + 1] = ("%d |T%s:%d|t"):format(value, texture, fontSize)
    end
  end
  return table_concat(costParts, " ")
end

-- Fills an entry from one of the merchant's items; false when the slot has no data yet.
local function FillMerchantEntry(entry, index)
  local info = C_MerchantFrame.GetItemInfo(index)
  if not info then
    return false
  end
  local name, texture, numAvailable = info.name, info.texture, info.numAvailable
  if info.currencyID then
    name, texture, numAvailable = CurrencyContainerUtil.GetCurrencyContainerInfo(info.currencyID,
      info.numAvailable, info.name, info.texture, nil)
  end
  local link = GetMerchantItemLink(index)
  local itemID = GetMerchantItemID(index)
  local isHeirloom = itemID and C_Heirloom.IsItemHeirloom(itemID)

  entry.isBuyback = false
  entry.index = index
  entry.name = name or ""
  entry.texture = texture
  entry.link = link
  entry.price = info.price
  entry.stackCount = info.stackCount
  entry.numAvailable = numAvailable
  entry.hasExtendedCost = info.hasExtendedCost
  entry.costText = info.hasExtendedCost and BuildCostText(index) or ""
  entry.isQuestStartItem = info.isQuestStartItem
  entry.isUsable = info.isPurchasable and (info.isUsable or isHeirloom)
  -- Entries are shared with the buyback list, which sets this.
  entry.isBound = nil
  entry.isKnownHeirloom = isHeirloom and C_Heirloom.PlayerHasHeirloom(itemID)
  entry.canAfford = CanAffordMerchantItem(index) ~= false
  entry.isRefundable = C_MerchantFrame.IsMerchantItemRefundable(index)
  entry.quality = GetQuality(link)
  entry.typeText = GetTypeText(link)
  return true
end

-- Fills an entry from one of the items the player sold here; false for an empty slot.
local function FillBuybackEntry(entry, index)
  local name, texture, price, quantity, numAvailable, isUsable, isBound = GetBuybackItemInfo(index)
  if not name then
    return false
  end
  local link = GetBuybackItemLink(index)
  entry.isBuyback = true
  entry.index = index
  entry.name = name
  entry.texture = texture
  entry.link = link
  entry.price = price
  entry.stackCount = quantity
  entry.numAvailable = numAvailable
  entry.hasExtendedCost = false
  entry.costText = ""
  entry.isQuestStartItem = false
  entry.isUsable = isUsable
  entry.isBound = isBound
  entry.isKnownHeirloom = false
  entry.canAfford = true
  entry.isRefundable = true
  entry.quality = GetQuality(link)
  entry.typeText = GetTypeText(link)
  return true
end

-- Rebuilds Data.entries for the merchant's wares or the buyback list, in the vendor's order;
-- the browser window searches and sorts them.
function Data:Collect(isBuyback)
  local entries = self.entries
  for i = #entries, 1, -1 do
    entries[i] = nil
  end
  local numItems = isBuyback and GetNumBuybackItems() or GetMerchantNumItems()
  local fill = isBuyback and FillBuybackEntry or FillMerchantEntry
  for index = 1, numItems do
    local entry = AcquireEntry(entryPool, #entries + 1)
    if fill(entry, index) then
      entries[#entries + 1] = entry
    end
  end
  return entries
end

-- Builds the footer's money and merchant currency text.
function Data:GetWalletText()
  local fontSize = Jukahama.Style.ItemGrid.COIN_SIZE
  for i = #costParts, 1, -1 do
    costParts[i] = nil
  end
  local currencies = C_MerchantFrame.GetMerchantCurrencies()
  for i = 1, #currencies do
    local info = C_CurrencyInfo.GetCurrencyInfo(currencies[i])
    if info and info.name and info.name ~= "" then
      costParts[#costParts + 1] = ("%d |T%s:%d|t"):format(info.quantity, info.iconFileID, fontSize)
    end
  end
  costParts[#costParts + 1] = Jukahama.Style:FormatMoney(GetMoney())
  return table_concat(costParts, "  ")
end

-- Formats an entry's price: coins, alternate costs, or both, all red when unaffordable.
function Data:GetPriceText(entry)
  local Style = Jukahama.Style
  local text = entry.costText
  if entry.price > 0 then
    local coins = Style:FormatMoney(entry.price)
    text = text == "" and coins or (coins .. " " .. text)
  end
  if not entry.canAfford and text ~= "" then
    text = Style:Colorize(text, Style.Colors.FAILURE_HEX)
  end
  return text
end
