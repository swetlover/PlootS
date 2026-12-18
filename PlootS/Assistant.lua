-- PlootS: "who needs this" assistant.
--
-- Compares item level only. For each loot card it answers one of two questions:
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

-- Lowest item level the player has in any of the competing slots (0 = empty slot).
local function WorstSlot(gear, slots)
	if not gear or not gear.slots then return nil end
	local worst
	for _, slot in ipairs(slots) do
		local ilvl = gear.slots[slot]
		if ilvl then
			if not worst or ilvl < worst then worst = ilvl end
		end
	end
	if worst == nil then
		-- nothing equipped there: an item always counts as an upgrade
		if gear.count and gear.count > 0 then return 0 end
		return nil
	end
	return worst
end
PLS.WorstSlot = WorstSlot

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

-- Best group member for an item: the one gaining the most item levels.
function PLS:BestCandidates(rec, slots, itemIlvl)
	local me = self:PlayerName()
	local list = {}
	for _, unit in ipairs(Gear:GroupUnits()) do
		local name = UnitName(unit)
		if name and name ~= me then
			local worst = WorstSlot(Gear:For(name), slots)
			if worst then
				list[#list + 1] = { name = name, ilvl = worst, gain = itemIlvl - worst }
			end
		end
	end
	table.sort(list, function(a, b) return a.gain > b.gain end)
	return list
end

-- Returns { kind = "ask"|"offer", target = name, my = ilvl, theirs = ilvl, item = ilvl }
function PLS:Advice(rec)
	if not rec or rec.test or rec.itemID == nil then return nil end
	local link = rec.link
	local loc = EquipLocOf(link, rec.itemID)
	if not loc then return nil end
	local slots = SLOTS_FOR[loc]
	if not slots then return nil end
	local itemIlvl = rec.ilvl or (select(4, GetItemInfo(rec.itemID)))
	if not itemIlvl or itemIlvl <= 0 then return nil end
	local delta = self:AssistDelta()
	local me = self:PlayerName()

	if me ~= rec.owner then
		-- can I ask the looter for it?
		if not self:AssistEnabled("ask") then return nil end
		if not rec.owner or rec.owner == "" then return nil end
		if rec.ownerList and #rec.ownerList > 1 then return nil end
		local mine = Gear:For(me)
		if not mine then return nil end
		local myWorst = WorstSlot(mine, slots)
		if myWorst == nil then return nil end
		if itemIlvl <= myWorst + delta then return nil end
		local theirs = Gear:For(rec.owner)
		if not theirs then
			if self:AssistEnabled("inspect") and Gear.Ensure then Gear:Ensure(rec.owner) end
			return nil
		end
		local theirWorst = WorstSlot(theirs, slots)
		if theirWorst == nil then return nil end
		if itemIlvl >= theirWorst then return nil end
		return { kind = "ask", target = rec.owner, item = itemIlvl, my = myWorst, theirs = theirWorst }
	end

	-- offer my own loot to whoever needs it most
	if not self:AssistEnabled("offer") then return nil end
	if rec.ownerList and #rec.ownerList > 1 then return nil end
	local mine = Gear:For(me)
	if not mine then return nil end
	local myWorst = WorstSlot(mine, slots)
	if myWorst == nil then return nil end
	if itemIlvl >= myWorst then return nil end
	local list = {}
	for _, c in ipairs(self:BestCandidates(rec, slots, itemIlvl)) do
		if c.gain > delta and #list < 3 then list[#list + 1] = c end
	end
	if #list == 0 then
		if self:AssistEnabled("inspect") and Gear.ScanGroup then Gear:ScanGroup(false) end
		return nil
	end
	local best = list[1]
	return { kind = "offer", target = best.name, item = itemIlvl, my = myWorst,
		theirs = best.ilvl, list = list }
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
	local msg
	if advice.kind == "ask" then
		msg = PLS.ML("Hi %s, can I have %s? It is an upgrade for me (ilvl %d vs %d).",
			target, link, math.floor(advice.item + 0.5), math.floor(advice.my + 0.5))
	else
		msg = PLS.ML("%s, this %s is an upgrade for you (ilvl %d vs your %d). Do you want it?",
			target, link, math.floor(advice.item + 0.5), math.floor((theirs or 0) + 0.5))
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
