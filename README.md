> **Fork notice:** This repository is a modified fork of [eysie101/PlootS](https://github.com/eysie101/PlootS), based on version 2.0.1. All changes below are additions to the original addon and are loaded from the same `PlootS` folder.

## Fork modifications

### New files and load order

- `Locales.lua` - localization helper and Simplified Chinese (zhCN) translations. `PLS.L()` returns UI text in the client language; `PLS.ML()` returns text sent to other players in the configured message language (default English).
- `Inspect.lua` - group gear inspection: reads item levels of nearby group members via `NotifyInspect` / `INSPECT_TALENT_READY`, with a polling fallback for private-server cores that do not fire the event, a 10-yard / `CanInspect` check, a 1.2 s per-player throttle, a 300 s cache, and hidden-tooltip item info retry.
- `Assistant.lua` - item-level loot assistant that suggests "ask" and "offer" messages on loot cards.
- `Options.lua` - native-style settings window, draggable minimap button, and the group gear summary panel.
- `PlootS.toc` - loads the new files in this order: `Locales.lua`, `Core.lua`, `Loot.lua`, `Inspect.lua`, `Assistant.lua`, `UI.lua`, `Test.lua`, `Options.lua`.

### Localization

- Full Simplified Chinese (zhCN) UI translation table, including the new 2.0.1 Loot Council / Log / Show Loot / view mode strings; untranslated keys fall back to readable English instead of showing a missing-string error.
- Slash-command feedback, status lines, help text, tooltips, log counters and notice messages are localized.
- Outgoing assistant whispers and the group gear report header follow a separate "Message language" setting: `enUS` (default) or `zhCN`.

### Settings window (`/pls config`, `/pls options`, `/pls settings`, or right-click the minimap button)

- Loot: minimum quality slider (0-5), auto-announce toggle, "Loot log keeps" (boss kills only / every drop), board scale slider.
- Assistant: enable loot assistant, inspect the group, ask for upgrades, offer my loot, message language (enUS / zhCN), offer channel (whisper / group), item level difference needed slider.
- Display: show minimap button toggle, left-click action cycle: History / Loot board / Group gear.
- Gear scan status with the number of group members already scanned.

### Minimap button

- Native-style circular minimap button (`INV_Misc_Gift_01`), draggable around the minimap with saved position.
- Right-click opens the settings window; left-click opens the action selected in settings: loot log/history, loot board, or the group gear panel.
- Tooltip lists the current left-click action, right-click action and drag hint.

### Group gear panel

- MRT-style horizontal layout: one row per player showing name, average item level and all 17 equipment slots with per-slot item level; empty slots are shown as dark cells; hovering an icon shows the item tooltip.
- Capped to 10 visible rows; mouse wheel and a custom scrollbar scroll the list; a footer shows the member count.
- Opening the panel triggers a throttled (30 s) gear scan; rows update automatically as inspect data arrives.
- Transmog-safe scanning: the addon waits for the server's inspect reply (`INSPECT_TALENT_READY`, or `INSPECT_READY` when available) before reading links, so the visible transmogged gear returned on transmog servers is ignored; delayed item-info retries reuse the real links captured at reply time.
- Native-style flat buttons (settings/gear panel), 6 px gold scrollbar thumb, and right-anchored white tooltips matching the rest of the addon.
- Draggable window; closes with ESC or the X button.

### Send item levels button

- On the group gear panel, "Send item levels" posts a localized title (`Group member item levels`) followed by one line per member (`Name: 245.0`) to party chat (`PARTY`) or raid chat (`RAID`) automatically.
- In a raid, members are sorted by subgroup (1-8) and then by name for readability.
- Messages are sent one at a time with a 0.55 s delay via the addon's frame timer to avoid the client "You're speaking too fast" rate limit.
- Repeated clicks while sending are ignored; outside a group or with no scanned data, only a local message is shown and nothing is sent to chat.

### Loot assistant

- Item level comparison, with item quality as the tie-breaker (same item level: epic beats rare beats uncommon, etc.). Rings, trinkets and two-slot weapon setups check both competing slots and use the lower one; empty ring/trinket slots count as 0 so a dropped item for an empty slot is always an upgrade. When a loot card drops, the addon answers two questions:
  - **Ask** - the item is no use to the player who looted it, but it beats what I wear: offers a one-click whisper to ask the looter for it.
  - **Offer** - the item is no use to me, but it helps someone else in the group: offers a one-click whisper to the best candidate (or a picker to choose another candidate).
- When the upgrade is based on equal item level and higher quality, the button tooltip, candidate picker and whisper text say so explicitly (e.g. "same item level 245, Epic quality"), so it is clear why the item counts as an upgrade.
- Class usability check: an item is only suggested as "Ask" when the player's class can actually equip it, and "Offer" candidates are limited to group members whose class can equip it. Armor is checked by the class's highest proficiency: lower armor tiers are always allowed (plate classes — Warrior, Paladin, Death Knight — can use cloth, leather, mail and plate; mail classes — Hunter, Shaman — can use cloth, leather and mail; cloth classes only cloth); only armor above the class maximum is rejected. Training unlock levels (mail/plate at 40 where applicable), shields, weapon proficiencies (one-hand, two-hand, ranged, wands, etc.) and the item's required level are also checked; tables adapted from DragonUI's usability module. A unit level of 0 or less is treated as unknown instead of level 0. If the looter cannot equip the item at all, they are treated as not needing it, so the ask is not blocked by their gear.
- Ask messages are always sent as whispers (the channel setting only applies to offers), and only one channel is used per message to avoid duplicate broadcasts.
- Assistant buttons are independent from the roll vote / LC buttons and remain visible for other players' loot; the advice picker closes cleanly together with the LC list.

### Boss detection and loot board

- Built-in boss database (`PLS.ENCOUNTERS`) expanded to cover 347 creature IDs (classic/BC/WotLK dungeons and raids, including ascended dungeon variants), so DBM is not required; when DBM is present it is used opportunistically for faster naming.
- Boss kills are detected from the combat log (`UNIT_DIED` / `UNIT_DESTROYED`) by creature ID.
- The loot board auto-opens for any recognized loot (unless filtered by class rules), not only in the kill window / test / shared records; boss detection only names the log group and no longer gates the board.

### Upstream 2.0.1 features kept

- Rebased on PlootS 2.0.1, so upstream 2.0.x features are preserved: Show Loot / Roll Loot modes, Loot Council (LC) with timer pause and player picker, per-player view switch (show rolls / only show winner / only show trades), the auto-open toggle in the main window footer, and the loot log window with date/boss grouping, trash toggle and `Leggy` counter.
- The 1.4.0+ auto-open toggle works together with this fork's ungated loot-board popup: every recognized loot calls `OpenByItself()`, so the board opens unless the toggle is turned off.
- New 2.0.1 UI strings (LC tooltips, log button/titles, Show Loot, view modes, log share tooltips) are localized to zhCN.

### Other changes and fixes

- `PLS:Now()` prefers a real Unix timestamp and ignores `GetServerTime()` values that look like server uptime; prevents log entries dated 1970.
- Auto-announce wording uses "looted" instead of "dropped".
- Legacy `askChannel = "whispergroup"` configs fall back to whisper to avoid duplicate messages.
- `/pls help` updated with the `config` command.

---

# PlootS 2

WoW 3.3.5a addon for Whitemane Rebuffed (or any WotLK server with personal loot). Want **P**ersonal **loot** **S**hare with the group? But keeping track is tedious? PlootS/pls makes it easier.

- Announces in chat who dropped what.
- Two modes: Show Loot, and Roll Loot with rolls of 1-100.
- Keeps a loot log.

`/pls` opens the panel, `/pls log` the loot log.

## Chat announce

One line per drop in raid or party chat.

![Chat announce](images/announce.png)

## Show Loot

The raid leader sets the mode, **Roll Loot** or **Show Loot**, while the raid leader runs PlootS. Then only the raid leader can change the settings. Without PlootS on the raid leader's client, every player can still announce the drops.

<table><tr>
<td valign="top"><img alt="Show Loot, raid leader" src="images/show-loot-leader.png" width="390"><br>Raid leader</td>
<td valign="top"><img alt="Show Loot, member" src="images/show-loot-member.png" width="390"><br>Member</td>
</tr></table>

## Roll Loot

Every player picks **BIS**, **Upgrade**, **OS** or **Pass** per item and gets a roll of 1 to 100.

- **BIS** beats **Upgrade**, and **Upgrade** beats **OS**.
- Within one answer the higher roll wins.
- Tied players roll again, and the new roll stands beside the first: `11 | 24`.
- For the first 3 seconds of an item the four buttons do nothing.
- The timer of the item starts after those 3 seconds.
- The bar under each item shows the time left.
- After the timer each item names its winner, or "nobody needs it" when every player passed.

<table><tr>
<td valign="top"><img alt="Roll Loot, raid leader" src="images/roll-loot-leader.png" width="390"><br>Raid leader, roll open. The buttons switch the mode and the chat announce, and open the log.</td>
<td valign="top"><img alt="Roll Loot, member" src="images/roll-loot-member.png" width="390"><br>Member, roll closed. The board names the player to trade with if you looted or won the item.</td>
</tr></table>

## Loot Council (LC)

In **Roll Loot** the raid leader has an **LC** button on every item.

1. Click **LC**. The timer of that item stops for every player, and a name box opens under the button.
2. Click the name box and pick a player.
3. Click the green check. The item goes to that player on every client.

Click **LC** again to let the roll go on. Every answer and roll stays, and the timer gets 5 seconds more.

<table><tr>
<td valign="top"><img alt="LC, pick a player" src="images/lc-names.png" width="390"><br>Step 2: pick a player.</td>
<td valign="top"><img alt="LC, green check" src="images/lc-check.png"><br>Step 3: the green check.</td>
</tr></table>

Every client needs PlootS 2.0.0 or newer for **LC**.

## Display

The small square left of **Log** switches what each item shows. Every player picks their own view.

| View | An item shows |
|---|---|
| Show rolls | every answer and roll |
| Only show winner | one line: the time left and your choice, then the winner and the player to trade with |
| Only show trades | only the items you still act on: a roll to answer or an item to trade |

A finished trade ticks its item off. With nothing left to act on, the panel closes.

![The square and its tooltip](images/view-tip.png)

<table><tr>
<td valign="top"><img alt="Show rolls" src="images/view-rolls.png" width="390"><br>Show rolls</td>
<td valign="top"><img alt="Only show winner" src="images/view-winner.png" width="390"><br>Only show winner</td>
</tr></table>

## Loot log

`/pls log` or **Log** opens the loot log. It lists each drop with its looter and result, grouped by date and boss.

The bottom line counts the entries: `12 entries (4 BIS, 3 Upgrade, 1 OS, 4 Pass, 1 Leggy)`. `Leggy` counts the legendary items. A legendary item is one entry and counts in its answer too: an Embersoul won with **BIS** adds 1 to `BIS` and 1 to `Leggy`. Fragment of Val'anyr and Fragment of the Broken Time appear in the log only.

## Install

Copy the folder `PlootS` into `<WoW folder>\Interface\AddOns`.
