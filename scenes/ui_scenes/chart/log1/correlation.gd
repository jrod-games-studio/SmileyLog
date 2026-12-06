class_name Correlation
extends RefCounted
## Correlations between daily trackers and time spent on activities.
## Variables: {id, symbol, name, kind ("tracker"/"activity"), values: Array (per day, null = missing)}

const MIN_DAYS := 5  # fewer paired days -> no correlation shown


## Builds the variables for a list of day keys (oldest -> newest).
static func build_variables(keys: Array) -> Array:
	var vars := []
	for id in Store.set1_ids_sorted(Data.set1, true):
		var f: Dictionary = Data.set1[id]
		var vals := []
		var n := 0
		for k in keys:
			var e = Store.log1_day(k).get(id, {})
			var v = Store.display_value(f, e.get("v")) if typeof(e) == TYPE_DICTIONARY else null
			vals.append(v)
			if v != null:
				n += 1
		if n >= MIN_DAYS:
			var p := UI.split_entry(f)
			vars.append({"id": "t" + str(id), "symbol": p[0], "name": p[1], "label": str(f.label), "kind": "tracker", "values": vals})
	# activities: minutes per day (days without any timeline entry are missing)
	var minutes := {}
	var logged := []
	for k in keys:
		var spans := Store.day_spans(k)
		logged.append(not spans.is_empty())
		var day := {}
		for s in spans:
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
		vars.append({"id": "a" + str(id), "symbol": p[0], "name": p[1] + " " + TranslationServer.translate("(hours)"), "label": str(a.label), "kind": "activity", "values": vals, "color": str(a.get("color", "888888"))})
	return vars


## Pearson correlation of x[i] and y[i + lag]; returns {r, n, xs, ys}
static func pearson(x: Array, y: Array, lag := 0) -> Dictionary:
	var xs := []
	var ys := []
	for i in range(x.size() - lag):
		if x[i] != null and y[i + lag] != null:
			xs.append(float(x[i]))
			ys.append(float(y[i + lag]))
	var n := xs.size()
	if n < MIN_DAYS or _distinct(xs) < 3 or _distinct(ys) < 3:
		# too few days, or (almost) always the same value: r would be meaningless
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
		return {"r": null, "n": n, "xs": xs, "ys": ys}  # one of them never changes
	return {"r": sxy / sqrt(sxx * syy), "n": n, "xs": xs, "ys": ys}


static func _distinct(a: Array) -> int:
	var d := {}
	for v in a:
		d[snappedf(v, 0.01)] = true
		if d.size() >= 3:
			break
	return d.size()


## All pairs sorted by strength (|r|, strongest first).
## lag 0: each pair once. lag 1: both directions (A today -> B tomorrow), no A -> A.
## focus: variable id; if set, only pairs that include it.
## Returns [{i, j, r, n}] (indices into vars).
static func ranked(vars: Array, lag: int, focus := "") -> Array:
	var out := []
	for i in vars.size():
		for j in vars.size():
			if i == j or (lag == 0 and j < i):
				continue
			if focus != "" and vars[i].id != focus and vars[j].id != focus:
				continue
			var res := pearson(vars[i].values, vars[j].values, lag)
			if res.r == null:
				continue
			out.append({"i": i, "j": j, "r": res.r, "n": res.n})
	out.sort_custom(func(x, y): return abs(x.r) > abs(y.r))
	return out


static func strength_text(r: float) -> String:
	var a: float = abs(r)
	if a < 0.1:
		return TranslationServer.translate("no relation")
	if a < 0.3:
		return TranslationServer.translate("weak")
	if a < 0.5:
		return TranslationServer.translate("moderate")
	return TranslationServer.translate("strong")
