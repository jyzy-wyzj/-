extends Node
class_name FireCaster

# 火元素主动技能的施法调度：炎柱 / 巨型爆裂火焰 / 流星火雨
# 火球由 player.gd 自身处理；火焰剑由 FireSwordRing 处理。

var _skill: SkillSystem = null
var _player: Node2D = null
var _battle = null

var lv_pillar: int = 0
var lv_burst: int = 0
var lv_meteor: int = 0

# 攻速加成：与玩家普攻共用同一套冷却修正
var _attack_speed_bonus: float = 0.0

var _cd_pillar: float = 0.0
var _cd_burst: float = 0.0
var _cd_meteor: float = 0.0

func setup(skill: SkillSystem, player: Node2D, battle: Node) -> void:
	_skill = skill
	_player = player
	_battle = battle
	# 首次施法留出一点准备时间，避免开局瞬间堆叠特效
	_cd_pillar = 1.2
	_cd_burst = 2.0
	_cd_meteor = 3.0

func update_from(skill: SkillSystem) -> void:
	lv_pillar = skill.get_level("flame_pillar")
	lv_burst = skill.get_level("fire_burst")
	lv_meteor = skill.get_level("meteor")
	_attack_speed_bonus = skill.attack_speed_bonus

# 冷却修正：攻速越高冷却越短（所有主动技能共用）
func _cd(base: float) -> float:
	return base / (1.0 + _attack_speed_bonus)

func _process(delta: float) -> void:
	if _battle != null and bool(_battle.battle_over):
		return
	if _player == null or not is_instance_valid(_player):
		return
	_cd_pillar -= delta
	_cd_burst -= delta
	_cd_meteor -= delta

	if lv_pillar > 0 and _cd_pillar <= 0.0:
		if _cast_pillar():
			_cd_pillar = _cd(SkillConfig.FLAME_PILLAR_COOLDOWN)
	if lv_burst > 0 and _cd_burst <= 0.0:
		if _cast_burst():
			_cd_burst = _cd(SkillConfig.FIRE_BURST_COOLDOWN)
	if lv_meteor > 0 and _cd_meteor <= 0.0:
		if _cast_meteor():
			_cd_meteor = _cd(SkillConfig.METEOR_COOLDOWN)

func _enemies_near_player(max_dist: float) -> Array:
	var result: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if e.global_position.distance_to(_player.global_position) <= max_dist:
			result.append(e)
	result.sort_custom(func(a, b):
		return a.global_position.distance_to(_player.global_position) < b.global_position.distance_to(_player.global_position)
	)
	return result

func _cast_pillar() -> bool:
	var targets := _enemies_near_player(650.0)
	if targets.is_empty():
		return false
	var cfg: Dictionary = SkillConfig.SKILLS["flame_pillar"]
	var idx: int = clampi(lv_pillar, 1, int(cfg["max_level"])) - 1
	var n: int = int(cfg["count"][idx])
	var dmg: float = SkillConfig.FLAME_PILLAR_TICK_DAMAGE * float(cfg["damage_scale"][idx])
	var dur: float = float(cfg["duration"][idx])
	var r: float = float(cfg["radius"][idx])
	for i in range(n):
		var target: Node2D = targets[i % targets.size()]
		var pillar := FlamePillar.new()
		_battle.add_child(pillar)
		pillar.global_position = target.global_position + Vector2(randf_range(-12.0, 12.0), randf_range(-12.0, 12.0))
		pillar.setup(_skill, dmg, dur, r)
	return true

func _cast_burst() -> bool:
	var targets := _enemies_near_player(700.0)
	if targets.is_empty():
		return false
	var cfg: Dictionary = SkillConfig.SKILLS["fire_burst"]
	var idx: int = clampi(lv_burst, 1, int(cfg["max_level"])) - 1
	var n: int = int(cfg["count"][idx])
	var dmg: float = SkillConfig.FIRE_BURST_BASE_DAMAGE * float(cfg["damage_scale"][idx])
	var r: float = float(cfg["radius"][idx])
	for i in range(n):
		var target: Node2D = targets[i % targets.size()]
		var burst := FireBurst.new()
		_battle.add_child(burst)
		burst.global_position = target.global_position
		burst.setup(_skill, dmg, r)
	return true

func _cast_meteor() -> bool:
	# 流星允许在无敌人时也落下（随机轰炸），但至少要有敌人时才值得施放
	var targets := _enemies_near_player(900.0)
	if targets.is_empty():
		return false
	var cfg: Dictionary = SkillConfig.SKILLS["meteor"]
	var idx: int = clampi(lv_meteor, 1, int(cfg["max_level"])) - 1
	var n: int = int(cfg["count"][idx])
	var dmg: float = SkillConfig.METEOR_BASE_DAMAGE * float(cfg["damage_scale"][idx])
	var r: float = float(cfg["radius"][idx])
	for i in range(n):
		var pos: Vector2
		if i < targets.size() and randf() < 0.5:
			pos = targets[i].global_position
		else:
			pos = _player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(80.0, SkillConfig.METEOR_RANDOM_RADIUS)
		var meteor := Meteor.new()
		_battle.add_child(meteor)
		meteor.global_position = pos
		meteor.setup(_skill, dmg, r, float(i) * 0.08)
	return true
