extends Area2D

signal died(pos: Vector2)

# 喷子（远程压制）：只锁定玩家，保持距离并发射直线子弹
enum MoveState { HOLD, APPROACH, RETREAT }
enum AttackState { READY, CHARGING, COOLDOWN }

@export var max_hp: int = 48
@export var move_speed: float = 60.0
@export var ideal_distance: float = 320.0
@export var retreat_start: float = 180.0
@export var retreat_stop: float = 280.0
@export var approach_start: float = 400.0
@export var attack_range: float = 440.0
@export var charge_time: float = 0.7
@export var attack_cooldown: float = 2.8
@export var bullet_scene: PackedScene
# 地图边界（与战斗背景 4000×4000 一致），防止一直后退跑到地图外
@export var arena_bounds: Rect2 = Rect2(-1950.0, -1950.0, 3900.0, 3900.0)

var hp: int
var move_state: int = MoveState.HOLD
var attack_state: int = AttackState.READY

var _charge_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _aim_dir: Vector2 = Vector2.RIGHT

# 通用燃烧状态接口（与串子一致，默认不启用）
var burn_dps: float = 0.0
var _burn_remaining: float = 0.0
var _burn_tick_timer: float = 0.0

func _ready() -> void:
	hp = max_hp
	add_to_group("enemy")
	add_to_group("shooter")
	global_position = _clamp_to_arena(global_position)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_tick_burn(delta)
	if hp <= 0:
		return
	var player := _get_player()
	if player == null:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	_update_attack(delta, player, dist)
	# 蓄力期间完全停止移动
	if attack_state != AttackState.CHARGING:
		_update_movement(delta, dist, to_player)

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
			Fx.spawn_damage(global_position + Vector2(0.0, -26.0), float(dmg), DamageNumber.Type.FIRE)
			if hp <= 0:
				died.emit(global_position)
				queue_free()
				return
	if _burn_remaining <= 0.0:
		burn_dps = 0.0

func _get_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0]

# --- 攻击状态机：准备 → 蓄力(静止) → 冷却(可移动不可攻击) ---
func _update_attack(delta: float, player: Node2D, dist: float) -> void:
	match attack_state:
		AttackState.READY:
			if dist <= attack_range:
				attack_state = AttackState.CHARGING
				_charge_timer = charge_time
				_aim_dir = _aim_at(player)
				queue_redraw()
		AttackState.CHARGING:
			# 玩家移动不取消蓄力，只更新瞄准方向
			_aim_dir = _aim_at(player)
			_charge_timer -= delta
			queue_redraw()
			if _charge_timer <= 0.0:
				_fire(player)
		AttackState.COOLDOWN:
			_cooldown_timer -= delta
			if _cooldown_timer <= 0.0:
				attack_state = AttackState.READY

func _fire(player: Node2D) -> void:
	_aim_dir = _aim_at(player)
	var bullet := bullet_scene.instantiate()
	bullet.global_position = global_position + _aim_dir * 22.0
	bullet.direction = _aim_dir
	# 子弹挂到喷子之外，喷子死亡后仍继续飞行
	get_parent().add_child.call_deferred(bullet)
	attack_state = AttackState.COOLDOWN
	_cooldown_timer = attack_cooldown
	queue_redraw()

func _aim_at(player: Node2D) -> Vector2:
	var dir := player.global_position - global_position
	if dir.length_squared() < 1.0:
		return _aim_dir
	return dir.normalized()

# --- 移动状态机：远则接近，近则后退，中间保持（带迟滞防抖） ---
func _update_movement(delta: float, dist: float, to_player: Vector2) -> void:
	_update_move_state(dist)
	var dir := Vector2.ZERO
	match move_state:
		MoveState.APPROACH:
			dir = to_player.normalized()
		MoveState.RETREAT:
			dir = -to_player.normalized()
		_:
			return
	if dir == Vector2.ZERO:
		return
	global_position = _clamp_to_arena(global_position + dir * move_speed * delta)

func _update_move_state(dist: float) -> void:
	match move_state:
		MoveState.HOLD:
			if dist > approach_start:
				move_state = MoveState.APPROACH
			elif dist < retreat_start:
				move_state = MoveState.RETREAT
		MoveState.APPROACH:
			if dist <= ideal_distance:
				move_state = MoveState.HOLD
			elif dist < retreat_start:
				move_state = MoveState.RETREAT
		MoveState.RETREAT:
			if dist >= retreat_stop:
				move_state = MoveState.HOLD

func _clamp_to_arena(pos: Vector2) -> Vector2:
	return Vector2(
		clampf(pos.x, arena_bounds.position.x, arena_bounds.end.x),
		clampf(pos.y, arena_bounds.position.y, arena_bounds.end.y)
	)

func take_damage(amount: int, type: int = DamageNumber.Type.FIRE) -> void:
	hp -= amount
	Fx.spawn_damage(global_position + Vector2(0.0, -26.0), float(amount), type)
	if hp <= 0:
		died.emit(global_position)
		queue_free()

func _draw() -> void:
	if attack_state != AttackState.CHARGING:
		return
	var progress := 1.0 - clampf(_charge_timer / maxf(charge_time, 0.001), 0.0, 1.0)
	draw_line(Vector2.ZERO, _aim_dir * 44.0, Color(1.0, 0.55, 0.2, 0.85), 2.0)
	draw_arc(Vector2.ZERO, 23.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 32,
		Color(1.0, 0.75, 0.3, 1.0), 3.0)
