extends CharacterBody2D

@export var speed: float = 220.0
@export var attack_range: float = 320.0
@export var fire_interval: float = 0.45
@export var damage: int = 20
@export var damage_type: int = DamageNumber.Type.FIRE
@export var fan_ring_radius: float = 160.0
@export var max_hp: float = 400.0
@export var dash_speed: float = 900.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.8
@export var bullet_scene: PackedScene

# 火球技能参数（由 SkillSystem 按技能等级同步）
@export var projectile_count: int = 1        # 每次发射的火球数量
@export var projectile_pierce: int = 0       # 可额外穿透的敌人数量
@export var fireball_damage_scale: float = 1.0
@export var fire_damage_bonus: float = 0.0   # 火元素伤害加成（小数）

# 局内通用技能加成（由 SkillSystem 写入，书加成在此之上叠加）
@export var attack_speed_bonus: float = 0.0     # 攻速加成（同时作用于技能冷却）
@export var convert_speed_bonus: float = 0.0    # 粉丝转化速度加成
@export var fan_ring_bonus: float = 0.0         # 粉丝圈半径加成
@export var dodge_bonus: float = 0.0            # 闪避率加成

# 新增属性（基础值，书升级后由 battle.gd 同步）
@export var defense: float = 0.0          # 减伤百分比 0~1
@export var crit_rate: float = 0.0        # 暴击率 0~1
@export var crit_damage: float = 1.5      # 暴击伤害倍率
@export var regen_per_sec: float = 0.0    # 每秒回复
@export var dodge_rate: float = 0.0       # 闪避率 0~1

var hp: float
var fire_timer: float = 0.0
var _damage_accum: float = 0.0
var _damage_cd: float = 0.0
var _danmaku_iframes: float = 0.0   # 弹幕叠伤保护 0.5s
var _dash_time: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _last_dir: Vector2 = Vector2.ZERO
var _regen_timer: float = 0.0

func _ready() -> void:
	hp = max_hp
	add_to_group("player")
	queue_redraw()

func _draw() -> void:
	draw_arc(Vector2.ZERO, fan_ring_radius, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.45), 2.0)

func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		_last_dir = dir.normalized()
	_update_dash(delta, dir)
	if _dash_time > 0.0:
		velocity = _dash_dir * dash_speed
	else:
		velocity = dir * speed
	move_and_slide()
	_auto_fire(delta)
	_update_damage_numbers(delta)
	_danmaku_iframes = maxf(0.0, _danmaku_iframes - delta)
	_update_regen(delta)

func _update_regen(delta: float) -> void:
	if regen_per_sec <= 0.0 or hp >= max_hp:
		return
	_regen_timer += delta
	if _regen_timer >= 1.0:
		var ticks := int(_regen_timer)
		var healed := regen_per_sec * float(ticks)
		hp = minf(hp + healed, max_hp)
		Fx.spawn_damage(global_position + Vector2(0.0, -30.0), healed, DamageNumber.Type.HEAL)
		_regen_timer -= float(ticks)

func _update_dash(delta: float, dir: Vector2) -> void:
	_dash_cd -= delta
	_dash_time -= delta
	if _dash_time > 0.0 or _dash_cd > 0.0:
		return
	if not Input.is_action_just_pressed("dash"):
		return
	_dash_dir = dir.normalized() if dir != Vector2.ZERO else _last_dir
	if _dash_dir == Vector2.ZERO:
		_dash_dir = Vector2.RIGHT
	_dash_time = dash_duration
	_dash_cd = dash_cooldown

# 弹幕伤害（带 0.5s 叠伤保护和闪避/防御判定）
func take_damage(amount: float, from_danmaku: bool = true) -> void:
	if from_danmaku and _danmaku_iframes > 0.0:
		return
	# 闪避判定
	if randf() < dodge_rate:
		return
	# 防御减伤
	var final := amount * (1.0 - defense)
	hp -= final
	_damage_accum += final
	if from_danmaku:
		_danmaku_iframes = 0.5
	if hp <= 0.0:
		get_tree().call_group("battle", "on_player_dead")

func _update_damage_numbers(delta: float) -> void:
	_damage_cd -= delta
	if _damage_accum <= 0.0 or _damage_cd > 0.0:
		return
	Fx.spawn_damage(global_position + Vector2(0.0, -30.0), _damage_accum, DamageNumber.Type.PLAYER_HURT)
	_damage_accum = 0.0
	_damage_cd = 0.35

func heal(amount: float) -> void:
	var before := hp
	hp = minf(hp + amount, max_hp)
	var actual := hp - before
	if actual > 0.0:
		Fx.spawn_damage(global_position + Vector2(0.0, -30.0), actual, DamageNumber.Type.HEAL)

func _auto_fire(delta: float) -> void:
	fire_timer -= delta
	if fire_timer > 0.0:
		return
	var targets := _find_targets(projectile_count)
	if targets.is_empty():
		return
	# 攻速加成统一缩短射击间隔（与技能冷却共用同一套修正）
	fire_timer = fire_interval / (1.0 + attack_speed_bonus)
	_fire_volley(targets)

# 取攻击范围内最近的若干敌人
func _find_targets(limit: int) -> Array:
	var candidates: Array = []
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var d := global_position.distance_to(enemy.global_position)
		if d <= attack_range:
			candidates.append({"dist": d, "node": enemy})
	candidates.sort_custom(func(a, b): return float(a["dist"]) < float(b["dist"]))
	var result: Array = []
	for i in range(mini(limit, candidates.size())):
		result.append(candidates[i]["node"])
	return result

# 多发火球：优先分配给不同敌人，弹道加少量抖动避免完全重叠
func _fire_volley(targets: Array) -> void:
	var n: int = maxi(projectile_count, 1)
	for i in range(n):
		var target: Node2D = targets[i % targets.size()]
		var dir := (target.global_position - global_position).normalized()
		dir = dir.rotated(deg_to_rad(randf_range(-4.0, 4.0)))
		var dmg := damage
		if randf() < crit_rate:
			dmg = int(round(float(damage) * crit_damage))
		dmg = int(round(float(dmg) * fireball_damage_scale * (1.0 + fire_damage_bonus)))
		_spawn_bullet(dir, dmg)

func _spawn_bullet(dir: Vector2, dmg: int) -> void:
	var bullet := bullet_scene.instantiate()
	bullet.global_position = global_position
	bullet.direction = dir
	bullet.damage = dmg
	bullet.damage_type = damage_type
	bullet.pierce = projectile_pierce
	get_parent().add_child(bullet)
