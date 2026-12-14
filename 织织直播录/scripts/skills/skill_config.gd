extends Node
class_name SkillConfig

# ============================================================
# 技能静态配置（唯一数值入口）
# 所有伤害 / 冷却 / 范围 / 持续时间 / 抽取概率 / 权重均集中于此。
# 标注【暂定】的数值为可调整测试值，不代表最终平衡结果。
# ============================================================

# --- 品质 ---
enum Quality { BASIC, FINE, HIGHLIGHT, LEGEND }

const QUALITY_NAME := {
	Quality.BASIC: "基础",
	Quality.FINE: "精选",
	Quality.HIGHLIGHT: "高光",
	Quality.LEGEND: "殿堂",
}

const QUALITY_COLOR := {
	Quality.BASIC: Color(0.95, 0.95, 0.95),      # 白
	Quality.FINE: Color(0.40, 0.66, 1.00),       # 蓝
	Quality.HIGHLIGHT: Color(0.72, 0.45, 1.00),  # 紫
	Quality.LEGEND: Color(1.00, 0.84, 0.30),     # 金
}

# 品质 → 主动技能等级上限（被动技能无上限）
const QUALITY_MAX_LEVEL := {
	Quality.BASIC: 6,
	Quality.FINE: 5,
	Quality.HIGHLIGHT: 3,
	Quality.LEGEND: 2,
}

# 品质抽取概率（每个选项独立抽取）【设计确认】
const QUALITY_CHANCE := {
	Quality.BASIC: 0.60,
	Quality.FINE: 0.25,
	Quality.HIGHLIGHT: 0.11,
	Quality.LEGEND: 0.04,
}

# --- 类别 ---
const CATEGORY_COMMON := "common"
const CATEGORY_EXCLUSIVE := "exclusive"
const CATEGORY_COMMON_CHANCE := 0.40   # 通用技能 40%，角色专属 60%【设计确认】
const CATEGORY_LABEL := {
	CATEGORY_COMMON: "通用",
	CATEGORY_EXCLUSIVE: "角色专属",
}

# --- 被动权重衰减 ---
const PASSIVE_BASE_WEIGHT := 100.0     # 被动初始权重
const PASSIVE_DECAY := 0.7             # 每获取一次，权重 ×0.7【设计确认】
const ACTIVE_BASE_WEIGHT := 100.0      # 主动技能基础权重（不受被动获取次数影响）

# --- 元素 ---
const ELEMENT_NAME := {
	"fire": "火",
	"water": "水",
	"light": "光",
}

# 火元素技能基础数值【暂定】，均按项目 ×4 缩放后的敌人生命（基础 48）匹配
const FIREBALL_BASE_DAMAGE := 20.0       # 火球基准 = 玩家基础攻击 20（吃书·攻击加成）
const FIRE_SWORD_BASE_DAMAGE := 12.0     # 单次接触伤害
const FIRE_SWORD_HIT_RADIUS := 20.0      # 剑体判定半径
const FIRE_SWORD_HIT_INTERVAL := 0.4     # 同一敌人再次被同一把剑命中的间隔
const FIRE_SWORD_ORBIT_RADIUS := 88.0
const FLAME_PILLAR_TICK_DAMAGE := 14.0   # 每 0.5s 一跳
const FLAME_PILLAR_TICK_INTERVAL := 0.5
const FIRE_BURST_BASE_DAMAGE := 55.0
const FIRE_BURST_WINDUP := 0.45
const METEOR_BASE_DAMAGE := 60.0
const METEOR_FALL_TIME := 0.55

# 技能冷却【暂定】（会被攻速强化缩短）
const FLAME_PILLAR_COOLDOWN := 6.0
const FIRE_BURST_COOLDOWN := 8.0
const METEOR_COOLDOWN := 14.0
const METEOR_RANDOM_RADIUS := 380.0

# --- 燃烧状态接口配置【暂定，默认关闭】---
const BURN := {
	"enabled": false,
	"dps": 6.0,
	"duration": 2.0,
	"tick_interval": 0.5,
}

# ============================================================
# 通用技能（所有角色共用，被动类型，可无限重复叠加）
# amounts：各品质单次获取的数值（百分比类存小数）
# ============================================================
const COMMON_SKILLS := {
	"common_attack": {
		"name": "攻击强化",
		"category": CATEGORY_COMMON,
		"kind": "passive",
		"stat": "attack",
		"unit": "flat",
		"label": "攻击力",
		"weight": 100.0,
		"amounts": {
			Quality.BASIC: 2,
			Quality.FINE: 4,
			Quality.HIGHLIGHT: 8,
			Quality.LEGEND: 14,
		},
	},
	"common_attack_speed": {
		"name": "攻速强化",
		"category": CATEGORY_COMMON,
		"kind": "passive",
		"stat": "attack_speed",
		"unit": "percent",
		"label": "攻击速度",
		"weight": 100.0,
		"amounts": {
			Quality.BASIC: 0.04,
			Quality.FINE: 0.08,
			Quality.HIGHLIGHT: 0.15,
			Quality.LEGEND: 0.25,
		},
	},
	"common_convert": {
		"name": "粉丝转化强化",
		"category": CATEGORY_COMMON,
		"kind": "passive",
		"stat": "convert_speed",
		"unit": "percent",
		"label": "粉丝转化速度",
		"weight": 100.0,
		"amounts": {
			Quality.BASIC: 0.10,
			Quality.FINE: 0.20,
			Quality.HIGHLIGHT: 0.35,
			Quality.LEGEND: 0.60,
		},
	},
	"common_ring": {
		"name": "粉丝圈强化",
		"category": CATEGORY_COMMON,
		"kind": "passive",
		"stat": "fan_ring",
		"unit": "flat",
		"label": "粉丝圈半径",
		"weight": 100.0,
		"amounts": {
			Quality.BASIC: 8,
			Quality.FINE: 16,
			Quality.HIGHLIGHT: 30,
			Quality.LEGEND: 50,
		},
	},
	"common_dodge": {
		"name": "闪避强化",
		"category": CATEGORY_COMMON,
		"kind": "passive",
		"stat": "dodge",
		"unit": "percent",
		"label": "闪避率",
		"weight": 100.0,
		"amounts": {
			Quality.BASIC: 0.02,
			Quality.FINE: 0.04,
			Quality.HIGHLIGHT: 0.07,
			Quality.LEGEND: 0.10,
		},
	},
}

# ============================================================
# 通用技能候选属性（已评估，暂不启用）
# 接入方式：
#   1. 在 COMMON_SKILLS 中补一条（含 amounts 各品质数值）
#   2. 在 SkillSystem._apply_passive 增加对应 stat 分支
# 属性数值沿用 player.gd 现有字段，避免重复创建同类属性。
# ============================================================
const COMMON_SKILL_CANDIDATES := {
	"common_hp": {"name": "生命强化", "stat": "max_hp", "unit": "flat", "label": "生命上限"},
	"common_defense": {"name": "防御强化", "stat": "defense", "unit": "percent", "label": "防御"},
	"common_regen": {"name": "生命恢复", "stat": "regen", "unit": "flat", "label": "每秒回复"},
	"common_crit_rate": {"name": "暴击强化", "stat": "crit_rate", "unit": "percent", "label": "暴击率"},
	"common_crit_damage": {"name": "暴击伤害", "stat": "crit_damage", "unit": "percent", "label": "暴击伤害"},
}

# ============================================================
# 角色专属：火元素主动技能（品质固定，等级制）
# ============================================================
const SKILLS := {
	"fireball": {
		"name": "火球",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "active",
		"quality": Quality.BASIC,
		"max_level": 6,
		"projectile_count": [1, 1, 2, 2, 3, 3],
		"damage_scale": [1.0, 1.35, 1.35, 1.8, 1.8, 2.3],
		"pierce": [0, 0, 0, 0, 0, 1],
		"descs": [
			"发射 1 枚火球，自动追踪最近的敌人",
			"火球伤害 +35%",
			"火球数量 +1（共 2 枚）",
			"火球伤害 +35%",
			"火球数量 +1（共 3 枚）",
			"火球伤害 +30%，并穿透 1 个敌人",
		],
	},
	"fire_sword": {
		"name": "火焰剑",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "active",
		"quality": Quality.FINE,
		"max_level": 5,
		"count": [1, 2, 3, 3, 3],
		"damage_scale": [1.0, 1.0, 1.0, 1.35, 1.7],
		"rotate_speed": [2.2, 2.2, 2.2, 2.2, 3.0],
		"descs": [
			"召唤 1 把火焰剑环绕自身，接触敌人造成伤害",
			"火焰剑数量 +1（共 2 把）",
			"火焰剑数量 +1（共 3 把）",
			"火焰剑伤害 +35%",
			"火焰剑伤害提高，旋转速度 +35%",
		],
	},
	"flame_pillar": {
		"name": "炎柱",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "active",
		"quality": Quality.FINE,
		"max_level": 5,
		"damage_scale": [1.0, 1.3, 1.3, 1.3, 1.8],
		"duration": [3.0, 3.0, 4.5, 4.5, 4.5],
		"count": [1, 1, 1, 2, 2],
		"radius": [70.0, 70.0, 70.0, 70.0, 92.0],
		"descs": [
			"每 6 秒在敌人脚下生成一道炎柱，持续灼烧",
			"炎柱伤害 +30%",
			"炎柱持续时间 +1.5 秒",
			"炎柱数量 +1（同时存在 2 道）",
			"炎柱范围与伤害提高",
		],
	},
	"fire_burst": {
		"name": "巨型爆裂火焰",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "active",
		"quality": Quality.HIGHLIGHT,
		"max_level": 3,
		"damage_scale": [1.0, 1.6, 2.2],
		"radius": [110.0, 130.0, 165.0],
		"count": [1, 1, 2],
		"descs": [
			"每 8 秒在敌人区域生成巨型火焰，短暂蓄力后爆炸",
			"爆炸伤害 +60%，范围扩大",
			"爆炸数量 +1，范围与伤害进一步提高",
		],
	},
	"meteor": {
		"name": "流星火雨",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "active",
		"quality": Quality.LEGEND,
		"max_level": 2,
		"count": [4, 8],
		"damage_scale": [1.0, 1.5],
		"radius": [80.0, 100.0],
		"descs": [
			"每 14 秒从空中落下 4 颗流星，落地造成范围伤害",
			"流星数量翻倍（8 颗），伤害与范围大幅提高",
		],
	},
}

# ============================================================
# 角色专属被动：炽热核心（四种品质共存，共享获取次数与权重衰减）
# 被动无等级上限，每次获取直接加一次数值。
# ============================================================
const PASSIVES := {
	"core_fire_basic": {
		"name": "炽热核心",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "passive",
		"passive_id": "core_fire",
		"stat": "fire_damage",
		"unit": "percent",
		"label": "火元素伤害",
		"quality": Quality.BASIC,
		"weight": 100.0,
		"bonus_per_pick": 0.05,
	},
	"core_fire_fine": {
		"name": "炽热核心",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "passive",
		"passive_id": "core_fire",
		"stat": "fire_damage",
		"unit": "percent",
		"label": "火元素伤害",
		"quality": Quality.FINE,
		"weight": 100.0,
		"bonus_per_pick": 0.10,
	},
	"core_fire_highlight": {
		"name": "炽热核心",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "passive",
		"passive_id": "core_fire",
		"stat": "fire_damage",
		"unit": "percent",
		"label": "火元素伤害",
		"quality": Quality.HIGHLIGHT,
		"weight": 100.0,
		"bonus_per_pick": 0.25,
	},
	"core_fire_legend": {
		"name": "炽热核心",
		"element": "fire",
		"category": CATEGORY_EXCLUSIVE,
		"kind": "passive",
		"passive_id": "core_fire",
		"stat": "fire_damage",
		"unit": "percent",
		"label": "火元素伤害",
		"quality": Quality.LEGEND,
		"weight": 100.0,
		"bonus_per_pick": 0.50,
	},
}

static func get_skill(id: String) -> Dictionary:
	if SKILLS.has(id):
		return SKILLS[id]
	if PASSIVES.has(id):
		return PASSIVES[id]
	if COMMON_SKILLS.has(id):
		return COMMON_SKILLS[id]
	return {}

static func quality_name(q: int) -> String:
	return QUALITY_NAME.get(q, "未知")

static func quality_color(q: int) -> Color:
	return QUALITY_COLOR.get(q, Color.WHITE)

static func all_skill_ids() -> Array:
	var ids: Array = []
	ids.append_array(SKILLS.keys())
	ids.append_array(PASSIVES.keys())
	ids.append_array(COMMON_SKILLS.keys())
	return ids
