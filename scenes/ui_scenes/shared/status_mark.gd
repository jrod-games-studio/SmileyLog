class_name StatusMark
extends Control
## Tiny vector icon: a cross (status 0) or a tick (status 1 / 2), colored by status.
## Drawn instead of using font glyphs so it looks crisp in every theme.

var status := 0
var faded := false


func _init(status_new := 0, size_px := 30) -> void:
	status = status_new
	custom_minimum_size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if status < 0:
		return
	var c: Color = [Data.color_bad, Data.color_mid, Data.color_good][clamp(status, 0, 2)]
	if faded:
		c = Color(c, 0.35)
	var s := size
	var w: float = max(2.5, s.x * 0.13)
	if status == 0:
		var p := s * 0.22
		draw_line(p, s - p, c, w, true)
		draw_line(Vector2(s.x - p.x, p.y), Vector2(p.x, s.y - p.y), c, w, true)
	else:
		var pts := PackedVector2Array([Vector2(s.x * 0.16, s.y * 0.54), Vector2(s.x * 0.42, s.y * 0.78), Vector2(s.x * 0.86, s.y * 0.24)])
		draw_polyline(pts, c, w, true)
