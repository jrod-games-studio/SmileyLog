class_name DayRowsChart
extends Control
## One row per day (newest on top), x axis = 24 h. Spans are drawn in the
## activity colors; a span with several activities is split into stripes.
## Tapping a span emits span_tapped(day_key, span) (span = {from, to, ids}).

signal span_tapped(key: String, span: Dictionary)

var keys: Array = []        # newest first
var spans_by_day := {}      # key -> Array of spans
var row_h := 60.0
var row_gap := 10.0
var selected_key := ""
var selected_from := -1

const PAD_L := 130.0
const PAD_R := 12.0
const PAD_T := 56.0

var _font: Font
var _press_pos := Vector2.ZERO


func _ready() -> void:
	_font = get_theme_default_font()
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_days(keys_oldest_first: Array) -> void:
	keys = keys_oldest_first.duplicate()
	keys.reverse()
	spans_by_day.clear()
	for k in keys:
		spans_by_day[k] = Store.day_spans(k)
	var n := keys.size()
	if n <= 7:
		row_h = 78.0; row_gap = 14.0
	elif n <= 31:
		row_h = 42.0; row_gap = 8.0
	else:
		row_h = 12.0; row_gap = 2.0
	custom_minimum_size = Vector2(0, PAD_T + n * (row_h + row_gap) + 20)
	selected_key = ""
	queue_redraw()


func bar_x(minute: float) -> float:
	return PAD_L + (size.x - PAD_L - PAD_R) * minute / 1440.0


func row_y(i: int) -> float:
	return PAD_T + i * (row_h + row_gap)


static func activity_color(id: String) -> Color:
	var a = Data.set2.get(id)
	if typeof(a) == TYPE_DICTIONARY and a.has("color"):
		return Color(str(a.color))
	return Color(0.5, 0.5, 0.5)


func _draw() -> void:
	var fs := 26
	# hour grid + labels
	for h in [0, 6, 12, 18, 24]:
		var x := bar_x(h * 60)
		draw_line(Vector2(x, PAD_T - 10), Vector2(x, size.y - 10), Color(Data.color_font, 0.08), 2.0)
		var txt := "%02d" % h
		var ts := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(_font, Vector2(x - ts.x * 0.5, PAD_T - 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Data.color_font_dim)
	var compact := row_h < 20
	var last_month := ""
	var last_label_y := -100.0
	for i in keys.size():
		var k: String = keys[i]
		var y := row_y(i)
		var weekend := Store.is_weekend(k)
		# day label
		if not compact:
			var col: Color = Data.color_area if weekend else Data.color_font
			draw_string(_font, Vector2(8, y + row_h * 0.5 + 10), Store.weekday_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
			if row_h >= 60:
				draw_string(_font, Vector2(8, y + row_h * 0.5 + 40), Store.pretty_date(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Data.color_font_dim)
			else:
				draw_string(_font, Vector2(56, y + row_h * 0.5 + 9), k.substr(6, 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Data.color_font_dim)
		else:
			var mk := k.substr(0, 6)
			if mk != last_month:
				last_month = mk
				var mtxt: String = TranslationServer.translate(UI.MONTHS[int(k.substr(4, 2)) - 1])
				if k.substr(4, 2) == "01" or i == 0:
					mtxt += " " + k.substr(2, 2)
				draw_line(Vector2(0, y - 1), Vector2(size.x, y - 1), Color(Data.color_font, 0.12), 1.0)
				if y - last_label_y > 34:
					draw_string(_font, Vector2(8, y + 24), mtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Data.color_font_dim)
					last_label_y = y
			if weekend:
				draw_rect(Rect2(PAD_L - 12, y, 6, row_h), Color(Data.color_area, 0.5))
		# background track
		var track := Rect2(bar_x(0), y, bar_x(1440) - bar_x(0), row_h)
		draw_style_box(UI.box(Data.color_weekend if weekend else Data.color_sep1, int(min(14.0, row_h * 0.35))), track)
		# spans
		for s in spans_by_day[k]:
			var x0 := bar_x(s.from)
			var x1: float = max(bar_x(s.to), x0 + 2.0)
			var n: int = s.ids.size()
			var stripe := row_h / n
			for j in n:
				var c := activity_color(s.ids[j])
				draw_rect(Rect2(x0, y + stripe * j, x1 - x0, stripe), c)
			if k == selected_key and s.from == selected_from:
				draw_rect(Rect2(x0 - 2, y - 3, x1 - x0 + 4, row_h + 6), Data.color_font, false, 3.0)
		# note markers (drawn on top of all blocks of the row)
		for s in spans_by_day[k]:
			if str(s.get("note", "")) == "":
				continue
			var x0n := bar_x(s.from)
			var x1n: float = max(bar_x(s.to), x0n + 2.0)
			var r: float = clamp(row_h * 0.2, 3.0, 9.0)
			var cx: float = max(x0n + r + 1.0, x1n - r - 3.0) if x1n - x0n > 2.0 * r + 4.0 else (x0n + x1n) * 0.5
			var cy: float = y + r + 2.0 if row_h >= 4.0 * r else y + row_h * 0.5
			draw_circle(Vector2(cx, cy), r + 2.0, Data.color_sep2)
			draw_circle(Vector2(cx, cy), r, Data.color_font)


## Span at (or nearest to) a position; returns [key, span] or [] if the row is empty
func span_at(pos: Vector2, exact_only: bool) -> Array:
	var i: int = clamp(int(floor((pos.y - PAD_T + row_gap * 0.5) / (row_h + row_gap))), 0, keys.size() - 1)
	var minute: float = (pos.x - PAD_L) / (size.x - PAD_L - PAD_R) * 1440.0
	var k: String = keys[i]
	var tol := 1440.0 * 18.0 / (size.x - PAD_L - PAD_R)  # ~18 px for short spans
	var best = null
	var best_d := INF
	for s in spans_by_day[k]:
		var d := 0.0
		if minute < s.from:
			d = s.from - minute
		elif minute > s.to:
			d = minute - s.to
		if d < best_d:
			best_d = d
			best = s
	if best == null or (exact_only and best_d > tol):
		return []
	return [k, best]


var _decided := false
var _scrubbing := false


func _select(hit: Array) -> void:
	if hit.is_empty():
		return
	if selected_key == hit[0] and selected_from == hit[1].from:
		return
	selected_key = hit[0]
	selected_from = hit[1].from
	queue_redraw()
	span_tapped.emit(hit[0], hit[1])


## Tap selects a block; hold and swipe sideways selects the block nearest to the
## finger (also across rows). Vertical swipes scroll the list.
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
			accept_event()
			_select(span_at(ev.position, false))
	elif UI.is_release(ev):
		if _scrubbing:
			accept_event()
		elif not _decided:
			var hit := span_at(ev.position, true)
			if hit.is_empty() or (selected_key == hit[0] and selected_from == hit[1].from):
				selected_key = ""
				selected_from = -1
				queue_redraw()
				span_tapped.emit("", {})
			else:
				_select(hit)
		_decided = false
		_scrubbing = false
