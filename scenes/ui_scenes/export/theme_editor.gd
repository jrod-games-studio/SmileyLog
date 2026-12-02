class_name ThemeEditor
extends RefCounted
## Overlay to choose a color theme and optionally fine-tune single colors.

var content: VBoxContainer
var preset := ""
var custom := {}
var roles_box: VBoxContainer
var presets_box: GridContainer
var preview: PanelContainer


static func open() -> ThemeEditor:
	var t := ThemeEditor.new()
	t.preset = Data.theme_preset
	t.custom = Data.theme_custom.duplicate()
	t._build()
	return t


func _palette() -> Dictionary:
	var p: Dictionary = Data.THEME_PRESETS.get(preset, Data.THEME_PRESETS["original"]).duplicate()
	for r in custom:
		p[r] = custom[r]
	return p


func _build() -> void:
	content = UI.open_modal("Colors & theme", false, 0.94)
	content.set_meta("theme_editor", self)
	var scroll := UI.scroll()
	content.add_child(scroll)
	UI.modal_flex(content, scroll, 1250)
	var v := UI.vbox(24)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	v.add_child(UI.dim_label("Templates", 30))
	presets_box = GridContainer.new()
	presets_box.columns = 2
	presets_box.add_theme_constant_override("h_separation", 16)
	presets_box.add_theme_constant_override("v_separation", 16)
	v.add_child(presets_box)
	v.add_child(UI.dim_label("Preview", 30))
	preview = PanelContainer.new()
	preview.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(preview)
	v.add_child(UI.dim_label("Fine-tune colors", 30))
	roles_box = UI.vbox(12)
	v.add_child(roles_box)
	var reset := UI.button("Reset fine-tuning", "chip", 32)
	reset.pressed.connect(func():
		custom.clear()
		_refresh())
	v.add_child(reset)
	var btns := UI.hbox(20)
	var cancel := UI.button("Cancel", "field")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): UI.close_modal(content))
	var apply := UI.button("Apply", "accent")
	apply.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply.pressed.connect(_apply)
	btns.add_child(cancel)
	btns.add_child(apply)
	content.add_child(btns)
	_refresh()


func _refresh() -> void:
	for c in presets_box.get_children():
		c.queue_free()
	for key in Data.THEME_PRESETS:
		presets_box.add_child(_preset_tile(key))
	_build_preview()
	for c in roles_box.get_children():
		c.queue_free()
	var p := _palette()
	for role in Data.THEME_ROLES:
		var h := UI.hbox(16)
		var l := UI.label(Data.THEME_ROLE_NAMES[role], 34)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var pick := ColorPickerButton.new()
		pick.color = Color(p[role])
		pick.edit_alpha = false
		pick.custom_minimum_size = Vector2(260, 84)
		pick.color_changed.connect(func(c):
			custom[role] = c.to_html(false)
			_build_preview())
		h.add_child(pick)
		roles_box.add_child(h)


func _preset_tile(key: String) -> Control:
	var p: Dictionary = Data.THEME_PRESETS[key]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(0, 150)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sel := key == preset
	var sb := UI.box(Color(p.bg), 28, 6 if sel else 2, Data.color_area if sel else Color(p.field))
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := UI.vbox(10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := UI.margin(v, 22, 18, 22, 18)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(m)
	var name := UI.label(p.name, 32, Color(p.text))
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name)
	var strip := UI.hbox(8)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for role in ["surface", "field", "accent", "accent2"]:
		var sw := Panel.new()
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.custom_minimum_size = Vector2(0, 40)
		sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sw.add_theme_stylebox_override("panel", UI.box(Color(p.get(role, p.accent)), 12))
		strip.add_child(sw)
	v.add_child(strip)
	b.add_child(m)
	b.pressed.connect(func():
		preset = key
		custom.clear()
		_refresh())
	return b


func _build_preview() -> void:
	for c in preview.get_children():
		c.queue_free()
	var p := _palette()
	preview.add_theme_stylebox_override("panel", UI.box(Color(p.bg), 30))
	var v := UI.vbox(16)
	var m := UI.margin(v, 26, 26, 26, 26)
	preview.add_child(m)
	var card := PanelContainer.new()
	var csb := UI.box(Color(p.surface), 26)
	csb.set_content_margin_all(22)
	card.add_theme_stylebox_override("panel", csb)
	var ch := UI.hbox(16)
	ch.add_child(UI.label("⚡ Energy", 34, Color(p.text)))
	var track := PanelContainer.new()
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.add_theme_stylebox_override("panel", UI.box(Color(p.surface_low), 20))
	var fill := Panel.new()
	fill.custom_minimum_size = Vector2(0, 36)
	fill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fill.custom_minimum_size.x = 220
	fill.add_theme_stylebox_override("panel", UI.box(Color(p.accent), 18))
	track.add_child(fill)
	ch.add_child(track)
	var val := PanelContainer.new()
	val.add_theme_stylebox_override("panel", UI.box(Color(p.field), 20))
	val.add_child(UI.label("7", 34, Color(p.text)))
	ch.add_child(val)
	card.add_child(ch)
	v.add_child(card)
	var tabs := UI.hbox(14)
	for sel in [true, false]:
		var t := PanelContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_stylebox_override("panel", UI.box(Color(p.accent2, 0.12) if sel else Color(p.bg), 24, 6, Color(p.accent2) if sel else Color(p.surface_low)))
		t.add_child(UI.label("Selected tab" if sel else "Tab", 30, Color(p.accent2) if sel else Color(p.text), HORIZONTAL_ALIGNMENT_CENTER))
		tabs.add_child(t)
	v.add_child(tabs)
	var btn := PanelContainer.new()
	btn.add_theme_stylebox_override("panel", UI.box(Color(p.accent), 26))
	btn.add_child(UI.label("Button", 34, Color(p.on_accent), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(btn)


func _apply() -> void:
	Data.theme_preset = preset
	Data.theme_custom = custom
	Data.save_theme_settings()
	UI.close_modal(content)
	Data.menu_after_reload = 4
	Data.reload_ui()
