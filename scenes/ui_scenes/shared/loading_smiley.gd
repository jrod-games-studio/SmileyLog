class_name LoadingSmiley
extends Control
## A smiley that fills clockwise like a clock face while something loads.
## The filled part runs through a color gradient (accent -> second accent) and
## the mouth slowly turns from a straight line into a smile.
## progress < 0 = unknown duration (a rotating sweep).

var progress := 0.0:
	set(v):
		progress = v
		queue_redraw()
var _spin := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(220, 220)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if progress < 0.0 and is_visible_in_tree():
		_spin = fmod(_spin + delta * 1.2, 1.0)
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r: float = min(size.x, size.y) * 0.5 - 6.0
	var c1: Color = Data.color_area
	var c2: Color = Data.color_area2
	# empty face
	draw_circle(c, r, Color(Data.color_font, 0.07))
	# filled sector, clockwise from 12 o'clock
	var start := 0.0
	var amount: float = clamp(progress, 0.0, 1.0)
	if progress < 0.0:
		start = _spin
		amount = 0.35
	var steps: int = max(2, int(96 * amount))
	for k in steps:
		var f0: float = amount * k / steps
		var f1: float = amount * (k + 1) / steps
		var a0: float = TAU * (start + f0) - PI * 0.5
		var a1: float = TAU * (start + f1) - PI * 0.5
		var col0: Color = c1.lerp(c2, f0 if progress >= 0.0 else 0.5 + 0.5 * sin(TAU * f0))
		var col1: Color = c1.lerp(c2, f1 if progress >= 0.0 else 0.5 + 0.5 * sin(TAU * f1))
		draw_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r]),
			PackedColorArray([col0.lerp(col1, 0.5), col0, col1]))
	# rim
	draw_arc(c, r, 0, TAU, 96, Color(Data.color_font, 0.18), 4.0, true)
	# face: eyes + mouth that turns into a smile as progress grows.
	# Each part uses the text-on-accent color where it lies on the filled part,
	# and the normal text color on the empty part, so it stays visible on both.
	var eye_r := r * 0.09
	for ex in [-1.0, 1.0]:
		var e := c + Vector2(ex * r * 0.32, -r * 0.18)
		draw_circle(e, eye_r, _ink(e - c, start, amount))
	var smile: float = 1.0 if progress < 0.0 else amount
	var prev := Vector2.ZERO
	for k in 21:
		var t := -1.0 + 2.0 * k / 20.0
		var pt := c + Vector2(t * r * 0.42, r * 0.22 + (1.0 - t * t) * r * 0.24 * smile)
		if k > 0:
			draw_line(prev, pt, _ink((prev + pt) * 0.5 - c, start, amount), r * 0.085, true)
			draw_circle(pt, r * 0.0425, _ink(pt - c, start, amount))
		else:
			draw_circle(pt, r * 0.0425, _ink(pt - c, start, amount))
		prev = pt


## Color for a point (relative to the center) depending on whether it is inside the filled sector
func _ink(rel: Vector2, start: float, amount: float) -> Color:
	var ang := fposmod(atan2(rel.y, rel.x) + PI * 0.5, TAU) / TAU  # 0 at 12 o'clock, clockwise
	var inside := fposmod(ang - start, 1.0) <= amount
	return Color(Data.color_button_font, 0.95) if inside else Color(Data.color_font, 0.8)
