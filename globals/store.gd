class_name Store
extends RefCounted
## Read-only data access helpers shared by charts, calendar and export.
## File formats are unchanged (backwards compatible):
##   log1/YYYYMMDD.json : { "<feature id>": {"v": value|null, "n": "note"}, "_m": {...} }
##   log2/YYYYMMDD.json : { "hhmm-hhmm": ["<activity id>", ...], ... }
##   settings/set1.json : { "<id>": {label, idx, min, max, positive, active, [group]} }
##   settings/set2.json : { "<id>": {label, color, [hidden], [group]} }
##   settings/groups.json (new, optional): {"log1": [{id, name, collapsed}], "log2": [{id, name}]}
## New optional keys are ignored by older app versions.

const DAY := 86400
const RANGE_DAYS := {"d": 1, "w": 7, "m": 30, "y": 365}

static var _cache := {}  # path -> {"t": modified_time, "d": dict}
static var version := 0   # goes up whenever data or settings are saved (for result caches)


static func invalidate_cache() -> void:
	_cache.clear()
	version += 1


## Called on every save: file times have 1 s resolution, so a file written
## twice within one second would otherwise be served stale from the cache.
static func forget(path: String) -> void:
	_cache.erase(path)
	version += 1


# ---------------------------------------------------------------- dates
static func key_from_unix(ts: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(ts)
	return "%04d%02d%02d" % [d.year, d.month, d.day]


static func unix_from_key(key: String) -> int:
	# noon avoids any DST edge cases when adding days
	return Time.get_unix_time_from_datetime_dict({"year": int(key.substr(0, 4)), "month": int(key.substr(4, 2)), "day": int(key.substr(6, 2)), "hour": 12, "minute": 0, "second": 0})


static func key_add_days(key: String, n: int) -> String:
	return key_from_unix(unix_from_key(key) + n * DAY)


static func today_key() -> String:
	var d := Time.get_datetime_dict_from_system(false)
	return "%04d%02d%02d" % [d.year, d.month, d.day]


## 0 = Monday ... 6 = Sunday
static func weekday_idx(key: String) -> int:
	var wd: int = Time.get_datetime_dict_from_unix_time(unix_from_key(key)).weekday  # 0 = Sunday
	return (wd + 6) % 7


static func is_weekend(key: String) -> bool:
	return weekday_idx(key) >= 5


static func weekday_name(key: String) -> String:
	return TranslationServer.translate(UI.WEEKDAYS[weekday_idx(key)])


static func pretty_date(key: String, with_year := false) -> String:
	var s := "%d %s" % [int(key.substr(6, 2)), TranslationServer.translate(UI.MONTHS[int(key.substr(4, 2)) - 1])]
	if with_year:
		s += " " + key.substr(0, 4)
	return s


static func days_in_month(year: int, month: int) -> int:
	if month == 2:
		var leap := (year % 4 == 0 and year % 100 != 0) or year % 400 == 0
		return 29 if leap else 28
	return 30 if month in [4, 6, 9, 11] else 31


## Keys from oldest to newest, ending at end_key (inclusive).
static func range_keys(end_key: String, mode: String) -> Array:
	var n := 0
	if mode == "all":
		var first := earliest_key()
		if first == "" or first > end_key:
			n = 1
		else:
			n = int(round(float(unix_from_key(end_key) - unix_from_key(first)) / DAY)) + 1
	else:
		n = RANGE_DAYS.get(mode, 7)
	var out := []
	for i in range(n - 1, -1, -1):
		out.append(key_add_days(end_key, -i))
	return out


static func earliest_key() -> String:
	var first := ""
	for folder in [Data.folder_log1, Data.folder_log2]:
		var files := Data.get_sorted_filenames(OS.get_user_data_dir() + "/" + folder)
		for f in files:
			var k: String = f.replace(".json", "")
			if k.length() == 8 and k.is_valid_int():
				if first == "" or k < first:
					first = k
				break
	return first


# ---------------------------------------------------------------- files
static func _load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var t := FileAccess.get_modified_time(path)
	if _cache.has(path) and _cache[path].t == t:
		return _cache[path].d
	var d = SafeJSON.load_json(path)
	if typeof(d) != TYPE_DICTIONARY:
		d = {}
	_cache[path] = {"t": t, "d": d}
	return d


static func log1_day(key: String) -> Dictionary:
	return _load(OS.get_user_data_dir() + "/" + Data.folder_log1 + "/" + key + ".json")


static func log2_day(key: String) -> Dictionary:
	return _load(OS.get_user_data_dir() + "/" + Data.folder_log2 + "/" + key + ".json")


## Notes of the timeline cards of one day: {"hhmm-hhmm": "text"}
static func log2_notes_day(key: String) -> Dictionary:
	return _load(OS.get_user_data_dir() + "/" + Data.folder_log2_notes + "/" + key + ".json")


static func read_settings(name: String) -> Dictionary:
	var path: String = OS.get_user_data_dir() + "/" + Data.folder_settings + "/" + name
	if not FileAccess.file_exists(path):
		return {}
	var d = SafeJSON.load_json(path)
	return d if typeof(d) == TYPE_DICTIONARY else {}


## set1 without meta keys, sorted list of ids by idx
static func set1_ids_sorted(set1: Dictionary, only_active := false) -> Array:
	var ids := []
	for k in set1:
		if str(k).begins_with("_") or typeof(set1[k]) != TYPE_DICTIONARY or not set1[k].has("label"):
			continue
		if only_active and not set1[k].get("active", true):
			continue
		ids.append(k)
	ids.sort_custom(func(a, b): return int(set1[a].get("idx", 0)) < int(set1[b].get("idx", 0)))
	return ids


## Same order as the daily list in tab 1: ungrouped trackers first, then each group (in group order);
## inside a group by position. Returns [{"id": "", "name": "", "ids": [...]}, ...] (empty sections left out).
static func set1_sections(set1: Dictionary, only_active := false) -> Array:
	var groups: Array = load_groups().log1
	var known := {}
	var sections := [{"id": "", "name": "", "ids": []}]
	for g in groups:
		known[g.id] = true
		sections.append({"id": g.id, "name": str(g.name), "ids": []})
	for s in set1_ids_sorted(set1, only_active):
		var gid := str(set1[s].get("group", ""))
		var target: Dictionary = sections[0]
		if known.has(gid):
			for sec in sections:
				if sec.id == gid:
					target = sec
		target.ids.append(s)
	return sections.filter(func(sec): return not sec.ids.is_empty())


## Flat id list in the order of tab 1.
static func set1_ids_display(set1: Dictionary, only_active := false) -> Array:
	var out := []
	for sec in set1_sections(set1, only_active):
		out.append_array(sec.ids)
	return out


static func set2_ids(set2: Dictionary, include_hidden := true) -> Array:
	var ids := []
	for k in set2:
		if str(k).begins_with("_") or typeof(set2[k]) != TYPE_DICTIONARY or not set2[k].has("label"):
			continue
		if not include_hidden and set2[k].get("hidden", false):
			continue
		ids.append(k)
	ids.sort_custom(func(a, b): return int(a) < int(b) if str(a).is_valid_int() and str(b).is_valid_int() else str(a) < str(b))
	return ids


## Next free numeric id (never reuses ids, so old data keeps its meaning)
static func next_id(d: Dictionary) -> String:
	var m := -1
	for k in d:
		if str(k).is_valid_int():
			m = max(m, int(k))
	return str(m + 1)


# ---------------------------------------------------------------- values
## Values of rating features (positive 0/1) are stored normalized (0..1).
## Converts a stored value to the value shown to the user.
static func display_value(feature: Dictionary, v):
	if v == null:
		return null
	var p := int(feature.get("positive", 2))
	if p == 0 or p == 1:
		return float(v) * float(feature.get("max", 10))
	return float(v)


static func store_value(feature: Dictionary, shown):
	if shown == null:
		return null
	var p := int(feature.get("positive", 2))
	if p == 0 or p == 1:
		var mx := float(feature.get("max", 10))
		return float(shown) / mx if mx != 0 else 0.0
	return float(shown)


## Up to 2 decimals, trailing zeros removed ("6", "6.5", "6.25"); with the decimal comma in German
## unless `localized` is false (CSV export keeps the dot).
static func format_value(x, localized := true) -> String:
	if x == null:
		return "–"
	var r: float = round(float(x) * 100.0) / 100.0
	if abs(r - round(r)) < 0.001:
		return str(int(round(r)))
	var s := "%.2f" % r
	if s.ends_with("0"):
		s = s.left(-1)
	if localized and TranslationServer.get_locale().begins_with("de"):
		s = s.replace(".", ",")
	return s


# ---------------------------------------------------------------- log2 spans
## "hhmm-hhmm" -> [start_min, end_min]; 23:59 counts as end of day.
static func parse_span(key: String) -> Array:
	if key.length() < 9:
		return [0, 0]
	var a := int(key.substr(0, 2)) * 60 + int(key.substr(2, 2))
	var b := int(key.substr(5, 2)) * 60 + int(key.substr(7, 2))
	if b == 1439:
		b = 1440
	return [a, b]


## Spans with activities: Array of {from, to, ids}. Spans wrapping past
## midnight (end < start) are clipped at the end of the day.
static func day_spans(key: String) -> Array:
	var out := []
	var d := log2_day(key)
	var nd := log2_notes_day(key)
	for t in d:
		if typeof(d[t]) != TYPE_ARRAY or d[t].is_empty():
			continue
		var s := parse_span(str(t))
		var a: int = s[0]
		var b: int = s[1]
		if b < a:
			b = 1440
		if b <= a:
			continue
		var ids := []
		for x in d[t]:
			ids.append(str(x))
		out.append({"from": a, "to": b, "ids": ids, "note": str(nd.get(t, "")).strip_edges()})
	out.sort_custom(func(x, y): return x.from < y.from)
	return out


# ---------------------------------------------------------------- status
## 0 = nothing entered, 1 = some values missing, 2 = all active features filled
static func log1_status(key: String, active_ids: Array) -> int:
	var d := log1_day(key)
	if d.is_empty() or active_ids.is_empty():
		return 0
	var filled := 0
	for id in active_ids:
		if d.has(id) and typeof(d[id]) == TYPE_DICTIONARY and d[id].get("v") != null:
			filled += 1
	if filled == 0:
		return 0
	return 2 if filled >= active_ids.size() else 1


## 0 = no activity, 1 = some time logged, 2 = the whole 24 h are covered
static func log2_status(key: String) -> int:
	var spans := day_spans(key)
	if spans.is_empty():
		return 0
	var covered := 0
	var cursor := 0
	for s in spans:
		var a: int = max(s.from, cursor)
		if s.to > a:
			covered += s.to - a
			cursor = s.to
	return 2 if covered >= 1430 else 1


# ---------------------------------------------------------------- groups
static func load_groups() -> Dictionary:
	var g := read_settings("groups.json")
	if not g.has("log1"):
		g["log1"] = []
	if not g.has("log2"):
		g["log2"] = []
	return g


static func save_groups(g: Dictionary) -> void:
	Data.save_to_file(g, Data.folder_settings, "groups.json")


static func new_group_id(list: Array) -> String:
	var m := 0
	for g in list:
		var s := str(g.get("id", "g0")).trim_prefix("g")
		if s.is_valid_int():
			m = max(m, int(s))
	return "g" + str(m + 1)


# ---------------------------------------------------------------- activity usage
## Returns {id: {"days": n_days_used, "count": n_spans, "last": last_key}} over the last n days.
static func activity_usage(end_key: String, n_days := 30) -> Dictionary:
	var out := {}
	for i in range(n_days):
		var key := key_add_days(end_key, -i)
		var seen := {}
		for s in day_spans(key):
			for id in s.ids:
				if not out.has(id):
					out[id] = {"days": 0, "count": 0, "last": ""}
				out[id].count += 1
				if not seen.has(id):
					seen[id] = true
					out[id].days += 1
				if out[id].last == "" or key > out[id].last:
					out[id].last = key
	return out


## Automatic frequency class from usage over 30 days
static func usage_class(u) -> String:
	if u == null:
		return "unused"
	var days: int = u.days
	if days >= 15:
		return "daily"
	if days >= 5:
		return "often"
	return "rarely"
