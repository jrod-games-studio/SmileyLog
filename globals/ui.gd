class_name UI
extends RefCounted
## Small helper library to build consistently styled UI from code.
## All colors come from the Data palette, so every widget follows the theme.

const RADIUS := 36
const WEEKDAYS := ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const MONTHS_LONG := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]


static func box(bg: Color, radius := RADIUS, border := 0, border_color := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border > 0:
		sb.set_border_width_all(border)
		sb.border_color = border_color
	sb.anti_aliasing = true
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


## Width of the app screen in UI pixels (1080 at normal text size, less when the
## text size setting makes everything bigger)
static func view_width() -> float:
	if Data.node_main != null and Data.node_main.is_inside_tree():
		return Data.node_main.get_viewport_rect().size.x
	return 1080.0 / Data.ui_scale


# ---------------------------------------------------------------- type scale
# Like Android's type scale: a few fixed text sizes instead of many slightly
# different ones. Sizes passed to the helpers below snap to the nearest step.
const FS_CAPTION := 28    # small notes, axis labels (never smaller: easy to read)
const FS_SMALL := 32      # secondary text, chips, small buttons
const FS_BODY := 36       # normal text and buttons
const FS_SUBTITLE := 42   # emphasized text, list entries
const FS_TITLE := 48      # card and tracker titles
const FS_HEADLINE := 60   # big numbers, page headlines


static func fs(n: int) -> int:
	if n <= 18 or n > 64:
		return n  # special sizes (tiny marks, very big numbers) stay
	if n <= 29:
		return FS_CAPTION
	if n <= 33:
		return FS_SMALL
	if n <= 38:
		return FS_BODY
	if n <= 44:
		return FS_SUBTITLE
	if n <= 54:
		return FS_TITLE
	return FS_HEADLINE


static func label(text: String, font_size := 36, color = null, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	font_size = fs(font_size)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	if color != null:
		l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Slightly bold version of the default font (for titles)


static func bold_font() -> Font:
	return Data.app_font(700)


## Medium weight, like titles in Android menus
static func medium_font() -> Font:
	return Data.app_font(500)


## Title label in medium weight (real font weight, so emojis keep their spacing)
static func title(text: String, font_size := 46, color = null) -> Label:
	var l := label(text, font_size, color)
	l.add_theme_font_override("font", medium_font())
	return l


static func dim_label(text: String, font_size := 30) -> Label:
	return label(text, font_size, Data.color_font_dim)


## kind: "field" (default raised), "accent", "ghost" (transparent), "card", "chip", "chip_on", "danger"
static func button(text: String, kind := "field", font_size := 38, min_size := Vector2(0, 110)) -> Button:
	font_size = fs(font_size)
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	style_button(b, kind)
	return b


## Scroll container for touch: buttons inside stay tappable (24 px dead zone
## against finger jitter), dragging anywhere scrolls.
static func scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 24
	sc.follow_focus = true
	return sc


static func style_button(b: BaseButton, kind := "field", radius := RADIUS) -> void:
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # let drags scroll the list behind
	var bg: Color = Data.color_field
	var fg: Color = Data.color_font
	match kind:
		"accent":
			bg = Data.color_area
			fg = Data.color_button_font
		"ghost":
			bg = Color(0, 0, 0, 0)
		"card":
			bg = Data.color_sep2
		"chip":
			bg = Data.color_sep1
			fg = Data.color_font_dim
		"chip_on":
			bg = Data.color_area
			fg = Data.color_button_font
		"chip_soft":  # selected, but calm: dark second accent
			bg = Data.color_area2.darkened(0.55) if Data.is_dark_theme else Data.color_area2.lightened(0.6)
			fg = Data.color_area2 if Data.is_dark_theme else Data.color_area2.darkened(0.35)
		"danger":
			bg = Color(Data.color_bad, 0.18)
			fg = Data.color_bad
	var normal := box(bg, radius)
	var pressed := box(bg.lerp(Data.color_font, 0.12) if bg.a > 0 else Color(Data.color_font, 0.08), radius)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", box(Color(bg, bg.a * 0.4), radius))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.4))


static func panel(bg = null, radius := RADIUS, margin := 32) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := box(Data.color_sep2 if bg == null else bg, radius)
	sb.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func hbox(sep := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep := 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func margin(child: Control, l := 40, t := 0, r := 40, b := 0) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	if child != null:
		m.add_child(child)
	return m


static func spacer(w := 0, h := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func expander() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func full_rect(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## Segmented control (e.g. D | W | M | Y | All). Returns HBox; calls cb(key) on change.
static func segmented(options: Array, selected: String, cb: Callable, font_size := 34, subtle := false) -> HBoxContainer:
	font_size = fs(font_size)
	var h := hbox(10)
	var on := "chip_soft" if subtle else "chip_on"
	for opt in options:
		var key: String = opt[0]
		var b := button(opt[1], on if key == selected else "chip", font_size, Vector2(0, 76 if subtle else 90))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("key", key)
		b.pressed.connect(func():
			for other in h.get_children():
				style_button(other, on if other.get_meta("key") == key else "chip")
			cb.call(key))
		h.add_child(b)
	return h


## Splits "⚡Energy" -> ["⚡", "Energy"]. Labels in old data contain the symbol as prefix.
static func split_label(text: String) -> Array:
	var i := 0
	while i < text.length():
		var c := text.unicode_at(i)
		var is_symbol := c >= 0x2000 or c == 0x00A9 or c == 0x00AE
		if (c >= 0x3000 and c <= 0x9FFF) or (c >= 0xAC00 and c <= 0xD7AF) or (c >= 0xFF00 and c <= 0xFFEF):
			is_symbol = false  # CJK / Hangul / fullwidth letters are text, not symbols
		if not is_symbol:
			break
		i += 1
	return [text.substr(0, i), text.substr(i).strip_edges()]


## Like split_label, but uses the explicit "symbol" key when an entry has one
## (needed for symbols that start with a letter or digit, e.g. "1️⃣" or "A").
static func split_entry(entry: Dictionary) -> Array:
	var label := str(entry.get("label", ""))
	var sym := str(entry.get("symbol", ""))
	if sym != "" and label.begins_with(sym):
		return [sym, label.substr(sym.length()).strip_edges()]
	return split_label(label)


static func join_label(symbol: String, name: String) -> String:
	return symbol.strip_edges() + name.strip_edges()


## --- Modal overlay --------------------------------------------------------
## Creates a full-screen dimmed overlay with a centered card on top of Main.
## Returns the card's VBox content container. Call close_modal(node) to close.
static func open_modal(title: String, close_on_dim := true, width_ratio := 0.9) -> VBoxContainer:
	var root := ModalRoot.new()
	root.name = "Modal"
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	Data.node_main.add_child(root)
	full_rect(root)
	var dim := ColorRect.new()
	dim.color = Color(Data.color_bg.darkened(0.5), 0.72)
	root.add_child(dim)
	full_rect(dim)
	if close_on_dim:
		dim.gui_input.connect(func(ev):
			if is_release(ev):
				close_modal(root))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	full_rect(center)
	root.center = center
	var card := panel(Data.color_sep2, 48, 44)
	card.custom_minimum_size.x = view_width() * width_ratio
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	var v := vbox(28)
	card.add_child(v)
	if title != "":
		var head := hbox(12)
		var t := label(title, 44)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.add_child(t)
		var x := button("✕", "ghost", 40, Vector2(90, 90))
		set_button_icon(x, "close", "✕", 44, Data.color_font_dim)
		x.pressed.connect(func(): close_modal(root))
		head.add_child(x)
		v.add_child(head)
	root.modulate = Color(1, 1, 1, 0)
	var tw := root.create_tween()
	tw.tween_property(root, "modulate", Color(1, 1, 1, 1), 0.15)
	v.set_meta("modal_root", root)
	return v


## Lets a scroll area inside a modal shrink when the on-screen keyboard is open
static func modal_flex(content: Node, sc: Control, max_h: float) -> void:
	var root = content.get_meta("modal_root")
	sc.custom_minimum_size.y = max_h
	root.flex = sc
	root.flex_max = max_h


## Full screen modal background. Keeps its card centered in the space above the
## on-screen keyboard, so text fields and the Save button stay visible.
class ModalRoot extends Control:
	var center: Control
	var flex: Control = null
	var flex_max := 0.0
	var _last_kb := -1.0

	func _process(_d: float) -> void:
		var win_h := float(DisplayServer.window_get_size().y)
		var kb := 0.0
		if win_h > 0:
			kb = float(DisplayServer.virtual_keyboard_get_height()) * get_viewport_rect().size.y / win_h
		if abs(kb - _last_kb) < 1.0:
			return
		_last_kb = kb
		if center != null:
			center.offset_bottom = -kb
			center.offset_top = 40.0 if kb > 0 else 0.0
		if flex != null and is_instance_valid(flex):
			var avail := get_viewport_rect().size.y - kb - 560.0
			flex.custom_minimum_size.y = clamp(avail, 240.0, flex_max)


static func close_modal(node: Node) -> void:
	var root = node
	while root != null and not (root is Control and root.name.begins_with("Modal") and root.get_parent() == Data.node_main):
		if root.has_meta("modal_root"):
			root = root.get_meta("modal_root")
			break
		root = root.get_parent()
	if root != null and is_instance_valid(root):
		root.queue_free()


## Simple confirm dialog
static func confirm(title: String, text: String, ok_text: String, on_ok: Callable, danger := false) -> void:
	var v := open_modal(title)
	var l := label(TranslationServer.translate(text), 34)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Data.color_font_dim)
	v.add_child(l)
	var h := hbox(20)
	var cancel := button("Cancel", "field")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): close_modal(v))
	var ok := button(ok_text, "danger" if danger else "accent")
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func():
		close_modal(v)
		on_ok.call())
	h.add_child(cancel)
	h.add_child(ok)
	v.add_child(h)


## Short message card at the bottom: round status badge, title and optional second line.
## kind: "ok" (check mark), "warn" (!), "error" (cross)
static func toast(text: String, sub := "", kind := "ok") -> void:
	if Data.node_main == null:
		return
	var badge_col: Color = Data.color_area
	var glyph := "✓"
	if kind == "warn":
		badge_col = Data.color_mid
		glyph = "!"
	elif kind == "error":
		badge_col = Data.color_bad
		glyph = "✕"
	var sb := box(Data.color_sep2, 36, 2, Color(badge_col, 0.55))
	sb.content_margin_left = 22
	sb.content_margin_right = 36
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 28
	sb.shadow_offset = Vector2(0, 8)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := hbox(22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := PanelContainer.new()
	var bsb := box(badge_col, 100)
	bsb.set_content_margin_all(0)
	badge.add_theme_stylebox_override("panel", bsb)
	badge.custom_minimum_size = Vector2(64, 64)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := label(glyph, 36, Data.color_button_font, HORIZONTAL_ALIGNMENT_CENTER)
	g.add_theme_font_override("font", bold_font())
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(g)
	row.add_child(badge)
	var col := vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(TranslationServer.translate(text), 32)
	l.add_theme_font_override("font", bold_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	if sub != "":
		var sl := dim_label(sub, 26)
		sl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(sl)
	row.add_child(col)
	p.add_child(row)
	p.z_index = 200
	Data.node_main.add_child(p)
	var vs: Vector2 = Data.node_main.get_viewport_rect().size
	var pw: float = min(900.0, vs.x - 120.0)
	p.custom_minimum_size.x = pw
	col.custom_minimum_size.x = pw - 190.0
	p.size = Vector2(pw, 10)
	await Data.node_main.get_tree().process_frame
	if not is_instance_valid(p):
		return
	p.reset_size()  # height follows the (wrapped) text
	var y: float = vs.y - 360.0
	p.position = Vector2((vs.x - pw) * 0.5, y + 50)
	p.modulate.a = 0.0
	var tin := p.create_tween().set_parallel(true)
	tin.tween_property(p, "position:y", y, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tin.tween_property(p, "modulate:a", 1.0, 0.2)
	await tin.finished
	await p.get_tree().create_timer(2.6).timeout
	if not is_instance_valid(p):
		return
	var tout := p.create_tween().set_parallel(true)
	tout.tween_property(p, "position:y", y + 30, 0.35).set_ease(Tween.EASE_IN)
	tout.tween_property(p, "modulate:a", 0.0, 0.35)
	await tout.finished
	if is_instance_valid(p):
		p.queue_free()


## --- Picker (replaces OptionButton popups, which are hard to scroll by touch)
## items: Array of [id, text]; cb(id) is called with the chosen id.
static func pick(title: String, items: Array, selected, cb: Callable) -> void:
	var v := open_modal(title, true, 0.9)
	var sc := scroll()
	var list := vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	v.add_child(sc)
	modal_flex(v, sc, min(1300.0, items.size() * 122.0 + 20.0))
	var sel_btn: Button = null
	for it in items:
		if it[0] == null:  # separator / section title
			list.add_child(margin(dim_label(str(it[1]), 28), 12, 18, 0, 0))
			continue
		var b := button(str(it[1]), "chip_on" if it[0] == selected else "card", 36, Vector2(0, 112))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var id = it[0]
		b.pressed.connect(func():
			close_modal(v)
			cb.call(id))
		list.add_child(b)
		if it[0] == selected:
			sel_btn = b
	if sel_btn != null:
		sc.ensure_control_visible.call_deferred(sel_btn)


## A button that looks like a dropdown (text left, big chevron right)
static func dropdown_button(text: String, font_size := 40) -> Button:
	var b := button("", "field", font_size, Vector2(0, 116))
	var h := hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := margin(h, 28, 0, 20, 0)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(m)
	var l := label(text, font_size)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.name = "Text"
	h.add_child(l)
	h.add_child(icon("chevron_down", "▾", 56, Data.color_font_dim))
	b.add_child(m)
	return b


static func set_dropdown_text(b: Button, text: String) -> void:
	var l = b.find_child("Text", true, false)
	if l != null:
		l.text = text


## --- Icons ---------------------------------------------------------------
## Looks for res://assets/icons/<name>.svg (or .png). If the file is missing,
## the emoji / text fallback is used, so icons can be added one by one.
const ICON_DIR := "res://assets/icons/"           # line icons, white -> tinted
const ICON_DIR_COLOR := "res://assets/icons_color/"  # colorful icons, used as they are
static var _icon_cache := {}
static var _icon_tint := {}  # name -> true if the texture should be tinted


static func icon_texture(name: String) -> Texture2D:
	var key: String = Data.icon_style + "/" + name
	if _icon_cache.has(key):
		return _icon_cache[key]
	var tex: Texture2D = null
	var tint := true
	var dirs := []
	if Data.icon_style == "color":
		dirs = [[ICON_DIR_COLOR, false], [ICON_DIR, true]]
	elif Data.icon_style == "line":
		dirs = [[ICON_DIR, true]]
	for d in dirs:
		for ext in [".svg", ".png"]:
			var path: String = d[0] + name + ext
			if tex == null and ResourceLoader.exists(path):
				tex = load(path)
				tint = d[1]
	_icon_cache[key] = tex
	_icon_tint[key] = tint
	return tex


## false for colorful icons (they keep their own colors)
static func icon_tintable(name: String) -> bool:
	return _icon_tint.get(Data.icon_style + "/" + name, true)


## Returns a TextureRect (tinted with color) or a Label with the fallback text
static func icon(name: String, fallback: String, size := 56, color = null) -> Control:
	var tex := icon_texture(name)
	var col: Color = Data.color_font if color == null else color
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(size, size)
		tr.modulate = col if icon_tintable(name) else Color(1, 1, 1, col.a)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return tr
	var l := label(fallback, int(size * 0.8), col, HORIZONTAL_ALIGNMENT_CENTER)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Puts an icon on a button (replacing its text) if the icon file exists
static func set_button_icon(b: Button, name: String, fallback: String, size := 56, color = null) -> void:
	var tex := icon_texture(name)
	if tex == null:
		b.text = fallback
		return
	b.text = ""
	b.icon = tex
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", size)
	var col: Color = Data.color_font if color == null else color
	if not icon_tintable(name):
		col = Color(1, 1, 1)
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(c, col)
	b.add_theme_color_override("icon_disabled_color", Color(col, 0.4))


## Small, quiet link with a pencil icon (e.g. "Edit trackers" at the end of a list)
static func edit_link(text: String, on_press: Callable) -> Control:
	var b := button(TranslationServer.translate(text), "ghost", 30, Vector2(0, 90))
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var col: Color = Data.color_font_dim
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, col)
	var tex := icon_texture("edit")
	if tex != null:
		b.icon = tex
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 36)
		b.add_theme_constant_override("h_separation", 14)
		var ic: Color = col if icon_tintable("edit") else Color(1, 1, 1)
		for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(c, ic)
	else:
		b.text = "✏️  " + b.text
	b.pressed.connect(on_press)
	return margin(b, 0, 10, 0, 0)


## Icon + optional text in a row, for building button contents
static func icon_row(name: String, fallback: String, text: String, size := 56, font_size := 36, color = null) -> HBoxContainer:
	var h := hbox(18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon(name, fallback, size, color))
	if text != "":
		var l := label(text, font_size, color)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(l)
	return h


## --- One-time hint cards -------------------------------------------------
## A small card with a short explanation and a "Got it" button. Once dismissed
## it never appears again (stored in settings/hints.json).
static func hint_card(id: String, text: String) -> Control:
	var seen := Store.read_settings("hints.json")
	if seen.get(id, false):
		return null
	var p := panel(Color(Data.color_area, 0.14), 32, 26)
	var sb: StyleBoxFlat = p.get_theme_stylebox("panel")
	sb.border_color = Color(Data.color_area, 0.45)
	sb.set_border_width_all(2)
	var v := vbox(14)
	var l := label(TranslationServer.translate(text), 32)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var ok := button("Got it", "chip_on", 30, Vector2(200, 76))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(func():
		var s := Store.read_settings("hints.json")
		s[id] = true
		Data.save_to_file(s, Data.folder_settings, "hints.json")
		var tw := p.create_tween()
		tw.tween_property(p, "modulate", Color(1, 1, 1, 0), 0.2)
		tw.tween_callback(p.queue_free))
	v.add_child(ok)
	p.add_child(v)
	return p


## Adds a hint card wrapped in side margins to parent (at index), if not dismissed
static func add_hint(parent: Node, id: String, text: String, index := -1, side := 0) -> void:
	var h := hint_card(id, text)
	if h == null:
		return
	var m := margin(h, side, 10, side, 10)
	parent.add_child(m)
	if index >= 0:
		parent.move_child(m, index)


## True if the event is a "tap released" (mouse or touch)
static func is_release(ev: InputEvent) -> bool:
	# Android emulates mouse events from touch, so mouse events cover both.
	return ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed


static func is_press(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed
