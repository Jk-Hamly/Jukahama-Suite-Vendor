local addonName, ns = ...
local Jukahama = Jukahama

local L = Jukahama.L

-- Every setting is a browser window setting; see Browser:CreateDefaults in the core.
local Module = Jukahama:RegisterModule("Vendor", {
  defaults = Jukahama.Browser:CreateDefaults(),
})
ns.module = Module

-- Returns the item column's text: the name with its stack size and stock.
local function GetItemText(entry)
  return ns.Items.GetListLabel(entry)
end

-- Returns the type column's text.
local function GetTypeText(entry)
  return entry.typeText
end

-- Returns the cost column's text.
local function GetCostText(entry)
  return ns.Data:GetPriceText(entry)
end

-- Returns what sorting by name, type or cost compares.
local function GetName(entry)
  return entry.name
end
local function GetTypeOrder(entry)
  return entry.typeText
end
local function GetPrice(entry)
  return entry.price
end

-- The list view's columns, shared by the window, its rows and the options page. Each is as wide
-- as its widest text, and sorts by its sortValue.
Module.COLUMNS = {
  { label = L["Item"], sortKey = "NAME", text = GetItemText, sortValue = GetName },
  { label = L["Type"], sortKey = "TYPE", text = GetTypeText, sortValue = GetTypeOrder },
  { label = L["Cost"], sortKey = "PRICE", text = GetCostText, sortValue = GetPrice },
}

local isMerchantOpen = false

-- Blizzard opened its merchant frame for a vendor: open ours instead. The core keeps Blizzard's
-- frame shown but off screen: its OnHide ends the session, and bag clicks only sell while shown.
local function OnBlizzardMerchantShown()
  isMerchantOpen = true
  Module:OpenWindow()
end

-- The merchant session ended (walked away, Escape, or our window closed it).
local function OnBlizzardMerchantHidden()
  isMerchantOpen = false
  if Module.browser then
    Module.browser:Close()
  end
end

-- True while the game has a merchant session open.
function Module:IsMerchantOpen()
  return isMerchantOpen
end

-- Registers this module's options page.
function Module:OnInitialize()
  Jukahama.Browser:PrepareSettings(self.db)
  -- Older versions named the default order "VENDOR"; a profile saved then may still have it.
  if self.db.sortKey == "VENDOR" then
    self.db.sortKey = Jukahama.Browser.DEFAULT_SORT
  end
  self:RegisterOptionsPage()
end

-- Re-applies the settings after the profile changed.
function Module:OnProfileChanged()
  if self.db.sortKey == "VENDOR" then
    self.db.sortKey = Jukahama.Browser.DEFAULT_SORT
  end
  Jukahama.Browser:OnProfileChanged(self)
end

-- Takes over every opening of Blizzard's merchant frame.
function Module:OnEnable()
  Jukahama.Movers:StandInFor(MerchantFrame)
  MerchantFrame:HookScript("OnShow", OnBlizzardMerchantShown)
  -- OnShow does not fire when Blizzard's frame is still shown from the last vendor.
  self:RegisterEvent("MERCHANT_SHOW", OnBlizzardMerchantShown)
  self:RegisterEvent("MERCHANT_CLOSED", OnBlizzardMerchantHidden)
  MerchantFrame:HookScript("OnHide", OnBlizzardMerchantHidden)
end
