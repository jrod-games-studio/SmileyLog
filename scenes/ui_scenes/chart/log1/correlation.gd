class_name Correlation
extends RefCounted
## Correlations between daily trackers and time spent on activities, including
## delayed effects (cross-correlation over 0...MAX_LAG days in both directions).
## Variables: {id, symbol, name, kind ("tracker"/"activity"), values: Array (per day, null = missing),
##             pv: PackedFloat64Array, pm: PackedByteArray (1 = value present)}

const MIN_DAYS := 5  # fewer paired days -> no correlation shown
const MAX_LAG := 7


## Builds the variables from pre-loaded days (oldest -> newest).
## days1[i] = Store.log1_day(keys[i]), spans[i] = Store.day_spans(keys[i])
static func build_variables(keys: Array, days1 := [], spans := []) -> Array:
	if days1.is_empty():
		for k in keys:
			days1.append(Store.log1_day(k))
			spans.append(Store.day_spans(k))
	var vars := []
	for id in Store.set1_ids_sorted(Data.set1, true):
		var f: Dictionary = Data.set1[id]
		var vals := []
		var n := 0
		for i in keys.size():
			var e = days1[i].get(id, {})
			var v = Store.display_value(f, e.get("v")) if typeof(e) == TYPE_DICTIONARY else null
			vals.append(v)
			if v != null:
				n += 1
		if n >= MIN_DAYS:
			var p := UI.split_entry(f)
			vars.append(_packed({"id": "t" + str(id), "symbol": p[0], "name": p[1], "label": str(f.label), "kind": "tracker", "values": vals}))
	# activities: hours per day (days without any timeline entry are missing)
	var minutes := {}
	var logged := []
	for i in keys.size():
		var k: String = keys[i]
		logged.append(not spans[i].is_empty())
		var day := {}
		for s in spans[i]:
			var seen := {}
			for id in s.ids:
				if not seen.has(id):
					seen[id] = true
					day[id] = day.get(id, 0) + (s.to - s.from)
		for id in day:
			if not minutes.has(id):
				minutes[id] = {}
			minutes[id][k] = day[id]
	for id in Store.set2_ids(Data.set2, true):
		if not minutes.has(id) or minutes[id].size() < 3:
			continue
		var vals := []
		for i in keys.size():
			vals.append(float(minutes[id].get(keys[i], 0)) / 60.0 if logged[i] else null)
		var a: Dictionary = Data.set2[id]
		var p := UI.split_entry(a)
		vars.append(_packed({"id": "a" + str(id), "symbol": p[0], "name": p[1] + " " + TranslationServer.translate("(hours)"), "label": str(a.label), "kind": "activity", "values": vals, "color": str(a.get("color", "888888"))}))
	return vars


static func _packed(v: Dictionary) -> Dictionary:
	var pv := PackedFloat64Array()
	var pm := PackedByteArray()
	pv.resize(v.values.size())
	pm.resize(v.values.size())
	for i in v.values.size():
		var x = v.values[i]
		pm[i] = 0 if x == null else 1
		pv[i] = 0.0 if x == null else float(x)
	v.pv = pv
	v.pm = pm
	return v


## Fast Pearson r of a (day t) and b (day t + lag), one pass. Returns r or null.
## Needs MIN_DAYS paired days and at least 3 different values on both sides.
static func fast_r(a: Dictionary, b: Dictionary, lag: int):
	var ax: PackedFloat64Array = a.pv
	var am: PackedByteArray = a.pm
	var bx: PackedFloat64Array = b.pv
	var bm: PackedByteArray = b.pm
	var n := 0
	var sx := 0.0
	var sy := 0.0
	var sxx := 0.0
	var syy := 0.0
	var sxy := 0.0
	var xa := INF
	var xb := INF
	var x3 := false
	var ya := INF
	var yb := INF
	var y3 := false
	for t in range(ax.size() - lag):
		if am[t] == 0 or bm[t + lag] == 0:
			continue
		var x: float = ax[t]
		var y: float = bx[t + lag]
		n += 1
		sx += x
		sy += y
		sxx += x * x
		syy += y * y
		sxy += x * y
		if not x3:
			if xa == INF: xa = x
			elif abs(x - xa) > 0.005 and xb == INF: xb = x
			elif abs(x - xa) > 0.005 and abs(x - xb) > 0.005: x3 = true
		if not y3:
			if ya == INF: ya = y
			elif abs(y - ya) > 0.005 and yb == INF: yb = y
			elif abs(y - ya) > 0.005 and abs(y - yb) > 0.005: y3 = true
	if n < MIN_DAYS or not x3 or not y3:
		return null
	var vx := sxx - sx * sx / n
	var vy := syy - sy * sy / n
	if vx <= 1e-12 or vy <= 1e-12:
		return null
	return clamp((sxy - sx * sy / n) / sqrt(vx * vy), -1.0, 1.0)


## Cross-correlogram of a pair: rs[d + max_lag] for d = -max_lag ... max_lag.
## d > 0: a comes first (b is d days later). d < 0: b comes first.
## Returns {rs, best (lag with the largest |r|), r} or {} if nothing can be computed.
static func xcorr(a: Dictionary, b: Dictionary, max_lag: int) -> Dictionary:
	var rs := []
	var best := 0
	var best_abs := -1.0
	for d in range(-max_lag, max_lag + 1):
		var r = fast_r(a, b, d) if d >= 0 else fast_r(b, a, -d)
		rs.append(r)
		if r != null and abs(r) > best_abs:
			best_abs = abs(r)
			best = d
	if best_abs < 0.0:
		return {}
	return {"rs": rs, "best": best, "r": rs[best + max_lag]}


## Pearson r with the paired values (for the scatter plot). a on day t, b on day t + lag.
static func pearson(x: Array, y: Array, lag := 0) -> Dictionary:
	var xs := []
	var ys := []
	for i in range(x.size() - lag):
		if x[i] != null and y[i + lag] != null:
			xs.append(float(x[i]))
			ys.append(float(y[i + lag]))
	var n := xs.size()
	if n < MIN_DAYS or _distinct(xs) < 3 or _distinct(ys) < 3:
		return {"r": null, "n": n, "xs": xs, "ys": ys}
	var mx := 0.0
	var my := 0.0
	for i in n:
		mx += xs[i]
		my += ys[i]
	mx /= n
	my /= n
	var sxy := 0.0
	var sxx := 0.0
	var syy := 0.0
	for i in n:
		sxy += (xs[i] - mx) * (ys[i] - my)
		sxx += (xs[i] - mx) * (xs[i] - mx)
		syy += (ys[i] - my) * (ys[i] - my)
	if sxx <= 0.0 or syy <= 0.0:
		return {"r": null, "n": n, "xs": xs, "ys": ys}
	return {"r": sxy / sqrt(sxx * syy), "n": n, "xs": xs, "ys": ys}


static func _distinct(a: Array) -> int:
	var d := {}
	for v in a:
		d[snappedf(v, 0.01)] = true
		if d.size() >= 3:
			break
	return d.size()


## Synchronous version (tests): all pairs ranked by their strongest delay.
static func ranked(vars: Array, max_lag: int, focus := "") -> Array:
	var out := []
	for i in vars.size():
		for j in range(i + 1, vars.size()):
			if focus != "" and vars[i].id != focus and vars[j].id != focus:
				continue
			var x := xcorr(vars[i], vars[j], max_lag)
			if not x.is_empty():
				out.append({"i": i, "j": j, "rs": x.rs, "best": x.best, "r": x.r})
	sort_pairs(out)
	return out


static func sort_pairs(pairs: Array) -> void:
	pairs.sort_custom(func(x, y): return abs(x.r) > abs(y.r))


static func strength_text(r: float) -> String:
	var a: float = abs(r)
	if a < 0.1:
		return TranslationServer.translate("no relation")
	if a < 0.3:
		return TranslationServer.translate("weak")
	if a < 0.5:
		return TranslationServer.translate("moderate")
	return TranslationServer.translate("strong")
