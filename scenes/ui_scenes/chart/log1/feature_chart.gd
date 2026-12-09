class_name FeatureChart
extends Control
## Custom-drawn chart for one daily feature.
## Few days  -> rounded bars with a soft vertical gradient.
## Many days -> thin raw line + smooth 7-day average curve with gradient fill.
## Tap a day to select it (signal point_tapped). Days with a note get a dot.

signal point_tapped(index: int)

var keys: Array = []      # "YYYYMMDD", oldest -> newest
var values: Array = []    # displayed values or null
var notes: Array = []     # String per day
var vmin := 0.0
var vmax := 10.0
var kind := 1             # feature "positive" type (0 lower is better, 1 higher is better, 2 amount, 3 time, 4 duration)
var selected := -1
var bucket_labels: Array = []  # averaged mode: one label per bar (week / month / year)

const PAD_L := 70.0
const PAD_R := 14.0
const PAD_T := 46.0
const PAD_B := 96.0
const BAR_MIN_SLOT := 22.0

var _font: Font
var _press_pos := Vector2.ZERO


func _ready() -> void:
	_font = get_theme_default_font()
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(0, 680)


func set_data(keys_new: Array, values_new: Array, notes_new: Array, vmin_new: float, vmax_new: float, kind_new: int) -> void:
	keys = keys_new
	values = values_new
	notes = notes_new
	vmin = vmin_new
	vmax = vmax_new if vmax_new > vmin_new else vmin_new + 1.0
	kind = kind_new
	selected = -1
	queue_redraw()


func plot_rect() -> Rect2:
	return Rect2(PAD_L, PAD_T, max(10.0, size.x - PAD_L - PAD_R), max(10.0, size.y - PAD_T - PAD_B))


func slot_w() -> float:
	return plot_rect().size.x / max(1, keys.size())


func uses_bars() -> bool:
	return slot_w() >= BAR_MIN_SLOT


func x_of(i: int) -> float:
	var r := plot_rect()
	return r.position.x + slot_w() * (i + 0.5)


func y_of(v: float) -> float:
	var r := plot_rect()
	var rel: float = clamp((v - vmin) / (vmax - vmin), 0.0, 1.0)
	return r.end.y - rel * r.size.y


## Color of a value: ratings go red -> green by "goodness", others use the accent
func value_color(v) -> Color:
	if v == null:
		return Data.color_font_dim
	var rel: float = clamp((float(v) - vmin) / (vmax - vmin), 0.0, 1.0)
	var sat := 0.5 if Data.is_dark_theme else 0.62
	var val := 0.95 if Data.is_dark_theme else 0.82
	if kind == 0:
		return Color.from_hsv(lerp(0.36, 0.0, rel), sat, val)
	if kind == 1:
		return Color.from_hsv(lerp(0.0, 0.36, rel), sat, val)
	return Data.color_area.lerp(Data.color_font, 0.25 * (1.0 - rel))


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	if keys.is_empty():
		return
	var r := plot_rect()
	_draw_weekend_bands(r)
	_draw_grid(r)
	if uses_bars():
		_draw_bars(r)
	else:
		_draw_curve(r)
	_draw_x_labels(r)
	_draw_selection(r)


func _draw_weekend_bands(r: Rect2) -> void:
	if keys.size() > 62 or not bucket_labels.is_empty():
		return
	var sw := slot_w()
	for i in keys.size():
		if Store.is_weekend(keys[i]):
			draw_rect(Rect2(r.position.x + sw * i, r.position.y - 8, sw, r.size.y + 8), Color(Data.color_weekend, 0.55))


func _draw_grid(r: Rect2) -> void:
	var fs := 26
	for t in [0.0, 0.5, 1.0]:
		var v: float = lerp(vmin, vmax, t)
		var y := y_of(v)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(Data.color_font, 0.07), 2.0)
		var txt := Store.format_value(v)
		var ts := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_RIGHT, -1, fs)
		draw_string(_font, Vector2(r.position.x - 14 - ts.x, y + ts.y * 0.3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Data.color_font_dim)


func _rounded_bar(rect: Rect2, radius: float, c_top: Color, c_bottom: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var top := rect.position.y
	var bot := rect.end.y
	var h: float = max(1.0, bot - top)
	if h < 3.0 or rect.size.x < 3.0:
		draw_rect(rect, c_top)
		return
	radius = min(radius, rect.size.x * 0.5, h * 0.5 - 0.5)
	var add := func(p: Vector2):
		if pts.size() > 0 and pts[pts.size() - 1].distance_to(p) < 0.5:
			return  # skip duplicate vertices (breaks triangulation)
		pts.append(p)
		cols.append(c_top.lerp(c_bottom, clamp((p.y - top) / h, 0.0, 1.0)))
	add.call(Vector2(rect.position.x, bot))
	var steps := 8
	# top-left arc
	for s in range(steps + 1):
		var a := PI + (PI * 0.5) * s / steps
		add.call(Vector2(rect.position.x + radius, top + radius) + Vector2(cos(a), sin(a)) * radius)
	# top-right arc
	for s in range(steps + 1):
		var a := PI * 1.5 + (PI * 0.5) * s / steps
		add.call(Vector2(rect.end.x - radius, top + radius) + Vector2(cos(a), sin(a)) * radius)
	add.call(Vector2(rect.end.x, bot))
	draw_polygon(pts, cols)


func _draw_bars(r: Rect2) -> void:
	var sw := slot_w()
	var bw: float = min(sw * 0.62, 86.0)
	for i in keys.size():
		var cx := x_of(i)
		var v = values[i]
		if v == null:
			# missing day: small dim dash on the baseline
			draw_line(Vector2(cx - bw * 0.25, r.end.y - 3), Vector2(cx + bw * 0.25, r.end.y - 3), Color(Data.color_font, 0.18), 4.0, true)
		else:
			var y := y_of(float(v))
			var top: float = min(y, r.end.y - 10.0)
			var c := value_color(v)
			var fade := 1.0 if (selected < 0 or selected == i) else 0.45
			_rounded_bar(Rect2(cx - bw * 0.5, top, bw, r.end.y - top), bw * 0.5 if bw < 40 else 22.0, Color(c, fade), Color(c, 0.16 * fade))
			if keys.size() <= 14 or (not bucket_labels.is_empty() and keys.size() <= 16):
				var txt := Store.format_value(float(v))
				var ts := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 28)
				var ty: float = top - 12
				if notes[i] != "":
					ty -= 22
				draw_string(_font, Vector2(cx - ts.x * 0.5, ty), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(Data.color_font, 0.8 * fade))
		if notes[i] != "":
			var ny: float = r.end.y - 22.0 if v == null else min(y_of(float(v)), r.end.y - 10.0) - 18.0
			_note_dot(Vector2(cx, ny), 8.0)


func _note_dot(p: Vector2, rad: float) -> void:
	draw_circle(p, rad + 3.0, Data.color_bg)
	draw_circle(p, rad, Data.color_area)


func _segments(pts: Array, max_gap: int) -> Array:
	# split points [{i, v}] into segments where days are missing for too long
	var segs := []
	var cur := []
	var last := -1000
	for p in pts:
		if last >= 0 and p.i - last > max_gap and not cur.is_empty():
			segs.append(cur)
			cur = []
		cur.append(p)
		last = p.i
	if not cur.is_empty():
		segs.append(cur)
	return segs


func _smooth(seg: Array) -> Array:
	# Catmull-Rom through the points; returns [Vector2, value]
	var out := []
	var n := seg.size()
	if n == 1:
		return [[Vector2(x_of(seg[0].i), y_of(seg[0].v)), seg[0].v]]
	var sub := 6 if n < 120 else 3
	for k in range(n - 1):
		var p0 = seg[max(k - 1, 0)]
		var p1 = seg[k]
		var p2 = seg[k + 1]
		var p3 = seg[min(k + 2, n - 1)]
		var a0 := Vector2(x_of(p0.i), y_of(p0.v))
		var a1 := Vector2(x_of(p1.i), y_of(p1.v))
		var a2 := Vector2(x_of(p2.i), y_of(p2.v))
		var a3 := Vector2(x_of(p3.i), y_of(p3.v))
		for s in sub:
			var t := float(s) / sub
			var t2 := t * t
			var t3 := t2 * t
			var p := 0.5 * ((2.0 * a1) + (-a0 + a2) * t + (2.0 * a0 - 5.0 * a1 + 4.0 * a2 - a3) * t2 + (-a0 + 3.0 * a1 - 3.0 * a2 + a3) * t3)
			var r := plot_rect()
			p.y = clamp(p.y, r.position.y, r.end.y)
			out.append([p, lerp(float(p1.v), float(p2.v), t)])
	var last = seg[n - 1]
	out.append([Vector2(x_of(last.i), y_of(last.v)), last.v])
	return out


func _draw_curve(r: Rect2) -> void:
	var raw := []
	for i in keys.size():
		if values[i] != null:
			raw.append({"i": i, "v": float(values[i])})
	# rolling average over the last 7 logged days (only for long ranges)
	var avg := []
	var use_avg := keys.size() > 45
	if use_avg:
		for i in keys.size():
			var s := 0.0
			var c := 0
			for j in range(max(0, i - 6), i + 1):
				if values[j] != null:
					s += float(values[j])
					c += 1
			if c >= 2 and values[i] != null:
				avg.append({"i": i, "v": s / c})
		# faint raw line
		for seg in _segments(raw, 3):
			if seg.size() < 2:
				continue
			var pl := PackedVector2Array()
			for p in seg:
				pl.append(Vector2(x_of(p.i), y_of(p.v)))
			draw_polyline(pl, Color(Data.color_font, 0.16), 2.0, true)
	var main_pts: Array = avg if use_avg else raw
	for seg in _segments(main_pts, 7 if use_avg else 3):
		var sm := _smooth(seg)
		# gradient fill below the curve
		for k in range(sm.size() - 1):
			var p0: Vector2 = sm[k][0]
			var p1: Vector2 = sm[k + 1][0]
			var c0 := value_color(sm[k][1])
			var c1 := value_color(sm[k + 1][1])
			draw_polygon(PackedVector2Array([p0, p1, Vector2(p1.x, r.end.y), Vector2(p0.x, r.end.y)]),
				PackedColorArray([Color(c0, 0.26), Color(c1, 0.26), Color(c1, 0.0), Color(c0, 0.0)]))
		var line := PackedVector2Array()
		var cols := PackedColorArray()
		for q in sm:
			line.append(q[0])
			cols.append(value_color(q[1]))
		if line.size() >= 2:
			draw_polyline_colors(line, cols, 5.0, true)
		else:
			draw_circle(line[0], 5.0, cols[0])
	# note markers along the top edge
	for i in keys.size():
		if notes[i] != "":
			_note_dot(Vector2(x_of(i), r.position.y - 22), 4.0)


func _draw_x_labels(r: Rect2) -> void:
	var n := keys.size()
	var fs := 26
	if not bucket_labels.is_empty():
		# averaged bars: label every bar that has room
		var last_x := -1000.0
		for i in n:
			var txt: String = bucket_labels[i]
			var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			var x := x_of(i)
			if x - w * 0.5 < last_x + 12 or x + w * 0.5 > size.x:
				continue
			_center_text(txt, x, r.end.y + 44, fs, Data.color_font_dim)
			last_x = x + w * 0.5
		return
	if n <= 14:
		for i in n:
			var wk := Store.weekday_name(keys[i])
			var col: Color = Data.color_area if Store.is_weekend(keys[i]) else Data.color_font_dim
			_center_text(wk, x_of(i), r.end.y + 40, fs, col)
			_center_text(str(int(keys[i].substr(6, 2))), x_of(i), r.end.y + 76, fs, Color(Data.color_font_dim, 0.7))
	elif n <= 62:
		for i in n:
			if Store.weekday_idx(keys[i]) == 0 and x_of(i) + slot_w() * 2.5 < r.end.x - 40.0:
				draw_line(Vector2(x_of(i) - slot_w() * 0.5, r.end.y + 4), Vector2(x_of(i) - slot_w() * 0.5, r.end.y + 18), Color(Data.color_font, 0.3), 2.0)
				_center_text(Store.pretty_date(keys[i]), x_of(i) + slot_w() * 2.5, r.end.y + 44, fs, Data.color_font_dim)
	else:
		var last_x := -1000.0
		var long := n > 400
		for i in n:
			var k: String = keys[i]
			if k.substr(6, 2) == "01":
				var x := x_of(i)
				if x - last_x < (110.0 if long else 56.0) or x > r.end.x - 50.0:
					continue
				last_x = x
				var m := int(k.substr(4, 2))
				var mn: String = TranslationServer.translate(UI.MONTHS[m - 1])
				var txt: String = mn.substr(0, 1) if (not long and slot_w() * 30 < 60) else mn
				if long and m == 1:
					txt = k.substr(0, 4)
				draw_line(Vector2(x, r.end.y + 4), Vector2(x, r.end.y + 18), Color(Data.color_font, 0.3), 2.0)
				draw_string(_font, Vector2(x + 6, r.end.y + 46), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Data.color_font_dim)


func _center_text(txt: String, cx: float, y: float, fs: int, col: Color) -> void:
	var ts := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string(_font, Vector2(cx - ts.x * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_selection(r: Rect2) -> void:
	if selected < 0 or selected >= keys.size():
		return
	var x := x_of(selected)
	draw_line(Vector2(x, r.position.y - 30), Vector2(x, r.end.y), Color(Data.color_font, 0.35), 2.0, true)
	if values[selected] != null and not uses_bars():
		var p := Vector2(x, y_of(float(values[selected])))
		draw_circle(p, 13.0, Data.color_bg)
		draw_circle(p, 9.0, value_color(values[selected]))


# ------------------------------------------------------------------ input
## Tap: select / deselect a day. Hold and swipe sideways: the day closest to
## the finger is selected continuously. Vertical swipes scroll the page.
var _decided := false
var _scrubbing := false


func index_at(x: float) -> int:
	var r := plot_rect()
	return clamp(int(floor((x - r.position.x) / slot_w())), 0, keys.size() - 1)


func _gui_input(ev: InputEvent) -> void:
	if keys.is_empty():
		return
	if UI.is_press(ev):
		_press_pos = ev.position
		_decided = false
		_scrubbing = false
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var d: Vector2 = ev.position - _press_pos
		if not _decided and d.length() > 14.0:
			_decided = true
			_scrubbing = abs(d.x) > abs(d.y)
		if _scrubbing:
			accept_event()  # don't scroll the page while scrubbing
			var i := index_at(ev.position.x)
			if i != selected:
				selected = i
				queue_redraw()
				point_tapped.emit(selected)
	elif UI.is_release(ev):
		if _scrubbing:
			accept_event()
		elif not _decided:
			var i := index_at(ev.position.x)
			selected = -1 if selected == i else i
			queue_redraw()
			point_tapped.emit(selected)
		_decided = false
		_scrubbing = false
