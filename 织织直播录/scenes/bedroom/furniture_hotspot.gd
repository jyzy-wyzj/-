extends Area2D
## 家具热区：Area2D + CollisionPolygon2D 只负责点击检测，不再把碰撞多边形画出来。
## 悬停视觉是「局部柔光」：沿家具边缘摆若干柔光斑点，悬停时亮起，点击时闪一下。

signal activated
signal hover_changed(active: bool)

@export var tip_text: String = ""
## 提示标签的锚点（图片像素坐标，与碰撞多边形同一坐标系），标签显示在它上方
@export var tip_anchor: Vector2 = Vector2.ZERO
## 柔光颜色，alpha 就是悬停时的亮度（书架用更低的 alpha 做低亮度紫光）
@export var glow_color: Color = Color(1.0, 0.72, 0.93, 0.28)
## 柔光斑点：每两个 Vector2 为一组（中心点、宽高），坐标与碰撞多边形一致
@export var glow_spots: PackedVector2Array = PackedVector2Array()

var _hovered: bool = false
var _flash: float = 0.0

static var _glow_texture_cache: GradientTexture2D

func _ready() -> void:
	input_pickable = true
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	input_event.connect(_on_input_event)

func _process(delta: float) -> void:
	if _flash <= 0.0:
		return
	_flash = maxf(_flash - delta * 3.0, 0.0)
	queue_redraw()

func _on_mouse_entered() -> void:
	_hovered = true
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	hover_changed.emit(true)
	queue_redraw()

func _on_mouse_exited() -> void:
	_hovered = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hover_changed.emit(false)
	queue_redraw()

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_flash = 1.0
		queue_redraw()
		activated.emit()

## 打开弹窗时清掉悬停状态，避免光效留在界面上
func clear_hover() -> void:
	if not _hovered:
		return
	_hovered = false
	queue_redraw()

func _draw() -> void:
	if _hovered:
		_draw_glow(glow_color, 1.0)
	if _flash > 0.0:
		_draw_glow(Color(1.0, 0.95, 1.0, 0.45 * _flash), 1.12)

## 用径向渐变贴图铺出柔和光斑，靠 CanvasItemMaterial 的叠加混合提亮家具本身
func _draw_glow(color: Color, size_scale: float) -> void:
	var texture := _glow_texture()
	var i := 0
	while i + 1 < glow_spots.size():
		var center := glow_spots[i]
		var size := glow_spots[i + 1] * size_scale
		draw_texture_rect(texture, Rect2(center - size * 0.5, size), false, color)
		i += 2

static func _glow_texture() -> GradientTexture2D:
	if _glow_texture_cache != null:
		return _glow_texture_cache
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.42),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	_glow_texture_cache = texture
	return texture
