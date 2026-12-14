extends Node2D
class_name FlamePillar

# 炎柱：持续区域伤害。按固定间隔结算，敌人进出范围都能正确处理。

var base_damage: float = 0.0
var duration: float = 3.0
var radius: float = 70.0
var tick_interval: float = SkillConfig.FLAME_PILLAR_TICK_INTERVAL

var _skill: SkillSystem = null
var _elapsed: float = 0.0
var _tick_timer: float = 0.0

func setup(skill: SkillSystem, dmg: float, dur: float, r: float) -> void:
	_skill = skill
	base_damage = dmg
	duration = dur
	radius = r
	_tick_timer = 0.2  # 落地后短暂延迟再开始结算
	z_index = 1

func _process(delta: float) -> void:
	_elapsed += delta
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		_apply_tick_damage()
	queue_redraw()
	if _elapsed >= duration:
		queue_free()

func _apply_tick_damage() -> void:
	if _skill == null:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if e.global_position.distance_to(global_position) <= radius:
			e.take_damage(_skill.fire_damage(base_damage), DamageNumber.Type.FIRE)

func _draw() -> void:
	var life_ratio: float = clampf(_elapsed / maxf(duration, 0.01), 0.0, 1.0)
	var alpha: float = 0.55 + 0.25 * sin(_elapsed * 12.0)
	# 地面灼烧圈
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.35, 0.05, 0.12))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.45, 0.1, 0.5), 2.0)
	# 火柱本体（靠近结束逐渐收束）
	var h := 120.0 * (1.0 - 0.35 * life_ratio)
	var w := radius * 0.45
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-w, 0.0), Vector2(w, 0.0),
			Vector2(w * 0.35, -h), Vector2(-w * 0.35, -h),
		]),
		Color(1.0, 0.45, 0.1, 0.28 * alpha)
	)
	draw_line(Vector2(0.0, 0.0), Vector2(0.0, -h), Color(1.0, 0.7, 0.2, 0.7 * alpha), 6.0)
