# Jukahama Suite - Vendor

**See a merchant's whole stock at once, as a grid or a sortable list.**

Vendor replaces Blizzard's paged merchant window with one window that shows everything the merchant
sells. No more clicking through pages to find the one item you came for.

*Requires [Jukahama Suite - Core](https://www.curseforge.com/wow/addons/jukahama-suite-core).*

## Features

- **Grid view:** every item as a tile with its icon, name and price.
- **List view:** one row per item with **Item**, **Type** and **Cost** columns. Click a column
  header to sort by it; click again to reverse.
- **Switch views** with one button in the window's top bar. The window remembers your choice.
- **Search box** narrows the stock as you type.
- **Merchant and Buyback tabs**, just like Blizzard's window.
- **Repair and junk buttons** in the bottom bar: repair an item, repair everything, repair with
  guild funds, and sell all junk (with a confirmation).
- **Your money** is always shown in the bottom corner.
- **Resizable:** drag the corner grip to make the window as big as the merchant's stock needs.
- Limited stock, stack sizes and extended costs (tokens, reputation items) are shown on each item.
- Buying works exactly like Blizzard's: click to buy, or pick an item up and drop it in a bag.

## Works with

Any bag addon. The window docks where Blizzard's merchant window would appear and can be dragged
anywhere until it closes.

## Removing it

Remove the folder and Blizzard's merchant window comes back unchanged.

## Source code

This addon is open source on GitHub: [Jk-Hamly/Jukahama-Suite-Vendor](https://github.com/Jk-Hamly/Jukahama-Suite-Vendor), one of the Jukahama Suite's repositories (one per addon). Its code is under the MIT License, so you are free to use, change and share it; the game data and art it ships keep their own licences (see its LICENSE.txt).

## Credits

The suite's data and art come from these sources, with thanks. Their licences travel with the
data that uses them.

- **Blizzard Entertainment**: World of Warcraft: Forever's art, interface templates and client
  data, which every window and the map's images are made from. World of Warcraft is a trademark of
  Blizzard Entertainment, Inc.; this suite is not affiliated with or endorsed by Blizzard.
- **MapGen**: the world and dungeon map images and zone data, rendered from the game client's
  files.
- **AI-generated art**: the Alliance and Horde wax seals on the work order page, made for the
  suite (not covered by the code's MIT License).
- **[forever-db](https://github.com/foreverfraddons/forever-db)** (GPL-3.0): WoW Forever's
  townsfolk, vendors and their stock, mailboxes, dungeon entrances, and the boats and zeppelins
  with their routes.
- **Data from [ForeverDB.net](https://foreverdb.net)** (GPL-3.0): the Warband Journal's dungeon
  and raid bosses and what each drops, with drop chances from players' kills in WoW Forever
  (Classic's from cMaNGOS classic-db where Forever has none).
- **[cMaNGOS classic-db](https://github.com/cmangos/classic-db)** (GPL-3.0): what each NPC does,
  vendors' stock, dungeons' levels, where instance entrances lead and where bosses stand.
- **WoW Forever and WoW Classic client tables** (from [wago.tools](https://wago.tools);
  Blizzard Entertainment's game data): where each instance portal stands, so every door of an
  instance has its own entrance, every recipe a work order can ask for, with its materials, and
  the flight masters the map finds the player from inside instances.
- **[Dungeon Journal](https://www.curseforge.com/wow/addons/dungeonjournal)** by Exehn: the idea of
  finding the player inside instances from the game's navigation distances to flight masters.
  The map's way of doing it is written anew, with none of its code.

Through forever-db:

- [QuestieDB (WoW Forever)](https://github.com/Questie/QuestieDB) (GPL-3.0)
- [VMaNGOS world database](https://github.com/vmangos/core) (GPL-2.0-or-later)
- [pfQuest database](https://github.com/shagu/pfQuest) (MIT)
- [AllTheThings (WoW Forever database)](https://github.com/ATTWoWAddon/AllTheThings) (MIT)
- WoW Forever client tables ([wago.tools](https://wago.tools), via AllTheThings): Blizzard
  Entertainment's game data
- [LegacyForever](https://github.com/cjber/legacy-forever) (GPL-3.0-or-later)
- [Shortest Path Forever](https://github.com/cjber/shortest-path-forever) (GPL-3.0-or-later)
- [Drop Tables](https://github.com/valcheffnet/DropTables) (CC BY-SA 4.0), with Blackthornes
  Farmer (MIT), EG Link (CC BY 4.0) and Everloot (CC BY-SA 4.0) data
- WoW Forever client terrain ([wago.tools](https://wago.tools)), zone borders after OpenMap's
  method (MIT)
