extends Node2D
class_name FireSwordRing

# 环绕玩家的火焰剑。整个环绕系统只创建一次，
# 升级时只改数量 / 伤害 / 转速，不重复创建节点。

var count: int = 0
var base_damage: float = 0.0
var rotate_speed: float = 2.2

var _angle: float = 0.0
var _skill: SkillSystem = null
var _player: Node2D = null
var _hit_cd: Dictionary = {}  # enemy instance_id -> 剩余冷却

func setup(skill: SkillSystem, player: Node2D) -> void:
	_skill = skill
	_player = player
	z_index = 2

func update_stats(new_count: int, new_damage: float, new_speed: float) -> void:
	count = new_count
	base_damage = new_damage
	if new_speed > 0.0:
		rotate_speed = new_speed
	if count <= 0:
		_hit_cd.clear()
	queue_redraw()

func _physics_process(delta: float) -> void:
	if count <= 0 or _skill == null or _player == null:
		return
	_angle = fmod(_angle + rotate_speed * delta, TAU)
	_tick_cooldowns(delta)
	_check_damage()
	queue_redraw()

func _tick_cooldowns(delta: float) -> void:
	for id in _hit_cd.keys():
		var remain: float = float(_hit_cd[id]) - delta
		if remain <= 0.0:
			_hit_cd.erase(id)
		else:
			_hit_cd[id] = remain

func _check_damage() -> void:
	var enemies := get_tree().get_nodes_in_group("enemy")
	for i in range(count):
		var sword_pos := _sword_position(i)
		for e in enemies:
			if not is_instance_valid(e) or e.is_queued_for_deletion():
				continue
			if e.global_position.distance_to(_player.global_position + sword_pos) > SkillConfig.FIRE_SWORD_HIT_RADIUS:
				continue
			var key: int = e.get_instance_id()
			if _hit_cd.has(key):
				continue
			_hit_cd[key] = SkillConfig.FIRE_SWORD_HIT_INTERVAL
			e.take_damage(_skill.fire_damage(base_damage), DamageNumber.Type.FIRE)

func _sword_position(index: int) -> Vector2:
	var a := _angle + TAU * float(index) / float(maxi(count, 1))
	return Vector2.from_angle(a) * SkillConfig.FIRE_SWORD_ORBIT_RADIUS

func _draw() -> void:
	if count <= 0:
		return
	for i in range(count):
		var pos := _sword_position(i)
		var tangent := Vector2.from_angle(_angle + TAU * float(i) / float(maxi(count, 1)) + PI * 0.5)
		draw_circle(pos, 7.0, Color(1.0, 0.45, 0.1, 0.35))
		draw_line(pos - tangent * 16.0, pos + tangent * 16.0, Color(1.0, 0.55, 0.15, 1.0), 4.0)
		draw_line(pos - tangent * 10.0, pos + tangent * 10.0, Color(1.0, 0.9, 0.55, 1.0), 2.0)
