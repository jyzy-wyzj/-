extends Node2D
class_name FireBurst

# 巨型爆裂火焰：蓄力 → 一次性高额范围伤害 → 消失。
# 伤害只在爆炸瞬间结算一次，避免重复计算。

var base_damage: float = 0.0
var radius: float = 110.0
var windup: float = SkillConfig.FIRE_BURST_WINDUP

var _skill: SkillSystem = null
var _elapsed: float = 0.0
var _exploded: bool = false
var _flash_left: float = 0.0

func setup(skill: SkillSystem, dmg: float, r: float) -> void:
	_skill = skill
	base_damage = dmg
	radius = r
	z_index = 1

func _process(delta: float) -> void:
	_elapsed += delta
	if not _exploded:
		if _elapsed >= windup:
			_explode()
		queue_redraw()
	else:
		_flash_left -= delta
		queue_redraw()
		if _flash_left <= 0.0:
			queue_free()

func _explode() -> void:
	_exploded = true
	_flash_left = 0.18
	if _skill == null:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if e.global_position.distance_to(global_position) <= radius:
			e.take_damage(_skill.fire_damage(base_damage), DamageNumber.Type.FIRE)

func _draw() -> void:
	if not _exploded:
		var p: float = clampf(_elapsed / maxf(windup, 0.01), 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.3, 0.05, 0.10 + 0.12 * p))
		draw_arc(Vector2.ZERO, radius * p, 0.0, TAU, 40, Color(1.0, 0.5, 0.1, 0.9), 3.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.85, 0.35, 0.45), 2.0)
	else:
		var f: float = clampf(_flash_left / 0.18, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius * (1.0 + 0.15 * (1.0 - f)), Color(1.0, 0.6, 0.15, 0.55 * f))
		draw_circle(Vector2.ZERO, radius * 0.6, Color(1.0, 0.95, 0.7, 0.8 * f))
