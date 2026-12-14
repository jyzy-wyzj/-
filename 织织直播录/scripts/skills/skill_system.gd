extends Node
class_name SkillSystem

# ============================================================
# 局内技能运行时
# - 技能等级（主动）/ 被动获取次数（无限叠加）
# - 升级池：类别 40/60 → 品质 60/25/11/4 → 具体项目加权
# - 被动动态权重衰减：权重 = 初始权重 × 0.7 ^ 获取次数
# - 同步技能与通用属性到实际战斗对象
# 本系统随战斗场景创建、销毁，不做存档持久化。
# ============================================================

# 已解锁元素（火元素初始解锁；水 / 光留待局外镜子升级解锁）
var unlocked_elements: Array = ["fire"]

# 主动技能等级：id -> level
var levels: Dictionary = {}

# 被动获取次数：passive_id -> count（同名不同品质共享）
var passive_counts: Dictionary = {}

# 火元素伤害加成（小数，0.10 = +10%）
var fire_damage_bonus: float = 0.0

# 通用属性加成（来自通用技能，可无限叠加）
var attack_speed_bonus: float = 0.0
var convert_speed_bonus: float = 0.0
var ring_bonus: float = 0.0
var dodge_bonus: float = 0.0

var _battle = null
var _player = null
var _sword_ring: FireSwordRing = null
var _caster: FireCaster = null

# 书籍等外部系统提供的基础值，用于叠加通用技能加成
var _base_ring: float = 0.0
var _base_dodge: float = 0.0

# 升级面板当前展示的选项，用于按下标选择
var _last_options: Array = []

func setup(battle: Node, player: Node) -> void:
	_battle = battle
	_player = player
	levels["fireball"] = 1  # 魔女初始攻击技能

	# 记录书籍加成后的基础值（通用技能在此之上叠加）
	_base_ring = float(_player.fan_ring_radius)
	_base_dodge = float(_player.dodge_rate)

	_sword_ring = FireSwordRing.new()
	_sword_ring.name = "FireSwordRing"
	_player.add_child(_sword_ring)
	_sword_ring.setup(self, _player)

	_caster = FireCaster.new()
	_caster.name = "FireCaster"
	_battle.add_child(_caster)
	_caster.setup(self, _player, _battle)

	refresh()

# 将当前技能状态同步到实际武器与角色属性
func refresh() -> void:
	if _player == null:
		return
	# 火球
	var fb_lvl: int = get_level("fireball")
	var fb: Dictionary = SkillConfig.SKILLS["fireball"]
	_player.projectile_count = int(fb["projectile_count"][maxi(fb_lvl, 1) - 1])
	_player.projectile_pierce = int(fb["pierce"][maxi(fb_lvl, 1) - 1])
	_player.fireball_damage_scale = float(fb["damage_scale"][maxi(fb_lvl, 1) - 1])
	_player.fire_damage_bonus = fire_damage_bonus

	# 通用属性（直接作用于实际战斗计算）
	_player.attack_speed_bonus = attack_speed_bonus
	_player.convert_speed_bonus = convert_speed_bonus
	_player.fan_ring_bonus = ring_bonus
	_player.dodge_bonus = dodge_bonus
	_player.fan_ring_radius = _base_ring + ring_bonus
	_player.dodge_rate = minf(1.0, _base_dodge + dodge_bonus)
	_player.queue_redraw()

	# 火焰剑
	if _sword_ring != null:
		var sw_lvl: int = get_level("fire_sword")
		if sw_lvl <= 0:
			_sword_ring.update_stats(0, 0.0, 0.0)
		else:
			var sw: Dictionary = SkillConfig.SKILLS["fire_sword"]
			var idx: int = mini(sw_lvl, int(sw["max_level"])) - 1
			_sword_ring.update_stats(
				int(sw["count"][idx]),
				SkillConfig.FIRE_SWORD_BASE_DAMAGE * float(sw["damage_scale"][idx]),
				float(sw["rotate_speed"][idx])
			)

	if _caster != null:
		_caster.update_from(self)

func get_level(id: String) -> int:
	return int(levels.get(id, 0))

func get_max_level(id: String) -> int:
	var s: Dictionary = SkillConfig.get_skill(id)
	return int(s.get("max_level", 1))

func is_maxed(id: String) -> bool:
	return get_level(id) >= get_max_level(id)

func get_passive_count(passive_id: String) -> int:
	return int(passive_counts.get(passive_id, 0))

# 火元素最终伤害（唯一入口，避免百分比重复计算）
func fire_damage(raw: float) -> int:
	return int(round(raw * (1.0 + fire_damage_bonus)))

# ============================================================
# 升级选项生成
# ============================================================
func get_upgrade_options(count: int) -> Array:
	var result: Array = []
	var used: Dictionary = {}
	for i in range(count):
		var category: String = SkillConfig.CATEGORY_COMMON if randf() < SkillConfig.CATEGORY_COMMON_CHANCE else SkillConfig.CATEGORY_EXCLUSIVE
		var option: Dictionary = _draw_in_category(category, used)
		if option.is_empty():
			var other: String = SkillConfig.CATEGORY_EXCLUSIVE if category == SkillConfig.CATEGORY_COMMON else SkillConfig.CATEGORY_COMMON
			option = _draw_in_category(other, used)
		if option.is_empty():
			break  # 池内已无可用项目，显示实际数量
		used[String(option["key"])] = true
		result.append(option)
	_last_options = result
	return result

# 在指定类别内抽一个项目：先按品质概率，再按项目权重
func _draw_in_category(category: String, used: Dictionary) -> Dictionary:
	var by_quality: Dictionary = {}
	for entry in _entries_for(category):
		if used.has(String(entry["key"])):
			continue
		var q: int = int(entry["quality"])
		if not by_quality.has(q):
			by_quality[q] = []
		by_quality[q].append(entry)
	if by_quality.is_empty():
		return {}

	# 品质：仅在当前类别可用品质中按配置概率重新归一化
	var qualities: Array = by_quality.keys()
	var quality_weights: Array = []
	for q in qualities:
		quality_weights.append(float(SkillConfig.QUALITY_CHANCE.get(q, 0.0)) if float(SkillConfig.QUALITY_CHANCE.get(q, 0.0)) > 0.0 else 0.01)
	var picked_quality: int = int(_weighted_pick(qualities, quality_weights))

	var list: Array = by_quality[picked_quality]
	var weights: Array = []
	for entry in list:
		weights.append(float(entry["weight"]))
	return _weighted_pick(list, weights)

func _weighted_pick(items: Array, weights: Array) -> Variant:
	var total := 0.0
	for w in weights:
		total += float(w)
	if total <= 0.0:
		return items[0]
	var roll := randf() * total
	for i in range(items.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return items[i]
	return items[items.size() - 1]

# 构建某类别当前所有可用项目（已排除满级主动、未解锁元素）
func _entries_for(category: String) -> Array:
	var out: Array = []
	# 主动技能
	for id in SkillConfig.SKILLS:
		var s: Dictionary = SkillConfig.SKILLS[id]
		if String(s["category"]) != category:
			continue
		if not unlocked_elements.has(String(s["element"])):
			continue
		var lvl: int = get_level(id)
		var max_lvl: int = int(s["max_level"])
		if lvl >= max_lvl:
			continue
		var descs: Array = s["descs"]
		out.append({
			"key": id,
			"id": id,
			"name": String(s["name"]),
			"quality": int(s["quality"]),
			"kind": "active",
			"category": category,
			"element": String(s["element"]),
			"category_label": _category_label(category, String(s["element"])),
			"level": lvl + 1,
			"max_level": max_lvl,
			"is_new": lvl == 0,
			"desc": String(descs[mini(lvl, descs.size() - 1)]),
			"count": 0,
			"amount": 0.0,
			"weight": SkillConfig.ACTIVE_BASE_WEIGHT,
		})

	# 角色专属被动（可无限重复，权重随获取次数衰减）
	for id in SkillConfig.PASSIVES:
		var s: Dictionary = SkillConfig.PASSIVES[id]
		if String(s["category"]) != category:
			continue
		if not unlocked_elements.has(String(s["element"])):
			continue
		var pid: String = String(s["passive_id"])
		var cnt: int = get_passive_count(pid)
		var amount := float(s["bonus_per_pick"])
		out.append({
			"key": id,
			"id": id,
			"name": String(s["name"]),
			"quality": int(s["quality"]),
			"kind": "passive",
			"category": category,
			"element": String(s["element"]),
			"category_label": _category_label(category, String(s["element"])),
			"level": cnt + 1,
			"max_level": 0,
			"is_new": cnt == 0,
			"desc": "%s +%s（本次，可重复获取）" % [String(s["label"]), _format_amount(String(s["unit"]), amount)],
			"count": cnt,
			"amount": amount,
			"passive_id": pid,
			"stat": String(s["stat"]),
			"unit": String(s["unit"]),
			"weight": float(s.get("weight", SkillConfig.PASSIVE_BASE_WEIGHT)) * pow(SkillConfig.PASSIVE_DECAY, float(cnt)),
		})

	# 通用技能：每个技能 × 四种品质各为一个候选项目
	for id in SkillConfig.COMMON_SKILLS:
		var s: Dictionary = SkillConfig.COMMON_SKILLS[id]
		if String(s["category"]) != category:
			continue
		var cnt: int = get_passive_count(id)
		var decay: float = pow(SkillConfig.PASSIVE_DECAY, float(cnt))
		var amounts: Dictionary = s["amounts"]
		for q in SkillConfig.QUALITY_CHANCE.keys():
			var amount := float(amounts.get(q, 0.0))
			out.append({
				"key": "%s@%d" % [id, q],
				"id": id,
				"name": String(s["name"]),
				"quality": q,
				"kind": "passive",
				"category": category,
				"element": "",
				"category_label": _category_label(category, ""),
				"level": cnt + 1,
				"max_level": 0,
				"is_new": cnt == 0,
				"desc": "%s +%s（本次，可重复获取）" % [String(s["label"]), _format_amount(String(s["unit"]), amount)],
				"count": cnt,
				"amount": amount,
				"passive_id": id,
				"stat": String(s["stat"]),
				"unit": String(s["unit"]),
				"weight": float(s.get("weight", SkillConfig.PASSIVE_BASE_WEIGHT)) * decay,
			})
	return out

func _category_label(category: String, element: String) -> String:
	if category == SkillConfig.CATEGORY_COMMON:
		return "通用"
	var en: String = String(SkillConfig.ELEMENT_NAME.get(element, ""))
	return "%s元素专属" % en if not en.is_empty() else "角色专属"

func _format_amount(unit: String, amount: float) -> String:
	if unit == "percent":
		return "%d%%" % int(round(amount * 100.0))
	return "%d" % int(round(amount))

# 按升级面板下标选择
func choose_index(index: int) -> void:
	if index < 0 or index >= _last_options.size():
		return
	choose(_last_options[index])

func choose(option: Dictionary) -> void:
	var id: String = String(option.get("id", ""))
	if id.is_empty():
		return
	var kind: String = String(option.get("kind", "active"))
	if kind == "active":
		var max_lvl: int = get_max_level(id)
		var lvl: int = get_level(id)
		if lvl >= max_lvl:
			return
		levels[id] = lvl + 1
	else:
		var pid: String = String(option.get("passive_id", id))
		passive_counts[pid] = get_passive_count(pid) + 1
		_apply_passive(String(option.get("stat", "")), float(option.get("amount", 0.0)))
	refresh()

func _apply_passive(stat: String, amount: float) -> void:
	match stat:
		"fire_damage":
			fire_damage_bonus += amount
		"attack":
			_player.damage += int(round(amount))
		"attack_speed":
			attack_speed_bonus += amount
		"convert_speed":
			convert_speed_bonus += amount
		"fan_ring":
			ring_bonus += amount
		"dodge":
			dodge_bonus += amount

func fire_bonus_percent() -> int:
	return int(round(fire_damage_bonus * 100.0))
