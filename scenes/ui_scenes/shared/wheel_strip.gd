class_name WheelStrip
extends Control
## Draws the numbers of a wheel picker in one control (slot 0 and the last slot are empty).

var texts: Array = []
var item_h := 100.0
var selected := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var font := get_theme_default_font()
	var col: Color = get_theme_color("font_color", "Label")
	var h: float = size.y / float(texts.size() + 2) if texts.size() > 0 else item_h
	for k in texts.size():
		var slot := k + 1
		var big := slot == selected
		var fs := 70 if big else 60
		var t: String = texts[k]
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var cy := slot * h + h * 0.5
		var base := cy + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
		draw_string(font, Vector2((size.x - w) * 0.5, base), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, 1.0 if big else 0.25))
