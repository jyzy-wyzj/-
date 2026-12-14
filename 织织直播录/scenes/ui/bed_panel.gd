extends CanvasLayer
## 床上界面：梦境挑战（消耗当天主要活动）或睡觉进入下一天。
## 打开界面不消耗次数，只有点「开始梦境挑战」才调用 GameState.start_activity。

signal start_requested
signal sleep_requested
signal closed

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	$Panel/Margin/VBox/StartButton.pressed.connect(_on_start_pressed)
	$Panel/Margin/VBox/SleepButton.pressed.connect(_on_sleep_pressed)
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
	$Panel/Margin/VBox/Subtitle.text = "第 %d 天 · 梦境挑战" % GameState.day
	var status: Label = $Panel/Margin/VBox/Status
	var start_button: Button = $Panel/Margin/VBox/StartButton
	start_button.disabled = not available
	$Panel/Margin/VBox/SleepButton.text = "睡觉，进入第 %d 天" % (GameState.day + 1)
	if available:
		status.text = "今天还可以挑战梦境：确认后消耗今天的主要活动次数"
		status.add_theme_color_override("font_color", Color(0.86, 0.78, 1.0))
	else:
		status.text = "今天的主要活动已经完成 —— 睡觉进入下一天"
		status.add_theme_color_override("font_color", Color(1.0, 0.56, 0.72))

func _on_start_pressed() -> void:
	start_requested.emit()

func _on_sleep_pressed() -> void:
	sleep_requested.emit()

func _on_close_pressed() -> void:
	close()
