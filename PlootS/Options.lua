-- PlootS: settings window and the minimap button (3.3.5a API only).
--
-- Everything the slash commands can change is exposed here; the minimap button opens the
-- board on left click and this window on right click.

PlootS = PlootS or {}
local PLS = PlootS

local WHITE = "Interface\\Buttons\\WHITE8X8"

local f
local minimapBtn
local statusText
local controls = {}

local function Solid(parent, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetTexture(WHITE)
	return t
end

local function SetC(tex, c, a)
	tex:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
end

local function DB() return PLS:DB() end

-------------------------------------------------------------------------------
-- widgets
-------------------------------------------------------------------------------

local function Text(x, y, color, font)
	local fs = f:CreateFontString(nil, "OVERLAY", font or "GameFontNormalSmall")
	fs:SetPoint("TOPLEFT", x, y)
	fs:SetJustifyH("LEFT")
	if color then fs:SetTextColor(color[1], color[2], color[3]) end
	return fs
end

local function MakeHeader(y, key)
	local fs = Text(14, y, PLS.P.gold, "GameFontNormal")
	fs:SetText(PLS.L(key))
	return fs
end

local function MakeFlat(width, height, x, y, onClick, tip)
	local b = CreateFrame("Button", nil, f)
	b:SetSize(width, height or 20)
	b:SetPoint("TOPLEFT", x, y)
	b.bg = Solid(b, "BACKGROUND")
	b.bg:SetAllPoints(b)
	SetC(b.bg, PLS.P.btn)
	b.top = Solid(b, "ARTWORK")
	b.top:SetHeight(1)
	b.top:SetPoint("TOPLEFT", 0, 0)
	b.top:SetPoint("TOPRIGHT", 0, 0)
	b.top:SetVertexColor(1, 1, 1, 0.05)
	b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	b.label:SetPoint("CENTER", 0, 0)
	b.label:SetWidth(width - 8)
	b.label:SetJustifyH("CENTER")
	b.label:SetWordWrap(false)
	b.label:SetTextColor(PLS.P.text[1], PLS.P.text[2], PLS.P.text[3])
	b:SetScript("OnClick", onClick or function() end)
	b:SetScript("OnEnter", function(self)
		SetC(self.bg, PLS.P.btnHov)
		if self.tip then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self)
		SetC(self.bg, PLS.P.btn)
		GameTooltip:Hide()
	end)
	if tip then b.tip = PLS.L(tip) end
	return b
end

local function MakeToggle(x, y, width, labelKey, get, set, tip)
	local b = MakeFlat(width, 20, x, y, function()
		set(not get())
		PLS:RefreshConfig()
	end, tip)
	b.key = labelKey
	b.get = get
	b.kind = "toggle"
	controls[#controls + 1] = b
	return b
end

local function MakeCycle(x, y, width, labelKey, options, get, set, noteKey)
	local b = MakeFlat(width, 20, x, y, function()
		local cur, idx = get(), 1
		for i, opt in ipairs(options) do
			if opt[1] == cur then idx = i break end
		end
		idx = idx % #options + 1
		set(options[idx][1])
		PLS:RefreshConfig()
	end)
	-- 悬浮时列出全部可选值，免得不知道还能切到哪些
	b:SetScript("OnEnter", function(self)
		SetC(self.bg, PLS.P.btnHov)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(PLS.L(labelKey), 1, 1, 1)
		local cur = get()
		for _, opt in ipairs(options) do
			local on = (opt[1] == cur)
			if on then
				GameTooltip:AddLine("> " .. PLS.L(opt[2]), 1, 0.82, 0.28, true)
			else
				GameTooltip:AddLine("   " .. PLS.L(opt[2]), 0.7, 0.7, 0.7, true)
			end
		end
		if noteKey then
			GameTooltip:AddLine(PLS.L(noteKey), 0.6, 0.6, 0.6)
		end
		GameTooltip:AddLine(PLS.L("Click to switch"), 0.55, 0.55, 0.55)
		GameTooltip:Show()
	end)
	b.key = labelKey
	b.get = get
	b.options = options
	b.kind = "cycle"
	controls[#controls + 1] = b
	return b
end

local function MakeSlider(x, y, width, labelKey, minV, maxV, step, get, set, fmt)
	local fs = Text(x, y, PLS.P.muted)
	fs:SetWidth(width - 60)
	fs:SetText(PLS.L(labelKey))

	local val = Text(x + width - 46, y, PLS.P.text)
	val:SetJustifyH("RIGHT")
	val:SetWidth(46)

	local s = CreateFrame("Slider", nil, f)
	s:SetOrientation("HORIZONTAL")
	s:SetWidth(width - 60)
	s:SetHeight(14)
	s:SetPoint("TOPLEFT", x, y - 17)
	s:SetMinMaxValues(minV, maxV)
	s:SetValueStep(step)
	s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
	-- GetThumbTexture is not guaranteed on every 3.3.5a build; the default size is fine.
	if s.GetThumbTexture then
		local thumb = s:GetThumbTexture()
		if thumb and thumb.SetSize then thumb:SetSize(12, 20) end
	end
	local bg = s:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture("Interface\\Buttons\\UI-SliderBar-Background")
	bg:SetPoint("LEFT", 0, 0)
	bg:SetPoint("RIGHT", 0, 0)
	bg:SetHeight(8)
	bg:SetVertexColor(1, 1, 1, 0.55)
	s.mute = true
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", function(self, delta)
		self:SetValue((self:GetValue() or minV) + (delta > 0 and step or -step))
	end)
	s:SetScript("OnValueChanged", function(self, v)
		if self.mute then return end
		local stepped = math.floor((v / step) + 0.5) * step
		set(stepped)
		val:SetText(fmt and fmt(stepped) or tostring(stepped))
	end)
	controls[#controls + 1] = { kind = "slider", slider = s, valueText = val, get = get, fmt = fmt }
	return s
end

-------------------------------------------------------------------------------
-- refresh
-------------------------------------------------------------------------------

-- 扫描状态：有多少队友已经拿到装备数据；没有数据时给出原因提示
function PLS:RefreshScanStatus()
	-- 总览窗口独立于设置窗，先刷新它（未打开时内部会直接返回）
	if PLS.RefreshGearSummary then PLS:RefreshGearSummary() end
	if not statusText then return end
	if not PLS.Gear or not PLS.Gear.GroupUnits then
		statusText:SetText("")
		return
	end
	local units = PLS.Gear:GroupUnits()
	local have = 0
	for _, unit in ipairs(units) do
		local name = UnitName(unit)
		if name and PLS.Gear:For(name) then have = have + 1 end
	end
	local text
	if #units == 0 then
		text = PLS.L("No group members to scan")
	else
		text = PLS.L("%d of %d group members scanned", have, #units)
		if have < #units then
			text = text .. "\n" .. PLS.L("No data: the player must be online, in the same zone and within 10 yards of you.")
		end
	end
	statusText:SetText(text)
end

-------------------------------------------------------------------------------
-- group gear summary: who is scanned, what they average, and why not
-------------------------------------------------------------------------------

local gearFrame, gearScroll, gearContent, gearSlider
local gearRows = {}
local gearFooter

-- 和 MRT 一样：每人一行，姓名 + 平均装等 + 17 个部位的图标（图标下方标装等）
local ROW_H   = 40
local ICON    = 20
local IGAP    = 2
local NAME_W  = 100
local AVG_W   = 44
local ROW_X   = 8
local ICON_X  = ROW_X + NAME_W + AVG_W + 6
local GEAR_W  = ICON_X + 17 * (ICON + IGAP) + 10
local MAX_ROWS = 10

-- 角色面板的部位的显示顺序（跳过衬衫 4、战袍 19）
local SLOT_ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }

local function ClassColorOf(name)
	local r, g, b = PLS:ClassColor(name)
	return r, g, b
end

local function ScanBlockReason(unit)
	if not UnitExists(unit) then return PLS.L("offline") end
	if UnitIsConnected and not UnitIsConnected(unit) then return PLS.L("offline") end
	local G = PLS.Gear
	if G.pending then
		for _, p in pairs(G.pending) do
			if p.name == UnitName(unit) then return PLS.L("scanning...") end
		end
	end
	if G.blocked and G.blocked[UnitName(unit) or ""] then return PLS.L("out of range (10 yards)") end
	if CanInspect and not CanInspect(unit, false) then return PLS.L("cannot be inspected") end
	return PLS.L("waiting to scan")
end

local function GearRow(i)
	local row = gearRows[i]
	if row then return row end
	row = CreateFrame("Frame", nil, gearContent)
	row:SetHeight(ROW_H)

	row.avg = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.avg:SetPoint("LEFT", ROW_X + NAME_W, 0)
	row.avg:SetWidth(AVG_W)
	row.avg:SetJustifyH("RIGHT")

	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.name:SetPoint("LEFT", ROW_X, 0)
	row.name:SetWidth(NAME_W)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)

	row.reason = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.reason:SetPoint("LEFT", ICON_X, 0)
	row.reason:SetWidth(GEAR_W - ICON_X - 10)
	row.reason:SetJustifyH("LEFT")
	row.reason:SetWordWrap(false)
	row.reason:SetTextColor(PLS.P.dim[1], PLS.P.dim[2], PLS.P.dim[3])
	row.reason:Hide()

	row.icons = {}
	for k = 1, #SLOT_ORDER do
		local b = CreateFrame("Button", nil, row)
		b:SetSize(ICON, ICON)
		b:SetPoint("TOPLEFT", ICON_X + (k - 1) * (ICON + IGAP), -6)
		b.border = Solid(b, "BACKGROUND")
		b.border:SetAllPoints(b)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 1, -1)
		b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		-- 小一号 + 描边，避免数字压在图标上显得过大
		b.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 8, "OUTLINE")
		b.text:SetPoint("TOP", b, "BOTTOM", 0, 1)
		b.text:SetJustifyH("CENTER")
		b:SetScript("OnEnter", function(self)
			if not self.link then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetHyperlink(self.link)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		row.icons[k] = b
	end

	gearRows[i] = row
	return row
end

local function UpdateGearRow(row, unit, name, rec)
	local r, g, b = ClassColorOf(name)
	if unit == "player" then
		row.name:SetText(PLS.ShortName(name, 10))
		row.name:SetTextColor(1.0, 0.82, 0.28)
	else
		row.name:SetText(PLS.ShortName(name, 12))
		row.name:SetTextColor(r, g, b)
	end

	if rec then
		row.avg:SetText(string.format("%.1f", rec.avg or 0))
		row.avg:SetTextColor(1.0, 0.82, 0.28)
		row.reason:Hide()
	else
		row.avg:SetText("--")
		row.avg:SetTextColor(PLS.P.dim[1], PLS.P.dim[2], PLS.P.dim[3])
		row.reason:SetText(PLS.L("not scanned") .. " (" .. ScanBlockReason(unit) .. ")")
		row.reason:Show()
	end

	for k, slot in ipairs(SLOT_ORDER) do
		local btn = row.icons[k]
		local link = rec and rec.links and rec.links[slot] or nil
		if rec then
			btn:Show()
			btn.link = link
			if link then
				local _, _, quality, ilvl, _, _, _, _, _, icon = GetItemInfo(link)
				local qr, qg, qb = GetItemQualityColor(quality or 1)
				qr, qg, qb = qr or 1, qg or 1, qb or 1
				btn.border:SetVertexColor(qr, qg, qb, 0.75)
				btn.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
				btn.icon:Show()
				local num = ilvl and math.floor(ilvl + 0.5) or nil
				btn.text:SetText(num and tostring(num) or "")
				btn.text:SetTextColor(qr, qg, qb)
			else
				btn.border:SetVertexColor(1, 1, 1, 0.06)
				btn.icon:Hide()
				btn.text:SetText("")
			end
		else
			btn:Hide()
			btn.link = nil
		end
	end
end

function PLS:RefreshGearSummary()
	if not gearFrame or not gearFrame:IsShown() then return end
	local G = PLS.Gear
	if not G then return end
	local units = { "player" }
	for _, u in ipairs(G:GroupUnits()) do units[#units + 1] = u end

	local n = 0
	for _, unit in ipairs(units) do
		local name = UnitName(unit)
		if name then
			n = n + 1
			local row = GearRow(n)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 0, -(n - 1) * ROW_H)
			row:SetWidth(GEAR_W - 14)
			UpdateGearRow(row, unit, name, G:For(name))
			row:Show()
		end
	end
	for j = n + 1, #gearRows do gearRows[j]:Hide() end

	gearContent:SetHeight(math.max(1, n * ROW_H))
	gearFrame:SetHeight(32 + math.min(math.max(n, 1), MAX_ROWS) * ROW_H + 28)

	local view = (gearScroll:GetHeight()) or 0
	if type(view) ~= "number" then view = 0 end
	local maxScroll = math.max(0, n * ROW_H - view)
	if gearSlider then
		gearSlider:SetMinMaxValues(0, maxScroll)
		if maxScroll > 0 then gearSlider:Show() else gearSlider:Hide() end
		local cur = gearScroll:GetVerticalScroll() or 0
		if type(cur) ~= "number" then cur = 0 end
		if cur > maxScroll then cur = maxScroll end
		gearScroll:SetVerticalScroll(cur)
		gearSlider:SetValue(cur)
	end
	if gearFooter then
		if n == 0 then
			gearFooter:SetText(PLS.L("No group members to scan"))
		else
			gearFooter:SetText(PLS.L("%d members, scroll with the mouse wheel", n))
		end
	end
end

function PLS:OpenGearSummary()
	if not gearFrame then
		local fr = CreateFrame("Frame", "PlootSGearFrame", UIParent)
		fr:SetWidth(GEAR_W)
		fr:SetHeight(32 + ROW_H + 28)
		fr:SetFrameStrata("FULLSCREEN_DIALOG")
		fr:SetToplevel(true)
		fr:SetClampedToScreen(true)
		fr:SetMovable(true)
		fr:EnableMouse(true)
		fr:SetPoint("CENTER", 0, 60)
		fr:RegisterForDrag("LeftButton")
		fr:SetScript("OnDragStart", function(self) self:StartMoving() end)
		fr:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
		fr:Hide()
		tinsert(UISpecialFrames, "PlootSGearFrame")

		for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
			local e = Solid(fr, "BORDER")
			if side == "TOP" then
				e:SetHeight(1) e:SetPoint("TOPLEFT", 0, 0) e:SetPoint("TOPRIGHT", 0, 0)
			elseif side == "BOTTOM" then
				e:SetHeight(1) e:SetPoint("BOTTOMLEFT", 0, 0) e:SetPoint("BOTTOMRIGHT", 0, 0)
			elseif side == "LEFT" then
				e:SetWidth(1) e:SetPoint("TOPLEFT", 0, 0) e:SetPoint("BOTTOMLEFT", 0, 0)
			else
				e:SetWidth(1) e:SetPoint("TOPRIGHT", 0, 0) e:SetPoint("BOTTOMRIGHT", 0, 0)
			end
			e:SetVertexColor(0.55, 0.46, 0.28, 0.60)
		end

		local bg = Solid(fr, "BACKGROUND")
		bg:SetPoint("TOPLEFT", 1, -1)
		bg:SetPoint("BOTTOMRIGHT", -1, 1)
		SetC(bg, PLS.P.bg)

		local head = Solid(fr, "ARTWORK")
		head:SetPoint("TOPLEFT", 1, -1)
		head:SetPoint("TOPRIGHT", -1, -1)
		head:SetHeight(30)
		SetC(head, PLS.P.head)

		local title = fr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		title:SetPoint("TOPLEFT", 12, -15)
		title:SetText(PLS.L("Group gear"))
		title:SetTextColor(PLS.P.gold[1], PLS.P.gold[2], PLS.P.gold[3])

		local close = CreateFrame("Button", nil, fr)
		close:SetSize(22, 22)
		close:SetPoint("TOPRIGHT", -1, -1)
		close.label = close:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		close.label:SetPoint("CENTER")
		close.label:SetText("X")
		close.label:SetTextColor(PLS.P.muted[1], PLS.P.muted[2], PLS.P.muted[3])
		close:SetScript("OnClick", function() fr:Hide() end)

		-- 发送装等到队伍/团队频道（每人一行，大团自动延时），扁平风格与设置面板一致
		local send = CreateFrame("Button", nil, fr)
		send:SetHeight(20)
		send.bg = Solid(send, "BACKGROUND")
		send.bg:SetAllPoints(send)
		SetC(send.bg, PLS.P.btn)
		send.top = Solid(send, "ARTWORK")
		send.top:SetHeight(1)
		send.top:SetPoint("TOPLEFT", 0, 0)
		send.top:SetPoint("TOPRIGHT", 0, 0)
		send.top:SetVertexColor(1, 1, 1, 0.05)
		send.label = send:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		send.label:SetPoint("CENTER", 0, 0)
		send.label:SetText(PLS.L("Send item levels"))
		send.label:SetTextColor(PLS.P.text[1], PLS.P.text[2], PLS.P.text[3])
		send:SetWidth(math.max(64, (send.label:GetStringWidth() or 0) + 20))
		send:SetPoint("TOPRIGHT", -28, -5)
		send:SetFrameLevel(fr:GetFrameLevel() + 5)
		send:SetScript("OnClick", function() PLS:SendGearReport() end)
		send:SetScript("OnEnter", function(self)
			SetC(self.bg, PLS.P.btnHov)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(PLS.L("Send each member's item level to group chat, one per line. Large groups are sent with a delay to avoid being rate-limited."), 1, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		send:SetScript("OnLeave", function(self)
			SetC(self.bg, PLS.P.btn)
			GameTooltip:Hide()
		end)

		gearScroll = CreateFrame("ScrollFrame", nil, fr)
		gearScroll:SetPoint("TOPLEFT", 1, -32)
		gearScroll:SetPoint("BOTTOMRIGHT", -12, 28)
		gearScroll:EnableMouseWheel(true)
		gearScroll:SetScript("OnMouseWheel", function(self, delta)
			local cur = self:GetVerticalScroll() or 0
			if type(cur) ~= "number" then cur = 0 end
			local maxScroll = 0
			if gearSlider then
				local _, hi = gearSlider:GetMinMaxValues()
				maxScroll = tonumber(hi) or 0
			end
			cur = cur - (delta or 0) * ROW_H * 2
			if cur < 0 then cur = 0 end
			if cur > maxScroll then cur = maxScroll end
			self:SetVerticalScroll(cur)
			if gearSlider then gearSlider:SetValue(cur) end
		end)

		gearContent = CreateFrame("Frame", nil, gearScroll)
		gearContent:SetWidth(GEAR_W - 14)
		gearContent:SetHeight(1)
		gearScroll:SetScrollChild(gearContent)

		local track = Solid(fr, "ARTWORK")
		track:SetPoint("TOPRIGHT", -5, -34)
		track:SetPoint("BOTTOMRIGHT", -5, 30)
		track:SetWidth(6)
		track:SetVertexColor(1, 1, 1, 0.05)

		gearSlider = CreateFrame("Slider", "PlootSGearSlider", fr)
		gearSlider:SetOrientation("VERTICAL")
		gearSlider:SetWidth(6)
		gearSlider:SetPoint("TOPRIGHT", -5, -34)
		gearSlider:SetPoint("BOTTOMRIGHT", -5, 30)
		gearSlider:SetThumbTexture(WHITE)
		local thumb = gearSlider:GetThumbTexture()
		if type(thumb) == "table" then
			thumb:SetSize(6, 28)
			thumb:SetVertexColor(PLS.P.gold[1], PLS.P.gold[2], PLS.P.gold[3], 0.55)
		end
		gearSlider:SetMinMaxValues(0, 0)
		gearSlider:SetValueStep(1)
		gearSlider:SetValue(0)
		gearSlider:SetScript("OnValueChanged", function(self, v)
			if not v or type(v) ~= "number" or not gearScroll then return end
			gearScroll:SetVerticalScroll(v)
		end)
		gearSlider:Hide()

		gearFooter = fr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		gearFooter:SetPoint("BOTTOMLEFT", 12, 9)
		gearFooter:SetJustifyH("LEFT")
		gearFooter:SetTextColor(PLS.P.dim[1], PLS.P.dim[2], PLS.P.dim[3])

		fr:SetScript("OnShow", function() PLS:RefreshGearSummary() end)
		gearFrame = fr
	end
	gearFrame:Show()
	PLS:RefreshGearSummary()
	-- 打开面板时触发一次节流扫描，数据到达后会自动刷新面板
	if PLS.AssistEnabled and PLS:AssistEnabled("inspect") and PLS.Gear and PLS.Gear.ScanGroup then
		PLS.Gear:ScanGroup(false)
	end
end

-- 把已扫描到的队友装等发到队伍/团队频道，每人一行。
-- 25 人等大团用延时逐条发送，避免触发客户端发言限速。
local GEAR_REPORT_GAP = 0.55  -- 每条聊天消息之间的间隔（秒）

function PLS:SendGearReport()
	local G = self.Gear
	if not G then return end
	local channel = self:GroupChannel()
	if not channel then
		self:Say(self.L("You are not in a group."))
		return
	end
	if self.gearReportBusy then return end  -- 正在发送，忽略重复点击

	-- 收集已扫描到装等的队员（含自己）
	local units = { "player" }
	for _, u in ipairs(G:GroupUnits()) do units[#units + 1] = u end
	local lines = {}
	for _, unit in ipairs(units) do
		local name = UnitName(unit)
		if name then
			local rec = G:For(name)
			if rec and rec.avg then
				lines[#lines + 1] = name .. ": " .. string.format("%.1f", rec.avg)
			end
		end
	end
	if #lines == 0 then
		self:Say(self.L("No gear data scanned yet."))
		return
	end

	-- 团队里按小队（1→8）排序，输出更整齐；小队保持原顺序
	if self:InRaid() then
		local subgroup = {}
		for i = 1, GetNumRaidMembers() do
			local nm, _, grp = GetRaidRosterInfo(i)
			if nm then subgroup[nm] = grp or 1 end
		end
		table.sort(lines, function(a, b)
			local na = a:match("^(.-): ") or a
			local nb = b:match("^(.-): ") or b
			local ga, gb = subgroup[na] or 99, subgroup[nb] or 99
			if ga ~= gb then return ga < gb end
			return na < nb
		end)
	end

	self.gearReportBusy = true
	self:Say(self.L("Sending item levels..."))

	-- 表头 + 每人一行，逐条延时发送
	local queue = { PLS.ML("Group member item levels") }
	for _, l in ipairs(lines) do queue[#queue + 1] = l end
	local idx = 0
	local function step()
		idx = idx + 1
		local msg = queue[idx]
		if msg then
			pcall(SendChatMessage, msg, channel)
			self:After(GEAR_REPORT_GAP, step)
		else
			self.gearReportBusy = nil
		end
	end
	step()
end

function PLS:RefreshConfig()
	if not f or not f:IsShown() then return end
	for _, c in ipairs(controls) do
		if c.kind == "slider" then
			local v = c.get and c.get() or 0
			c.slider.mute = true
			c.slider:SetValue(v)
			c.slider.mute = false
			c.valueText:SetText(c.fmt and c.fmt(v) or tostring(v))
		elseif c.kind == "cycle" then
			local text
			for _, opt in ipairs(c.options) do
				if opt[1] == c.get() then text = PLS.L(opt[2]) break end
			end
			c.label:SetText(PLS.L(c.key) .. ": < " .. tostring(text or "?") .. " >")
		else
			c.label:SetText(PLS.L(c.key) .. ": " .. PLS.L(c.get() and "On" or "Off"))
		end
	end
	if minimapBtn then
		if DB().minimap then minimapBtn:Show() else minimapBtn:Hide() end
	end
	PLS:RefreshScanStatus()
end

function PLS:OpenConfig()
	if not f then CreateConfig() end
	PLS:RefreshConfig()
	f:Show()
end

-------------------------------------------------------------------------------
-- the window
-------------------------------------------------------------------------------

function CreateConfig()
	local W = 420
	f = CreateFrame("Frame", "PlootSOptionsFrame", UIParent)
	f:SetWidth(W)
	f:SetHeight(490)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:SetPoint("CENTER")
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	f:Hide()
	tinsert(UISpecialFrames, "PlootSOptionsFrame")

	for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local e = Solid(f, "BORDER")
		if side == "TOP" then
			e:SetHeight(1) e:SetPoint("TOPLEFT", 0, 0) e:SetPoint("TOPRIGHT", 0, 0)
		elseif side == "BOTTOM" then
			e:SetHeight(1) e:SetPoint("BOTTOMLEFT", 0, 0) e:SetPoint("BOTTOMRIGHT", 0, 0)
		elseif side == "LEFT" then
			e:SetWidth(1) e:SetPoint("TOPLEFT", 0, 0) e:SetPoint("BOTTOMLEFT", 0, 0)
		else
			e:SetWidth(1) e:SetPoint("TOPRIGHT", 0, 0) e:SetPoint("BOTTOMRIGHT", 0, 0)
		end
		e:SetVertexColor(0.55, 0.46, 0.28, 0.60)
	end

	local bg = Solid(f, "BACKGROUND")
	bg:SetPoint("TOPLEFT", 1, -1)
	bg:SetPoint("BOTTOMRIGHT", -1, 1)
	SetC(bg, PLS.P.bg)

	local head = Solid(f, "ARTWORK")
	head:SetPoint("TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", -1, -1)
	head:SetHeight(30)
	SetC(head, PLS.P.head)

	local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -15)
	title:SetText(PLS.L("PlootS settings"))
	title:SetTextColor(PLS.P.gold[1], PLS.P.gold[2], PLS.P.gold[3])

	local close = CreateFrame("Button", nil, f)
	close:SetSize(22, 22)
	close:SetPoint("TOPRIGHT", -1, -1)
	close.label = close:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	close.label:SetPoint("CENTER")
	close.label:SetText("X")
	close.label:SetTextColor(PLS.P.muted[1], PLS.P.muted[2], PLS.P.muted[3])
	close:SetScript("OnClick", function() f:Hide() end)

	MakeHeader(-44, "Loot")

	MakeSlider(14, -70, W - 28, "Minimum quality", 0, 5, 1,
		-- Show and store the local preference; in a group the raid leader's value still wins.
		function() return tonumber(DB().minQuality) or 4 end,
		function(v) PLS:SetMinQuality(v, true) end,
		function(v) return PLS.L(PLS.QUALITY_NAMES[(v or 0) + 1] or tostring(v)) end)

	MakeToggle(14, -122, 180, "Auto-announce",
		function() return DB().announce ~= false end,
		function(v) DB().announce = v and true or false; PLS:SetAnnounce(v) end)

	MakeCycle(W - 14 - 190, -122, 190, "Loot log keeps",
		{ { "boss", "boss kills only" }, { "all", "every drop" } },
		function() return DB().logMode or "boss" end,
		function(v) DB().logMode = v; if PLS.UI and PLS.UI.hframe then PLS.UI:RefreshHistory() end end)

	MakeSlider(14, -158, W - 28, "Board scale", 0.8, 1.4, 0.05,
		function() return tonumber(DB().scale) or 1 end,
		function(v) DB().scale = v; if PLS.UI and PLS.UI.frame then PLS.UI.frame:SetScale(v) end end,
		function(v) return string.format("%.2f", v or 1) end)

	MakeHeader(-214, "Assistant")

	MakeToggle(14, -240, 180, "Loot assistant",
		function() return DB().assist ~= false end,
		function(v) DB().assist = v and true or false end)

	MakeToggle(W - 14 - 190, -240, 190, "Inspect the group",
		function() return DB().inspect ~= false end,
		function(v) DB().inspect = v and true or false; if v then PLS.Gear:ScanGroup(true) end end)

	MakeToggle(14, -268, 180, "Ask for upgrades",
		function() return DB().askWin ~= false end,
		function(v) DB().askWin = v and true or false end,
		"Show a button on cards that are an upgrade for you")

	MakeToggle(W - 14 - 190, -268, 190, "Offer my loot",
		function() return DB().offerLoot ~= false end,
		function(v) DB().offerLoot = v and true or false end,
		"Show a button when my own drop helps someone else")

	MakeCycle(14, -296, 180, "Message language",
		{ { "enUS", "English" }, { "zhCN", "Chinese" } },
		function() return DB().msgLang or "enUS" end,
		function(v) DB().msgLang = v end)

	MakeCycle(W - 14 - 190, -296, 190, "Offer channel",
		{ { "whisper", "Whisper" }, { "group", "Group / raid" } },
		function() return DB().askChannel or "whisper" end,
		function(v) DB().askChannel = v end, "Ask always whispers")

	MakeSlider(14, -324, W - 28, "Item level difference needed", 0, 10, 1,
		function() return tonumber(DB().ilvlDelta) or 0 end,
		function(v) DB().ilvlDelta = v end,
		function(v) return string.format("%d", v or 0) end)

	MakeHeader(-372, "Display")

	MakeToggle(14, -398, 180, "Show minimap button",
		function() return DB().minimap ~= false end,
		function(v) DB().minimap = v and true or false; PLS:UpdateMinimap() end)

	MakeCycle(W - 14 - 190, -398, 190, "Left click opens",
		{ { "history", "History" }, { "board", "Loot board" }, { "gear", "Group gear" } },
		function() return DB().minimapLeft or "history" end,
		function(v) DB().minimapLeft = v end)

	local scan = MakeFlat(190, 20, W - 14 - 190, -424, function()
		PLS.Gear:ScanGroup(true)
		PLS:Say(PLS.L("Scanning group gear..."))
	end)
	scan.label:SetText(PLS.L("Scan now"))

	local gear = MakeFlat(180, 20, 14, -424, function() PLS:OpenGearSummary() end)
	gear.label:SetText(PLS.L("Group gear"))

	statusText = Text(14, -452, PLS.P.dim)
	statusText:SetWidth(W - 28)

	f:SetScript("OnShow", function() PLS:RefreshConfig() end)
end

-------------------------------------------------------------------------------
-- minimap button
-------------------------------------------------------------------------------

local function UpdateMinimapPos()
	if not minimapBtn then return end
	local angle = (DB().minimapAngle or 200) * math.pi / 180
	local radius = 80
	minimapBtn:ClearAllPoints()
	minimapBtn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function PLS:UpdateMinimap()
	if DB().minimap == false then
		if minimapBtn then minimapBtn:Hide() end
		return
	end
	if not minimapBtn then
		local b = CreateFrame("Button", "PlootSMinimapButton", Minimap)
		b:SetSize(32, 32)
		b:SetFrameStrata("MEDIUM")
		b:SetFrameLevel(8)
		b:SetMovable(true)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:RegisterForDrag("LeftButton")
		b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

		local overlay = b:CreateTexture(nil, "OVERLAY")
		overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
		overlay:SetSize(54, 54)
		overlay:SetPoint("TOPLEFT", 0, 0)

		local icon = b:CreateTexture(nil, "BACKGROUND")
		icon:SetSize(20, 20)
		icon:SetPoint("CENTER", 0, 1)
		icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
		b.icon = icon

		b:SetScript("OnClick", function(_, button)
			if button == "RightButton" then
				PLS:OpenConfig()
			else
				local left = DB().minimapLeft or "history"
				if left == "gear" then
					PLS:OpenGearSummary()
				elseif PLS.UI then
					if left == "board" then PLS.UI:Toggle() else PLS.UI:ToggleHistory() end
				end
			end
		end)

		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetText("PlootS", PLS.P.gold[1], PLS.P.gold[2], PLS.P.gold[3])
			local left = DB().minimapLeft or "history"
			local leftText
			if left == "board" then leftText = PLS.L("Loot board")
			elseif left == "gear" then leftText = PLS.L("Group gear")
			else leftText = PLS.L("History") end
			GameTooltip:AddLine(PLS.L("Left click: %s\nRight click: settings\nDrag: move", leftText), 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)

		b:SetScript("OnDragStart", function(self)
			self:SetScript("OnUpdate", function()
				local mx, my = GetCursorPosition()
				local scale = Minimap:GetEffectiveScale()
				if scale and scale > 0 then mx, my = mx / scale, my / scale end
				local cx, cy = Minimap:GetCenter()
				if not cx or not cy then return end
				local deg = math.deg(math.atan2(my - cy, mx - cx))
				if deg < 0 then deg = deg + 360 end
				DB().minimapAngle = deg
				UpdateMinimapPos()
			end)
		end)
		b:SetScript("OnDragStop", function(self)
			self:SetScript("OnUpdate", nil)
		end)

		minimapBtn = b
	end
	minimapBtn.icon:SetTexture(DB().minimapIcon or "Interface\\Icons\\INV_Misc_Gift_01")
	minimapBtn:Show()
	UpdateMinimapPos()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
	PLS:UpdateMinimap()
	if PLS:AssistEnabled("inspect") then PLS.Gear:ScanGroup(false) end
end)
