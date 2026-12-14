extends Area2D

@export var speed: float = 520.0
@export var max_distance: float = 900.0

var direction: Vector2 = Vector2.RIGHT
var damage: int = 1
var damage_type: int = DamageNumber.Type.FIRE
var pierce: int = 0          # 可额外穿透的敌人数量
var _traveled: float = 0.0
var _hit_ids: Array = []     # 已命中敌人，避免穿透时同一敌人重复受伤

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	var step := speed * delta
	position += direction * step
	_traveled += step
	if _traveled >= max_distance:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("enemy"):
		return
	var id := area.get_instance_id()
	if _hit_ids.has(id):
		return
	_hit_ids.append(id)
	area.take_damage(damage, damage_type)
	if _hit_ids.size() > pierce:
		queue_free()
