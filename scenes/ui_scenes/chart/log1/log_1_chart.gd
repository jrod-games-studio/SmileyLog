extends Control
## Tab 2a: history of one daily feature (bars / curve) or a list of all notes.
## The range always ends at the day selected in the calendar.

const NOTES_KEY := "__notes__"
const CORR_KEY := "__corr__"
static var sel_lag := 0          # correlations: 0 = same day, 1 = next day
static var sel_pair := ["", ""]  # correlations: selected variable ids
const RANGES := [["w", "W"], ["m", "M"], ["y", "Y"], ["all", "All"]]

static var sel_feature := ""
static var sel_range := "w"
static var sel_agg := "day"  # day | week | month | year (averaged bars)
const AGG_NAMES := {"day": "Each day", "week": "Weekly Ø", "month": "Monthly Ø", "year": "Yearly Ø"}
const AGG_FOR_RANGE := {"w": ["day"], "m": ["day", "week"], "y": ["day", "week", "month"], "all": ["day", "week", "month", "year"]}
var buckets: Array = []  # in averaged mode: [{label, from, to, avg, n, notes}]

var is_up2date = false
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
	if not is_up2date:
		Data.node_log.log1.load_data(Data.year_month_day)
		_fill_dropdown()
		_rebuild_body()
		is_up2date = true


func _fill_dropdown() -> void:
	dropdown_items.clear()
	var active := Store.set1_ids_sorted(Data.set1, true)
	var all_ids := Store.set1_ids_sorted(Data.set1, false)
	dropdown_items.append([NOTES_KEY, "📝  All text notes"])
	dropdown_items.append([CORR_KEY, "🔗  Correlations"])
	dropdown_items.append([null, "Trackers"])
	for id in active:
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
var corr_m: Array = []
var corr_pair_box: VBoxContainer
var corr_matrix: CorrMatrix


func _build_correlations(keys: Array) -> void:
	UI.add_hint(body, "corr", "🔗 Which things change together? Each square compares two trackers (or the time spent on an activity). Green: they go up together. Orange: when one goes up, the other goes down. Tap a square to see the details.")
	body.add_child(UI.segmented([["0", tr("Same day")], ["1", tr("Next day")]], str(sel_lag), func(k):
		sel_lag = int(k)
		_rebuild_body(), 28, true))
	Data.node_log.log2.load_set2()  # activities may not be loaded yet if the timeline wasn't opened
	corr_vars = Correlation.build_variables(keys)
	if corr_vars.size() < 2 or keys.size() < Correlation.MIN_DAYS + 1:
		var l := UI.dim_label(tr("Not enough data yet. Choose a longer period (M, Y or All) or keep logging for a few more days."), 32)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(UI.margin(l, 20, 60, 20, 0))
		return
	corr_m = Correlation.matrix(corr_vars, sel_lag)
	# selection: keep the previous pair if possible, else the strongest one
	var sel := Vector2i(-1, -1)
	for i in corr_vars.size():
		for j in corr_vars.size():
			if corr_vars[i].id == sel_pair[0] and corr_vars[j].id == sel_pair[1] and corr_m[i][j].get("r") != null and not corr_m[i][j].get("self", false):
				sel = Vector2i(i, j)
	if sel.x < 0:
		sel = Correlation.strongest(corr_m, sel_lag)

	var card := UI.panel(Data.color_sep2, 40, 24)
	var cv := UI.vbox(10)
	card.add_child(cv)
	var title := UI.hbox(10)
	var tl := UI.label(tr("Correlations"), 40)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(tl)
	title.add_child(UI.dim_label("%s – %s" % [Store.pretty_date(keys[0]), Store.pretty_date(keys[-1])], 28))
	cv.add_child(title)
	if sel_lag == 1:
		var cap := UI.dim_label(tr("Rows: this day  →  columns: the next day"), 28)
		cv.add_child(cap)
	corr_matrix = CorrMatrix.new()
	cv.add_child(corr_matrix)
	corr_matrix.set_matrix(corr_vars, corr_m, sel_lag, sel)
	corr_matrix.cell_tapped.connect(func(i, j): _show_pair(i, j))
	var legend := UI.hbox(12)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	for item in [[Data.color_area, tr("go up together")], [Data.color_area2, tr("opposite")]]:
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(28, 28)
		sw.add_theme_stylebox_override("panel", UI.box(item[0], 8))
		var cc := CenterContainer.new()
		cc.add_child(sw)
		legend.add_child(cc)
		legend.add_child(UI.dim_label(item[1] + "   ", 26))
	cv.add_child(legend)
	body.add_child(card)

	corr_pair_box = UI.vbox(12)
	body.add_child(corr_pair_box)
	if sel.x >= 0:
		_show_pair(sel.x, sel.y)
	body.add_child(UI.spacer(0, 120))


func _show_pair(i: int, j: int) -> void:
	sel_pair = [corr_vars[i].id, corr_vars[j].id]
	for c in corr_pair_box.get_children():
		c.queue_free()
	var a: Dictionary = corr_vars[i]
	var b: Dictionary = corr_vars[j]
	var res := Correlation.pearson(a.values, b.values, sel_lag)
	if res.r == null:
		return
	var r: float = res.r
	var card := UI.panel(Data.color_sep2, 40, 28)
	var v := UI.vbox(12)
	card.add_child(v)
	var na: String = (a.symbol + " " + a.name).strip_edges()
	var nb: String = (b.symbol + " " + b.name).strip_edges()
	var head := UI.label((na + "  ↔  " + nb) if sel_lag == 0 else (na + "  →  " + nb + " " + tr("(next day)")), 34)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(head)
	var row := UI.hbox(16)
	var big := UI.label("r = %.2f" % r, 52, Data.color_area if r >= 0 else Data.color_area2)
	row.add_child(big)
	var st := UI.vbox(0)
	st.add_child(UI.label(Correlation.strength_text(r), 32))
	st.add_child(UI.dim_label(tr("based on %d days") % res.n, 26))
	row.add_child(st)
	v.add_child(row)
	if abs(r) >= 0.1:
		var more := tr("more") if r >= 0 else tr("less")
		var sentence := tr("Days with more %s tend to have %s %s") % [a.name, more, b.name]
		if sel_lag == 1:
			sentence = tr("After days with more %s, the next day tends to have %s %s") % [a.name, more, b.name]
		var sl := UI.label(sentence + ".", 30, Data.color_font_dim)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(sl)
	var sc := ScatterChart.new()
	v.add_child(sc)
	sc.set_points(res.xs, res.ys, tr("→ %s,  ↑ %s") % [a.name, b.name], "")
	var warn := UI.dim_label(tr("Correlation shows what changes together – not what causes what."), 26)
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(warn)
	corr_pair_box.add_child(card)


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
		var f: Dictionary = Data.set1.get(id, {"label": "?"})
		var item := UI.vbox(4)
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
