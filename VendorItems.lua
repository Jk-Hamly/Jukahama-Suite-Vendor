local addonName, ns = ...
local Jukahama = Jukahama

local L = Jukahama.L

local GameTooltip = GameTooltip
local IsModifiedClick = IsModifiedClick
local unpack = unpack

local Items = {}
ns.Items = Items

-- True when buying the item behind a tile goes through one of Blizzard's confirmation dialogs.
local function NeedsConfirmation(button)
  return button.extendedCost or button.showNonrefundablePrompt
    or (button.price ~= nil and button.price >= MERCHANT_HIGH_PRICE_COST)
end

-- Returns how many items one purchase can hold: the vendor's stack limit, in whole bundles.
local function GetPurchaseSize(index, stackCount)
  local maxStack = GetMerchantItemMaxStack(index)
  return math.max(stackCount, maxStack - maxStack % stackCount)
end

-- Buys quantity items one purchase at a time, since the game caps a purchase at one stack.
local function BuyInStacks(index, quantity, stackCount)
  local size = GetPurchaseSize(index, stackCount)
  while quantity > 0 do
    local amount = math.min(size, quantity)
    BuyMerchantItem(index, amount)
    quantity = quantity - amount
  end
end

-- Buys a merchant item (quantity nil buys one bundle), confirming exactly where Blizzard would.
-- Blizzard's confirmation functions read the price, link and cost fields set in AssignEntry.
local function BuyItem(button, quantity)
  if button.extendedCost or button.showNonrefundablePrompt then
    MerchantFrame_ConfirmExtendedItemCost(button, quantity)
  elseif button.price and button.price >= MERCHANT_HIGH_PRICE_COST then
    MerchantFrame_ConfirmHighCostItem(button, quantity)
  elseif quantity then
    BuyInStacks(button:GetID(), quantity, math.max(button.entry.stackCount, 1))
  else
    BuyMerchantItem(button:GetID())
  end
end

-- Called by Blizzard's stack split frame with the amount the player picked.
local function SplitStack(button, split)
  if split > 0 then
    BuyItem(button, split)
  end
end

-- Counts the free slots in the player's general-purpose bags; profession bags are skipped.
local function GetFreeBagSlots()
  local free = 0
  for bag = BACKPACK_CONTAINER, NUM_BAG_SLOTS do
    local slots, bagFamily = C_Container.GetContainerNumFreeSlots(bag)
    if bagFamily == 0 then
      free = free + slots
    end
  end
  return free
end

-- Opens Blizzard's quantity box for any item, capped at what the player can afford, what the
-- vendor has left and what fits in the bags. Items behind a confirmation dialog stay at one
-- purchase, because the dialog buys once.
local function OpenStackSplit(button)
  local entry = button.entry
  local index = entry.index
  local stackCount = math.max(entry.stackCount, 1)
  local limit = GetPurchaseSize(index, stackCount)
  if not NeedsConfirmation(button) then
    -- At least one purchase: with full bags it can still top up a partial stack.
    limit = limit * math.max(GetFreeBagSlots(), 1)
  end
  if entry.numAvailable >= 0 then
    limit = math.min(limit, entry.numAvailable * stackCount)
  end
  if entry.price > 0 then
    limit = math.min(limit, math.floor(GetMoney() / (entry.price / stackCount)))
  end
  if entry.hasExtendedCost then
    for i = 1, MAX_ITEM_COST do
      local _, value, costLink, currencyName = GetMerchantItemCostItem(index, i)
      -- Currencies are already covered by CanAffordMerchantItem; count the cost items held.
      if costLink and not currencyName then
        local owned = C_Item.GetItemCount(costLink, false, false, true)
        limit = math.min(limit, math.floor(owned / (value / stackCount)))
      end
    end
  end
  if limit < stackCount then
    return
  end
  -- Entry tables are reused, so the item this split buys is remembered by number.
  button.splitIndex = index
  StackSplitFrame:OpenStackSplitFrame(limit, button, "BOTTOMLEFT", "TOPLEFT", stackCount)
end

-- The item Blizzard's bag code asks about when a picked-up purchase is dropped in a bag. A fixed
-- table, not the tile: tiles are reused for other items whenever the list refreshes.
local pickedUpItem = {}

-- Blizzard's confirmation functions read the item's number through GetID, as on a tile.
function pickedUpItem:GetID()
  return self.index
end

-- Forgets the purchase Blizzard's bag code would confirm on the next drop.
function Items.ClearPickedUpItem()
  -- Exception (approved, CLAUDE.md section 8): the hand-off fields Blizzard's own tiles set.
  MerchantFrame.extendedCost = nil
  MerchantFrame.highPrice = nil
end

-- Picks a merchant item up onto the cursor; dropping it in a bag buys it, and Blizzard's bag
-- code asks first for the same items its own merchant window would.
local function PickUpItem(button)
  local index = button:GetID()
  PickupMerchantItem(index)
  if not NeedsConfirmation(button) then
    return
  end
  pickedUpItem.index = index
  pickedUpItem.name = button.name
  pickedUpItem.link = button.link
  pickedUpItem.texture = button.texture
  pickedUpItem.count = button.count
  pickedUpItem.price = button.price
  pickedUpItem.extendedCost = button.extendedCost
  pickedUpItem.showNonrefundablePrompt = button.showNonrefundablePrompt
  if button.extendedCost or button.showNonrefundablePrompt then
    MerchantFrame.extendedCost = pickedUpItem
  else
    MerchantFrame.highPrice = pickedUpItem
  end
end

-- Sells the item on the cursor to the vendor, as dropping it on Blizzard's merchant does.
function Items.SellCursorItem()
  if GetCursorInfo() ~= "item" then
    return
  end
  -- Selling a refundable item may first need Blizzard's confirmation, which this shows.
  local refundItem = MerchantFrame.refundItem
  if refundItem and ContainerFrame_GetExtendedPriceString(refundItem,
      MerchantFrame.refundItemEquipped) then
    return
  end
  PickupMerchantItem(0)
end

-- Routes a click on a tile, as Blizzard's tiles do: chat links and dress-up, the quantity box,
-- buying back, selling the item on the cursor, picking up (left) or buying (right).
local function OnItemClick(button, mouseButton)
  local entry = button.entry
  if IsModifiedClick() then
    if HandleModifiedItemClick(entry.link) then
      return
    end
    if not entry.isBuyback and IsModifiedClick("SPLITSTACK") then
      OpenStackSplit(button)
    end
    return
  end
  if entry.isBuyback then
    BuybackItem(entry.index)
    return
  end
  Items.ClearPickedUpItem()
  if GetCursorInfo() == "item" then
    Items.SellCursorItem()
  elseif mouseButton == "LeftButton" then
    PickUpItem(button)
  else
    BuyItem(button)
  end
end

-- Dragging a tile picks the item up, like a left click.
local function OnItemDragStart(button)
  OnItemClick(button, "LeftButton")
end

-- Shows the item tooltip with comparisons, and the buy or buyback cursor.
local function OnItemEnter(button)
  local entry = button.entry
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  if entry.isBuyback then
    GameTooltip:SetBuybackItem(entry.index)
  else
    GameTooltip:SetMerchantItem(entry.index)
    GameTooltip_ShowCompareItem(GameTooltip)
  end
  if IsModifiedClick("DRESSUP") then
    ShowInspectCursor()
  elseif entry.isBuyback then
    ShowBuybackSellCursor(entry.index)
  elseif entry.canAfford then
    SetCursor("BUY_CURSOR")
  else
    SetCursor("BUY_ERROR_CURSOR")
  end
end

-- Hides the tooltip and puts the normal cursor back.
local function OnItemLeave()
  GameTooltip:Hide()
  ResetCursor()
end

-- A hidden tile cannot own the stack split frame.
local function OnItemHide(button)
  if button.hasStackSplit == 1 then
    StackSplitFrame:Hide()
  end
end

-- Gives a pooled tile or row its scripts, once.
local function SetUpButton(button)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetScript("OnClick", OnItemClick)
  button:SetScript("OnDragStart", OnItemDragStart)
  button:SetScript("OnEnter", OnItemEnter)
  button:SetScript("OnLeave", OnItemLeave)
  button:SetScript("OnHide", OnItemHide)
  Jukahama.Style:SetUpRowHighlight(button)
  -- GameTooltip calls this to refresh the tooltip while the mouse stays over the tile.
  button.UpdateTooltip = OnItemEnter
  button.SplitStack = SplitStack
end

-- Points a pooled tile at an entry and copies the fields Blizzard's purchase dialogs read.
local function AssignEntry(button, entry)
  -- Pooled frames move between items; never leave a stack split pointed at the wrong one.
  if button.hasStackSplit == 1 and (entry.isBuyback or entry.index ~= button.splitIndex) then
    StackSplitFrame:Hide()
  end
  button.entry = entry
  button:SetID(entry.index)
  button.name = entry.name
  button.link = entry.link
  button.texture = entry.texture
  button.count = entry.stackCount
  -- Blizzard leaves the price off items that cost only currencies or other items.
  if entry.hasExtendedCost and entry.price <= 0 then
    button.price = nil
  else
    button.price = entry.price
  end
  button.extendedCost = entry.hasExtendedCost or nil
  button.showNonrefundablePrompt = not entry.isBuyback and not entry.isRefundable
end

-- Returns the icon tint for an entry: grey when sold out, red when unusable.
local function GetTint(entry)
  local metrics = Jukahama.Style.ItemGrid
  if entry.numAvailable == 0 or entry.isKnownHeirloom then
    return metrics.SOLD_OUT_TINT
  elseif not entry.isUsable then
    return metrics.UNUSABLE_TINT
  end
  return metrics.NORMAL_TINT
end

-- Colours an item name by the item's quality, or the normal colour while it is uncached.
local function SetNameColor(text, quality)
  if quality then
    -- Its fourth return is a hex string, which SetTextColor would take as alpha.
    local r, g, b = C_Item.GetItemQualityColor(quality)
    text:SetTextColor(r, g, b)
  else
    text:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
  end
end

-- Creates the icon, name and price of a grid tile, plus the quest-start marker.
local function BuildGridCell(cell)
  SetUpButton(cell)
  Jukahama.Browser:CreateTileParts(cell)
  local questIcon = cell.itemButton:CreateTexture(nil, "OVERLAY")
  questIcon:SetAllPoints()
  questIcon:SetTexture(TEXTURE_ITEM_QUEST_BANG)
  cell.questIcon = questIcon
end

-- Fills a pooled grid tile: Blizzard's item icon with count, stock and quality border.
function Items.InitializeGridCell(cell, entry)
  if not cell.itemButton then
    BuildGridCell(cell)
  end
  AssignEntry(cell, entry)

  local itemButton = cell.itemButton
  SetItemButtonTexture(itemButton, entry.texture)
  SetItemButtonCount(itemButton, entry.stackCount)
  -- Not SetItemButtonStock: it finds the stock text by global name, and pooled tiles have none.
  local stock = itemButton.Stock
  stock:SetShown(entry.numAvailable > 0)
  stock:SetFormattedText(L["(%d)"], entry.numAvailable)
  SetItemButtonQuality(itemButton, entry.quality, entry.link, false, entry.isBound)
  SetItemButtonDesaturated(itemButton, entry.isKnownHeirloom)
  SetItemButtonTextureVertexColor(itemButton, unpack(GetTint(entry)))
  cell.questIcon:SetShown(entry.isQuestStartItem)

  cell.nameText:SetText(entry.name)
  SetNameColor(cell.nameText, entry.quality)
  cell.detailText:SetText(ns.Data:GetPriceText(entry))
end

-- Returns a list row's label: the name, the stack size and any limited stock.
function Items.GetListLabel(entry)
  local text = entry.name
  if entry.stackCount > 1 then
    text = L["%s x%d"]:format(text, entry.stackCount)
  end
  if not entry.isBuyback and entry.numAvailable >= 0 then
    text = L["%s (%d left)"]:format(text, entry.numAvailable)
  end
  return text
end

-- Fills a pooled list row's item column; the browser fills the type and cost columns.
function Items.InitializeListRow(row, entry)
  if not row.icon then
    SetUpButton(row)
    Jukahama.Browser:CreateRowLabel(row)
  end
  AssignEntry(row, entry)

  row.icon:SetTexture(entry.texture)
  row.icon:SetDesaturated(entry.isKnownHeirloom)
  row.icon:SetVertexColor(unpack(GetTint(entry)))
  row.nameText:SetText(Items.GetListLabel(entry))
  SetNameColor(row.nameText, entry.quality)
end
