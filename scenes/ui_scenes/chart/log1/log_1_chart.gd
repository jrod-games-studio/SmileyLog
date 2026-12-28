extends Control
## Tab 2a: history of one daily feature (bars / curve) or a list of all notes.
## The range always ends at the day selected in the calendar.

const NOTES_KEY := "__notes__"
const CORR_KEY := "__corr__"
static var sel_lag := 7          # correlations: largest delay in days (0 = same day only)
static var sel_pair := ["", ""]  # correlations: the two variables in "pick two" mode
static var corr_mode := "top"     # top = strongest pairs, pick = choose two yourself
static var corr_focus := ""       # top mode: only pairs with this variable ("" = all)
static var corr_n := 3            # top mode: how many pairs
static var corr_cache := {}       # results of the last calculation (see _corr_key)
static var corr_job_key := ""     # key of the calculation that is running right now
const RANGES := [["w", "W"], ["m", "M"], ["y", "Y"], ["all", "All"]]

static var sel_feature := ""
static var sel_range := "w"
static var sel_agg := "day"  # day | week | month | year (averaged bars)
const AGG_NAMES := {"day": "Each day", "week": "Weekly Ø", "month": "Monthly Ø", "year": "Yearly Ø"}
const AGG_FOR_RANGE := {"w": ["day"], "m": ["day", "week"], "y": ["day", "week", "month"], "all": ["day", "week", "month", "year"]}
var buckets: Array = []  # in averaged mode: [{label, from, to, avg, n, notes}]

var is_up2date = false
var _built_version := -1  # Store.version the page was drawn from (data saved in another tab -> redraw)
var dropdown: Button
var dropdown_items: Array = []  # [id, text] for the picker
var body: VBoxContainer
var scroll: ScrollContainer
var chart: FeatureChart
var popup: PanelContainer


func _ready() -> void:
	var root := UI.vbox(24)
	var m := UI.margin(root, Data.margin_side, 30, Data.margin_side, 0)
	add_child(m)
	UI.full_rect(m)

	dropdown = UI.dropdown_button("", 40)
	dropdown.pressed.connect(func(): UI.pick("Show", dropdown_items, sel_feature, _on_pick))
	root.add_child(dropdown)
	root.add_child(UI.segmented(RANGES, sel_range, func(k):
		sel_range = k
		_rebuild_body()))

	scroll = UI.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body = UI.vbox(24)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)


func activate():
	self.show()
	if not is_up2date or _built_version != Store.version:
		Data.node_log.log1.load_data(Data.year_month_day)
		_fill_dropdown()
		_rebuild_body()
		is_up2date = true
		_built_version = Store.version


func _fill_dropdown() -> void:
	dropdown_items.clear()
	var active := Store.set1_ids_display(Data.set1, true)
	var all_ids := Store.set1_ids_sorted(Data.set1, false)
	dropdown_items.append([NOTES_KEY, "📝  All text notes"])
	dropdown_items.append([CORR_KEY, "🔗  Correlations"])
	# same order as the list in tab 1: ungrouped trackers, then each group
	for sec in Store.set1_sections(Data.set1, true):
		dropdown_items.append([null, "Trackers" if sec.id == "" else sec.name])
		for id in sec.ids:
			dropdown_items.append([id, Data.set1[id].label])
	var hidden := all_ids.filter(func(i): return not (i in active))
	if not hidden.is_empty():
		dropdown_items.append([null, "Hidden trackers"])
		for id in hidden:
			dropdown_items.append([id, Data.set1[id].label])
	if sel_feature == "" or not (sel_feature in all_ids or sel_feature == NOTES_KEY or sel_feature == CORR_KEY):
		sel_feature = active[0] if not active.is_empty() else NOTES_KEY
	_update_dropdown_text()


func _update_dropdown_text() -> void:
	for it in dropdown_items:
		if it[0] == sel_feature:
			UI.set_dropdown_text(dropdown, str(it[1]))


func _on_pick(id) -> void:
	sel_feature = id
	_update_dropdown_text()
	_rebuild_body()


func _rebuild_body() -> void:
	for c in body.get_children():
		c.queue_free()
	chart = null
	popup = null
	scroll.scroll_vertical = 0
	var keys := Store.range_keys(Data.year_month_day, sel_range)
	UI.add_hint(body, "chart1", "📈 See how a tracker changed over time. Pick it above, choose the period, then tap or swipe across the chart to see each day.")
	if sel_feature == NOTES_KEY:
		_build_notes_list(keys, Store.set1_ids_sorted(Data.set1, false), true)
	elif sel_feature == CORR_KEY:
		_build_correlations(keys)
	else:
		_build_feature(keys)


# ------------------------------------------------------------------ feature chart
func _build_feature(keys: Array) -> void:
	var f: Dictionary = Data.set1[sel_feature]
	var values := []
	var notes := []
	var s := 0.0
	var n := 0
	var lo = null
	var hi = null
	for k in keys:
		var day := Store.log1_day(k)
		var e = day.get(sel_feature, {})
		var v = null
		var note := ""
		if typeof(e) == TYPE_DICTIONARY:
			v = Store.display_value(f, e.get("v"))
			note = str(e.get("n", ""))
		values.append(v)
		notes.append(note)
		if v != null:
			s += v
			n += 1
			lo = v if lo == null else min(lo, v)
			hi = v if hi == null else max(hi, v)

	var card := UI.panel(Data.color_sep2, 40, 20)
	var cv := UI.vbox(8)
	card.add_child(cv)
	var title := UI.hbox(10)
	var name_l := UI.label(f.label, 40)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.clip_text = true
	title.add_child(name_l)
	title.add_child(UI.dim_label("%s – %s" % [Store.pretty_date(keys[0]), Store.pretty_date(keys[-1])], 28))
	cv.add_child(UI.margin(title, 16, 8, 16, 0))

	# averaging switch (only the options that make sense for the period)
	var allowed: Array = AGG_FOR_RANGE.get(sel_range, ["day"])
	# keep the user's choice for later; just don't use it where it isn't offered
	var agg: String = sel_agg if sel_agg in allowed else "day"
	if allowed.size() > 1:
		var opts := []
		for a in allowed:
			opts.append([a, tr(AGG_NAMES[a])])
		var seg := UI.segmented(opts, agg, func(k):
			sel_agg = k
			_rebuild_body(), 28, true)
		body.add_child(seg)
		body.move_child(seg, card.get_index() if card.get_parent() == body else body.get_child_count() - 1)

	chart = FeatureChart.new()
	cv.add_child(chart)
	buckets = []
	if agg == "day":
		chart.set_data(keys, values, notes, float(f.get("min", 0)), float(f.get("max", 10)), int(f.get("positive", 1)))
	else:
		buckets = make_buckets(keys, values, notes, agg)
		var bkeys := []
		var bvals := []
		var bnotes := []
		var blabels := []
		for b in buckets:
			bkeys.append(b.from)
			bvals.append(b.avg)
			bnotes.append("x" if b.notes > 0 else "")
			blabels.append(b.label)
		chart.set_data(bkeys, bvals, bnotes, float(f.get("min", 0)), float(f.get("max", 10)), int(f.get("positive", 1)))
		chart.bucket_labels = blabels
	chart.point_tapped.connect(_on_point_tapped)

	var stats := UI.hbox(10)
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	if n > 0:
		for item in [["Ø", Store.format_value(s / n)], ["min", Store.format_value(lo)], ["max", Store.format_value(hi)], ["days", "%d/%d" % [n, keys.size()]]]:
			stats.add_child(_stat_chip(item[0], item[1]))
	else:
		stats.add_child(UI.dim_label("No values in this period", 32))
	cv.add_child(UI.margin(stats, 8, 4, 8, 12))
	body.add_child(card)

	var hint := UI.dim_label("Tap a day for details  ·  ● = day has a note", 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(hint)

	# notes of this feature in the period
	_build_notes_list(keys, [sel_feature], false)


func _stat_chip(name: String, value: String) -> Control:
	var p := UI.panel(Data.color_sep1, 26, 14)
	var h := UI.hbox(8)
	h.add_child(UI.dim_label(name, 28))
	h.add_child(UI.label(value, 32))
	p.add_child(h)
	return p


var _pop_head: Label
var _pop_value: Label
var _pop_note: Label


func _on_point_tapped(i: int) -> void:
	if i < 0:
		if popup != null and is_instance_valid(popup):
			popup.queue_free()
		popup = null
		return
	if popup == null or not is_instance_valid(popup):
		popup = UI.panel(Data.color_field, 30, 24)
		popup.mouse_filter = Control.MOUSE_FILTER_STOP
		var v_box := UI.vbox(6)
		var head := UI.hbox(12)
		_pop_head = UI.label("", 32)
		_pop_value = UI.label("", 36)
		head.add_child(_pop_head)
		head.add_child(UI.expander())
		head.add_child(_pop_value)
		v_box.add_child(head)
		_pop_note = UI.label("", 30)
		_pop_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pop_note.custom_minimum_size.x = 560
		v_box.add_child(_pop_note)
		popup.add_child(v_box)
		chart.add_child(popup)
		popup.gui_input.connect(func(ev):
			if UI.is_release(ev):
				chart.selected = -1
				chart.queue_redraw()
				_on_point_tapped(-1))
	var key: String = chart.keys[i]
	var v = chart.values[i]
	var note: String = chart.notes[i]
	if not buckets.is_empty():
		var b = buckets[i]
		_pop_head.text = "%s – %s" % [Store.pretty_date(b.from), Store.pretty_date(b.to, true)]
		_pop_head.add_theme_color_override("font_color", Data.color_font)
		_pop_value.text = ("Ø " + Store.format_value(v)) if v != null else tr("no value")
		_pop_note.text = tr("%d of %d days logged") % [b.n, b.days] + ("" if b.notes == 0 else "  ·  " + (tr("1 note") if b.notes == 1 else tr("%d notes") % b.notes))
		_pop_note.add_theme_color_override("font_color", Data.color_font_dim)
		popup.reset_size()
		var bw: float = popup.get_combined_minimum_size().x
		popup.position = Vector2(clamp(chart.x_of(i) - bw * 0.5, 0.0, max(0.0, chart.size.x - bw)), 0)
		return
	_pop_head.text = "%s %s" % [Store.weekday_name(key), Store.pretty_date(key, true)]
	_pop_head.add_theme_color_override("font_color", Data.color_area if Store.is_weekend(key) else Data.color_font)
	_pop_value.text = Store.format_value(v) if v != null else "no value"
	_pop_note.text = note if note != "" else "No note"
	_pop_note.add_theme_color_override("font_color", Data.color_font if note != "" else Data.color_font_dim)
	popup.reset_size()
	var w: float = popup.get_combined_minimum_size().x
	popup.position = Vector2(clamp(chart.x_of(i) - w * 0.5, 0.0, max(0.0, chart.size.x - w)), 0)


# ------------------------------------------------------------------ correlations
var corr_vars: Array = []
var corr_pairs: Array = []  # [{i, j, rs, best, r}] strongest first
var corr_smiley: LoadingSmiley = null


func _corr_key(keys: Array) -> String:
	return "%s|%s|%d|%d|%d" % [keys[0], keys[-1], keys.size(), sel_lag, Store.version]


func _build_correlations(keys: Array) -> void:
	UI.add_hint(body, "corr2", "🔗 Which things change together, also with a delay? SmileyLog compares every pair on the same day and up to 7 days later and shows the strongest. Tap a pair to see the details.")
	body.add_child(UI.segmented([["top", tr("Strongest pairs")], ["pick", tr("Pick two")]], corr_mode, func(k):
		corr_mode = k
		_rebuild_body(), 30))
	body.add_child(UI.segmented([["0", tr("Same day only")], [str(Correlation.MAX_LAG), tr("Up to 7 days later")]], str(sel_lag), func(k):
		sel_lag = int(k)
		_rebuild_body(), 28, true))
	if keys.size() < Correlation.MIN_DAYS + 1:
		_corr_not_enough()
		return
	var key := _corr_key(keys)
	if corr_cache.get("key", "") != key:
		# not calculated yet: show the loading smiley and calculate in small steps
		var box := UI.vbox(16)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		var sm := LoadingSmiley.new()
		sm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(sm)
		var l := UI.dim_label(tr("Looking for patterns…"), 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		body.add_child(UI.margin(box, 0, 60, 0, 0))
		corr_smiley = sm
		if corr_job_key != key:
			_calc_correlations(keys, key)
		return
	corr_vars = corr_cache.vars
	corr_pairs = corr_cache.pairs
	if corr_vars.size() < 2:
		_corr_not_enough()
		return
	var period := UI.dim_label("%s – %s" % [Store.pretty_date(keys[0]), Store.pretty_date(keys[-1])], 26)
	period.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(period)
	if corr_mode == "pick":
		_build_pick_two()
	else:
		_build_top_pairs()
	var warn := UI.dim_label(tr("Correlation shows what changes together – not what causes what. With many pairs and delays, some strong results happen by chance: trust patterns that show up again in other periods."), 26)
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(UI.margin(warn, 20, 10, 20, 0))
	body.add_child(UI.spacer(0, 120))


func _corr_not_enough() -> void:
	var l := UI.dim_label(tr("Not enough data yet. Choose a longer period (M, Y or All) or keep logging for a few more days."), 32)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(UI.margin(l, 20, 60, 20, 0))


## Loads the days and computes all cross-correlations without freezing the app:
## the work is split into slices of a few milliseconds, one slice per frame.
func _calc_correlations(keys: Array, key: String) -> void:
	corr_job_key = key
	Data.node_log.log2.load_set2()  # activities may not be loaded yet if the timeline wasn't opened
	const SLICE_US := 12000
	var t0 := Time.get_ticks_usec()
	var days1 := []
	var spans := []
	for i in keys.size():
		days1.append(Store.log1_day(keys[i]))
		spans.append(Store.day_spans(keys[i]))
		if Time.get_ticks_usec() - t0 > SLICE_US:
			_corr_progress(0.4 * i / keys.size())
			await get_tree().process_frame
			if corr_job_key != key:
				return  # a newer calculation was started
			t0 = Time.get_ticks_usec()
	var vars := Correlation.build_variables(keys, days1, spans)
	var pairs := []
	var total: int = max(1, vars.size() * (vars.size() - 1) / 2)
	var done := 0
	for i in vars.size():
		for j in range(i + 1, vars.size()):
			var x := Correlation.xcorr(vars[i], vars[j], sel_lag)
			if not x.is_empty():
				pairs.append({"i": i, "j": j, "rs": x.rs, "best": x.best, "r": x.r})
			done += 1
			if Time.get_ticks_usec() - t0 > SLICE_US:
				_corr_progress(0.4 + 0.6 * done / total)
				await get_tree().process_frame
				if corr_job_key != key:
					return
				t0 = Time.get_ticks_usec()
	Correlation.sort_pairs(pairs)
	_corr_progress(1.0)
	corr_cache = {"key": key, "vars": vars, "pairs": pairs}
	corr_job_key = ""
	if sel_feature == CORR_KEY and is_inside_tree():
		_rebuild_body()


func _corr_progress(p: float) -> void:
	if corr_smiley != null and is_instance_valid(corr_smiley):
		corr_smiley.progress = p


func _var_index(id: String) -> int:
	for i in corr_vars.size():
		if corr_vars[i].id == id:
			return i
	return -1


func _var_name(i: int) -> String:
	return (corr_vars[i].symbol + " " + corr_vars[i].name).strip_edges()


## Picker items: trackers first, then activities
func _var_items(with_all: bool) -> Array:
	var items := []
	if with_all:
		items.append(["", tr("All trackers & activities")])
	var kinds := [["tracker", tr("Trackers")], ["activity", tr("Activities")]]
	for kd in kinds:
		var first := true
		for v in corr_vars:
			if v.kind != kd[0]:
				continue
			if first:
				items.append([null, kd[1]])
				first = false
			items.append([v.id, (v.symbol + "  " + v.name).strip_edges()])
	return items


func _build_top_pairs() -> void:
	if corr_focus != "" and _var_index(corr_focus) < 0:
		corr_focus = ""
	var fb := UI.dropdown_button(tr("All trackers & activities") if corr_focus == "" else _var_name(_var_index(corr_focus)), 34)
	fb.pressed.connect(func(): UI.pick(tr("Pairs with…"), _var_items(true), corr_focus, func(id):
		corr_focus = id
		_rebuild_body()))
	body.add_child(fb)
	body.add_child(UI.segmented([["3", tr("Top 3")], ["10", tr("Top 10")], ["100", tr("Top 100")]], str(corr_n), func(k):
		corr_n = int(k)
		_rebuild_body(), 28, true))
	var pairs := corr_pairs
	if corr_focus != "":
		pairs = pairs.filter(func(p): return corr_vars[p.i].id == corr_focus or corr_vars[p.j].id == corr_focus)
	if pairs.is_empty():
		var l := UI.dim_label(tr("No pairs with enough days in this period."), 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(UI.margin(l, 20, 40, 20, 0))
		return
	var n: int = min(corr_n, pairs.size())
	for k in n:
		# Top 3: all charts open. Top 10/100: only the strongest one, others open on tap.
		body.add_child(_pair_row(k + 1, pairs[k], corr_n == 3 or k == 0))
	if pairs.size() < corr_n and corr_n > 3:
		var more := UI.dim_label(tr("%d pairs in total") % pairs.size(), 26)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(more)


## Leading variable first: returns [first, second, days] for a lag d of pair (i, j)
func _ordered(i: int, j: int, d: int) -> Array:
	return [i, j, d] if d >= 0 else [j, i, -d]


func _lag_text(days: int) -> String:
	if days == 0:
		return tr("same day")
	if days == 1:
		return tr("1 day later")
	return tr("%d days later") % days


## A ranked pair: tappable header (rank, names, delay, r); details open below it.
func _pair_row(rank: int, p: Dictionary, open: bool) -> Control:
	var card := UI.panel(Data.color_sep2, 34, 20)
	var v := UI.vbox(10)
	card.add_child(v)
	var head := Button.new()
	head.focus_mode = Control.FOCUS_NONE
	head.flat = true
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	for st_name in ["normal", "hover", "pressed", "focus"]:
		head.add_theme_stylebox_override(st_name, StyleBoxEmpty.new())
	var h := UI.hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(h)
	var rk := UI.dim_label("%d." % rank, 30)
	rk.custom_minimum_size.x = 58
	var o := _ordered(p.i, p.j, p.best)
	var names := UI.vbox(0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := UI.label(_var_name(o[0]) + ("  &  " if o[2] == 0 else "  →  ") + _var_name(o[1]), 30)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(nm)
	names.add_child(UI.dim_label(_lag_text(o[2]), 24))
	var rv := UI.label("%.2f" % p.r, 34, Data.color_area if p.r >= 0 else Data.color_area2)
	var chev := UI.icon("chevron_down", "▾", 40, Data.color_font_dim)
	for c in [rk, names, rv, chev] + names.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in [rk, names, rv, chev]:
		h.add_child(c)
	head.add_child(h)
	v.add_child(head)
	h.minimum_size_changed.connect(func(): head.custom_minimum_size.y = h.get_combined_minimum_size().y)
	head.custom_minimum_size.y = 96
	var st := {"details": null}  # lambdas copy local variables, so keep state in a dictionary
	var toggle := func():
		if st.details == null:
			st.details = _pair_details(p.i, p.j, p.rs, p.best, true)
			v.add_child(st.details)
		else:
			st.details.visible = not st.details.visible
		chev.pivot_offset = chev.size * 0.5
		chev.rotation_degrees = 180 if st.details.visible else 0
	head.pressed.connect(toggle)
	if open:
		toggle.call()
	return card


func _build_pick_two() -> void:
	var a := _var_index(sel_pair[0])
	var b := _var_index(sel_pair[1])
	if a < 0 or b < 0 or a == b:
		if corr_pairs.is_empty():
			a = 0
			b = 1
		else:
			a = corr_pairs[0].i
			b = corr_pairs[0].j
		sel_pair = [corr_vars[a].id, corr_vars[b].id]
	var labels := [tr("First"), tr("Second")]
	for slot in 2:
		var row := UI.hbox(14)
		var cap := UI.dim_label(labels[slot], 28)
		cap.custom_minimum_size.x = 150
		row.add_child(cap)
		var btn := UI.dropdown_button(_var_name(a if slot == 0 else b), 32)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s := slot
		btn.pressed.connect(func(): UI.pick(labels[s], _var_items(false), sel_pair[s], func(id):
			sel_pair[s] = id
			_rebuild_body()))
		row.add_child(btn)
		body.add_child(row)
	var x := Correlation.xcorr(corr_vars[a], corr_vars[b], sel_lag)
	var card := UI.panel(Data.color_sep2, 34, 24)
	if x.is_empty():
		var l := UI.dim_label(tr("Not enough days where both were logged."), 28)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(l)
	else:
		card.add_child(_pair_details(a, b, x.rs, x.best))
	body.add_child(card)


## Correlogram over all delays + the scatter plot and explanation for the chosen delay
func _pair_details(i: int, j: int, rs: Array, best: int, in_row := false) -> Control:
	var v := UI.vbox(12)
	var info := UI.vbox(12)
	if sel_lag > 0:
		var cg := Correlogram.new()
		v.add_child(cg)
		cg.set_data(rs, sel_lag, best, "← " + tr("%s first") % corr_vars[j].name, tr("%s first") % corr_vars[i].name + " →")
		cg.lag_tapped.connect(func(d): _fill_lag_info(info, i, j, d, in_row))
	v.add_child(info)
	_fill_lag_info(info, i, j, best, in_row)
	return v


func _fill_lag_info(box: VBoxContainer, i: int, j: int, d: int, in_row := false) -> void:
	for c in box.get_children():
		c.queue_free()
	var o := _ordered(i, j, d)
	var a: Dictionary = corr_vars[o[0]]
	var b: Dictionary = corr_vars[o[1]]
	var days: int = o[2]
	var res := Correlation.pearson(a.values, b.values, days)
	var t := UI.label(_var_name(o[0]) + "  →  " + _var_name(o[1]) + "  ·  " + _lag_text(days), 30)
	if days == 0:
		t.text = _var_name(o[0]) + "  &  " + _var_name(o[1]) + "  ·  " + _lag_text(0)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not (in_row and sel_lag == 0):  # same day only: the row already says it
		box.add_child(t)
	else:
		t.free()
	if res.r == null:
		var l := UI.dim_label(tr("Not enough days where both were logged."), 28)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
		return
	var r: float = res.r
	var row := UI.hbox(16)
	row.add_child(UI.label("r = %.2f" % r, 48, Data.color_area if r >= 0 else Data.color_area2))
	var st := UI.vbox(0)
	st.add_child(UI.label(Correlation.strength_text(r), 30))
	st.add_child(UI.dim_label(tr("based on %d days") % res.n, 26))
	row.add_child(st)
	box.add_child(row)
	if abs(r) >= 0.1:
		var more := tr("more") if r >= 0 else tr("less")
		var sentence := tr("Days with more %s tend to have %s %s") % [a.name, more, b.name]
		if days == 1:
			sentence = tr("After days with more %s, the next day tends to have %s %s") % [a.name, more, b.name]
		elif days > 1:
			sentence = tr("After days with more %s, %d days later there tends to be %s %s") % [a.name, days, more, b.name]
		var sl := UI.label(sentence + ".", 28, Data.color_font_dim)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(sl)
	var sc := ScatterChart.new()
	box.add_child(sc)
	var yl: String = b.name if days == 0 else b.name + " (" + _lag_text(days) + ")"
	sc.set_points(res.xs, res.ys, tr("→ %s,  ↑ %s") % [a.name, yl], "")


# ------------------------------------------------------------------ averaging
## Groups daily values into calendar weeks (Mon–Sun), months or years.
## avg = mean of the logged days (days without a value are not counted).
static func make_buckets(keys: Array, values: Array, notes: Array, mode: String) -> Array:
	var out := []
	var cur = null
	var multi_year: bool = keys.size() > 0 and keys[0].substr(0, 4) != keys[-1].substr(0, 4)
	for i in keys.size():
		var k: String = keys[i]
		var bid := ""
		match mode:
			"week":
				bid = Store.key_add_days(k, -Store.weekday_idx(k))
			"month":
				bid = k.substr(0, 6)
			_:
				bid = k.substr(0, 4)
		if cur == null or cur.id != bid:
			var lab := ""
			match mode:
				"week":
					lab = Store.pretty_date(bid)
				"month":
					lab = TranslationServer.translate(UI.MONTHS[int(k.substr(4, 2)) - 1]) + (" " + k.substr(2, 2) if multi_year else "")
				_:
					lab = k.substr(0, 4)
			cur = {"id": bid, "label": lab, "from": k, "to": k, "sum": 0.0, "n": 0, "days": 0, "notes": 0, "avg": null}
			out.append(cur)
		cur.to = k
		cur.days += 1
		if values[i] != null:
			cur.sum += float(values[i])
			cur.n += 1
		if str(notes[i]).strip_edges() != "":
			cur.notes += 1
	for b in out:
		b.avg = b.sum / b.n if b.n > 0 else null
	return out


# ------------------------------------------------------------------ notes list
## One card per day (newest first) with the weekday on the left.
func _build_notes_list(keys: Array, feature_ids: Array, show_empty_hint: bool) -> void:
	var count := 0
	var header_added := false
	for idx in range(keys.size() - 1, -1, -1):
		var key: String = keys[idx]
		var day := Store.log1_day(key)
		var entries := []
		for id in feature_ids:
			var e = day.get(id, {})
			if typeof(e) == TYPE_DICTIONARY and str(e.get("n", "")).strip_edges() != "":
				entries.append([id, e])
		if show_empty_hint:  # "All text notes": also the notes of the timeline
			entries.append_array(_span_note_entries(key))
		if entries.is_empty():
			continue
		if not header_added and not show_empty_hint:
			body.add_child(UI.margin(UI.label("Notes", 40), 8, 20, 8, 0))
			header_added = true
		body.add_child(_day_note_card(key, entries, feature_ids.size() > 1))
		count += entries.size()
	if count == 0 and show_empty_hint:
		var l := UI.dim_label("No notes in this period", 34)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(UI.margin(l, 0, 80, 0, 0))
	body.add_child(UI.spacer(0, 120))


## Timeline notes of a day as note entries ["__span__", {n, span, acts}]
static func _span_note_entries(key: String) -> Array:
	var out := []
	for s in Store.day_spans(key):
		if s.note == "":
			continue
		var names := []
		for id in s.ids:
			if Data.set2.has(id):
				names.append(UI.split_entry(Data.set2[id])[1])
		var to_txt := "24:00" if s.to >= 1440 else "%02d:%02d" % [s.to / 60, s.to % 60]
		out.append(["__span__", {"n": s.note, "span": "%02d:%02d–%s" % [s.from / 60, s.from % 60, to_txt], "acts": ", ".join(names)}])
	return out


func _day_note_card(key: String, entries: Array, show_feature: bool) -> Control:
	var weekend := Store.is_weekend(key)
	var card := HBoxContainer.new()
	card.add_theme_constant_override("separation", 0)
	# left: weekday column
	var left := PanelContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_PASS
	var lsb := UI.box(Data.color_weekend if weekend else Data.color_sep1, 0)
	lsb.corner_radius_top_left = 32
	lsb.corner_radius_bottom_left = 32
	left.add_theme_stylebox_override("panel", lsb)
	left.custom_minimum_size.x = 150
	var lv := UI.vbox(0)
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_child(UI.label(Store.weekday_name(key), 44, Data.color_area if weekend else Data.color_font, HORIZONTAL_ALIGNMENT_CENTER))
	lv.add_child(UI.label(Store.pretty_date(key), 26, Data.color_font_dim, HORIZONTAL_ALIGNMENT_CENTER))
	if key.substr(0, 4) != Store.today_key().substr(0, 4):
		lv.add_child(UI.label(key.substr(0, 4), 24, Data.color_font_dim, HORIZONTAL_ALIGNMENT_CENTER))
	left.add_child(lv)
	card.add_child(left)
	# right: entries
	var right := PanelContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_PASS
	var rsb := UI.box(Data.color_sep2, 0)
	rsb.corner_radius_top_right = 32
	rsb.corner_radius_bottom_right = 32
	rsb.set_content_margin_all(26)
	right.add_theme_stylebox_override("panel", rsb)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rv := UI.vbox(18)
	for en in entries:
		var id: String = en[0]
		var e: Dictionary = en[1]
		var item := UI.vbox(4)
		if id == "__span__":
			var sh := UI.hbox(10)
			var sl := UI.label("🕒 " + str(e.span), 28, Data.color_area)
			sh.add_child(sl)
			var al := UI.label(str(e.acts), 28, Data.color_font_dim)
			al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			al.clip_text = true
			al.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			sh.add_child(al)
			item.add_child(sh)
			var st := UI.label(str(e.n), 33)
			st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item.add_child(st)
			rv.add_child(item)
			continue
		var f: Dictionary = Data.set1.get(id, {"label": "?"})
		if show_feature:
			var head := UI.hbox(10)
			var fl := UI.label(f.label, 28, Data.color_font_dim)
			fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl.clip_text = true
			head.add_child(fl)
			var v = Store.display_value(f, e.get("v"))
			if v != null:
				head.add_child(UI.label(Store.format_value(v), 28, Data.color_area))
			item.add_child(head)
		var t := UI.label(str(e.n), 33)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.add_child(t)
		rv.add_child(item)
	right.add_child(rv)
	card.add_child(right)
	return card
