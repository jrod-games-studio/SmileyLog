class_name ReorderList
extends VBoxContainer
## Vertical list where rows can be reordered by long-pressing and dragging.
## Rows are added with add_item_row() / add_header_row(). Headers stay in place
## and act as group separators: an item belongs to the header above it.
## Signals: item_tapped(id), header_tapped(id), order_changed()

signal item_tapped(id: String)
signal header_tapped(id: String)
signal order_changed

const LONG_PRESS := 0.42
const MOVE_TOLERANCE := 22.0

var scroll: ScrollContainer
var _pressed_row: Control = null
var _press_time := 0.0
var _press_global := Vector2.ZERO
var _dragging: Control = null
var _moved := false


func _init() -> void:
	add_theme_constant_override("separation", 14)


func _process(delta: float) -> void:
	if _pressed_row != null and _dragging == null:
		_press_time += delta
		if _press_time >= LONG_PRESS and not _moved and _pressed_row.get_meta("kind") == "item":
			_start_drag(_pressed_row)
	if _dragging != null:
		_drag_update()


func add_item_row(row: Control, id: String) -> void:
	row.set_meta("kind", "item")
	row.set_meta("id", id)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.gui_input.connect(func(ev): _row_input(row, ev))
	add_child(row)


## A row that can be tapped but not dragged
func add_tap_row(row: Control, id: String) -> void:
	row.set_meta("kind", "tap")
	row.set_meta("id", id)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.gui_input.connect(func(ev): _row_input(row, ev))
	add_child(row)


func add_header_row(row: Control, id: String) -> void:
	row.set_meta("kind", "header")
	row.set_meta("id", id)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.gui_input.connect(func(ev): _row_input(row, ev))
	add_child(row)


## Returns [[group_id, [item ids...]], ...] in display order. Items above the
## first header belong to group "".
func get_structure() -> Array:
	var out := [["", []]]
	for c in get_children():
		if not c.has_meta("kind"):
			continue
		if c.get_meta("kind") == "header":
			if c.get_meta("id") != "":
				out.append([c.get_meta("id"), []])
		elif c.get_meta("kind") == "item":
			out[-1][1].append(c.get_meta("id"))
	return out


func _row_input(row: Control, ev: InputEvent) -> void:
	if UI.is_press(ev):
		_pressed_row = row
		_press_time = 0.0
		_press_global = row.get_global_mouse_position()
		_moved = false
	elif ev is InputEventMouseMotion and _pressed_row == row:
		if row.get_global_mouse_position().distance_to(_press_global) > MOVE_TOLERANCE:
			_moved = true
		if _dragging != null:
			accept_event()  # keep the ScrollContainer from scrolling while dragging
	elif UI.is_release(ev) and _pressed_row == row:
		if _dragging != null:
			_end_drag()
		elif not _moved:
			if row.get_meta("kind") in ["item", "tap"]:
				item_tapped.emit(row.get_meta("id"))
			else:
				header_tapped.emit(row.get_meta("id"))
		_pressed_row = null


func _start_drag(row: Control) -> void:
	_dragging = row
	row.z_index = 10
	var tw := row.create_tween()
	tw.tween_property(row, "modulate", Color(1.15, 1.15, 1.15, 0.92), 0.12)
	if scroll != null:
		scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Input.vibrate_handheld(30)


func _drag_update() -> void:
	var y := get_local_mouse_position().y
	# move the row to the slot under the finger (headers stay where they are,
	# the first header can never move above "ungrouped" items etc.)
	var idx := _dragging.get_index()
	var target := idx
	for c in get_children():
		if c == _dragging or not c.has_meta("kind"):
			continue
		var mid: float = c.position.y + c.size.y * 0.5
		if c.get_index() < idx and y < mid:
			target = min(target, c.get_index())
		elif c.get_index() > idx and y > mid:
			target = max(target, c.get_index())
	if target != idx:
		move_child(_dragging, target)
	# auto scroll near the edges
	if scroll != null:
		var sy := scroll.get_local_mouse_position().y
		if sy < 120:
			scroll.scroll_vertical -= 18
		elif sy > scroll.size.y - 120:
			scroll.scroll_vertical += 18


func _end_drag() -> void:
	var row := _dragging
	_dragging = null
	row.z_index = 0
	var tw := row.create_tween()
	tw.tween_property(row, "modulate", Color(1, 1, 1, 1), 0.12)
	if scroll != null:
		scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	order_changed.emit()
