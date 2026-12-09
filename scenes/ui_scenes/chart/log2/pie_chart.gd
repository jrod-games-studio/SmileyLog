extends Control


#@export var font: Font
#@export var font_size := 30

var slices: Array = []
var font: Font
var font_size = 30
var max_radius = 190 # min(size.x, size.y) * 0.45

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	font = get_theme_default_font()
	#font = get_theme_font("font")
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

	
func set_day(year_month_day: String):
	var log2_dict = Data.activity_dict
	_generate_slices(log2_dict)
	queue_redraw()
	
func _generate_slices(dict: Dictionary):
	slices.clear()

	for t in dict.keys():
		var from_hh = float(t[0] + t[1])
		var to_hh = float(t[5] + t[6])
		var from_mm = float(t[2] + t[3])
		var to_mm = float(t[7] + t[8])

		var from_minutes = (from_hh * 60 + from_mm) 
		var to_minutes = (to_hh * 60 + to_mm)
		if to_minutes == 1439:
			to_minutes = 1440  # 23:59 means "until midnight" (same as in the statistics)

		var from = from_minutes / 1440.0
		var to = to_minutes / 1440.0

		var from_rad = from * TAU
		var to_rad = to * TAU
		
		var duration = to_minutes - from_minutes
		if duration < 0:
			duration += 1440  # span past midnight
		if t == "0000-0000" and len(dict[t]) == 0:
			continue

		var num_subsegments = len(dict[t])
		for s in range(num_subsegments):
			var a = str(dict[t][s])
			if not Data.set2.has(a):
				continue  # unknown activity id: skip instead of crashing
			var color = Color(Data.set2[a].color)
			var label = Data.set2[a].label

			slices.append({
				"id": a,
				"from": from_rad,
				"to": to_rad,
				"duration": duration,
				"color": color,
				"label": label,
				"depth": s,
				"num_subsegments": num_subsegments
			})	

		
# Important, is called automatically when Control node enters tree
func _draw() -> void:
	var center = size / 2
	# radius adapts to the available space so the labels always fit
	var base_radius = min(self.max_radius, size.x * 0.18, size.y * 0.38)

	for slice in slices:
		var radius_sub = base_radius / (slice.num_subsegments)
		var radius = base_radius - (radius_sub * (slice.depth))
		var shadow = slice.color.darkened(0.1)
		_draw_slice(center, radius + 4, slice.from, slice.to, shadow)
		_draw_slice(center, radius, slice.from, slice.to, slice.color)

	_draw_legend(center, base_radius)


## One label per activity (total time of the day), placed on the side where
## its biggest piece is. Labels are sorted by height so lines don't cross,
## spread evenly, and shortened with "…" if they are too long.
func _draw_legend(center: Vector2, base_radius: float) -> void:
	if font == null or slices.is_empty():
		return
	var per_id := {}
	var seen := {}
	for sl in slices:
		var key = str(sl.id) + "@" + str(sl.from)
		if seen.has(key):
			continue  # same activity twice in one span: count the time once
		seen[key] = true
		var mins: float = sl.duration
		if not per_id.has(sl.id):
			per_id[sl.id] = {"label": sl.label, "color": sl.color, "minutes": 0.0, "best": -1.0, "angle": 0.0}
		var e = per_id[sl.id]
		e.minutes += mins
		if mins > e.best:
			e.best = mins
			var diff = sl.to - sl.from
			if diff < 0:
				diff += TAU
			e.angle = sl.from + diff * 0.5 - PI / 2
	var left := []
	var right := []
	for id in per_id:
		var e = per_id[id]
		e["anchor"] = center + Vector2(cos(e.angle), sin(e.angle)) * base_radius
		(right if cos(e.angle) >= 0 else left).append(e)
	for side in [left, right]:
		side.sort_custom(func(a, b): return a.anchor.y < b.anchor.y)
	var fs: int = font_size
	var row_h: float = fs * 1.7
	var top: float = center.y - base_radius * 1.15
	var bottom: float = center.y + base_radius * 1.15
	var text_w: float = max(60.0, center.x - base_radius - 68.0)
	for pair in [[left, false], [right, true]]:
		var side: Array = pair[0]
		var is_right: bool = pair[1]
		var n := side.size()
		if n == 0:
			continue
		var span: float = max(bottom - top, row_h * n)
		var step: float = span / n
		var y0: float = center.y - span * 0.5 + step * 0.5
		for i in n:
			var e = side[i]
			var y: float = y0 + step * i
			var mins := int(round(e.minutes))
			var full := "%s %d:%02d" % [e.label, mins / 60, mins % 60]
			var lfs: int = fs  # shrink the font a little before shortening the text
			while lfs > 24 and font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x > text_w:
				lfs -= 2
			var txt := _fit_text(full, text_w, lfs)
			var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs)
			var elbow_x: float = center.x + (base_radius + 28.0) * (1.0 if is_right else -1.0)
			var box_x: float = elbow_x + (12.0 if is_right else -26.0)
			var tx: float = box_x + 22.0 if is_right else box_x - 8.0 - ts.x
			var line_col: Color = Color(e.color, 0.8)
			var outer: Vector2 = e.anchor + (e.anchor - center).normalized() * 12.0
			draw_line(e.anchor, outer, line_col, 2.0, true)
			draw_line(outer, Vector2(elbow_x, y), line_col, 2.0, true)
			draw_rect(Rect2(Vector2(box_x, y - 7), Vector2(14, 14)), e.color)
			draw_string(font, Vector2(tx, y + ts.y * 0.32), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs, Data.color_font)


func _fit_text(txt: String, max_w: float, fs: int) -> String:
	if font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w:
		return txt
	var t := txt
	while t.length() > 2 and font.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
		t = t.substr(0, t.length() - 1)
	return t + "…"


func _draw_slice(center: Vector2, radius: float, from: float, to: float, color: Color):
	var points: PackedVector2Array = []
	points.append(center)
	
	from = from - PI / 2
	to = to - PI / 2
	
	# 🔥 FIX: handle wrap-around
	var angle_diff = to - from
	if angle_diff < 0:
		#to = from
		angle_diff += TAU
	
	var slices_resolution = 60
	var steps = max(2, int(slices_resolution * angle_diff / TAU))
	for i in range(steps + 1):
		#var t = lerp(from, to, float(i)/ steps)
		var t = from + angle_diff * float(i) / steps
		var point = center + Vector2(cos(t), sin(t)) * radius
		points.append(point)
	draw_polygon(points, [color])

func _draw_text(slice: Dictionary, center: Vector2, base_radius: float, index: int, total_on_side: int):

	if font == null:
		return

	var column_offset = 50
	var column_width = 230

	# --- compute mid angle ---
	var mid_angle = (slice.from + slice.to) * 0.5
	mid_angle -= PI / 2

	var is_right_side = cos(mid_angle) >= 0

	# --- distribute vertically along circle height ---
	var total_height = base_radius * 4.4
	var start_y = center.y - total_height * 0.5
	var spacing = total_height / max(1, total_on_side)

	#var y = start_y + spacing * index + spacing * 0.5
	
	var y = 0
	var y_offset = 0
	if is_right_side:
		# normal top → bottom
		y = start_y + spacing * index + spacing * 0.5 
	else:
		# reversed bottom → top
		y = start_y + spacing * (total_on_side - 1 - index) + spacing * 0.5
	# shift list a bit up
	y = y - y_offset

	var left_x = center.x - base_radius - column_offset - column_width
	var right_x = center.x + base_radius + column_offset

	##################
	# Text
	##################
	#var text = slice.label
	var color = slice.color
	var duration = slice.duration
	#var duration_minutes = duration/60
	#text = text + " (%.2f h)" % duration_minutes
	var total_minutes = int(duration)
	var hours = total_minutes / 60
	var minutes = total_minutes % 60
	var text = "%s (%d:%02d h)" % [slice.label, hours, minutes]

	var text_size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)

	var text_pos: Vector2
	var horizontal_target_x: float
	var box_size = 14 # Rectangle box size

	if is_right_side:
		text_pos = Vector2(right_x, y + text_size.y * 0.5)
		horizontal_target_x = right_x - 20 + box_size * 0.5
	else:
		text_pos = Vector2(left_x + column_width - text_size.x, y + text_size.y * 0.5)
		horizontal_target_x = left_x + column_width + 6 + box_size * 0.5

	# --- connector points ---
	var edge_point = center + Vector2(cos(mid_angle), sin(mid_angle)) * base_radius
	var outer_point = center + Vector2(cos(mid_angle), sin(mid_angle)) * (base_radius + 15)
	var horizontal_point = Vector2(horizontal_target_x, y)

	# --- draw connector ---
	draw_line(edge_point, outer_point, slice.color, 2)
	draw_line(outer_point, horizontal_point, slice.color, 2)

	# --- draw color box ---
	if is_right_side:
		draw_rect(Rect2(Vector2(right_x - 20, y - box_size * 0.5), Vector2(box_size, box_size)), slice.color)
	else:
		draw_rect(Rect2(Vector2(left_x + column_width + 6, y - box_size * 0.5), Vector2(box_size, box_size)), slice.color)

	# --- draw text ---
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Data.color_font)
	
func _draw_text_bottom(slice: Dictionary, center: Vector2, base_radius: float, index: int):

	if font == null:
		return

	var font_size = 18
	var legend_spacing = 28

	# --- compute mid angle ---
	var mid_angle = (slice.from + slice.to) * 0.5
	mid_angle -= PI / 2

	var is_right_side = cos(mid_angle) >= 0

	# --- legend layout ---
	var legend_start_y = center.y + base_radius + 50
	var y = legend_start_y + index * legend_spacing

	var left_x = size.x * 0.25
	var right_x = size.x * 0.75

	var text = slice.label
	var text_size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)

	var text_pos: Vector2
	var box_pos: Vector2
	var horizontal_target_x: float

	if is_right_side:
		box_pos = Vector2(right_x, y)
		text_pos = Vector2(right_x + 20, y + 14)
		horizontal_target_x = right_x
	else:
		box_pos = Vector2(left_x - 14, y)
		text_pos = Vector2(left_x - 20 - text_size.x, y + 14)
		horizontal_target_x = left_x

	# --- connector points ---
	var edge_point = center + Vector2(cos(mid_angle), sin(mid_angle)) * base_radius
	var outer_point = center + Vector2(cos(mid_angle), sin(mid_angle)) * (base_radius + 15)
	var vertical_point = Vector2(outer_point.x, y + 8)

	# --- draw connector ---
	draw_line(edge_point, outer_point, slice.color, 2)
	draw_line(outer_point, vertical_point, slice.color, 2)
	draw_line(vertical_point, Vector2(horizontal_target_x, y + 8), slice.color, 2)

	# --- draw color square ---
	draw_rect(Rect2(box_pos, Vector2(14, 14)), slice.color)

	# --- draw label text ---
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	
func OLD2_draw_text(slice: Dictionary, center: Vector2, radius: float, from: float, to: float):

	var text = slice.label
	var color = slice.color
	var duration = slice.duration
	var duration_minutes = duration/60
	text = text + " (%.2f h)" % duration_minutes

	if font == null:
		return

	from -= PI / 2
	to -= PI / 2
	
	var mid_angle = (from + to) * 0.5
	
	var text_size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)

	# --- positions ---
	var edge_point = center + Vector2(cos(mid_angle), sin(mid_angle)) * radius
	var outer_radius = self.max_radius + (self.max_radius - radius) * 1
	var outer_point = center + Vector2(cos(mid_angle), sin(mid_angle)) * outer_radius

	var is_right_side = cos(mid_angle) >= 0

	var horizontal_offset = 10 + (self.max_radius - radius) * 1
	var label_pos = outer_point

	if is_right_side:
		label_pos.x += horizontal_offset
	else:
		label_pos.x -= horizontal_offset + text_size.x

	# --- draw connector line ---
	draw_line(edge_point, outer_point, color, 2)
	draw_line(outer_point, Vector2(label_pos.x, outer_point.y), color, 2)

	# --- draw text ---
	draw_string(font, label_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	
func OLD1_draw_text(text: String, center: Vector2, radius: float, from: float, to: float):
	
	if font == null:
		return
		
	from = from - PI / 2
	to = to - PI / 2
		
	#var mid_angle = from + (to * 0.5)
	var mid_angle = (from + to) * 0.5
	var text_pos = center + Vector2(cos(mid_angle), sin(mid_angle)) * radius	
	var font_size = 30
	
	var text_size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	text_pos -= text_size * 0.5
	
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	
