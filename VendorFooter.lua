local addonName, ns = ...
local Jukahama = Jukahama

local L = Jukahama.L

local GameTooltip = GameTooltip

-- The vendor's buttons in the window's narrow bottom bar: repair and sell junk.
local Footer = {}
ns.Footer = Footer

local footer

-- Locks the repair button's highlight while the repair cursor is active.
function Footer:UpdateRepairHighlight()
  if InRepairMode() then
    footer.repairItem:LockHighlight()
  else
    footer.repairItem:UnlockHighlight()
  end
end

-- Shows a one-line tooltip for a footer button.
local function ShowSimpleTooltip(button, text)
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:SetText(text)
  GameTooltip:Show()
end

-- Shows a repair tooltip with the cost, warning when the player cannot pay it.
local function ShowRepairTooltip(button, text, isGuild)
  local cost, canRepair = GetRepairAllCost()
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:SetText(text)
  if canRepair and cost > 0 then
    GameTooltip_AddMoneyLine(GameTooltip, cost)
    if not isGuild and cost > GetMoney() then
      GameTooltip:AddLine(L["You do not have enough money to repair everything."],
        RED_FONT_COLOR:GetRGB())
    end
  end
  GameTooltip:Show()
end

-- Explains the single-item repair button.
local function OnRepairItemEnter(button)
  ShowSimpleTooltip(button, L["Repair an item"])
end

-- Shows the cost of repairing everything.
local function OnRepairAllEnter(button)
  ShowRepairTooltip(button, L["Repair all items"], false)
end

-- Shows the cost of repairing everything from the guild bank.
local function OnGuildRepairEnter(button)
  ShowRepairTooltip(button, L["Repair all items using guild funds"], true)
end

-- Explains the sell junk button.
local function OnSellJunkEnter(button)
  ShowSimpleTooltip(button, L["Sell all junk items"])
end

-- Turns the single-item repair cursor on or off.
local function OnRepairItemClick()
  if InRepairMode() then
    HideRepairCursor()
  else
    ShowRepairCursor()
  end
  Footer:UpdateRepairHighlight()
end

-- Repairs everything from the player's own money.
local function OnRepairAllClick()
  RepairAllItems()
  C_Sound.PlaySound(SOUNDKIT.ITEM_REPAIR)
  GameTooltip:Hide()
end

-- Repairs everything from the guild bank.
local function OnGuildRepairClick()
  if CanGuildBankRepair() then
    RepairAllItems(true)
    C_Sound.PlaySound(SOUNDKIT.ITEM_REPAIR)
  end
  GameTooltip:Hide()
end

-- Sells every junk item once the player confirms.
local function SellAllJunk()
  C_MerchantFrame.SellAllJunkItems()
end

-- Asks before selling all junk, with Blizzard's generic confirmation dialog.
local function OnSellJunkClick(button)
  GameTooltip:Hide()
  StaticPopup_ShowCustomGenericConfirmation(button.popupData)
end

-- Creates one slot button in the window's bottom bar with its click and tooltip handlers.
local function CreateFooterButton(atlas, onClick, onEnter)
  local Style = Jukahama.Style
  local button = Style:CreateSlotButton(footer, atlas, Style.SlotButton.BAR_SIZE)
  button:SetScript("OnClick", onClick)
  button:SetScript("OnEnter", onEnter)
  button:SetScript("OnLeave", GameTooltip_Hide)
  return button
end

-- Puts the repair and sell junk buttons in the browser window's narrow bottom bar; the bar's
-- right holds the player's money (VendorData:GetWalletText).
function Footer:Create(bar)
  local atlases = Jukahama.Style.Atlases
  footer = bar
  footer.repairItem = CreateFooterButton(atlases.REPAIR, OnRepairItemClick, OnRepairItemEnter)
  footer.repairAll = CreateFooterButton(atlases.REPAIR_ALL, OnRepairAllClick, OnRepairAllEnter)
  footer.guildRepair = CreateFooterButton(atlases.REPAIR_ALL_GUILD, OnGuildRepairClick,
    OnGuildRepairEnter)
  footer.sellJunk = CreateFooterButton(atlases.SELL_JUNK, OnSellJunkClick, OnSellJunkEnter)
  footer.sellJunk.popupData = { text = L["Sell all junk items?"], callback = SellAllJunk }
  footer.buttons = { footer.repairItem, footer.repairAll, footer.guildRepair, footer.sellJunk }
end

-- Shows the buttons that apply to the current tab, packed from the left.
function Footer:Update(isMerchantTab)
  local Style = Jukahama.Style
  local canRepair = isMerchantTab and CanMerchantRepair()
  local _, hasRepairs = GetRepairAllCost()
  footer.repairItem:SetShown(canRepair)
  footer.repairAll:SetShown(canRepair)
  footer.guildRepair:SetShown(canRepair and CanGuildBankRepair())
  Style:SetSlotButtonEnabled(footer.repairAll, hasRepairs)
  Style:SetSlotButtonEnabled(footer.guildRepair, hasRepairs)

  footer.sellJunk:SetShown(isMerchantTab and C_MerchantFrame.IsSellAllJunkEnabled())
  Style:SetSlotButtonEnabled(footer.sellJunk, C_MerchantFrame.GetNumJunkItems() > 0)

  local previous
  for i = 1, #footer.buttons do
    local button = footer.buttons[i]
    if button:IsShown() then
      button:ClearAllPoints()
      if previous then
        button:SetPoint("LEFT", previous, "RIGHT", Style.Layout.SPACING, 0)
      else
        button:SetPoint("LEFT")
      end
      previous = button
    end
  end
  self:UpdateRepairHighlight()
end
