// Loot Notification (ae_ln.kpf)
// Displays a stacked HUD notification above the equipped weapon showing what was
// looted or picked up whenever Auto Equip (auto_equip) is disabled.

if ("g_LootNotifyOverlay" in getroottable() && g_LootNotifyOverlay != null) {
	try {
		DarkOverlay.RemoveHandler(g_LootNotifyOverlay);
	} catch (e) {
	}
	g_LootNotifyOverlay = null;
}

g_LootNotifyState <- {
	initialized = false,
	lastPlayer = 0,
	lastSimTime = -1,
	lastSyncTime = -1,
	lastHighlightTime = -1,
	lastConfigTime = -1,
	suppressUntil = 0,
	cfgEnabled = true,
	cfgHudHidden = false,
	cfgPos = 0,
	cfgMaxLines = 4,
	cfgPreview = false,
	cfgOffX = 0,
	cfgOffY = 0,
	inv = {},
	lastTotalLoot = 0,
	lastLootNotifyTime = -10000,
	lastHighlight = {
		obj = 0,
		name = "",
		gold = 0,
		gems = 0,
		art = 0,
		special = 0,
		time = -10000
	},
	entries = []
};

function LN_ClampInt(val, minVal, maxVal) {
	if (val < minVal) {
		return minVal;
	}
	if (val > maxVal) {
		return maxVal;
	}
	return val;
}

function LN_GetConfigInt(name, defaultVal) {
	try {
		if (Engine.ConfigIsDefined(name)) {
			local v = int_ref();
			if (Engine.ConfigGetInt(name, v)) {
				return v.tointeger();
			}
		}
	} catch (e) {
	}
	return defaultVal;
}

function LN_GetConfigFloat(name, defaultVal) {
	try {
		if (Engine.ConfigIsDefined(name)) {
			local v = float_ref();
			if (Engine.ConfigGetFloat(name, v)) {
				return v.tofloat();
			}
		}
	} catch (e) {
	}
	return defaultVal;
}

function LN_GetQuestInt(name) {
	try {
		if (Quest.Exists(name)) {
			return Quest.Get(name).tointeger();
		}
	} catch (e) {
	}
	return 0;
}

function LN_IsAutoEquipDisabled() {
	try {
		return Engine.BindingGetFloat("auto_equip") < 0.5;
	} catch (e) {
	}
	return false;
}

function LN_ShouldNotify(simTime) {
	if (LN_GetConfigInt("ln_enabled", 1) == 0) {
		return false;
	}
	if (simTime < g_LootNotifyState.suppressUntil) {
		return false;
	}
	if (LN_GetConfigInt("ln_always_show", 0) != 0) {
		return true;
	}
	return LN_IsAutoEquipDisabled();
}

function LN_TrimString(raw) {
	if (raw == null || raw == "") {
		return "";
	}
	local s = raw.tostring();
	local start = 0;
	local end = s.len();
	while (start < end && (s[start] == ' ' || s[start] == '\t' || s[start] == '\r' || s[start] == '\n')) {
		start += 1;
	}
	while (end > start && (s[end - 1] == ' ' || s[end - 1] == '\t' || s[end - 1] == '\r' || s[end - 1] == '\n')) {
		end -= 1;
	}
	return s.slice(start, end);
}

function LN_CleanObjName(raw) {
	local s = LN_TrimString(raw);
	if (s == "") {
		return "";
	}
	local out = "";
	local prevSpace = false;
	local prevLower = false;
	for (local i = 0; i < s.len(); i++) {
		local c = s[i];
		if (c == '_' || c == '\t' || c == '\r' || c == '\n' || c == ' ') {
			if (!prevSpace && out.len() > 0) {
				out += " ";
				prevSpace = true;
			}
			prevLower = false;
			continue;
		}
		local isUpper = (c >= 'A' && c <= 'Z');
		local isLower = (c >= 'a' && c <= 'z');
		if (isUpper && prevLower && !prevSpace && out.len() > 0) {
			out += " ";
		}
		out += s.slice(i, i + 1);
		prevSpace = false;
		prevLower = isLower;
	}
	return LN_TrimString(out);
}

function LN_ResolveObjName(obj) {
	if (obj <= 0 || !Object.Exists(obj)) {
		return "";
	}
	try {
		local objStr = Data.GetObjString(obj, "objnames");
		if (typeof objStr == "string") {
			local cleaned = LN_TrimString(objStr);
			if (cleaned != "") {
				return cleaned;
			}
		}
	} catch (e) {
	}
	try {
		local objName = Object.GetName(obj);
		if (typeof objName == "string") {
			local cleaned = LN_CleanObjName(objName);
			if (cleaned != "") {
				return cleaned;
			}
		}
	} catch (e) {
	}
	try {
		local arch = Object.Archetype(obj);
		if (arch != 0) {
			local archName = Object.GetName(arch);
			if (typeof archName == "string") {
				local cleaned = LN_CleanObjName(archName);
				if (cleaned != "") {
					return cleaned;
				}
			}
		}
	} catch (e) {
	}
	return "";
}

function LN_GetLootFieldInt(obj, field) {
	try {
		local val = Property.Get(obj, "Loot", field);
		if (val != null) {
			return val.tointeger();
		}
	} catch (e) {
	}
	return 0;
}

function LN_GetLootInfo(obj) {
	if (obj <= 0 || !Object.Exists(obj) || !Property.Possessed(obj, "Loot")) {
		return { gold = 0, gems = 0, art = 0, special = 0, total = 0, isLoot = false };
	}
	local gold = LN_GetLootFieldInt(obj, "Gold");
	local gems = LN_GetLootFieldInt(obj, "Gems");
	local art = LN_GetLootFieldInt(obj, "Art");
	local special = LN_GetLootFieldInt(obj, "Special");
	local total = gold + gems + art;
	return {
		gold = gold,
		gems = gems,
		art = art,
		special = special,
		total = total,
		isLoot = (total > 0 || special != 0)
	};
}

function LN_GetInvType(obj) {
	if (obj <= 0 || !Object.Exists(obj)) {
		return -1;
	}
	try {
		if (Property.Possessed(obj, "InvType")) {
			local v = Property.Get(obj, "InvType");
			if (v != null) {
				return v.tointeger();
			}
		}
	} catch (e) {
	}
	return -1;
}

function LN_GetStackInfo(obj) {
	if (obj <= 0 || !Object.Exists(obj)) {
		return { count = 1, hasStack = false };
	}
	try {
		if (Property.Possessed(obj, "StackCount")) {
			local v = Property.Get(obj, "StackCount");
			if (v != null) {
				return { count = v.tointeger(), hasStack = true };
			}
		}
	} catch (e) {
	}
	return { count = 1, hasStack = false };
}

function LN_FormatLootValue(gold, gems, art) {
	local parts = 0;
	if (gold > 0) parts += 1;
	if (gems > 0) parts += 1;
	if (art > 0) parts += 1;
	if (parts == 1) {
		if (gold > 0) return gold + " Gold";
		if (gems > 0) return gems + " Gems";
		if (art > 0) return art + " Goods";
	}
	return (gold + gems + art) + " Loot";
}

function LN_PushEntry(text, kind, mergeKey, baseName, count, simTime) {
	local st = g_LootNotifyState;
	local dur = LN_ClampInt(LN_GetConfigInt("ln_duration", 3000), 500, 10000);
	local maxLines = LN_ClampInt(LN_GetConfigInt("ln_max_lines", 4), 1, 8);
	local isSplit = (LN_ClampInt(LN_GetConfigInt("ln_position", 0), 0, 6) == 6);

	if (mergeKey != "" && st.entries.len() > 0) {
		local targetEntry = null;
		if (isSplit) {
			local wantWeapon = (kind == "weapon");
			for (local i = st.entries.len() - 1; i >= 0; i--) {
				local e = st.entries[i];
				if ((e.kind == "weapon") == wantWeapon) {
					targetEntry = e;
					break;
				}
			}
		} else {
			targetEntry = st.entries[st.entries.len() - 1];
		}
		if (targetEntry != null && targetEntry.mergeKey == mergeKey && targetEntry.expiresAt > simTime) {
			targetEntry.count += count;
			targetEntry.text = "+" + targetEntry.count + " " + baseName;
			targetEntry.expiresAt = simTime + dur;
			return;
		}
	}

	st.entries.append({
		text = text,
		kind = kind,
		mergeKey = mergeKey,
		baseName = baseName,
		count = count,
		expiresAt = simTime + dur
	});

	local maxKeep = isSplit ? (maxLines * 2) : maxLines;
	while (st.entries.len() > maxKeep) {
		st.entries.remove(0);
	}
}

function LN_NotifyLoot(name, dGold, dGems, dArt, simTime, unknownTypeTotal = 0) {
	local showVal = LN_GetConfigInt("ln_show_value", 1) != 0;
	local total = (unknownTypeTotal > 0) ? unknownTypeTotal : (dGold + dGems + dArt);
	local valStr = "";
	if (showVal && total > 0) {
		valStr = (unknownTypeTotal > 0) ? (unknownTypeTotal + " Loot") : LN_FormatLootValue(dGold, dGems, dArt);
	}

	local cleanName = LN_TrimString(name);
	local isGeneric = (cleanName == "" || cleanName.tolower() == "loot");
	local text;
	if (isGeneric) {
		text = (valStr != "") ? ("+" + valStr) : "+ Loot";
	} else {
		text = (valStr != "") ? ("+ " + cleanName + " (" + valStr + ")") : ("+ " + cleanName);
	}

	g_LootNotifyState.lastLootNotifyTime = simTime;
	LN_PushEntry(text, "loot", "", cleanName, 1, simTime);
}

function LN_NotifyItem(obj, name, deltaCount, hasStack, invType, simTime) {
	local cleanName = LN_TrimString(name);
	if (cleanName == "") {
		cleanName = "Item";
	}
	local kind = (invType == 2) ? "weapon" : "item";
	if (hasStack || deltaCount > 1) {
		local cnt = (deltaCount > 0) ? deltaCount : 1;
		LN_PushEntry("+" + cnt + " " + cleanName, kind, "item:" + obj, cleanName, cnt, simTime);
	} else {
		LN_PushEntry("+ " + cleanName, kind, "", cleanName, 1, simTime);
	}
}

function LN_MatchHighlightLoot(dGold, dGems, dArt, simTime) {
	local hl = g_LootNotifyState.lastHighlight;
	if (hl.obj <= 0 || simTime - hl.time > 800) {
		return "";
	}
	local hlTotal = hl.gold + hl.gems + hl.art;
	local dTotal = dGold + dGems + dArt;
	local matched = false;
	if (dGold == hl.gold && dGems == hl.gems && dArt == hl.art && (dTotal > 0 || hl.special != 0)) {
		matched = true;
	} else if (dTotal > 0 && hlTotal == dTotal) {
		matched = true;
	}
	if (matched) {
		local matchedName = hl.name;
		hl.obj = 0;
		return matchedName;
	}
	return "";
}

function LN_SnapshotInventory(player, simTime) {
	local st = g_LootNotifyState;
	st.inv = {};
	try {
		foreach (l in Link.GetAll("Contains", player, 0)) {
			local dest = sLink(l).dest;
			if (dest <= 0 || !Object.Exists(dest)) {
				continue;
			}
			local loot = LN_GetLootInfo(dest);
			local stack = LN_GetStackInfo(dest);
			local invType = LN_GetInvType(dest);
			local name = LN_ResolveObjName(dest);
			st.inv[dest] <- {
				gold = loot.gold,
				gems = loot.gems,
				art = loot.art,
				special = loot.special,
				total = loot.total,
				isLoot = loot.isLoot,
				count = stack.count,
				hasStack = stack.hasStack,
				invType = invType,
				name = name
			};
		}
	} catch (e) {
		print("[LootNotify] Snapshot error: " + e);
	}
	st.lastTotalLoot = LN_GetQuestInt("TOTAL_LOOT");
	st.entries = [];
	st.lastLootNotifyTime = -10000;
	st.lastHighlight.obj = 0;
}

function LN_HandleObjAddedOrUpdated(obj, isCombine, simTime) {
	if (obj <= 0 || !Object.Exists(obj)) {
		return;
	}
	local st = g_LootNotifyState;
	local loot = LN_GetLootInfo(obj);
	local stack = LN_GetStackInfo(obj);
	local invType = LN_GetInvType(obj);
	local name = LN_ResolveObjName(obj);
	local prev = (obj in st.inv) ? st.inv[obj] : null;

	st.inv[obj] <- {
		gold = loot.gold,
		gems = loot.gems,
		art = loot.art,
		special = loot.special,
		total = loot.total,
		isLoot = loot.isLoot,
		count = stack.count,
		hasStack = stack.hasStack,
		invType = invType,
		name = name
	};

	if (!LN_ShouldNotify(simTime)) {
		return;
	}

	if (loot.isLoot) {
		local dGold = (prev != null) ? (loot.gold - prev.gold) : loot.gold;
		local dGems = (prev != null) ? (loot.gems - prev.gems) : loot.gems;
		local dArt = (prev != null) ? (loot.art - prev.art) : loot.art;
		if (dGold > 0 || dGems > 0 || dArt > 0) {
			local dispName = name;
			if (prev != null || isCombine) {
				local hlName = LN_MatchHighlightLoot(dGold, dGems, dArt, simTime);
				if (hlName != "") {
					dispName = hlName;
				}
			}
			LN_NotifyLoot(dispName, dGold, dGems, dArt, simTime);
		} else if (prev == null && loot.special != 0) {
			LN_NotifyLoot(name, 0, 0, 0, simTime);
		}
		return;
	}

	// Skip Junk (InvType == 0), such as carried bodies or crates, which always auto-equip.
	if (invType == 0) {
		return;
	}

	local deltaCount = (prev != null) ? (stack.count - prev.count) : stack.count;
	if (prev == null) {
		LN_NotifyItem(obj, name, stack.hasStack ? stack.count : 1, stack.hasStack, invType, simTime);
	} else if (deltaCount > 0) {
		LN_NotifyItem(obj, name, deltaCount, true, invType, simTime);
	}
}

function LN_PollHighlight(simTime) {
	local st = g_LootNotifyState;
	try {
		local hlObj = DarkUI.GetHighlightObj();
		if (typeof hlObj == "integer" && hlObj > 0 && Object.Exists(hlObj)) {
			if (hlObj != st.lastHighlight.obj) {
				local hlLoot = LN_GetLootInfo(hlObj);
				st.lastHighlight.obj = hlObj;
				st.lastHighlight.name = LN_ResolveObjName(hlObj);
				st.lastHighlight.gold = hlLoot.gold;
				st.lastHighlight.gems = hlLoot.gems;
				st.lastHighlight.art = hlLoot.art;
				st.lastHighlight.special = hlLoot.special;
			}
			st.lastHighlight.time = simTime;
		}
	} catch (e) {
	}
}

function LN_SyncInventory(player, simTime) {
	local st = g_LootNotifyState;

	local seen = {};
	try {
		foreach (l in Link.GetAll("Contains", player, 0)) {
			local dest = sLink(l).dest;
			if (dest <= 0 || !Object.Exists(dest)) {
				continue;
			}
			seen[dest] <- true;

			if (!(dest in st.inv)) {
				LN_HandleObjAddedOrUpdated(dest, false, simTime);
			} else {
				local prev = st.inv[dest];
				local hasLoot = Property.Possessed(dest, "Loot");
				local gold = hasLoot ? LN_GetLootFieldInt(dest, "Gold") : 0;
				local gems = hasLoot ? LN_GetLootFieldInt(dest, "Gems") : 0;
				local art = hasLoot ? LN_GetLootFieldInt(dest, "Art") : 0;
				local hasStack = Property.Possessed(dest, "StackCount");
				local stackCount = 1;
				if (hasStack) {
					try {
						local sv = Property.Get(dest, "StackCount");
						if (sv != null) {
							stackCount = sv.tointeger();
						}
					} catch (e) {
					}
				}
				if (gold > prev.gold || gems > prev.gems || art > prev.art || stackCount > prev.count) {
					LN_HandleObjAddedOrUpdated(dest, true, simTime);
				} else if (gold != prev.gold || gems != prev.gems || art != prev.art || stackCount != prev.count) {
					local special = hasLoot ? LN_GetLootFieldInt(dest, "Special") : 0;
					local total = gold + gems + art;
					prev.gold = gold;
					prev.gems = gems;
					prev.art = art;
					prev.special = special;
					prev.total = total;
					prev.isLoot = hasLoot && (total > 0 || special != 0);
					prev.count = stackCount;
					prev.hasStack = hasStack;
				}
			}
		}
	} catch (e) {
		print("[LootNotify] Sync error: " + e);
	}

	if (seen.len() < st.inv.len()) {
		local toRemove = null;
		foreach (objId, _ in st.inv) {
			if (!(objId in seen)) {
				if (toRemove == null) toRemove = [];
				toRemove.append(objId);
			}
		}
		if (toRemove != null) {
			foreach (objId in toRemove) {
				delete st.inv[objId];
			}
		}
	}

	local curTotalLoot = LN_GetQuestInt("TOTAL_LOOT");
	local dTotal = curTotalLoot - st.lastTotalLoot;
	st.lastTotalLoot = curTotalLoot;
	if (dTotal > 0 && LN_ShouldNotify(simTime) && (simTime - st.lastLootNotifyTime > 150)) {
		local hl = st.lastHighlight;
		if (hl.obj > 0 && simTime - hl.time <= 800 && (hl.gold + hl.gems + hl.art) == dTotal) {
			local hlName = hl.name;
			local hlGold = hl.gold;
			local hlGems = hl.gems;
			local hlArt = hl.art;
			hl.obj = 0;
			LN_NotifyLoot(hlName, hlGold, hlGems, hlArt, simTime);
		} else {
			LN_NotifyLoot("Loot", 0, 0, 0, simTime, dTotal);
		}
	}
}

class LootNotifyPlayer extends SqRootScript {
	function OnContainer() {
		if (self != Object.Named("Player") || !g_LootNotifyState.initialized) {
			return;
		}
		local ev = -1;
		local containee = 0;
		try {
			ev = message().event;
			containee = message().containee;
		} catch (e) {
			return;
		}
		if (containee <= 0) {
			return;
		}
		local simTime = Engine.SimTime();
		if (ev == 2) {
			LN_HandleObjAddedOrUpdated(containee, false, simTime);
		} else if (ev == 4) {
			LN_HandleObjAddedOrUpdated(containee, true, simTime);
		} else if (ev == 3) {
			if (containee in g_LootNotifyState.inv) {
				delete g_LootNotifyState.inv[containee];
			}
		}
	}
}

class LootNotifyOverlay extends IDarkOverlayHandler {
	function ComputeHudMetrics() {
		local wRef = int_ref();
		local hRef = int_ref();
		Engine.GetCanvasSize(wRef, hRef);
		local W = wRef.tointeger();
		local H = hRef.tointeger();
		if (W <= 0 || H <= 0) {
			return null;
		}

		local statusMargin = LN_GetConfigFloat("inv_status_margin", -0.008);
		local statusHeight = LN_GetConfigFloat("inv_status_height", 0.06);
		local objHeight = LN_GetConfigInt("inv_obj_height", 21);

		local statusBottom = ((1.0 - statusMargin) * H).tointeger();
		if (statusBottom > H - 1) {
			statusBottom = H - 1;
		}
		local statusTop = statusBottom - (H * statusHeight).tointeger();

		local marginX = (2 * W) / 100;
		local effW = (H * 1.77777779).tointeger();
		if (W > effW) {
			marginX += (W - effW) / 2;
		}

		local slotH;
		if (W > H) {
			slotH = (H * objHeight) / 100;
		} else {
			slotH = (((3 * W) / 4) * objHeight) / 100;
		}

		local topY = (2 * H) / 100;
		if (topY < 12) {
			topY = 12;
		}

		return {
			cw = W,
			ch = H,
			marginX = marginX,
			rightX = W - marginX,
			centerX = W / 2,
			statusTop = statusTop,
			slotTop = statusTop - slotH,
			topY = topY
		};
	}

	function MeasureLineSize(text, wRef, hRef) {
		DarkOverlay.GetStringSize(text, wRef, hRef);
		return {
			w = wRef.tointeger(),
			h = hRef.tointeger()
		};
	}

	function DrawShadowedLine(text, x, y, kind) {
		DarkOverlay.SetTextColor(0, 0, 0);
		DarkOverlay.DrawString(text, x + 1, y + 1);
		if (kind == "loot") {
			DarkOverlay.SetTextColor(239, 210, 110);
		} else if (kind == "weapon") {
			DarkOverlay.SetTextColor(251, 251, 254);
		} else {
			DarkOverlay.SetTextColor(228, 224, 198);
		}
		DarkOverlay.DrawString(text, x, y);
	}

	function SliceTail(arr, maxCount) {
		local total = arr.len();
		if (total <= maxCount) {
			return arr;
		}
		local out = [];
		for (local i = total - maxCount; i < total; i++) {
			out.append(arr[i]);
		}
		return out;
	}

	function DrawEntryStack(entries, hud, mode, fontH, lineStep, offX, offY, wRef, hRef) {
		local isTop = (mode >= 3);
		local hAlign = "left";
		if (mode == 1 || mode == 5) {
			hAlign = "right";
		} else if (mode == 2 || mode == 4) {
			hAlign = "center";
		}

		local baseY;
		if (mode == 0 || mode == 1) {
			baseY = hud.slotTop - 6 + offY;
		} else if (mode == 2) {
			baseY = hud.statusTop - 10 + offY;
		} else {
			baseY = hud.topY + offY;
		}

		if (!isTop) {
			if (baseY > hud.ch - 4) {
				baseY = hud.ch - 4;
			}
		} else {
			if (baseY < 4) {
				baseY = 4;
			}
		}

		local count = entries.len();
		for (local i = count - 1; i >= 0; i--) {
			local entry = entries[i];
			local idxFromAnchor = (count - 1) - i;
			local lineY;
			if (!isTop) {
				lineY = baseY - fontH - (idxFromAnchor * lineStep);
				if (lineY < 4) {
					break;
				}
			} else {
				lineY = baseY + (idxFromAnchor * lineStep);
				if (lineY + fontH > hud.ch - 4) {
					break;
				}
			}
			local sz = MeasureLineSize(entry.text, wRef, hRef);
			local rawX;
			if (hAlign == "right") {
				rawX = hud.rightX - sz.w + offX;
			} else if (hAlign == "center") {
				rawX = hud.centerX - (sz.w / 2) + offX;
			} else {
				rawX = hud.marginX + offX;
			}
			local maxX = (hud.cw - sz.w - 4 > 4) ? (hud.cw - sz.w - 4) : 4;
			local drawX = LN_ClampInt(rawX, 4, maxX);
			DrawShadowedLine(entry.text, drawX, lineY, entry.kind);
		}
	}

	function DrawHUD() {
		try {
			local player = Object.Named("Player");
			if (!player || !Object.Exists(player)) {
				return;
			}

			local st = g_LootNotifyState;
			local simTime = Engine.SimTime();
			local prevSimTime = st.lastSimTime;
			local reloaded = (
				!st.initialized ||
				player != st.lastPlayer ||
				simTime < prevSimTime ||
				(prevSimTime >= 0 && simTime - prevSimTime > 5000)
			);
			st.lastPlayer = player;
			st.lastSimTime = simTime;

			if (reloaded) {
				st.initialized = true;
				st.lastSyncTime = -1;
				st.lastHighlightTime = -1;
				st.lastConfigTime = -1;
				LN_SnapshotInventory(player, simTime);
				st.suppressUntil = (simTime < 1000) ? 1000 : (simTime + 250);
				return;
			}

			if (st.lastConfigTime < 0 || simTime - st.lastConfigTime >= 250) {
				st.lastConfigTime = simTime;
				st.cfgEnabled = LN_GetConfigInt("ln_enabled", 1) != 0;
				st.cfgHudHidden = (
					(Engine.ConfigIsDefined("inv_enabled") && LN_GetConfigInt("inv_enabled", 1) == 0) ||
					(LN_GetQuestInt("HideInterface") != 0)
				);
				st.cfgPos = LN_ClampInt(LN_GetConfigInt("ln_position", 0), 0, 6);
				st.cfgMaxLines = LN_ClampInt(LN_GetConfigInt("ln_max_lines", 4), 1, 8);
				st.cfgPreview = (LN_GetConfigInt("ln_preview", 0) != 0);
				st.cfgOffX = LN_ClampInt(LN_GetConfigInt("ln_offset_x", 0), -200, 200);
				st.cfgOffY = LN_ClampInt(LN_GetConfigInt("ln_offset_y", 0), -200, 200);
			}

			if (!st.cfgEnabled) {
				return;
			}

			if (simTime > 0 && simTime != prevSimTime) {
				if (st.lastHighlightTime < 0 || simTime - st.lastHighlightTime >= 100) {
					st.lastHighlightTime = simTime;
					LN_PollHighlight(simTime);
				}
				if (st.lastSyncTime < 0 || simTime - st.lastSyncTime >= 200) {
					st.lastSyncTime = simTime;
					LN_SyncInventory(player, simTime);
				}
			}

			if (st.entries.len() > 0) {
				local hasExpired = false;
				foreach (entry in st.entries) {
					if (entry.expiresAt <= simTime) {
						hasExpired = true;
						break;
					}
				}
				if (hasExpired) {
					local active = [];
					foreach (entry in st.entries) {
						if (entry.expiresAt > simTime) {
							active.append(entry);
						}
					}
					st.entries = active;
				}
			}

			if (st.cfgHudHidden) {
				return;
			}

			local pos = st.cfgPos;
			local maxLines = st.cfgMaxLines;
			local preview = st.cfgPreview;
			if (st.entries.len() == 0 && !preview) {
				return;
			}

			local offX = st.cfgOffX;
			local offY = st.cfgOffY;

			local wRef = int_ref();
			local hRef = int_ref();

			if (pos == 6) {
				local leftEntries = [];
				local rightEntries = [];
				foreach (entry in st.entries) {
					if (entry.kind == "weapon") {
						leftEntries.append(entry);
					} else {
						rightEntries.append(entry);
					}
				}
				leftEntries = SliceTail(leftEntries, maxLines);
				rightEntries = SliceTail(rightEntries, maxLines);

				if (preview) {
					if (leftEntries.len() == 0) {
						leftEntries = [
							{ text = "+5 Broadhead Arrow", kind = "weapon" }
						];
					}
					if (rightEntries.len() == 0) {
						rightEntries = [
							{ text = "+ Goblet (25 Gold)", kind = "loot" },
							{ text = "+ Healing Potion", kind = "item" }
						];
					}
				}
				if (leftEntries.len() == 0 && rightEntries.len() == 0) {
					return;
				}

				local hud = ComputeHudMetrics();
				if (hud == null) {
					return;
				}

				DarkOverlay.GetStringSize("Ag09:", wRef, hRef);
				local fontH = hRef.tointeger();
				if (fontH < 12) {
					fontH = 14;
				}
				local lineStep = fontH + 4;

				if (leftEntries.len() > 0) {
					DrawEntryStack(leftEntries, hud, 0, fontH, lineStep, offX, offY, wRef, hRef);
				}
				if (rightEntries.len() > 0) {
					DrawEntryStack(rightEntries, hud, 1, fontH, lineStep, -offX, offY, wRef, hRef);
				}
				return;
			}

			local displayEntries = SliceTail(st.entries, maxLines);
			if (displayEntries.len() == 0 && preview) {
				displayEntries = [
					{ text = "+ Goblet (25 Gold)", kind = "loot" },
					{ text = "+5 Broadhead Arrow", kind = "weapon" }
				];
			}
			if (displayEntries.len() == 0) {
				return;
			}

			local hud = ComputeHudMetrics();
			if (hud == null) {
				return;
			}

			DarkOverlay.GetStringSize("Ag09:", wRef, hRef);
			local fontH = hRef.tointeger();
			if (fontH < 12) {
				fontH = 14;
			}
			local lineStep = fontH + 4;

			DrawEntryStack(displayEntries, hud, pos, fontH, lineStep, offX, offY, wRef, hRef);
		} catch (e) {
			print("[LootNotify] Error in DrawHUD: " + e);
		}
	}
}

g_LootNotifyOverlay <- LootNotifyOverlay();
DarkOverlay.AddHandler(g_LootNotifyOverlay);
print("[LootNotify] Loot Notification v1.0.0-beta.1 registered.");
