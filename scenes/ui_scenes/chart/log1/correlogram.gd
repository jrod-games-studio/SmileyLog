class_name Correlogram
extends Control
## Bar chart of r over delays -max_lag ... +max_lag (cross-correlogram).
## Right side: the first variable comes first, the second follows d days later.
## Left side: the other way round. Tap a bar to select that delay.

signal lag_tapped(d: int)

var rs: Array = []
var max_lag := 7
var selected := 0
var left_text := ""
var right_text := ""
var _font: Font
var _press_pos := Vector2.ZERO
var _moved := false

const PAD_T := 14.0
const PAD_B := 96.0
const PAD_X := 8.0


func _ready() -> void:
	_font = get_theme_default_font()
	custom_minimum_size = Vector2(0, 360)
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_data(rs_new: Array, max_lag_new: int, selected_new: int, left_new: String, right_new: String) -> void:
	rs = rs_new
	max_lag = max_lag_new
	selected = selected_new
	left_text = left_new
	right_text = right_new
	queue_redraw()


func _slot_w() -> float:
	return (size.x - 2 * PAD_X) / float(2 * max_lag + 1)


func _gui_input(ev: InputEvent) -> void:
	if UI.is_press(ev):
		_press_pos = ev.position
		_moved = false
	elif ev is InputEventMouseMotion and ev.position.distance_to(_press_pos) > 14:
		_moved = true
	elif UI.is_release(ev) and not _moved:
		var k := int((ev.position.x - PAD_X) / _slot_w())
		var d := k - max_lag
		if d >= -max_lag and d <= max_lag and k < rs.size() and rs[k] != null:
			selected = d
			queue_redraw()
			lag_tapped.emit(d)


func _draw() -> void:
	if rs.is_empty():
		return
	var h := size.y - PAD_T - PAD_B
	var mid := PAD_T + h * 0.5
	var w := _slot_w()
	# grid: r = +1, 0, -1 and +-0.5
	for g in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var y: float = mid - g * h * 0.5
		draw_line(Vector2(PAD_X, y), Vector2(size.x - PAD_X, y), Color(Data.color_font, 0.22 if g == 0.0 else 0.06), 2.0 if g == 0.0 else 1.0)
	# "same day" column background
	draw_rect(Rect2(PAD_X + max_lag * w, PAD_T, w, h), Color(Data.color_font, 0.04))
	for k in rs.size():
		var d := k - max_lag
		var x := PAD_X + k * w
		var r = rs[k]
		if r == null:
			draw_circle(Vector2(x + w * 0.5, mid), 3.0, Color(Data.color_font, 0.2))
			continue
		var col: Color = Data.color_area if r >= 0 else Data.color_area2
		var sel := d == selected
		var top: float = min(mid, mid - r * h * 0.5)
		var bh: float = max(2.0, abs(r) * h * 0.5)
		var rect := Rect2(x + w * 0.16, top, w * 0.68, bh)
		draw_rect(rect, Color(col, 1.0 if sel else 0.5))
		if sel:
			draw_rect(rect.grow(4), Color(Data.color_font, 0.85), false, 2.5)
	# x labels: delays
	var fs := 22
	for k in rs.size():
		var d := k - max_lag
		if d % 7 != 0 and abs(d) != 1 and d != selected:
			continue
		var t := str(abs(d)) if d != 0 else "0"
		var tw := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var col: Color = Data.color_font if d == selected else Color(Data.color_font, 0.5)
		draw_string(_font, Vector2(PAD_X + (k + 0.5) * w - tw * 0.5, PAD_T + h + 30), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# captions under the axis
	var cy := PAD_T + h + 72
	var cap := Color(Data.color_font, 0.6)
	var half := size.x * 0.5 - 12
	draw_string(_font, Vector2(PAD_X, cy), left_text, HORIZONTAL_ALIGNMENT_LEFT, half, fs, cap)
	draw_string(_font, Vector2(size.x * 0.5 + 12, cy), right_text, HORIZONTAL_ALIGNMENT_RIGHT, half - PAD_X, fs, cap)
