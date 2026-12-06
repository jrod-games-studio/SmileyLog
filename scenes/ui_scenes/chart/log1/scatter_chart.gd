class_name ScatterChart
extends Control
## Scatter plot of one variable pair with a least-squares trend line.
## Whole-number values are spread a little (jitter) so stacked points stay visible.

var xs: Array = []
var ys: Array = []
var x_name := ""
var y_name := ""
var _font: Font

const PAD_L := 70.0
const PAD_B := 70.0
const PAD_T := 20.0
const PAD_R := 20.0


func _ready() -> void:
	_font = get_theme_default_font()
	custom_minimum_size = Vector2(0, 640)
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_points(xs_new: Array, ys_new: Array, x_name_new: String, y_name_new: String) -> void:
	xs = xs_new
	ys = ys_new
	x_name = x_name_new
	y_name = y_name_new
	queue_redraw()


static func _range(a: Array) -> Vector2:
	var lo := INF
	var hi := -INF
	for v in a:
		lo = min(lo, v)
		hi = max(hi, v)
	if hi - lo < 0.001:
		hi = lo + 1.0
	var pad := (hi - lo) * 0.06
	return Vector2(lo - pad, hi + pad)


func _draw() -> void:
	if xs.is_empty():
		return
	var r := Rect2(PAD_L, PAD_T, size.x - PAD_L - PAD_R, size.y - PAD_T - PAD_B)
	draw_style_box(UI.box(Data.color_sep1, 20), r)
	var rx := _range(xs)
	var ry := _range(ys)
	var to_px := func(x: float, y: float) -> Vector2:
		return Vector2(r.position.x + (x - rx.x) / (rx.y - rx.x) * r.size.x, r.end.y - (y - ry.x) / (ry.y - ry.x) * r.size.y)
	# axis values
	var fs := 24
	for t in [0.0, 1.0]:
		var xv: float = lerp(rx.x, rx.y, 0.06 / 1.12 + t * (1.0 / 1.12))
		var yv: float = lerp(ry.x, ry.y, 0.06 / 1.12 + t * (1.0 / 1.12))
		var px: Vector2 = to_px.call(xv, ry.x)
		var py: Vector2 = to_px.call(rx.x, yv)
		var xt := Store.format_value(xv)
		var yt := Store.format_value(yv)
		draw_string(_font, Vector2(px.x - _font.get_string_size(xt, 0, -1, fs).x * 0.5, r.end.y + 32), xt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Data.color_font_dim)
		draw_string(_font, Vector2(PAD_L - 12 - _font.get_string_size(yt, 0, -1, fs).x, py.y + 8), yt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Data.color_font_dim)
	# axis names
	var xn := x_name
	draw_string(_font, Vector2(r.get_center().x - _font.get_string_size(xn, 0, -1, 26).x * 0.5, size.y - 6), xn, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Data.color_font)
	# points (deterministic jitter for whole numbers)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var jx := (rx.y - rx.x) * 0.012
	var jy := (ry.y - ry.x) * 0.012
	for i in xs.size():
		var p: Vector2 = to_px.call(xs[i] + rng.randf_range(-jx, jx), ys[i] + rng.randf_range(-jy, jy))
		draw_circle(p, 9.0, Color(Data.color_area, 0.55))
	# trend line (least squares)
	var n := xs.size()
	var mx := 0.0
	var my := 0.0
	for i in n:
		mx += xs[i]
		my += ys[i]
	mx /= n
	my /= n
	var sxx := 0.0
	var sxy := 0.0
	for i in n:
		sxx += (xs[i] - mx) * (xs[i] - mx)
		sxy += (xs[i] - mx) * (ys[i] - my)
	if sxx > 0:
		var b := sxy / sxx
		var a := my - b * mx
		var x0 := rx.x
		var x1 := rx.y
		var p0: Vector2 = to_px.call(x0, a + b * x0)
		var p1: Vector2 = to_px.call(x1, a + b * x1)
		# clip to the plot area vertically
		p0.y = clamp(p0.y, r.position.y, r.end.y)
		p1.y = clamp(p1.y, r.position.y, r.end.y)
		draw_line(p0, p1, Data.color_area2, 5.0, true)
