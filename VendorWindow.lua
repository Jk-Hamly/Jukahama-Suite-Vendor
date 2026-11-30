local addonName, ns = ...
local Jukahama = Jukahama

local L = Jukahama.L
local Module = ns.module

local TAB_MERCHANT = 1
local TAB_BUYBACK = 2

-- Events the open window follows; the browser registers them while it is shown.
local WINDOW_EVENTS = {
  "MERCHANT_UPDATE",
  "MERCHANT_FILTER_ITEM_UPDATE",
  "BAG_UPDATE_DELAYED",
  "PLAYER_MONEY",
  "CURRENCY_DISPLAY_UPDATE",
  "UPDATE_INVENTORY_DURABILITY",
  "GET_ITEM_INFO_RECEIVED",
  "GUILDBANK_UPDATE_MONEY",
  "CURSOR_CHANGED",
}

local selectedTab = TAB_MERCHANT

-- True when the realm's rules hide the merchant's loot filter.
local function IsFilterDisabled()
  -- UNVERIFIED: Enum.GameRule.MerchantFilterDisabled is used by Blizzard's merchant frame but is
  -- missing from Forever's exported enums; check it with /dump Enum.GameRule.
  local rule = Enum.GameRule and Enum.GameRule.MerchantFilterDisabled
  return rule ~= nil and C_GameRules.IsGameRuleActive(rule)
end

-- Returns the merchant's wares or the buyback list; the browser searches and sorts them.
local function CollectEntries()
  return ns.Data:Collect(selectedTab == TAB_BUYBACK)
end

-- Updates the bottom bar's buttons for the tab after every refresh.
local function OnRefresh()
  ns.Footer:Update(selectedTab == TAB_MERCHANT)
end

-- Shows the merchant's name and face, or the buyback title and icon.
local function UpdateTitle()
  local Style = Jukahama.Style
  local window = Module.browser.window
  if selectedTab == TAB_BUYBACK then
    Style:SetWindowTitle(window, L["Buyback"])
    window:SetPortraitToAsset(Style.Textures.BUYBACK_ICON)
  else
    Style:SetWindowTitle(window, UnitName("npc") or L["Merchant"])
    window:SetPortraitToUnit("npc")
  end
end

-- Shows the merchant's wares or the buyback list; only the wares have a loot filter.
local function OnTabSelected(_, tabIndex)
  selectedTab = tabIndex
  UpdateTitle()
  Module.browser:SetFilterShown(selectedTab == TAB_MERCHANT and not IsFilterDisabled())
  Module.browser:RefreshFromTop()
end

-- True when the merchant's loot filter is set to this value.
local function IsFilterSelected(filter)
  return GetMerchantFilter() == filter
end

-- Applies one of the merchant's loot filters.
local function SelectFilter(filter)
  SetMerchantFilter(filter)
  Module.browser:RefreshFromTop()
end

-- Builds the loot filter menu: each specialization, the whole class, bind on equip, all.
local function GenerateFilterMenu(_, root)
  local sex = UnitSex("player")
  for index = 1, GetNumSpecializations() do
    local name = select(2, C_SpecializationInfo.GetSpecializationInfo(index, false, false, nil,
      sex))
    root:CreateRadio(name, IsFilterSelected, SelectFilter, LE_LOOT_FILTER_SPEC1 + index - 1)
  end
  root:CreateRadio(L["All specializations"], IsFilterSelected, SelectFilter, LE_LOOT_FILTER_CLASS)
  root:CreateDivider()
  root:CreateRadio(L["Bind on equip"], IsFilterSelected, SelectFilter, LE_LOOT_FILTER_BOE)
  root:CreateRadio(L["All"], IsFilterSelected, SelectFilter, LE_LOOT_FILTER_ALL)
end

-- Follows the repair cursor in place; every other event refreshes the window.
local function OnWindowEvent(browser, event)
  if event == "CURSOR_CHANGED" then
    ns.Footer:UpdateRepairHighlight()
  else
    browser:QueueRefresh()
  end
end

-- Leaves repair mode and ends the merchant session when the window closes.
local function OnWindowClose()
  if InRepairMode() then
    HideRepairCursor()
  end
  ns.Items.ClearPickedUpItem()
  if Module:IsMerchantOpen() then
    CloseMerchant()
  end
end

-- Puts the repair and sell junk buttons in the window's bottom bar.
local function CreateButtons(bar)
  ns.Footer:Create(bar)
end

-- Returns the bottom bar's money: the player's gold and the merchant's currencies.
local function GetMoneyText()
  return ns.Data:GetWalletText()
end

-- Builds the vendor window on the core browser, with its tabs and drop-to-sell.
local function CreateWindow()
  local Style = Jukahama.Style
  Module.browser = Jukahama.Browser:Create({
    name = "Jukahama_VendorWindow",
    title = L["Merchant"],
    portrait = Style.Textures.MERCHANT_ICON,
    soundKind = "CHARACTER",
    module = Module,
    db = Module.db,
    panel = MerchantFrame,
    columns = Module.COLUMNS,
    initCell = ns.Items.InitializeGridCell,
    initRow = ns.Items.InitializeListRow,
    collect = CollectEntries,
    events = WINDOW_EVENTS,
    onEvent = OnWindowEvent,
    onClose = OnWindowClose,
    createButtons = CreateButtons,
    getMoneyText = GetMoneyText,
    filterMenu = GenerateFilterMenu,
    onRefresh = OnRefresh,
  })
  local window = Module.browser.window
  Style:CreateTabs(window, { L["Merchant"], L["Buyback"] }, OnTabSelected)
  window:SetScript("OnReceiveDrag", ns.Items.SellCursorItem)
  window:SetScript("OnMouseUp", ns.Items.SellCursorItem)
end

-- Opens the vendor window on the merchant tab for the vendor just spoken to.
function Module:OpenWindow()
  local start = debugprofilestop()
  local isFirst = not self.browser
  if isFirst then
    CreateWindow()
  end
  selectedTab = TAB_MERCHANT
  Jukahama.Style:SelectTab(self.browser.window, TAB_MERCHANT)
  UpdateTitle()
  self.browser:SetFilterShown(not IsFilterDisabled())
  self.browser:Open()
  -- /juka debug shows what each opening took, the list included.
  Jukahama:Debug(("Vendor: opened in %.1f ms%s"):format(debugprofilestop() - start,
    isFirst and " (built the window)" or ""))
end
