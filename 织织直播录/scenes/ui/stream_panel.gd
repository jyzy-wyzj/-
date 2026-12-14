extends CanvasLayer
## 直播准备界面：打开不消耗次数，只有点「开始直播」才调用 GameState.start_activity。

signal start_requested
signal closed

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	$Panel/Margin/VBox/StartButton.pressed.connect(_on_start_pressed)
	$Panel/Margin/VBox/CloseButton.pressed.connect(_on_close_pressed)

func open() -> void:
	refresh()
	show()

func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()

func refresh() -> void:
	var available := GameState.daily_activity == 0
	$Panel/Margin/VBox/Subtitle.text = "第 %d 天 · 总粉丝 %d · 档位 %d" % [
		GameState.day,
		GameState.total_fans,
		GameState.get_fan_tier_index() + 1,
	]
	var status: Label = $Panel/Margin/VBox/Status
	var start_button: Button = $Panel/Margin/VBox/StartButton
	start_button.disabled = not available
	if available:
		status.text = "今天可以开播：点击「开始直播」后进入直播战斗"
		status.add_theme_color_override("font_color", Color(0.86, 0.78, 1.0))
	else:
		status.text = "今天的主要活动已经完成 —— 先去睡觉，明天再播"
		status.add_theme_color_override("font_color", Color(1.0, 0.56, 0.72))

func _on_start_pressed() -> void:
	start_requested.emit()

func _on_close_pressed() -> void:
	close()
