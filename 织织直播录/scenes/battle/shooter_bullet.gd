extends Area2D

# 喷子的独立攻击子弹：直线飞行、不追踪、只伤害玩家，与直播弹幕无关
@export var speed: float = 180.0
@export var damage: int = 18
@export var max_distance: float = 800.0

var direction: Vector2 = Vector2.RIGHT

var _traveled: float = 0.0
var _hit: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _hit:
		return
	var step := speed * delta
	position += direction * step
	_traveled += step
	if _traveled >= max_distance:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if _hit:
		return
	# 只对玩家生效；路人是 Area2D，不会进入 body_entered，这里只做双重保护
	if not body.is_in_group("player"):
		return
	_hit = true
	# 复用玩家现有受伤入口（非弹幕伤害：走闪避/防御/受伤飘字，不吃弹幕 0.5s 叠伤保护）
	body.take_damage(float(damage), false)
	queue_free()
