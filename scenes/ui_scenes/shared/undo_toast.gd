class_name UndoToast
extends PanelContainer
## Small bar above the sub-tab menu: "⚡ Energy: 6 → 4   Undo". Disappears after a few seconds.
## Only one at a time: a new message replaces the old one.

const SHOW_TIME := 4.0

static var _current: UndoToast = null

var _on_undo: Callable
var _label: Label
var _left := SHOW_TIME


## key: what the change belongs to (e.g. a tracker id). If the visible toast has the same
## key, its undo action is kept (so undo goes back to the value before the first change).
static func show_change(text: String, on_undo: Callable, key := "") -> void:
	var main: Control = Data.node_main
	if main == null:
		return
	if _current != null and is_instance_valid(_current) and _current.get_meta("key", "") == key and key != "":
		_current._label.text = text
		_current._left = SHOW_TIME
		_current.modulate.a = 1.0
		return
	if _current != null and is_instance_valid(_current):
		_current.queue_free()
	var t := UndoToast.new()
	t.set_meta("key", key)
	t._on_undo = on_undo
	main.add_child(t)
	t._build(text)
	_current = t


static func active_key() -> String:
	if _current != null and is_instance_valid(_current) and not _current.is_queued_for_deletion():
		return str(_current.get_meta("key", ""))
	return ""


static func dismiss() -> void:
	if _current != null and is_instance_valid(_current):
		_current.queue_free()
	_current = null


func _build(text: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UI.box(Data.color_field, 34))
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 28 if side == "left" else 10)
	add_child(m)
	var h := UI.hbox(16)
	m.add_child(h)
	_label = UI.label(text, 32)
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(_label)
	var b := UI.button(tr("Undo"), "accent", 32, Vector2(170, 86))
	b.pressed.connect(func():
		if _on_undo.is_valid():
			_on_undo.call()
		UndoToast.dismiss())
	h.add_child(b)
	_place()


func _place() -> void:
	var main: Control = Data.node_main
	var bar: Control = main.node_log1_log2_menu
	var w: float = main.size.x - 2 * Data.margin_side
	custom_minimum_size.x = w
	reset_size()
	position = Vector2(Data.margin_side, bar.global_position.y - main.global_position.y - size.y - 16)


func _process(delta: float) -> void:
	_left -= delta
	if _left < 0.4:
		modulate.a = max(0.0, _left / 0.4)
	if _left <= 0.0:
		UndoToast.dismiss()
