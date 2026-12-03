local addonName, ns = ...
local Jukahama = Jukahama

local L = Jukahama.L
local Module = ns.module

-- Adds the vendor's own settings under the shared ones: selling junk and repairing by themselves.
local function AddVendorOptions(layout)
  local Options = Jukahama.Options
  Options:AddHeading(layout, L["Selling"], "HEADER")
  Options:AddCheckbox(layout, L["Auto sell junk"], function()
    return Module.db.autoSellJunk
  end, function(checkbox)
    Module.db.autoSellJunk = checkbox:GetChecked()
  end, L["Sells every junk item in your bags as you open a merchant's window."])
  Options:AddCheckbox(layout, L["Auto repair"], function()
    return Module.db.autoRepair
  end, function(checkbox)
    Module.db.autoRepair = checkbox:GetChecked()
  end, L["Repairs all your items with your own gold as you open a merchant's window that "
    .. "repairs, when you have enough gold."])
end

-- Adds this module's page to the suite's control window: the shared browser window settings,
-- then the vendor's own.
function Module:RegisterOptionsPage()
  Jukahama.Browser:RegisterOptionsPage(self, L["Vendor"],
    L["The merchant's whole stock in one window, as tiles or a sortable list."],
    Jukahama.Style.Options.NAV_ICONS.vendor, AddVendorOptions)
end
