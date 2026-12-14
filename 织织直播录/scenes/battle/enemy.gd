extends Area2D

signal died(pos: Vector2)

# 串子（近战）基础数值，4× 缩放
@export var max_hp: int = 48
@export var move_speed: float = 65.0
# 离散接触结算：首次接触立即结算一次，之后每 contact_interval 秒结算一次
@export var contact_interval: float = 0.5
@export var touch_damage: float = 12.0    # 每次对玩家造成的伤害（12 / 0.5s ≈ 原 24/s）
@export var drain_amount: float = 100.0   # 每次对转化中路人扣减的进度（100 / 0.5s ≈ 原 200/s）
@export var exp_value: int = 4

var hp: int
var _contact_target: Node2D = null   # 当前接触目标（用于区分玩家/路人并重置计时）
var _contact_timer: float = 0.0

# 通用燃烧状态接口：参数由调用方传入，默认不启用。
# 具体技能是否附加燃烧由后续设计决定，这里不预设触发概率。
var burn_dps: float = 0.0
var _burn_remaining: float = 0.0
var _burn_tick_timer: float = 0.0

func _ready() -> void:
	hp = max_hp
	add_to_group("enemy")

func _physics_process(delta: float) -> void:
	_tick_burn(delta)
	if hp <= 0:
		return
	var target := _pick_target()
	if target == null:
		_contact_target = null
		return
	if global_position.distance_to(target.global_position) > 26.0:
		_contact_target = null
		position += (target.global_position - global_position).normalized() * move_speed * delta
	else:
		_attack_target(target, delta)

# 附加 / 刷新燃烧。同一时间只保留一个燃烧实例（不叠层）。
func apply_burn(dps: float, duration: float) -> void:
	if dps <= 0.0 or duration <= 0.0:
		return
	burn_dps = maxf(burn_dps, dps)
	_burn_remaining = maxf(_burn_remaining, duration)
	if _burn_tick_timer <= 0.0:
		_burn_tick_timer = float(SkillConfig.BURN["tick_interval"])

func _tick_burn(delta: float) -> void:
	if _burn_remaining <= 0.0:
		return
	_burn_remaining -= delta
	_burn_tick_timer -= delta
	if _burn_tick_timer <= 0.0:
		var interval := float(SkillConfig.BURN["tick_interval"])
		_burn_tick_timer += interval
		var dmg := int(round(burn_dps * interval))
		if dmg > 0:
			hp -= dmg
			Fx.spawn_damage(global_position + Vector2(0.0, -24.0), float(dmg), DamageNumber.Type.FIRE)
			if hp <= 0:
				died.emit(global_position)
				queue_free()
				return
	if _burn_remaining <= 0.0:
		burn_dps = 0.0

func _pick_target() -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for p in get_tree().get_nodes_in_group("passerby"):
		if p.convert_progress > 0.0:
			var d := global_position.distance_to(p.global_position)
			if d < best_dist:
				best_dist = d
				best = p
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var pl: Node2D = players[0]
		var d := global_position.distance_to(pl.global_position)
		if d < best_dist:
			best = pl
	return best

func _attack_target(target: Node2D, delta: float) -> void:
	# 目标变化或重新进入接触范围：立即结算一次（不会因物理帧重复触发）
	if target != _contact_target:
		_contact_target = target
		_contact_timer = contact_interval
		_apply_contact(target)
		return
	_contact_timer -= delta
	if _contact_timer <= 0.0:
		_contact_timer += contact_interval
		_apply_contact(target)

func _apply_contact(target: Node2D) -> void:
	if target.is_in_group("player"):
		# 接触伤害不触发弹幕 iframe，也不触发闪避（闪避只对弹幕）
		target.take_damage(touch_damage, false)
	else:
		target.drain_progress(drain_amount)

func take_damage(amount: int, type: int = DamageNumber.Type.FIRE) -> void:
	hp -= amount
	Fx.spawn_damage(global_position + Vector2(0.0, -24.0), float(amount), type)
	if hp <= 0:
		died.emit(global_position)
		queue_free()
