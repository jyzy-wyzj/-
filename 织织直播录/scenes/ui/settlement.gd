extends CanvasLayer

@onready var title_label: Label = $Panel/VBox/TitleLabel
@onready var stats_label: RichTextLabel = $Panel/VBox/StatsLabel
@onready var fans_label: Label = $Panel/VBox/FansLabel
@onready var home_button: Button = $Panel/VBox/HomeButton

func _ready() -> void:
	visible = false
	home_button.pressed.connect(_on_home_pressed)

func show_result(mode: int, in_battle_push: int, tier_push: int, base_fans: int, gained: int, boss_defeated: bool = false) -> void:
	visible = true
	var is_dream := GameState.daily_activity == 2
	match mode:
		0:
			title_label.text = "梦境挑战结算" if is_dream else "直播结算"
		1:
			title_label.text = "梦境结束" if is_dream else "下播结算"
		_:
			title_label.text = "梦境中断" if is_dream else "直播中断"

	# 以下只做展示，公式与 GameState.settle() 保持一致
	var convert_lvl: int = int(GameState.book_levels.get("fan_convert_rate", 0))
	var convert_bonus: float = 1.0 + 0.03 * float(convert_lvl)
	var converted_fans: int = int(round(float(base_fans) * 5.0 * convert_bonus))
	var push_coeff: float = 0.8 + 0.10 * float(GameState.book_levels.get("stream_push", 0))
	var push_total: int = int(round(float(tier_push + in_battle_push) * push_coeff))
	var subtotal: int = converted_fans + push_total

	var lines := PackedStringArray()
	if mode == 2:
		# 死亡：明细仅作为"未结算"参考，实际到账为 0
		lines.append("[color=#ff6b6b]本局收益已全部丢失（直播中断）[/color]")
		lines.append("基础粉丝 %d × 5 × %.2f → 转化粉丝 %d" % [base_fans, convert_bonus, converted_fans])
		lines.append("局内推流 %d × %.2f → 推流 %d（档位奖励同样作废）" % [in_battle_push, push_coeff, push_total])
		lines.append("[color=#b8b8b8]死亡前未结算收益 %d[/color]" % subtotal)
		lines.append("[color=#ff6b6b]本次获得粉丝 %d[/color]" % gained)
	else:
		lines.append("基础粉丝 %d × 5 = %d" % [base_fans, base_fans * 5])
		lines.append("粉丝转化率 %d 级（+%d%%）→ 转化粉丝 %d" % [convert_lvl, convert_lvl * 3, converted_fans])
		if mode == 0:
			lines.append("档位奖励 %d + 局内推流 %d，× %.2f → 推流 %d" % [tier_push, in_battle_push, push_coeff, push_total])
		else:
			lines.append("[color=#b8b8b8]档位奖励不获得（手动下播）[/color] + 局内推流 %d，× %.2f → 推流 %d" % [in_battle_push, push_coeff, push_total])
		if boss_defeated:
			# 只标注翻倍，不在此处再做乘法，最终值直接取 settle 的返回值
			lines.append("小计 %d  ·  [color=yellow]Boss ×2[/color]" % subtotal)
		lines.append("本次获得粉丝 %d" % gained)
	stats_label.text = "\n".join(lines)
	fans_label.text = "gachi %d" % [GameState.gachi]

func _on_home_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/bedroom/bedroom.tscn")
