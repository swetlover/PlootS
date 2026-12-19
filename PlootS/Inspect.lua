-- PlootS: group gear inspection (3.3.5a API only).
--
-- NotifyInspect(unit) 之后，3.3.5a 正常会用 INSPECT_READY 通知结果；但部分私服核心
-- 不发这个事件，或者参数不是 GUID。所以这里在事件之外再加一层轮询：
-- 只要 GetInventoryItemLink 能读到数据，就立刻把这个人的装备记下来。
-- 另外物品信息（GetItemInfo）是异步缓存，读不到装等时用隐藏 tooltip 触发查询并重试。

PlootS = PlootS or {}
local PLS = PlootS

local Gear = {}
PLS.Gear = Gear

local CACHE_TTL  = 300    -- 秒：扫描结果的保鲜时间
local NOTIFY_GAP = 1.2    -- 两次 NotifyInspect 的间隔（服务器有频率限制）
local READ_DELAY = 1.0    -- 事件/数据到达后再等一会儿，避免读到残缺数据（MRT 用 1.3 秒）
local REPLY_WAIT = 8.0    -- 等待某个单位返回数据的上限
local RAW_TTL    = 30     -- 链接已拿到、物品信息未缓存时的重试时长
local QUERY_GAP  = 3.0    -- 同一批链接触发物品查询的最小间隔
local SILENT_WAIT = 2.0   -- 从未收到过任何 inspect 回复事件的服务器，等待这么久后按数据已到处理（参考 DragonUI）

local SKIP_SLOT = { [4] = true, [19] = true }   -- 衬衫、战袍

Gear.data    = {}      -- [playerName] = { at, slots, avg, count, missing, raw, name }
Gear.pending = {}      -- [guid] = { unit, name, at, readyAt }
Gear.queue   = {}
Gear.tried   = {}      -- [playerName] = 上次排队的时间
Gear.blocked = {}      -- [playerName] = 上次因为距离/可观察性被跳过的时刻
Gear.raw     = {}      -- [unit] = { name, at, qat, links }：真实链接已拿到但物品信息还没缓存
Gear.nextAt  = 0
Gear.lastScan = 0
Gear.unmuteAt = nil    -- 何时恢复被静音的观察音效
Gear.unit    = {}      -- [playerName] = 最近一次使用的单位令牌
Gear.inspectGUID = nil      -- 当前客户端观察目标（最近一次 NotifyInspect 的 GUID）
Gear.inspectAnswered = false -- 服务器是否已经回复了当前目标的 inspect 数据
Gear.everAnswered = false    -- 是否收到过任何一次 inspect 回复

-------------------------------------------------------------------------------
-- 取值与解析
-------------------------------------------------------------------------------

-- 从链接里取装等：先试链接本身，再退到 itemID（物品信息可能稍后才缓存）
local function LinkIlvl(link)
	if not link or link == "" then return nil end
	local _, _, _, ilvl = GetItemInfo(link)
	if ilvl and ilvl > 0 then return ilvl end
	local id = tonumber(link:match("item:(%d+)"))
	if id then
		local _, _, _, l2 = GetItemInfo(id)
		if l2 and l2 > 0 then return l2 end
	end
	return nil
end
PLS.ItemIlvl = LinkIlvl

-- 从链接里取品质（0 粗糙 / 1 普通 / 2 优秀 / 3 精良 / 4 史诗 / 5 传说）
local function LinkQuality(link)
	if not link or link == "" then return nil end
	local _, _, quality = GetItemInfo(link)
	if quality then return quality end
	local id = tonumber(link:match("item:(%d+)"))
	if id then
		local _, _, q2 = GetItemInfo(id)
		if q2 then return q2 end
	end
	return nil
end
PLS.ItemQuality = LinkQuality

-- 只有服务器确实回复了该单位的 inspect 数据后，GetInventoryItemLink 才返回真实装备；
-- 在带幻化的服务器上，回复之前它返回的是角色的可见外观（幻化后的物品），不能拿来算装等。
function Gear:IsInspectDataFor(unit)
	if not unit or not Gear.inspectAnswered then return false end
	local guid = UnitGUID and UnitGUID(unit)
	return guid ~= nil and guid == Gear.inspectGUID
end

local function CollectLinks(unit)
	local links = {}
	for slot = 1, 19 do
		if not SKIP_SLOT[slot] then
			local link = GetInventoryItemLink(unit, slot)
			if link then links[slot] = link end
		end
	end
	return links
end

-- 能不能观察：距离够近、服务器也允许（和 MRT 一样的两道前置检查）。
-- 不满足时 NotifyInspect 发了也不会有任何返回，只能白白超时。
local function CanScanUnit(unit)
	if CanInspect and not CanInspect(unit, false) then return false end
	if CheckInteractDistance and not CheckInteractDistance(unit, 1) then return false end
	return true
end

-- NotifyInspect 会播放角色面板音效，短暂静音（3.3.5a 有这两个函数，缺失时跳过）
local function MuteInspectSound()
	if MuteSoundFile and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_OPEN then
		pcall(MuteSoundFile, SOUNDKIT.IG_CHARACTER_INFO_OPEN)
		Gear.unmuteAt = GetTime() + 2
	end
end

local function UnmuteInspectSound()
	Gear.unmuteAt = nil
	if UnmuteSoundFile and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_OPEN then
		pcall(UnmuteSoundFile, SOUNDKIT.IG_CHARACTER_INFO_OPEN)
	end
end

-- 隐藏 tooltip：让客户端去服务器查这件物品的信息（3.3.5a 的常用做法）
local queryTip
local function ForceItemInfo(link)
	if not link then return end
	if not queryTip then
		local ok, tip = pcall(CreateFrame, "GameTooltip", "PlootSQueryTip", UIParent, "GameTooltipTemplate")
		if not ok or not tip then return end
		queryTip = tip
		queryTip:SetOwner(UIParent, "ANCHOR_NONE")
	end
	if queryTip.SetHyperlink then
		queryTip:ClearLines()
		queryTip:SetHyperlink(link)
	elseif queryTip.SetOwner then
		queryTip:SetOwner(UIParent, "ANCHOR_NONE")
		queryTip:AddLine(link)
	end
	queryTip:Hide()
end

-- 通知界面刷新（牌面按钮、设置里的扫描状态）
local function NotifyChanged()
	if PLS.UI and PLS.UI.frame and PLS.UI.frame:IsShown() and PLS.UI.Refresh then
		PLS.UI:Refresh()
	end
	if PLS.RefreshScanStatus then PLS:RefreshScanStatus() end
end

-------------------------------------------------------------------------------
-- 读取
-------------------------------------------------------------------------------

-- 用一组槽位链接生成缓存；装等一个都取不到时返回 nil 和未解析的链接
function Gear:BuildRec(name, unit, links, at)
	local slots, quals, left, sum, count = {}, {}, {}, 0, 0
	for slot, link in pairs(links) do
		local ilvl = LinkIlvl(link)
		if ilvl and ilvl > 0 then
			slots[slot] = ilvl
			quals[slot] = LinkQuality(link) or 0
			sum = sum + ilvl
			count = count + 1
		else
			left[slot] = link
		end
	end
	if count == 0 then return nil, left end
	local missing = 0
	for _ in pairs(left) do missing = missing + 1 end
	local rec = {
		at = at or GetTime(), slots = slots, quals = quals, count = count, sum = sum,
		avg = sum / count, name = name, missing = missing,
		links = links, raw = (missing > 0) and left or nil,
	}
	Gear.data[name] = rec
	Gear.unit[name] = unit
	Gear.raw[unit] = nil
	return rec
end

function Gear:ReadUnit(unit)
	if not unit or not UnitExists or not UnitExists(unit) then return nil end
	local name = UnitName(unit)
	if not name then return nil end
	local links = CollectLinks(unit)
	local rec, left = Gear:BuildRec(name, unit, links)
	if rec then return rec end
	-- inspect 数据已到，但物品信息还没进缓存：记下真实链接，随后重试解析
	-- （不再从角色身上重新读取，避免观察目标变化后又读到幻化后的可见装备）
	if next(left) then
		Gear.raw[unit] = Gear.raw[unit] or { name = name, at = GetTime() }
		Gear.raw[unit].links = links
		for _, link in pairs(left) do ForceItemInfo(link) end
		Gear.raw[unit].qat = GetTime()
	end
	return nil
end

-- 已经缓存过的装备（自己的角色每次现读）
function Gear:For(name)
	if not name then return nil end
	if name == UnitName("player") then
		local rec = Gear.data[name]
		if not rec or (GetTime() - rec.at) > CACHE_TTL then rec = Gear:ReadUnit("player") end
		return rec
	end
	local rec = Gear.data[name]
	if rec and (GetTime() - rec.at) <= CACHE_TTL then return rec end
	return nil
end

function Gear:Ensure(name)
	local rec = Gear:For(name)
	if rec then return rec end
	if (GetTime() - (Gear.tried[name] or 0)) < 60 then return nil end
	local unit = Gear.unit[name]
	if not unit or not UnitExists(unit) or UnitName(unit) ~= name then unit = Gear:UnitForName(name) end
	if unit then
		Gear.tried[name] = GetTime()
		Gear:Queue(unit)
	end
	return nil
end

function Gear:UnitForName(name)
	if not name then return nil end
	if UnitName("player") == name then return "player" end
	for i = 1, (GetNumPartyMembers() or 0) do
		local u = "party" .. i
		if UnitName(u) == name then return u end
	end
	for i = 1, (GetNumRaidMembers() or 0) do
		local u = "raid" .. i
		if UnitName(u) == name then return u end
	end
	return nil
end

-- 队伍成员列表（跳过离线玩家，他们无法被观察）
function Gear:GroupUnits()
	local function usable(u)
		if not UnitExists(u) or not UnitName(u) then return false end
		if UnitIsConnected and not UnitIsConnected(u) then return false end
		return true
	end
	local list = {}
	for i = 1, (GetNumPartyMembers() or 0) do
		local u = "party" .. i
		if usable(u) then list[#list + 1] = u end
	end
	if (GetNumRaidMembers() or 0) > 0 then
		list = {}
		for i = 1, GetNumRaidMembers() do
			local u = "raid" .. i
			if usable(u) and UnitName(u) ~= UnitName("player") then list[#list + 1] = u end
		end
	end
	return list
end

function Gear:Queue(unit)
	if not unit then return end
	for _, u in ipairs(Gear.queue) do
		if u == unit then return end
	end
	Gear.queue[#Gear.queue + 1] = unit
end

-- 队列里所有队伍成员；返回排进来的数量
function Gear:ScanGroup(force)
	if not force then
		if not PLS:AssistEnabled("inspect") then return 0 end
		if (GetTime() - (Gear.lastScan or 0)) < 30 then return 0 end
	end
	Gear.lastScan = GetTime()
	local n = 0
	for _, unit in ipairs(Gear:GroupUnits()) do
		local name = UnitName(unit)
		local rec = name and Gear.data[name]
		local stale = (not rec) or (GetTime() - rec.at) > CACHE_TTL
		-- 只拿到部分槽位（物品信息未缓存）时也要补扫
		local partial = rec and (rec.missing or 0) > 0 and (GetTime() - rec.at) > 5
		if force or stale or partial then
			Gear:Queue(unit)
			if name then Gear.tried[name] = GetTime() end
			n = n + 1
		end
	end
	return n
end

-------------------------------------------------------------------------------
-- 事件与轮询
-------------------------------------------------------------------------------

-- 记录当前观察目标；切换目标时旧的回复会被客户端丢弃，清掉不属于新目标的挂起请求。
local function OnNotifyInspect(unit)
	if not unit then return end
	local guid = UnitGUID and UnitGUID(unit)
	if not guid then return end
	if guid ~= Gear.inspectGUID then
		Gear.inspectGUID = guid
		Gear.inspectAnswered = false
		for g in pairs(Gear.pending) do
			if g ~= guid then Gear.pending[g] = nil end
		end
	end
end
if hooksecurefunc then
	hooksecurefunc("NotifyInspect", OnNotifyInspect)
	hooksecurefunc("ClearInspectPlayer", function()
		Gear.inspectGUID = nil
		Gear.inspectAnswered = false
		for g in pairs(Gear.pending) do Gear.pending[g] = nil end
	end)
end

-- 服务器回复了观察数据：3.3.5a 是 INSPECT_TALENT_READY（无参数），
-- 部分核心会发带 GUID 的 INSPECT_READY，全部兼容。只做标记，真正读取放到 Step 里延迟执行。
function Gear:OnInspectReply(guid)
	if guid then
		if Gear.inspectGUID == nil then Gear.inspectGUID = guid end
		if Gear.inspectGUID ~= guid then return end
	end
	Gear.everAnswered = true
	Gear.inspectAnswered = true
	local now = GetTime()
	local p = Gear.inspectGUID and Gear.pending[Gear.inspectGUID]
	if p and not p.readyAt then p.readyAt = now end
end

function Gear:Step()
	local now = GetTime()
	local changed = false

	if Gear.unmuteAt and now >= Gear.unmuteAt then UnmuteInspectSound() end

	-- 1) 等待中的单位：服务器回复后、再过了稳定期才读取
	for guid, p in pairs(Gear.pending) do
		if not UnitExists(p.unit) or UnitName(p.unit) ~= p.name then
			Gear.pending[guid] = nil
		elseif p.readyAt then
			if (now - p.readyAt) >= READ_DELAY then
				Gear.pending[guid] = nil
				if Gear:IsInspectDataFor(p.unit) then
					if Gear:ReadUnit(p.unit) then changed = true end
				end
			end
		elseif not Gear.everAnswered and (now - p.at) >= SILENT_WAIT then
			-- 从未收到过任何 inspect 回复事件的服务器：超时后按数据已到处理（参考 DragonUI）
			Gear.inspectGUID = guid
			Gear.inspectAnswered = true
			p.readyAt = now
		elseif (now - p.at) > REPLY_WAIT then
			Gear.pending[guid] = nil
		end
	end

	-- 2) 物品信息迟到：用保存的真实链接重新解析并催一下缓存
	for unit, r in pairs(Gear.raw) do
		if (now - r.at) > RAW_TTL then
			Gear.raw[unit] = nil
		else
			local links = r.links
			if not links or not next(links) then
				Gear.raw[unit] = nil
			else
				if (now - (r.qat or 0)) > QUERY_GAP then
					r.qat = now
					for _, link in pairs(links) do
						if not LinkIlvl(link) then ForceItemInfo(link) end
					end
				end
				if Gear:BuildRec(r.name, unit, links) then changed = true end
			end
		end
	end

	if changed then NotifyChanged() end

	-- 3) 发出下一个 NotifyInspect（一次只观察一个目标，避免回复被后续请求顶掉）
	if now < Gear.nextAt then return end
	if next(Gear.pending) ~= nil then return end
	local unit = table.remove(Gear.queue, 1)
	while unit and (not UnitExists(unit) or UnitName(unit) == UnitName("player")) do
		unit = table.remove(Gear.queue, 1)
	end
	if not unit then return end
	local name, guid = UnitName(unit), UnitGUID(unit)
	if not name or not guid then return end
	-- 距离不够 / 服务器不允许观察时，请求不会有任何返回，直接跳过
	if not CanScanUnit(unit) then
		Gear.blocked[name] = now
		return
	end
	Gear.blocked[name] = nil
	Gear.pending[guid] = { unit = unit, name = name, at = now }
	Gear.unit[name] = unit
	Gear.nextAt = now + NOTIFY_GAP
	MuteInspectSound()
	local ok = pcall(NotifyInspect, name)   -- 和 MRT 一样优先传名字
	if not ok then ok = pcall(NotifyInspect, unit) end
	if not ok then
		Gear.pending[guid] = nil
		return
	end
	if Gear.inspectGUID ~= guid then
		-- 兜底：hook 里若用玩家名取不到 GUID，仍按本次请求记录观察目标
		Gear.inspectGUID = guid
		Gear.inspectAnswered = false
	end
end

local driver = CreateFrame("Frame")
driver:RegisterEvent("INSPECT_TALENT_READY")
if pcall(driver.RegisterEvent, driver, "INSPECT_READY") then end
driver:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
driver:RegisterEvent("GROUP_ROSTER_UPDATE")
driver:RegisterEvent("PARTY_MEMBERS_CHANGED")
driver:RegisterEvent("RAID_ROSTER_UPDATE")
driver:SetScript("OnEvent", function(_, event, arg1)
	if event == "INSPECT_TALENT_READY" then
		Gear:OnInspectReply(nil)
	elseif event == "INSPECT_READY" then
		local guid = arg1
		if guid and UnitGUID then guid = UnitGUID(guid) or guid end
		Gear:OnInspectReply(guid)
	elseif event == "PLAYER_EQUIPMENT_CHANGED" then
		Gear.data[UnitName("player") or ""] = nil
		Gear:ReadUnit("player")
	else
		if PLS.AssistGroupChanged then PLS:AssistGroupChanged() end
	end
end)
driver:SetScript("OnUpdate", function(_, elapsed)
	driver.elapsed = (driver.elapsed or 0) + elapsed
	if driver.elapsed < 0.5 then return end
	driver.elapsed = 0
	Gear:Step()
end)

-- 登录时先读自己的装备
local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
	Gear:ReadUnit("player")
end)
