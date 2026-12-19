-- PlootS localization.
--
-- The English text itself is the key: PLS.L("looted by") looks the string up in the
-- zhCN table and falls back to the English source when a translation is missing. That
-- way a missed string is still readable instead of showing a nil key.
--
--   PLS.L(text, ...)  - UI text, follows the client locale
--   PLS.ML(text, ...) - text sent to other players, follows db.msgLang (default English,
--                       because the server speaks English even for Chinese clients)

PlootS = PlootS or {}
local PLS = PlootS

local LOCALE = GetLocale and GetLocale() or "enUS"
local ZH_UI = (LOCALE == "zhCN")

PLS.LOCALE = LOCALE

local ZH = {
	-- board and window chrome
	["looted by"] = "拾取者",
	["%dx looted by"] = "%d 件，拾取者",
	["test share by"] = "测试分享，来自",
	["YOUR LOOT"] = "你的掉落",
	["waiting for the group"] = "等待队友投票",
	["no interest"] = "无人需求",
	["closed"] = "已结束",
	["+%d more"] = "+%d 人",
	["Announce: idle"] = "公告：待命",
	["Announce: on"] = "公告：开",
	["Announce: off"] = "公告：关",
	["Announce"] = "公告",
	["History"] = "掉落记录",
	["Settings"] = "设置",
	["Close"] = "关闭",
	["On"] = "开",
	["Off"] = "关",
	["%s available:"] = "%s 有新版本：",

	-- result strip
	["nobody needs it"] = "没人需要",
	["you won - keep it"] = "你拿到了",
	["trade %s"] = "交易给 %s",
	["%s won"] = "%s 获得",
	["traded %s"] = "已交易给 %s",
	[", trade %s"] = "，交易给 %s",
	[", traded"] = "，已交易",
	["Timer remaining: %ds"] = "剩余时间：%d 秒",
	["Selected: %s, %s"] = "已选择：%s，%s",
	["BIS"] = "需求",
	["Upgrade"] = "升级",
	["OS"] = "副天赋",
	["Pass"] = "放弃",
	["Pass/No answer"] = "放弃/未响应",

	-- history window
	["Clear my history"] = "清空我的记录",
	["Click twice. Only your own log; the loot on the board stays."] =
		"连点两次。只清空你自己的记录，板上的掉落不受影响。",
	["Delete this drop"] = "删除这条掉落",
	["Click twice. Only from your own log; the loot on the board stays."] =
		"连点两次。只从你自己的记录里删除，板上的掉落不受影响。",
	["Clear all"] = "清空全部",
	["Don't open on new loot"] = "新掉落时不自动打开",
	["Open on new loot"] = "新掉落时自动打开",

	-- share picker
	["SHARE AN ITEM"] = "分享一件物品",
	["click a bag item to share it with the group"] = "点击背包中的物品分享给队伍",
	["click to share"] = "点击分享",

	-- slash command feedback
	["The raid leader %s runs PlootS - only the leader can test"] =
		"团长 %s 正在使用 PlootS，只有团长能测试",
	["Not in a group - showing locally."] = "你不在队伍中，仅本地显示。",
	["Shared %s"] = "已分享 %s",
	["The raid leader %s sets the minimum quality: %s"] = "团长 %s 设定的最低品质：%s",
	["Minimum quality: %s"] = "最低品质：%s",
	["Test cards cleared."] = "测试卡片已清除。",
	["Cleared."] = "已清空。",
	["/pls share <item>, or an item on the cursor or under the mouse"] =
		"/pls share <物品>，或鼠标指向/手持的物品",
	["Use /pls quality 0-5 (1 = white, 4 = epic)"] = "用法 /pls quality 0-5（1=白，4=紫）",
	["The raid leader %s runs PlootS and decides about auto-announce - /pls announce posts the board by hand"] =
		"团长 %s 正在使用 PlootS 并决定自动公告，/pls announce 可手动公告",
	["Auto-announce %s"] = "自动公告 %s",
	["Auto-announce is %s - /pls announce on|off"] = "自动公告当前为 %s，用法 /pls announce on|off",
	["Nothing to announce"] = "没有可公告的内容",
	["Not in a group"] = "不在队伍中",
	["Nothing new to announce - %d item(s) already announced"] = "没有新内容可公告，%d 件已公告过",
	["Announcing %d item(s), %d already announced"] = "公告 %d 件，%d 件已公告过",
	["Announcing %d item(s)"] = "公告 %d 件",
	["Loot log keeps %s"] = "掉落记录保存 %s",
	["every drop"] = "所有掉落",
	["boss kills only"] = "仅首领击杀",
	["Loot log cleared (%d entries)"] = "掉落记录已清空（%d 条）",
	["Sync requested."] = "已请求同步。",
	["on"] = "开",
	["off"] = "关",

	-- quality names
	["Poor"] = "粗糙",
	["Common"] = "普通",
	["Uncommon"] = "优秀",
	["Rare"] = "精良",
	["Epic"] = "史诗",
	["Legendary"] = "传说",

	-- help
	["/pls - window"] = "/pls - 打开面板",
	["/pls test <item> ... - test cards"] = "/pls test <物品> ... - 测试卡片",
	["/pls test clear"] = "/pls test clear - 清除测试卡片",
	["/pls clear - empty board"] = "/pls clear - 清空面板",
	["/pls share <item> ... - real card"] = "/pls share <物品> ... - 真实卡片",
	["/pls announce on|off"] = "/pls announce on|off - 自动公告",
	["/pls quality 0-5"] = "/pls quality 0-5 - 最低品质",
	["/pls log - history"] = "/pls log - 掉落记录",
	["/pls log boss|all"] = "/pls log boss|all - 记录范围",
	["/pls reset - empty history"] = "/pls reset - 清空记录",
	["/pls status"] = "/pls status - 状态",
	["/pls sync"] = "/pls sync - 请求同步",
	["/pls config - settings"] = "/pls config - 设置",

	-- gear scan
	["Item level"] = "装等",
	["Scanning group gear..."] = "正在扫描队友装备...",
	["Group gear scanned: %d of %d"] = "队伍装备已扫描：%d/%d",
	["Gear scan is off - enable it in settings"] = "装备扫描已关闭，可在设置中开启",
	["no gear data"] = "无装备数据",
	["unknown"] = "未知",

	-- loot advice button
	["Ask %s"] = "向 %s 索要",
	["Offer to %s"] = "问 %s 要不要",
	["Ask %s for it (ilvl %d vs your %d)"] = "向 %s 索要（装等 %d，你的 %d）",
	["Ask %s for it (same ilvl %d, higher quality)"] = "向 %s 索要（装等相同 %d，品质更高）",
	["Offer to %s (ilvl %d, their %d)"] = "问 %s 要不要（装等 %d，他/她 %d）",
	["Offer to %s (same ilvl %d, higher quality)"] = "问 %s 要不要（装等相同 %d，品质更高）",
	["Click to send a whisper"] = "点击发送密语",
	["Candidates:"] = "候选人：",
	["%s - ilvl %d (+%d)"] = "%s - 装等 %d（+%d）",
	["%s - ilvl %d (same ilvl, higher quality)"] = "%s - 装等 %d（装等相同，品质更高）",
	["Send to:"] = "发送给：",
	["%s (ilvl %d, +%d)"] = "%s（装等 %d，+%d）",
	["%s (ilvl %d, same ilvl, higher quality)"] = "%s（装等 %d，装等相同，品质更高）",
	["Left click: send to the best. Right click: pick another."] = "左键：发给最优人选。右键：选择其他人。",
	["Sent to %s"] = "已发送给 %s",
	["Could not find a whisper target"] = "找不到可密语的对象",
	["Nobody in the group needs it"] = "队伍里没人需要这件",

	-- outgoing messages (used through PLS.ML)
	["Hi %s, can I have %s? It is an upgrade for me (ilvl %d vs %d)."] =
		"你好 %s，%s 能给我吗？它对我有提升（装等 %d，我身上的 %d）。",
	["Hi %s, can I have %s? Same item level (%d), but %s quality is an upgrade for me."] =
		"你好 %s，%s 能给我吗？装等虽然都是 %d，但%s品质对我有提升。",
	["%s, this %s is an upgrade for you (ilvl %d vs your %d). Do you want it?"] =
		"%s，这件 %s 对你来说有提升（装等 %d，你身上的 %d），需要吗？",
	["%s, this %s is an upgrade for you (same item level %d, %s quality). Do you want it?"] =
		"%s，这件 %s 对你来说有提升（装等都是 %d，%s品质更好），需要吗？",

	-- settings window
	["PlootS settings"] = "PlootS 设置",
	["Loot"] = "掉落",
	["Assistant"] = "助手",
	["Display"] = "显示",
	["Minimum quality"] = "最低品质",
	["Minimum quality: %s"] = "最低品质：%s",
	["Auto-announce the board"] = "自动公告面板",
	["Keep in the loot log"] = "掉落记录保存范围",
	["Board scale"] = "面板大小",
	["Ask for upgrades other players loot"] = "别人摸到对你有用的装备时提示索要",
	["Offer my loot to the group"] = "我摸到的东西提示给别人",
	["Inspect the group automatically"] = "自动扫描队友装备",
	["Item level difference needed"] = "需要的装等差",
	["Message language"] = "消息语言",
	["Offer channel"] = "送出渠道",
	["Ask always whispers"] = "索要始终使用私聊",
	["Unknown date"] = "未知日期",
	["Trash"] = "其他掉落",
	["1 entry"] = "1 条记录",
	["%d entries"] = "%d 条记录",
	[" (%d BIS, %d Upgrade, %d OS, %d Pass"] = " (%d 需求，%d 升级，%d 副天赋，%d 放弃",
	[", %d Trashloot"] = "，%d 其他掉落",
	["Item #%s"] = "物品 #%s",
	["Click to switch"] = "点击切换",
	["Whisper"] = "私聊",
	["Group only"] = "仅队伍频道",
	["Group / raid"] = "队伍 / 团队频道",
	["English"] = "英文",
	["Chinese"] = "中文",
	["Minimap button"] = "小地图按钮",
	["Show minimap button"] = "显示小地图按钮",
	["Left click opens"] = "左键打开",
	["Loot board"] = "掉落面板",
	["Icon"] = "图标",
	["Scan now"] = "立即扫描",
	["Done"] = "完成",
	["Allies"] = "队友",
	["Loot assistant"] = "掉落助手",
	["Auto-announce"] = "自动公告",
	["Loot log keeps"] = "记录保存范围",
	["Inspect the group"] = "自动扫描队友",
	["Ask for upgrades"] = "提示索要升级",
	["Offer my loot"] = "提示送出掉落",
	["Neutral link text"] = "通用链接文字",
	["Show a button on cards that are an upgrade for you"] = "对你有提升的掉落上显示索要按钮",
	["Show a button when my own drop helps someone else"] = "我摸到的装备对别人有用时显示按钮",
	["Send links without the local item name, so nobody sees garbled characters"] =
		"发送不带本机物品名的链接，避免对方看到乱码",
	["[item]"] = "[物品]",
	["Nothing to scan"] = "没有可扫描的队友",

	-- status window
	["Loot mode: %s"] = "拾取模式：%s",
	["BIS / Upgrade / OS / Pass"] = "需求 / 升级 / 副天赋 / 放弃",
	["display only"] = "仅显示",
	["Announce: %s"] = "公告：%s",
	["Rolls: %s"] = "ROLL 点：%s",
	["each player"] = "各自掷点",
	["Show rolls"] = "显示投票明细",
	["Only show winner"] = "仅显示获胜者",
	["Only show trades"] = "仅显示待交易",
	["Show all"] = "显示全部",
	["Only show my class"] = "仅显示本职业可用",
	["(set by the raid leader)"] = "（团长设定）",
	["Others with PlootS: none"] = "其他装了 PlootS 的人：无",
	["Others with PlootS: %d"] = "其他装了 PlootS 的人：%d",
	["Only Show Loot"] = "仅显示掉落",
	["Roll Loot"] = "ROLL 点分配",
	["1 item"] = "1 件物品",
	["%d items"] = "%d 件物品",
	["Add /pls share [ITEM] to history"] = "把 /pls share [物品] 记入掉落记录",
	["Don't add /pls share [ITEM] to history"] = "不把 /pls share [物品] 记入掉落记录",
	["Show Character Loot"] = "显示本角色掉落",
	["Show Account Loot"] = "显示账号全部掉落",
	["All loot"] = "全部掉落",
	["Boss only"] = "仅首领",
	["Roll Loot enabled"] = "已开启 ROLL 点分配",
	["Only Show Loot enabled"] = "已开启仅显示掉落",
	["No items in your bags."] = "背包里没有物品。",
	["someone else"] = "其他人",
	["(%s announces first)"] = "（%s 会先公告）",
	["%s (ilvl %.1f)"] = "%s（装等 %.1f）",
	["Left click: %s\nRight click: settings\nDrag: move"] = "左键：%s\n右键：设置\n拖动：移动",
	["%d of %d group members scanned"] = "已扫描 %d/%d 名队友",
	["No group members to scan"] = "队伍里没有可扫描的队友",
	["Group gear"] = "队伍装备",
	["not scanned"] = "未扫描",
	["offline"] = "离线",
	["scanning..."] = "扫描中…",
	["out of range (10 yards)"] = "不在 10 码范围",
	["cannot be inspected"] = "不可观察",
	["waiting to scan"] = "等待扫描",
	["You"] = "你",
	["%d members, scroll with the mouse wheel"] = "共 %d 人，滚轮查看",
	["No data: the player must be online, in the same zone and within 10 yards of you."] =
		"无数据：对方需在线、同区域，且在你 10 码范围内",
	-- team gear report (minimap left-click option + panel send button)
	["Send item levels"] = "发送装等",
	["Send each member's item level to group chat, one per line. Large groups are sent with a delay to avoid being rate-limited."] =
		"把每名队员的装备等级发到队伍/团队频道，每人一行；人数多时自动延时发送，避免被系统限速。",
	["Sending item levels..."] = "正在发送装等…",
	["You are not in a group."] = "你不在队伍或团队中。",
	["No gear data scanned yet."] = "还没有扫描到装备数据。",
	["Group member item levels"] = "队伍成员装等信息",
	-- 2.0.1 additions (Loot Council, log window, Show Loot)
	["Show Loot"] = "仅显示掉落",
	["Log"] = "日志",
	["Loot Council"] = "战利品议会",
	["Name"] = "名字",
	["Delete this day"] = "删除这一天的记录",
	["Add /pls share [ITEM] to log"] = "把 /pls share [物品] 记入日志",
	["Don't add /pls share [ITEM] to log"] = "不把 /pls share [物品] 记入日志",
	[" (%d BIS, %d Upgrade, %d OS, %d Pass, %d Leggy"] = " (%d 需求，%d 升级，%d 副天赋，%d 放弃，%d 传说",
	["Not in a group"] = "你不在队伍或团队中",
	["/pls log - loot log"] = "/pls log - 掉落日志",
	["/pls reset - empty log"] = "/pls reset - 清空日志",
}

local function Format(s, ...)
	if select("#", ...) == 0 then return s end
	local ok, out = pcall(string.format, s, ...)
	if ok and out then return out end
	return s
end

-- UI text: follows the client locale.
function PLS.L(text, ...)
	if type(text) ~= "string" then return text end
	if ZH_UI and ZH[text] then text = ZH[text] end
	return Format(text, ...)
end

-- Text sent to other players: follows the configured message language.
function PLS.ML(text, ...)
	if type(text) ~= "string" then return text end
	local db = PLS.DB and PLS.DB()
	if db and db.msgLang == "zhCN" and ZH[text] then text = ZH[text] end
	return Format(text, ...)
end

PLS.ZH_TEXT = ZH
