class_name NumpadPopup
extends RefCounted
## Small overlay to set a value precisely: − / + steps and a number pad.
## cb is called with the new value (float) or null when the value is cleared.

var value = null
var min_v := 0.0
var max_v := 10.0
var fresh := true  # next digit replaces the display instead of appending
var display: Label
var content: VBoxContainer
var cb: Callable


static func open(title: String, current, min_value: float, max_value: float, on_done: Callable) -> NumpadPopup:
	var n := NumpadPopup.new()
	n.value = current
	n.min_v = min_value
	n.max_v = max_value
	n.cb = on_done
	n._build(title)
	return n


func _build(title: String) -> void:
	content = UI.open_modal(title, true, 0.86)
	content.set_meta("numpad", self)

	var range_hint := UI.dim_label(TranslationServer.translate("Range %s – %s") % [Store.format_value(min_v), Store.format_value(max_v)], 30)
	range_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(range_hint)

	var row := UI.hbox(20)
	var minus := UI.button("−", "field", 70, Vector2(190, 170))
	UI.set_button_icon(minus, "minus", "−", 64)
	minus.pressed.connect(func(): _step(-1))
	var plus := UI.button("+", "field", 70, Vector2(190, 170))
	UI.set_button_icon(plus, "plus", "+", 64)
	plus.pressed.connect(func(): _step(1))
	display = UI.label("", 110, Data.color_area, HORIZONTAL_ALIGNMENT_CENTER)
	display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(minus)
	row.add_child(display)
	row.add_child(plus)
	content.add_child(row)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "clear", "0", "⌫"]:
		var b: Button
		if k == "clear":
			b = UI.button("Clear", "chip", 34, Vector2(0, 140))
			b.pressed.connect(_clear)
		elif k == "⌫":
			b = UI.button("⌫", "chip", 44, Vector2(0, 140))
			UI.set_button_icon(b, "backspace", "⌫", 60, Data.color_font_dim)
			b.pressed.connect(_backspace)
		else:
			b = UI.button(k, "field", 54, Vector2(0, 140))
			b.pressed.connect(func(): _digit(int(k)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	content.add_child(grid)

	var ok := UI.button("Done", "accent", 42, Vector2(0, 140))
	ok.pressed.connect(_done)
	content.add_child(ok)
	_refresh()


func _refresh() -> void:
	display.text = "–" if value == null else Store.format_value(value)


func _step(d: int) -> void:
	var v := min_v if value == null else float(value)
	value = clamp(round(v) + d, min_v, max_v)
	fresh = true
	_refresh()


func _digit(d: int) -> void:
	var candidate := float(d)
	if not fresh and value != null:
		candidate = round(float(value)) * 10 + d
		if candidate > max_v:
			candidate = float(d)  # would overflow -> start a new number
	value = clamp(candidate, min_v, max_v)
	fresh = false
	_refresh()


func _backspace() -> void:
	if value == null:
		return
	var v := int(round(float(value))) / 10
	value = clamp(float(v), min_v, max_v)
	fresh = false
	_refresh()


func _clear() -> void:
	value = null
	fresh = true
	_refresh()


func _done() -> void:
	UI.close_modal(content)
	if cb.is_valid():
		cb.call(value)
