local addonName, ns = ...
local Jukahama = Jukahama

local L = Jukahama.L
local Module = ns.module

-- Adds this module's page to the suite's control window: the shared browser window settings.
function Module:RegisterOptionsPage()
  Jukahama.Browser:RegisterOptionsPage(self, L["Vendor"],
    L["The merchant's whole stock in one window, as tiles or a sortable list."],
    Jukahama.Style.Options.NAV_ICONS.vendor)
end
