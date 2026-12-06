class_name DateStrip
extends Control
## Horizontally swipeable row of day cards. The day in the middle is the selected one.
## - swipe with momentum, snaps to a day
## - a short moment after it comes to rest, the day is "locked in": the middle card
##   gets its highlight and day_committed is emitted (the app then loads that day)
## - tap a side card to move there, tap the middle card to open the calendar
## Cards get smaller and fainter towards the edges. Positions are day offsets from today.

signal day_committed(offset: int)
signal center_tapped

const VISIBLE := 5             # cards across the width
const COMMIT_DELAY := 0.15     # seconds of rest before the day is loaded
const SNAP_SPEED := 14.0       # higher = snaps faster

var pos := 0.0                 # day offset at the center (float while moving)
var target := 0.0              # where the strip is moving to
var committed := 0             # day that is loaded
var lock := 1.0                # 0...1 highlight of the middle card
var _dragging := false
var _press := Vector2.ZERO
var _drag_start_pos := 0.0
var _moved := false
var _vel := 0.0                # days per second while dragging
var _last_x := 0.0
var _last_t := 0
var _rest := 0.0
var _status_cache := {}        # key -> [log1 status, log2 status]
var _status_version := -1
var _font: Font
var _bold: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = get_theme_default_font()
	_bold = UI.bold_font()


## Jump without animation (e.g. after choosing a day in the calendar)
func jump_to(offset: int) -> void:
	pos = offset
	target = offset
	committed = offset
	lock = 0.0
	_rest = 0.0
	queue_redraw()


func _slot_w() -> float:
	return size.x / VISIBLE


func _gui_input(ev: InputEvent) -> void:
	if UI.is_press(ev):
		_press = ev.position
		_drag_start_pos = pos
		_dragging = true
		_moved = false
		_vel = 0.0
		_last_x = ev.position.x
		_last_t = Time.get_ticks_usec()
		accept_event()
	elif ev is InputEventMouseMotion and _dragging:
		var dx: float = ev.position.x - _press.x
		if not _moved and abs(dx) > 12:
			_moved = true
			_drag_start_pos = pos
			_press.x = ev.position.x
			dx = 0.0
		if _moved:
			pos = _drag_start_pos - dx / _slot_w()
			target = pos
			var now := Time.get_ticks_usec()
			var dt: float = max(0.001, (now - _last_t) / 1000000.0)
			var v: float = -(ev.position.x - _last_x) / _slot_w() / dt
			_vel = lerp(_vel, v, 0.4)
			_last_x = ev.position.x
			_last_t = now
			queue_redraw()
		accept_event()
	elif UI.is_release(ev) and _dragging:
		_dragging = false
		if _moved:
			# momentum: keep going a little in the swipe direction, then snap to a day
			target = round(pos + clamp(_vel, -25.0, 25.0) * 0.18)
		else:
			var d := int(round(pos + (ev.position.x - size.x * 0.5) / _slot_w()))
			if d == committed and abs(pos - committed) < 0.05:
				center_tapped.emit()
			else:
				target = d
		accept_event()


func _process(delta: float) -> void:
	var snapping: bool = not _dragging and abs(target - pos) > 0.001
	if snapping:
		pos = lerp(pos, target, min(1.0, delta * SNAP_SPEED))
		if abs(target - pos) < 0.004:
			pos = target
		queue_redraw()
	# "nearly in place" counts as rest, so the day starts loading while the last
	# few pixels of the snap animation are still running
	var resting: bool = not _dragging and abs(target - pos) < 0.04
	if not resting:
		_rest = 0.0
		if lock > 0.0:
			lock = max(0.0, lock - delta * 8.0)  # highlight fades while moving
			queue_redraw()
		return
	var day := int(round(target))
	if day != committed:
		_rest += delta
		if _rest >= COMMIT_DELAY:
			committed = day
			day_committed.emit(committed)
	elif lock < 1.0:
		lock = min(1.0, lock + delta * 6.0)  # the middle card "locks in"
		queue_redraw()


func _status(key: String) -> Array:
	if _status_version != Store.version:
		_status_cache.clear()
		_status_version = Store.version
	if not _status_cache.has(key):
		var active := Store.set1_ids_sorted(Data.set1, true)
		_status_cache[key] = [Store.log1_status(key, active), Store.log2_status(key)]
	return _status_cache[key]


func _rel_text(off: int) -> String:
	if off == 0:
		return tr("Today")
	if off == -1:
		return tr("Yesterday")
	if off == 1:
		return tr("Tomorrow")
	if off < 0:
		return tr("%d days ago") % -off
	return tr("In %d days") % off


func _draw() -> void:
	var w := _slot_w()
	var h := size.y
	var today := Store.today_key()
	var first := int(floor(pos)) - 3
	# draw from the edges to the middle so the middle card is on top
	var order := []
	for d in range(first, first + 7):
		order.append(d)
	order.sort_custom(func(a, b): return abs(a - pos) > abs(b - pos))
	# text scale so that the full middle card (with the relative line) fits
	var full := _font.get_height(21) + _font.get_height(26) + _bold.get_ascent(58) + _bold.get_descent(58) * 0.3 + _font.get_height(24) + 12.0
	var k: float = min(1.0, h * 0.9 * 0.86 / full)
	for d in order:
		var dist: float = abs(d - pos)
		if dist > 3.2:
			continue
		var t: float = clamp(dist / 2.0, 0.0, 1.0)
		var sc: float = lerp(1.0, 0.74, t)
		var alpha: float = lerp(1.0, 0.45, t)
		var cx: float = size.x * 0.5 + (d - pos) * w * lerp(1.0, 0.92, t)
		var cw := w * 0.92 * sc
		var ch := h * 0.9 * sc
		var r := Rect2(cx - cw * 0.5, (h - ch) * 0.5, cw, ch)
		var key := Store.key_add_days(today, d)
		var center_amt: float = clamp(1.0 - dist * 2.0, 0.0, 1.0) * lock  # highlight only when locked in
		var bg: Color = Data.color_sep2.lerp(Data.color_area, 0.16 * center_amt)
		var sb := UI.box(Color(bg, alpha), int(30 * sc), int(round(4 * center_amt)), Color(Data.color_area, center_amt))
		draw_style_box(sb, r)
		var weekend := Store.is_weekend(key)
		var col_main: Color = Color(Data.color_font, alpha)
		var col_dim: Color = Color(Data.color_font_dim, alpha)
		var wd := tr(UI.WEEKDAYS[Store.weekday_idx(key)])
		var day := str(int(key.substr(6, 2)))
		var mon := tr(UI.MONTHS[int(key.substr(4, 2)) - 1])
		if key.substr(0, 4) != today.substr(0, 4):
			mon += " " + key.substr(2, 2).insert(0, "'")
		var fs_wd := int(26 * sc * k)
		var fs_day := int(58 * sc * k)
		var fs_mon := int(24 * sc * k)
		var fs_rel := int(21 * sc * k)
		# lines: [relative] weekday / day / month, centered as one block. The relative
		# line ("Today", "3 days ago") fades in when the day locks in; the block slides
		# smoothly to make room for it.
		var gap := 4.0 * sc * k
		var lh_wd := _font.get_height(fs_wd)
		var lh_day := _bold.get_ascent(fs_day) + _bold.get_descent(fs_day) * 0.3
		var lh_mon := _font.get_height(fs_mon)
		var lh_rel := _font.get_height(fs_rel)
		var block := lh_wd + lh_day + lh_mon + 2 * gap + (lh_rel + gap) * center_amt
		var y := r.position.y + (ch - block) * 0.5
		if center_amt > 0.01:
			_center_text(_font, _rel_text(d), cx, y + _font.get_ascent(fs_rel), fs_rel, Color(Data.color_area, center_amt), cw - 14)
			y += (lh_rel + gap) * center_amt
		_center_text(_font, wd, cx, y + _font.get_ascent(fs_wd), fs_wd, Color(Data.color_area2, alpha) if weekend else col_dim, cw)
		y += lh_wd + gap
		_center_text(_bold, day, cx, y + _bold.get_ascent(fs_day), fs_day, col_main, cw)
		y += lh_day + gap
		_center_text(_font, mon, cx, y + _font.get_ascent(fs_mon), fs_mon, col_dim, cw)
		# small dot: is this day filled in? (for the sub-tab that is open)
		var st: int = _status(key)[0 if Data.mode_log1_log2 == 1 else 1]
		if st > 0:
			var dp := Vector2(r.end.x - 24 * sc, r.position.y + 24 * sc)
			if st == 2:
				draw_circle(dp, 6 * sc, Color(Data.color_area, alpha))
			else:
				draw_arc(dp, 5 * sc, 0, TAU, 16, Color(Data.color_area, alpha), 2.5 * sc, true)


func _center_text(f: Font, t: String, cx: float, baseline: float, fs: int, col: Color, max_w: float) -> void:
	var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > max_w:
		fs = int(fs * max_w / tw)
		tw = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(cx - tw * 0.5, baseline), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
