extends Node2D
## 卧室：固定等距视角，没有角色移动，所有交互都来自点击家具热区。
## 家具热区（Furniture/*）只负责发信号，本脚本负责弹窗、每日次数与场景切换。

const ACTIVITY_NONE := 0
const ACTIVITY_STREAM := 1
const ACTIVITY_DREAM := 2
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const ROOM_SIZE := Vector2(1402.0, 1122.0)  # 背景图原始像素尺寸

@onready var room: Sprite2D = $Room
@onready var furniture: Node2D = $Furniture
@onready var hint_label: Label = $HintLabel
@onready var day_label: Label = $HUD/DayLabel
@onready var fans_label: Label = $HUD/FansLabel
@onready var book_panel: CanvasLayer = $BookPanel
@onready var stream_panel: CanvasLayer = $StreamPanel
@onready var bed_panel: CanvasLayer = $BedPanel
@onready var tip_label: Label = $FurnitureTip/TipLabel

var _tip_hotspot: Area2D = null
var _hint_text: String = ""

func _ready() -> void:
	add_to_group("bedroom")
	_layout_room()
	get_viewport().size_changed.connect(_layout_room)
	for node in furniture.get_children():
		if node.has_signal("activated"):
			node.activated.connect(_on_hotspot_activated.bind(node))
			node.hover_changed.connect(_on_hotspot_hover_changed.bind(node))
	stream_panel.start_requested.connect(_on_stream_start_requested)
	stream_panel.closed.connect(_on_panel_closed)
	bed_panel.start_requested.connect(_on_bed_start_requested)
	bed_panel.sleep_requested.connect(_on_sleep_requested)
	bed_panel.closed.connect(_on_panel_closed)
	book_panel.closed.connect(_on_panel_closed)
	_refresh_labels()

## 背景图按高度等比铺满，水平居中；热区多边形用图片像素坐标，跟着同一套缩放走
func _layout_room() -> void:
	var view := get_viewport().get_visible_rect().size
	var factor := view.y / ROOM_SIZE.y
	var offset := Vector2((view.x - ROOM_SIZE.x * factor) * 0.5, 0.0)
	room.scale = Vector2(factor, factor)
	room.position = offset
	furniture.scale = Vector2(factor, factor)
	furniture.position = offset
	_center_hint()

## 顶部状态提示改成小号深紫圆角标签，避免大号白字压在家具上
func _set_hint(text: String) -> void:
	_hint_text = text
	hint_label.text = text
	hint_label.reset_size()
	_center_hint()

func _center_hint() -> void:
	if _hint_text == "":
		return
	var view := get_viewport().get_visible_rect().size
	hint_label.position = Vector2((view.x - hint_label.size.x) * 0.5, 20.0)

func _refresh_labels() -> void:
	day_label.text = "第 %d 天" % GameState.day
	fans_label.text = "总粉丝 %d  gachi %d" % [GameState.total_fans, GameState.gachi]
	if GameState.daily_activity == ACTIVITY_NONE:
		_set_hint("第 %d 天 —— 点击电脑桌开播，或点击床进入梦境挑战" % GameState.day)
	elif GameState.daily_activity == ACTIVITY_STREAM:
		_set_hint("今天已经直播过了 —— 点击床睡觉进入下一天")
	else:
		_set_hint("今天已经做过梦境挑战了 —— 点击床睡觉进入下一天")

## 任意弹窗打开时，家具热区不再响应（避免隔着弹窗误触后方家具）
func _is_modal_open() -> bool:
	return (
		$Settings/Panel.visible
		or $SaveSlots/Panel.visible
		or book_panel.visible
		or stream_panel.visible
		or bed_panel.visible
	)

## 弹窗打开时隐藏顶部状态标签，避免和弹窗标题叠在一起
func _process(_delta: float) -> void:
	var modal := _is_modal_open()
	if hint_label.visible == modal:
		hint_label.visible = not modal

func _clear_hover() -> void:
	for node in furniture.get_children():
		if node.has_method("clear_hover"):
			node.clear_hover()
	_hide_tip()

# --- 家具热区 ---

func _on_hotspot_hover_changed(active: bool, hotspot: Area2D) -> void:
	if _is_modal_open():
		_hide_tip()
		return
	if active:
		_show_tip(hotspot)
	elif hotspot == _tip_hotspot:
		_hide_tip()

## 小型提示标签：深紫圆角底板，显示在家具上方，跟随房间缩放换算到屏幕坐标
func _show_tip(hotspot: Area2D) -> void:
	_tip_hotspot = hotspot
	tip_label.text = hotspot.tip_text
	tip_label.reset_size()
	var view := get_viewport().get_visible_rect().size
	var anchor := furniture.to_global(hotspot.tip_anchor)
	var pos := anchor - Vector2(tip_label.size.x * 0.5, tip_label.size.y + 12.0)
	pos.x = clampf(pos.x, 8.0, maxf(8.0, view.x - tip_label.size.x - 8.0))
	pos.y = clampf(pos.y, 8.0, maxf(8.0, view.y - tip_label.size.y - 8.0))
	tip_label.position = pos
	tip_label.visible = true

func _hide_tip() -> void:
	_tip_hotspot = null
	tip_label.visible = false

func _on_hotspot_activated(hotspot: Area2D) -> void:
	if _is_modal_open():
		return
	match hotspot.name:
		"ComputerDesk":
			_open_stream_panel()
		"Bed":
			_open_bed_panel()
		"Bookshelf":
			_clear_hover()
			_set_hint("书架：用 gachi 升级书籍属性（不消耗每日次数）")
			book_panel.open()
		"Vanity":
			_set_hint("梳妆台：镜面玩法尚未开放，敬请期待")
		_:
			pass

func _open_stream_panel() -> void:
	_clear_hover()
	bed_panel.close()
	stream_panel.open()
	_set_hint("直播准备 —— 只有点「开始直播」才会消耗今天的活动次数")

func _open_bed_panel() -> void:
	_clear_hover()
	stream_panel.close()
	bed_panel.open()
	_set_hint("床 —— 梦境挑战或睡觉进入下一天")

func _on_panel_closed() -> void:
	_refresh_labels()

# --- 每日主要活动（复用 GameState.daily_activity）---

func _on_stream_start_requested() -> void:
	if not GameState.start_activity(ACTIVITY_STREAM):
		stream_panel.refresh()
		_set_hint("今天已经进行过主要活动了，先去睡觉吧")
		return
	stream_panel.close()
	get_tree().change_scene_to_file(BATTLE_SCENE)

func _on_bed_start_requested() -> void:
	if not GameState.start_activity(ACTIVITY_DREAM):
		bed_panel.refresh()
		_set_hint("今天已经进行过主要活动了，先去睡觉吧")
		return
	bed_panel.close()
	get_tree().change_scene_to_file(BATTLE_SCENE)

func _on_sleep_requested() -> void:
	GameState.day += 1
	GameState.reset_daily()
	GameState.sleep_save()
	bed_panel.close()
	_refresh_labels()
	_set_hint("已睡觉，进入第 %d 天（已自动存档）" % GameState.day)
