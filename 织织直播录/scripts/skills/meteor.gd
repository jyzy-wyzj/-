extends Node2D
class_name Meteor

# 流星火雨：从空中落向目标点，落地后一次性范围伤害。

var base_damage: float = 0.0
var radius: float = 80.0
var fall_time: float = SkillConfig.METEOR_FALL_TIME
var start_delay: float = 0.0

var _skill: SkillSystem = null
var _elapsed: float = 0.0
var _landed: bool = false
var _flash_left: float = 0.0

func setup(skill: SkillSystem, dmg: float, r: float, delay: float = 0.0) -> void:
	_skill = skill
	base_damage = dmg
	radius = r
	start_delay = delay
	z_index = 1

func _process(delta: float) -> void:
	if start_delay > 0.0:
		start_delay -= delta
		queue_redraw()
		return
	_elapsed += delta
	if not _landed:
		if _elapsed >= fall_time:
			_land()
		queue_redraw()
	else:
		_flash_left -= delta
		queue_redraw()
		if _flash_left <= 0.0:
			queue_free()

func _land() -> void:
	_landed = true
	_flash_left = 0.16
	if _skill == null:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if e.global_position.distance_to(global_position) <= radius:
			e.take_damage(_skill.fire_damage(base_damage), DamageNumber.Type.FIRE)

func _draw() -> void:
	if not _landed:
		# 地面预警圈
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(1.0, 0.5, 0.15, 0.55), 2.0)
		if start_delay > 0.0:
			return
		var p: float = clampf(_elapsed / maxf(fall_time, 0.01), 0.0, 1.0)
		var rock := Vector2(0.0, -300.0 * (1.0 - p))
		draw_line(Vector2(0.0, -300.0 * (1.0 - p) - 26.0), rock, Color(1.0, 0.45, 0.1, 0.45), 6.0)
		draw_circle(rock, 9.0, Color(1.0, 0.55, 0.15, 1.0))
		draw_circle(rock, 5.0, Color(1.0, 0.95, 0.6, 1.0))
	else:
		var f: float = clampf(_flash_left / 0.16, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.55, 0.12, 0.5 * f))
		draw_circle(Vector2.ZERO, radius * 0.5, Color(1.0, 0.9, 0.6, 0.75 * f))
