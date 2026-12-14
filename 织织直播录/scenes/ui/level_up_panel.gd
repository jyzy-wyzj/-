extends CanvasLayer

signal upgrade_chosen(index: int)

var _options: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

func open(options: Array) -> void:
	_options = options
	_rebuild()
	show()

func _rebuild() -> void:
	var box: VBoxContainer = $Panel/Margin/VBox/Options
	for child in box.get_children():
		child.queue_free()
	if _options.is_empty():
		return
	for i in range(_options.size()):
		box.add_child(_create_option_button(_options[i], i))

func _create_option_button(option: Dictionary, index: int) -> Button:
	var quality: int = int(option.get("quality", 0))
	var qcolor: Color = SkillConfig.quality_color(quality)
	var kind: String = String(option.get("kind", "active"))
	var is_new: bool = bool(option.get("is_new", false))
	var level: int = int(option.get("level", 1))
	var max_level: int = int(option.get("max_level", 1))
	var category_label: String = String(option.get("category_label", ""))

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(600.0, 86.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)

	var icon := ColorRect.new()
	icon.color = qcolor
	icon.custom_minimum_size = Vector2(6.0, 50.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var text_box := VBoxContainer.new()
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 2)

	var title := Label.new()
	var tag := "可重复获取" if kind == "passive" else ("新技能" if is_new else "强化")
	title.text = "[%s] %s　·　%s　·　%s" % [
		SkillConfig.quality_name(quality), String(option.get("name", "")), category_label, tag
	]
	title.add_theme_color_override("font_color", qcolor)
	title.add_theme_font_size_override("font_size", 21)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var meta := Label.new()
	if kind == "passive":
		meta.text = "被动技能　·　已获取 %d 次　·　可无限叠加" % int(option.get("count", 0))
	else:
		if is_new:
			meta.text = "主动技能　·　Lv 1 / %d　·　新解锁" % max_level
		else:
			meta.text = "主动技能　·　Lv %d → %d / %d" % [level - 1, level, max_level]
	meta.add_theme_color_override("font_color", Color(0.68, 0.68, 0.74, 1.0))
	meta.add_theme_font_size_override("font_size", 14)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var desc := Label.new()
	desc.text = String(option.get("desc", ""))
	desc.add_theme_color_override("font_color", Color(0.90, 0.90, 0.94, 1.0))
	desc.add_theme_font_size_override("font_size", 15)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(540.0, 0.0)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE

	text_box.add_child(title)
	text_box.add_child(meta)
	text_box.add_child(desc)

	row.add_child(icon)
	row.add_child(text_box)
	margin.add_child(row)
	btn.add_child(margin)

	btn.pressed.connect(_on_option_pressed.bind(index))
	return btn

func _on_option_pressed(index: int) -> void:
	hide()
	upgrade_chosen.emit(index)
