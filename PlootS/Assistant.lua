-- PlootS: "who needs this" assistant.
--
-- Compares item level first, and item quality when item levels are equal (epic > rare > ...).
-- For each loot card it answers one of two questions:
--   ask   - the item is no use to the player who looted it, but it beats what I wear
--   offer - the item is no use to me, but it helps someone else in the group
-- The answer is shown as a button on the card; clicking it sends the message.

PlootS = PlootS or {}
local PLS = PlootS

local Gear = PLS.Gear

-- equipLoc -> inventory slots that compete for the item
local SLOTS_FOR = {
	INVTYPE_HEAD          = { 1 },
	INVTYPE_NECK          = { 2 },
	INVTYPE_SHOULDER      = { 3 },
	INVTYPE_BODY          = { 4 },
	INVTYPE_CHEST         = { 5 },
	INVTYPE_ROBE          = { 5 },
	INVTYPE_WAIST         = { 6 },
	INVTYPE_LEGS          = { 7 },
	INVTYPE_FEET          = { 8 },
	INVTYPE_WRIST         = { 9 },
	INVTYPE_HAND          = { 10 },
	INVTYPE_FINGER        = { 11, 12 },
	INVTYPE_TRINKET       = { 13, 14 },
	INVTYPE_CLOAK         = { 15 },
	INVTYPE_WEAPON        = { 16, 17 },
	INVTYPE_WEAPONMAINHAND = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 },
	INVTYPE_SHIELD        = { 17 },
	INVTYPE_HOLDABLE      = { 17 },
	INVTYPE_2HWEAPON      = { 16, 17 },
	INVTYPE_RANGED        = { 18 },
	INVTYPE_RANGEDRIGHT   = { 18 },
	INVTYPE_THROWN        = { 18 },
	INVTYPE_RELIC         = { 18 },
}
PLS.SLOTS_FOR = SLOTS_FOR

local function EquipLocOf(link, itemID)
	if link then
		local loc = select(9, GetItemInfo(link))
		if loc and loc ~= "" then return loc end
	end
	if itemID then
		local loc = select(9, GetItemInfo(itemID))
		if loc and loc ~= "" then return loc end
	end
	return nil
end

-- Lowest item in any of the competing slots, as (item level, quality).
-- Rings, trinkets and weapons have two competing slots: both are checked and the
-- lower one is used, so an empty slot makes any item for that slot an upgrade.
local function WorstSlot(gear, slots)
	if not gear or not gear.slots then return nil end
	local worstIlvl, worstQ
	for _, slot in ipairs(slots) do
		local ilvl = gear.slots[slot]
		if ilvl then
			local q = (gear.quals and gear.quals[slot]) or 0
			if not worstIlvl or ilvl < worstIlvl or (ilvl == worstIlvl and q < worstQ) then
				worstIlvl, worstQ = ilvl, q
			end
		elseif gear.links then
			if gear.links[slot] == nil then
				-- 空槽：空着的戒指/饰品槽视为 0，任何该部位物品都算提升
				return 0, 0
			end
			-- 该槽位有物品但物品信息还没缓存，先不对比，等数据到了再判断
			return nil
		end
	end
	if worstIlvl == nil then
		-- nothing equipped there: an item always counts as an upgrade
		if gear.count and gear.count > 0 then return 0, 0 end
		return nil
	end
	return worstIlvl, worstQ or 0
end
PLS.WorstSlot = WorstSlot

-- 新物品 (ilvl, q) 是否比身上该部位的物品更好：
-- 装等更高才更好；装等相同时，品质更高才更好（同装等蓝装换紫装算提升）。
-- delta 为设置里“需要的装等差”，沿用原来的严格大于规则；delta == 0 时允许同装等拼品质。
local function Beats(itemIlvl, itemQ, slotIlvl, slotQ, delta)
	delta = delta or 0
	if itemIlvl > slotIlvl + delta then return true end
	if delta == 0 and itemIlvl == slotIlvl and (itemQ or 0) > (slotQ or 0) then return true end
	return false
end

local function ItemQualityOf(link, itemID, fallback)
	if link and link ~= "" then
		local _, _, q = GetItemInfo(link)
		if q then return q end
	end
	if itemID then
		local _, _, q = GetItemInfo(itemID)
		if q then return q end
	end
	return fallback or 1
end

function PLS:AssistEnabled(what)
	local db = self:DB()
	if not db or db.assist == false then return false end
	if what == "ask" then return db.askWin ~= false end
	if what == "offer" then return db.offerLoot ~= false end
	if what == "inspect" then return db.inspect ~= false end
	return true
end

function PLS:AssistDelta()
	local d = tonumber(self:DB().ilvlDelta) or 0
	if d < 0 then d = 0 end
	return d
end

-- Best group member for an item: the one gaining the most item levels, then quality.
function PLS:BestCandidates(rec, slots, itemIlvl, itemQ, delta)
	local me = self:PlayerName()
	local list = {}
	for _, unit in ipairs(Gear:GroupUnits()) do
		local name = UnitName(unit)
		if name and name ~= me then
			local worst, worstQ = WorstSlot(Gear:For(name), slots)
			if worst and Beats(itemIlvl, itemQ, worst, worstQ, delta or 0) then
				list[#list + 1] = { name = name, ilvl = worst, q = worstQ,
					gain = itemIlvl - worst, qgain = (itemQ or 0) - (worstQ or 0) }
			end
		end
	end
	table.sort(list, function(a, b)
		if a.gain ~= b.gain then return a.gain > b.gain end
		return (a.qgain or 0) > (b.qgain or 0)
	end)
	return list
end

-- Returns { kind = "ask"|"offer", target = name, my = ilvl, myQ = q, theirs = ilvl, theirsQ = q,
--           item = ilvl, itemQ = q }
function PLS:Advice(rec)
	if not rec or rec.test or rec.itemID == nil then return nil end
	local link = rec.link
	local loc = EquipLocOf(link, rec.itemID)
	if not loc then return nil end
	local slots = SLOTS_FOR[loc]
	if not slots then return nil end
	local itemIlvl = rec.ilvl or (select(4, GetItemInfo(rec.itemID)))
	if not itemIlvl or itemIlvl <= 0 then return nil end
	local itemQ = ItemQualityOf(link, rec.itemID, rec.quality)
	local delta = self:AssistDelta()
	local me = self:PlayerName()

	if me ~= rec.owner then
		-- can I ask the looter for it?
		if not self:AssistEnabled("ask") then return nil end
		if not rec.owner or rec.owner == "" then return nil end
		if rec.ownerList and #rec.ownerList > 1 then return nil end
		local mine = Gear:For(me)
		if not mine then return nil end
		local myWorst, myQ = WorstSlot(mine, slots)
		if myWorst == nil then return nil end
		if not Beats(itemIlvl, itemQ, myWorst, myQ, delta) then return nil end
		local theirs = Gear:For(rec.owner)
		if not theirs then
			if self:AssistEnabled("inspect") and Gear.Ensure then Gear:Ensure(rec.owner) end
			return nil
		end
		local theirWorst, theirQ = WorstSlot(theirs, slots)
		if theirWorst == nil then return nil end
		-- 对拾取者自己也有提升（含同装等更高品质）时就不去向他要
		if Beats(itemIlvl, itemQ, theirWorst, theirQ, 0) then return nil end
		return { kind = "ask", target = rec.owner, item = itemIlvl, itemQ = itemQ,
			my = myWorst, myQ = myQ, theirs = theirWorst, theirsQ = theirQ }
	end

	-- offer my own loot to whoever needs it most
	if not self:AssistEnabled("offer") then return nil end
	if rec.ownerList and #rec.ownerList > 1 then return nil end
	local mine = Gear:For(me)
	if not mine then return nil end
	local myWorst, myQ = WorstSlot(mine, slots)
	if myWorst == nil then return nil end
	-- 对我来说也是提升（含同装等更高品质）就自己留着
	if Beats(itemIlvl, itemQ, myWorst, myQ, 0) then return nil end
	local list = {}
	for _, c in ipairs(self:BestCandidates(rec, slots, itemIlvl, itemQ, delta)) do
		if #list < 3 then list[#list + 1] = c end
	end
	if #list == 0 then
		if self:AssistEnabled("inspect") and Gear.ScanGroup then Gear:ScanGroup(false) end
		return nil
	end
	local best = list[1]
	return { kind = "offer", target = best.name, item = itemIlvl, itemQ = itemQ,
		my = myWorst, myQ = myQ, theirs = best.ilvl, theirsQ = best.q, list = list }
end

-- Always the real item link, so the receiver sees the proper name and tooltip.
local function LinkFor(rec)
	if rec.link and rec.link ~= "" then return rec.link end
	if rec.itemID then
		return "|Hitem:" .. rec.itemID .. ":0:0:0:0:0:0:0|h[" .. (rec.name or PLS.ML("[item]")) .. "]|h"
	end
	return ""
end

local function Send(msg, channel, target)
	if not msg or msg == "" then return false end
	if channel == "WHISPER" then
		if not target or target == "" then return false end
		SendChatMessage(msg, "WHISPER", nil, target)
		return true
	end
	local ch = PLS:GroupChannel()
	if not ch then return false end
	SendChatMessage(msg, ch)
	return true
end

-- Sends the ask/offer message for a card. For an offer, `who` overrides which
-- candidate receives the whisper (picked from the candidate list by the player).
-- Returns true when something was sent.
function PLS:SendAdvice(rec, advice, who)
	advice = advice or self:Advice(rec)
	if not advice then return false end
	local target = advice.target
	local theirs = advice.theirs
	if advice.kind == "offer" and who and who ~= "" and advice.list then
		for _, c in ipairs(advice.list) do
			if c.name == who then
				target = c.name
				theirs = c.ilvl
				break
			end
		end
	end
	local link = LinkFor(rec)
	local itemQ = advice.itemQ or 1
	local qName = PLS.ML(PLS.QUALITY_NAMES[itemQ + 1] or tostring(itemQ))
	local msg
	if advice.kind == "ask" then
		if advice.item == advice.my then
			-- 同装等，靠品质更高算提升
			msg = PLS.ML("Hi %s, can I have %s? Same item level (%d), but %s quality is an upgrade for me.",
				target, link, math.floor(advice.item + 0.5), qName)
		else
			msg = PLS.ML("Hi %s, can I have %s? It is an upgrade for me (ilvl %d vs %d).",
				target, link, math.floor(advice.item + 0.5), math.floor(advice.my + 0.5))
		end
	else
		if advice.item == (theirs or 0) then
			msg = PLS.ML("%s, this %s is an upgrade for you (same item level %d, %s quality). Do you want it?",
				target, link, math.floor(advice.item + 0.5), qName)
		else
			msg = PLS.ML("%s, this %s is an upgrade for you (ilvl %d vs your %d). Do you want it?",
				target, link, math.floor(advice.item + 0.5), math.floor((theirs or 0) + 0.5))
		end
	end
	-- 索要一律私聊（在公共频道讨装备不礼貌）；渠道设置只作用于送出
	-- 只发一个频道，不重复广播：私聊发了就不再发队伍，队伍/团队发了就不再私聊
	local mode = (advice.kind == "ask") and "whisper" or (self:DB().askChannel or "whisper")
	local sent
	if mode == "group" then
		sent = Send(msg, "GROUP")
	else
		sent = Send(msg, "WHISPER", target)
	end
	if sent then
		self:Say(PLS.L("Sent to %s", target))
	else
		self:Say(PLS.L("Could not find a whisper target"))
	end
	return sent
end

function PLS:AssistGroupChanged()
	if self:AssistEnabled("inspect") and Gear.ScanGroup then
		Gear:ScanGroup(false)
	end
end
