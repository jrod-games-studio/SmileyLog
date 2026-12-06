extends Control
## Full-screen loading overlay with the filling smiley.
## Short tasks don't flash it: it only becomes visible after a small delay.

const DELAY := 0.18  # seconds

var progress_value := 0.0  # 0...1
var smiley: LoadingSmiley
var _shown_for := 0.0


func _ready() -> void:
	_set_style()
	smiley = LoadingSmiley.new()
	smiley.custom_minimum_size = Vector2(240, 240)
	smiley.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	smiley.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	$M.add_child(smiley)
	visibility_changed.connect(func():
		_shown_for = 0.0
		modulate.a = 0.0)
	modulate.a = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_shown_for += delta
	if _shown_for > DELAY:
		modulate.a = min(1.0, modulate.a + delta * 8.0)


func set_value(progress_value_new) -> void:
	progress_value = progress_value_new
	if smiley != null:
		smiley.progress = progress_value


func _set_style() -> void:
	$M/ColorRect.color = Data.color_bg
	$M/ColorRect.self_modulate = Color(1, 1, 1, 0.9)
