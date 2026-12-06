class_name CorrMatrix
extends Control
## Draws the correlation matrix. Rows / columns are labelled with the symbols.
## Tap a cell -> cell_tapped(i, j). Hold and swipe to move the selection.

signal cell_tapped(i: int, j: int)

var vars: Array = []
var m: Array = []
var lag := 0
var sel := Vector2i(-1, -1)
var _font: Font
var _press := Vector2.ZERO
var _decided := false
var _scrub := false

const LABEL_W := 74.0


func _ready() -> void:
	_font = get_theme_default_font()
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_matrix(vars_new: Array, m_new: Array, lag_new: int, sel_new: Vector2i) -> void:
	vars = vars_new
	m = m_new
	lag = lag_new
	sel = sel_new
	_resize()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_resize()


func _resize() -> void:
	var cs := cell()
	var h: float = LABEL_W + cs * vars.size() + 8
	if abs(custom_minimum_size.y - h) > 1:
		custom_minimum_size.y = h


func cell() -> float:
	var n: int = max(1, vars.size())
	return clamp((size.x - LABEL_W - 8) / n, 20.0, 110.0)


func origin() -> Vector2:
	var cs := cell()
	var w := cs * vars.size()
	return Vector2(LABEL_W + max(0.0, (size.x - LABEL_W - w) * 0.5), LABEL_W)


func _draw() -> void:
	if vars.is_empty():
		return
	var cs := cell()
	var o := origin()
	var n := vars.size()
	var fs := int(clamp(cs * 0.55, 18, 40))
	for i in n:
		var sym: String = vars[i].symbol if vars[i].symbol != "" else vars[i].name.substr(0, 2)
		# row label (this day) / column label (same or next day)
		_center(sym, Vector2(o.x - LABEL_W * 0.5, o.y + cs * (i + 0.5)), fs, Data.color_font)
		_center(sym, Vector2(o.x + cs * (i + 0.5), o.y - LABEL_W * 0.5), fs, Data.color_font)
		if vars[i].kind == "activity":
			draw_rect(Rect2(o.x - 8, o.y + cs * i + cs * 0.2, 4, cs * 0.6), Color(vars[i].color))
			draw_rect(Rect2(o.x + cs * i + cs * 0.2, o.y - 8, cs * 0.6, 4), Color(vars[i].color))
	for i in n:
		for j in n:
			var c = m[i][j]
			var rect := Rect2(o + Vector2(cs * j, cs * i) + Vector2(2, 2), Vector2(cs - 4, cs - 4))
			if c.get("self", false):
				draw_style_box(UI.box(Color(Data.color_font, 0.06), int(cs * 0.2)), rect)
				continue
			draw_style_box(UI.box(Correlation.cell_color(c.get("r")), int(cs * 0.2)), rect)
			var r = c.get("r")
			if r != null and cs >= 52 and abs(r) >= 0.1:
				var txt := ("%.1f" % r).replace("0.", ".")
				var col: Color = Data.color_bg if abs(r) > 0.55 else Data.color_font
				_center(txt, rect.get_center(), int(cs * 0.3), col)
	if sel.x >= 0 and sel.x < n and sel.y < n:
		var sr := Rect2(o + Vector2(cs * sel.y, cs * sel.x), Vector2(cs, cs))
		draw_rect(sr.grow(-1), Data.color_font, false, 4.0)


func _center(txt: String, p: Vector2, fs: int, col: Color) -> void:
	var ts := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string(_font, Vector2(p.x - ts.x * 0.5, p.y + ts.y * 0.3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _cell_at(p: Vector2) -> Vector2i:
	var cs := cell()
	var o := origin()
	var j := int(floor((p.x - o.x) / cs))
	var i := int(floor((p.y - o.y) / cs))
	if i < 0 or j < 0 or i >= vars.size() or j >= vars.size():
		return Vector2i(-1, -1)
	return Vector2i(i, j)


func _select(c: Vector2i) -> void:
	if c.x < 0 or c == sel:
		return
	if m[c.x][c.y].get("self", false) or m[c.x][c.y].get("r") == null:
		return
	sel = c
	queue_redraw()
	cell_tapped.emit(c.x, c.y)


func _gui_input(ev: InputEvent) -> void:
	if UI.is_press(ev):
		_press = ev.position
		_decided = false
		_scrub = false
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var d: Vector2 = ev.position - _press
		if not _decided and d.length() > 14.0:
			_decided = true
			_scrub = abs(d.x) > abs(d.y)
		if _scrub:
			accept_event()
			_select(_cell_at(ev.position))
	elif UI.is_release(ev):
		if not _decided:
			_select(_cell_at(ev.position))
		_decided = false
		_scrub = false
