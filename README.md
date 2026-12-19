> **Fork notice:** This repository is a modified fork of [eysie101/PlootS](https://github.com/eysie101/PlootS), based on version 1.4.0. All changes below are additions to the original addon and are loaded from the same `PlootS` folder.

## Fork modifications

### New files and load order

- `Locales.lua` - localization helper and Simplified Chinese (zhCN) translations. `PLS.L()` returns UI text in the client language; `PLS.ML()` returns text sent to other players in the configured message language (default English).
- `Inspect.lua` - group gear inspection: reads item levels of nearby group members via `NotifyInspect` / `INSPECT_READY`, with a polling fallback for private-server cores that do not fire the event, a 10-yard / `CanInspect` check, a 1.2 s per-player throttle, a 300 s cache, and hidden-tooltip item info retry.
- `Assistant.lua` - item-level loot assistant that suggests "ask" and "offer" messages on loot cards.
- `Options.lua` - native-style settings window, draggable minimap button, and the group gear summary panel.
- `PlootS.toc` - loads the new files in this order: `Locales.lua`, `Core.lua`, `Loot.lua`, `Inspect.lua`, `Assistant.lua`, `UI.lua`, `Test.lua`, `Options.lua`.

### Localization

- Full Simplified Chinese (zhCN) UI translation table; untranslated keys fall back to readable English instead of showing a missing-string error.
- Slash-command feedback, status lines, help text, tooltips and history counters are localized.
- Outgoing assistant whispers and the group gear report header follow a separate "Message language" setting: `enUS` (default) or `zhCN`.

### Settings window (`/pls config`, `/pls options`, `/pls settings`, or right-click the minimap button)

- Loot: minimum quality slider (0-5), auto-announce toggle, "Loot log keeps" (boss kills only / every drop), board scale slider.
- Assistant: enable loot assistant, inspect the group, ask for upgrades, offer my loot, message language (enUS / zhCN), offer channel (whisper / group), item level difference needed slider.
- Display: show minimap button toggle, left-click action cycle: History / Loot board / Group gear.
- Gear scan status with the number of group members already scanned.

### Minimap button

- Native-style circular minimap button (`INV_Misc_Gift_01`), draggable around the minimap with saved position.
- Right-click opens the settings window; left-click opens the action selected in settings: loot history, loot board, or the group gear panel (new).
- Tooltip lists the current left-click action, right-click action and drag hint.

### Group gear panel (new)

- MRT-style horizontal layout: one row per player showing name, average item level and all 17 equipment slots with per-slot item level; empty slots are shown as dark cells; hovering an icon shows the item tooltip.
- Capped to 10 visible rows; mouse wheel and a custom scrollbar scroll the list; a footer shows the member count.
- Opening the panel triggers a throttled (30 s) gear scan; rows update automatically as inspect data arrives.
- Transmog-safe scanning: the addon waits for the server's inspect reply (`INSPECT_TALENT_READY`, or `INSPECT_READY` when available) before reading links, so the visible transmogged gear returned on transmog servers is ignored; delayed item-info retries reuse the real links captured at reply time.
- Draggable window; closes with ESC or the X button.

### Send item levels button (new)

- On the group gear panel, "Send item levels" posts a title (`Group member item levels`) followed by one line per member (`Name: 245.0`) to party chat (`PARTY`) or raid chat (`RAID`) automatically.
- In a raid, members are sorted by subgroup (1-8) and then by name for readability.
- Messages are sent one at a time with a 0.55 s delay via the addon's frame timer to avoid the client "You're speaking too fast" rate limit (about 14 s for a 25-man raid).
- Repeated clicks while sending are ignored; outside a group or with no scanned data, only a local message is shown and nothing is sent to chat.

### Loot assistant (new)

- Item level comparison, with item quality as the tie-breaker (same item level: epic beats rare beats uncommon, etc.); rings, trinkets and weapons check both competing slots and use the lower one: when a loot card drops, the addon answers two questions:
  - **Ask** - the item is no use to the player who looted it, but it beats what I wear: offers a one-click whisper to ask the looter for it.
  - **Offer** - the item is no use to me, but it helps someone else in the group: offers a one-click whisper to the best candidate (or a picker to choose another candidate).
- When the upgrade is based on equal item level and higher quality, the button tooltip, candidate picker and whisper text say so explicitly (e.g. "same item level 245, Epic quality"), so it is clear why the item counts as an upgrade.
- Ask messages are always sent as whispers (the channel setting only applies to offers), and only one channel is used per message to avoid duplicate broadcasts.
- Assistant buttons are independent from the roll vote buttons and remain visible for other players' loot.

### Boss detection and loot board

- Built-in boss database (`PLS.ENCOUNTERS`) expanded to cover 347 creature IDs (classic/BC/WotLK dungeons and raids, including ascended dungeon variants), so DBM is not required; when DBM is present it is used opportunistically for faster naming.
- Boss kills are detected from the combat log (`UNIT_DIED` / `UNIT_DESTROYED`) by creature ID.
- The loot board now auto-opens for any recognized loot (unless filtered by class rules), not only in the kill window / test / shared records; boss detection only names the history group and no longer gates the board.

### Upstream 1.4.0 features kept

- The fork is rebased on PlootS 1.4.0, so the 1.4.0 changes are preserved: the auto-open toggle button in the main window footer (left of A / C), the history "clear all" button moved next to the X (double-click to clear), and the shorter tooltips.
- The 1.4.0 auto-open toggle works together with this fork's ungated loot-board popup: every recognized loot calls `OpenByItself()`, so the board opens unless the toggle is turned off.
- The new 1.4.0 labels ("Clear all", "Open on new loot", "Don't open on new loot") are localized to zhCN as well.

### Other changes and fixes

- `PLS:Now()` prefers a real Unix timestamp and ignores `GetServerTime()` values that look like server uptime; prevents history entries dated 1970.
- Auto-announce wording uses "looted" instead of "dropped".
- Legacy `askChannel = "whispergroup"` configs fall back to whisper to avoid duplicate messages.
- `/pls help` updated with the `config` command.

---

# PlootS

WoW 3.3.5a addon for Whitemane Rebuffed (or any WotLK server with personal loot). Want **P**ersonal **loot** **S**hare with the group? But keeping track is tedious? PlootS/pls makes it easier.

- Announces in chat who dropped what.
- Two modes: Only Show Loot, and Roll Loot with rolls of 1-100.
- Keeps a loot history.
  `/pls` opens the panel, `/pls log` the loot history.

## Chat announce

One line per drop in raid or party chat.
![Chat announce](images/announce.png)

## Only Show Loot

If the raid leader has PlootS, the raid leader sets Roll Loot or Only Show Loot; only the raid leader can change the settings. If the raid leader does not have PlootS, you can still use it to announce the drops.

| Raid leader | Member |
| ----------- | ------ |
|             |        |

## Roll Loot

Everyone picks BIS, Upgrade, OS or Pass per item and rolls 1-100. BIS beats Upgrade beats OS, then the higher roll wins. The bar under each item shows the time left; then each item names its winner, or "nobody needs it" when everyone passed.
If there is a tie, the tied players roll again automatically.\
The new roll stands beside the first: e.g. `11 | 24` and `11 | 68`.

| Raid leader, roll open: the buttons switch the mode, the chat announce and open the history. | Member, roll closed: the same board without the settings. If you looted or won the item, it names the player to trade with. |
| -------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
|                                                                                              |                                                                                                                             |

## Only show winner

The small square left of History, for everyone: one line per item instead of all rolls. While the roll runs it shows the time left and your choice; then the winner, and who to trade with if it is yours. Click again for all rolls.
![Only show winner](images/only-show-winner.png)
Click once more for the X: only the items you still have to act on, a roll to answer or an item to trade. A finished trade ticks its item off; when nothing is left, the panel closes. Each player picks their own view.

## Loot history

`/pls log`: each drop with its looter and result, grouped by date and time. "Boss only" switches to all loot, "C" clears the log.
![Loot history](images/history.png)

## Install

Copy the folder `PlootS` into `<WoW folder>\Interface\AddOns`.

# PlootS

WoW 3.3.5a addon for Whitemane Rebuffed (or any WotLK server with personal loot). Want **P**ersonal **loot** **S**hare with the group? But keeping track is tedious? PlootS/pls makes it easier.

- Announces in chat who dropped what.
- Two modes: Only Show Loot, and Roll Loot with rolls of 1-100.
- Keeps a loot history.

`/pls` opens the panel, `/pls log` the loot history.

## Chat announce

One line per drop in raid or party chat.

![Chat announce](images/announce.png)

## Only Show Loot

If the raid leader has PlootS, the raid leader sets Roll Loot or Only Show Loot; only the raid leader can change the settings. If the raid leader does not have PlootS, you can still use it to announce the drops.

<table><tr>
<td valign="top"><img alt="Only Show Loot, raid leader" src="images/show-loot-leader.png" width="390"><br>Raid leader</td>
<td valign="top"><img alt="Only Show Loot, member" src="images/show-loot-member.png" width="390"><br>Member</td>
</tr></table>

## Roll Loot

Everyone picks BIS, Upgrade, OS or Pass per item and rolls 1-100. BIS beats Upgrade beats OS, then the higher roll wins. The bar under each item shows the time left; then each item names its winner, or "nobody needs it" when everyone passed.

If there is a tie, the tied players roll again automatically.  
The new roll stands beside the first: e.g. `11 | 24` and `11 | 68`.

<table><tr>
<td valign="top"><img alt="Roll Loot, raid leader" src="images/roll-loot-leader.png" width="390"><br>Raid leader, roll open: the buttons switch the mode, the chat announce and open the history.</td>
<td valign="top"><img alt="Roll Loot, member" src="images/roll-loot-member.png" width="390"><br>Member, roll closed: the same board without the settings. If you looted or won the item, it names the player to trade with.</td>
</tr></table>

## Only show winner

The small square left of History, for everyone: one line per item instead of all rolls. While the roll runs it shows the time left and your choice; then the winner, and who to trade with if it is yours. Click again for all rolls.

![Only show winner](images/only-show-winner.png)

Click once more for the X: only the items you still have to act on, a roll to answer or an item to trade. A finished trade ticks its item off; when nothing is left, the panel closes. Each player picks their own view.

## Loot history

`/pls log`: each drop with its looter and result, grouped by date and time. "Boss only" switches to all loot, "C" clears the log.

![Loot history](images/history.png)

## Install

Copy the folder `PlootS` into `<WoW folder>\Interface\AddOns`.
