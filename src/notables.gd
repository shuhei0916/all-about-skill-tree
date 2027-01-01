class_name Notables
extends RefCounted
## スキルツリーに置く、名前付きのノータブルの一覧。
## gene の遺伝子を持つノードにだけ出る（SkillTreeGenerator）。効果の書き方は Stats を参照。

const ALL := [
	{"gene": "hp", "name": "厚い皮", "effects": [
		{"type": "flat", "stat": "hp", "value": 65},
		{"type": "flat", "stat": "move_speed", "value": -10}]},
	{"gene": "hp", "name": "底力", "effects": [
		{"type": "flat", "stat": "hp", "value": 20},
		{"type": "per", "from": "attack", "unit": 1, "stat": "hp", "value": 1}]},

	{"gene": "attack", "name": "前のめり", "effects": [
		{"type": "flat", "stat": "attack", "value": 36},
		{"type": "flat", "stat": "defense", "value": -1}]},
	{"gene": "attack", "name": "腰を据えた一撃", "effects": [
		{"type": "flat", "stat": "attack", "value": 12},
		{"type": "flat", "stat": "attack", "value": 32, "condition": "standing_still"}]},
	{"gene": "attack", "name": "調子に乗る", "effects": [
		{"type": "flat", "stat": "attack", "value": 12},
		{"type": "grow", "by": "kills", "every": 10, "stat": "attack", "value": 4}]},

	{"gene": "melee_damage", "name": "間合い詰め", "effects": [
		{"type": "flat", "stat": "melee_damage", "value": 4},
		{"type": "flat", "stat": "range", "value": -30}]},
	{"gene": "melee_damage", "name": "拳の重み", "effects": [
		{"type": "flat", "stat": "melee_damage", "value": 2},
		{"type": "per", "from": "defense", "unit": 1, "stat": "melee_damage", "value": 1}]},

	{"gene": "ranged_damage", "name": "狙い澄まし", "effects": [
		{"type": "flat", "stat": "ranged_damage", "value": 2},
		{"type": "flat", "stat": "ranged_damage", "value": 4, "condition": "standing_still"}]},
	{"gene": "ranged_damage", "name": "弾込め", "effects": [
		{"type": "flat", "stat": "ranged_damage", "value": 4},
		{"type": "flat", "stat": "speed", "value": -10}]},

	{"gene": "elemental_damage", "name": "燻る火種", "effects": [
		{"type": "flat", "stat": "elemental_damage", "value": 2},
		{"type": "on_hit", "chance": 15, "apply": "poison"}]},
	{"gene": "elemental_damage", "name": "属性の奔流", "effects": [
		{"type": "flat", "stat": "elemental_damage", "value": 5},
		{"type": "flat", "stat": "hp", "value": -20}]},

	{"gene": "defense", "name": "根を張る", "effects": [
		{"type": "flat", "stat": "defense", "value": 1},
		{"type": "flat", "stat": "defense", "value": 4, "condition": "standing_still"}]},
	{"gene": "defense", "name": "鎧の重み", "effects": [
		{"type": "flat", "stat": "defense", "value": 3},
		{"type": "flat", "stat": "move_speed", "value": -15}]},
	{"gene": "defense", "name": "押し返し", "effects": [
		{"type": "flat", "stat": "defense", "value": 1},
		{"type": "trigger", "on": "hurt", "chance": 100, "do": "burst", "value": 150}]},

	{"gene": "hp_regen", "name": "巡る血潮", "effects": [
		{"type": "flat", "stat": "hp_regen", "value": 15},
		{"type": "per", "from": "hp_regen", "unit": 1, "stat": "hp", "value": 1}]},
	{"gene": "hp_regen", "name": "木陰の息", "effects": [
		{"type": "flat", "stat": "hp_regen", "value": 15},
		{"type": "flat", "stat": "hp_regen", "value": 90, "condition": "standing_still"}]},

	{"gene": "range", "name": "鷹の構え", "effects": [
		{"type": "flat", "stat": "range", "value": 60},
		{"type": "flat", "stat": "crit_chance", "value": 10, "condition": "standing_still"}]},
	{"gene": "range", "name": "遠矢", "effects": [
		{"type": "flat", "stat": "range", "value": 40},
		{"type": "per", "from": "crit_chance", "unit": 1, "stat": "range", "value": 4}]},

	{"gene": "move_speed", "name": "追い風の刃", "effects": [
		{"type": "flat", "stat": "move_speed", "value": 20},
		{"type": "per", "from": "speed", "unit": 1, "stat": "move_speed", "value": 1}]},
	{"gene": "move_speed", "name": "止まらぬ足", "effects": [
		{"type": "flat", "stat": "move_speed", "value": 15},
		{"type": "flat", "stat": "speed", "value": 40, "condition": "moving"}]},
	{"gene": "move_speed", "name": "身軽な旅人", "effects": [
		{"type": "flat", "stat": "move_speed", "value": 50},
		{"type": "flat", "stat": "hp", "value": -10}]},

	{"gene": "dodge", "name": "身かわしの息", "effects": [
		{"type": "flat", "stat": "dodge", "value": 6},
		{"type": "trigger", "on": "dodge", "chance": 100, "do": "heal", "value": 4}]},
	{"gene": "dodge", "name": "残像", "effects": [
		{"type": "flat", "stat": "dodge", "value": 3},
		{"type": "flat", "stat": "dodge", "value": 9, "condition": "moving"}]},
	{"gene": "dodge", "name": "すれ違いざま", "effects": [
		{"type": "flat", "stat": "dodge", "value": 5},
		{"type": "trigger", "on": "dodge", "chance": 100, "do": "burst", "value": 200}]},

	{"gene": "pierce", "name": "串刺し", "effects": [
		{"type": "flat", "stat": "pierce", "value": 2},
		{"type": "flat", "stat": "speed", "value": -10}]},
	{"gene": "pierce", "name": "矢羽の冴え", "effects": [
		{"type": "flat", "stat": "pierce", "value": 1},
		{"type": "flat", "stat": "range", "value": 40}]},

	{"gene": "crit_chance", "name": "見極め", "effects": [
		{"type": "flat", "stat": "crit_chance", "value": 13},
		{"type": "flat", "stat": "speed", "value": -10}]},
	{"gene": "crit_chance", "name": "弾ける急所", "effects": [
		{"type": "flat", "stat": "crit_chance", "value": 5},
		{"type": "trigger", "on": "crit", "chance": 30, "do": "burst", "value": 80}]},

	{"gene": "crit_damage", "name": "渾身", "effects": [
		{"type": "flat", "stat": "crit_damage", "value": 55},
		{"type": "flat", "stat": "crit_chance", "value": -2}]},
	{"gene": "crit_damage", "name": "冷たい計算", "effects": [
		{"type": "flat", "stat": "crit_damage", "value": 10},
		{"type": "per", "from": "crit_chance", "unit": 1, "stat": "crit_damage", "value": 3}]},

	{"gene": "speed", "name": "温まる体", "effects": [
		{"type": "flat", "stat": "speed", "value": 20},
		{"type": "grow", "by": "time", "every": 10, "stat": "speed", "value": 10}]},
	{"gene": "speed", "name": "早撃ち", "effects": [
		{"type": "flat", "stat": "speed", "value": 70},
		{"type": "flat", "stat": "range", "value": -40}]},

	{"gene": "life_steal", "name": "渇き", "effects": [
		{"type": "flat", "stat": "life_steal", "value": 9},
		{"type": "flat", "stat": "hp", "value": -10}]},
	{"gene": "life_steal", "name": "飢えた牙", "effects": [
		{"type": "flat", "stat": "life_steal", "value": 3},
		{"type": "flat", "stat": "life_steal", "value": 14, "condition": "low_hp"}]},
	{"gene": "life_steal", "name": "獲物の味", "effects": [
		{"type": "flat", "stat": "life_steal", "value": 3},
		{"type": "trigger", "on": "kill", "chance": 30, "do": "heal", "value": 3}]},

	{"gene": "exp_gain", "name": "早合点", "effects": [
		{"type": "flat", "stat": "exp_gain", "value": 35},
		{"type": "flat", "stat": "hp", "value": -10}]},
	{"gene": "exp_gain", "name": "学びの蓄え", "effects": [
		{"type": "flat", "stat": "exp_gain", "value": 10},
		{"type": "per", "from": "crit_chance", "unit": 1, "stat": "exp_gain", "value": 2}]},

	{"gene": "knockback", "name": "地ならし", "effects": [
		{"type": "flat", "stat": "knockback", "value": 10},
		{"type": "flat", "stat": "defense", "value": 1}]},
	{"gene": "knockback", "name": "突き放し", "effects": [
		{"type": "flat", "stat": "knockback", "value": 4},
		{"type": "per", "from": "knockback", "unit": 1, "stat": "crit_damage", "value": 2}]},

	{"gene": "engineering", "name": "段取り", "effects": [
		{"type": "flat", "stat": "engineering", "value": 4},
		{"type": "flat", "stat": "hp", "value": 10}]},
	{"gene": "engineering", "name": "築城", "effects": [
		{"type": "flat", "stat": "engineering", "value": 3},
		{"type": "flat", "stat": "defense", "value": 1}]},

	{"gene": "drop_rate", "name": "目ざとい", "effects": [
		{"type": "flat", "stat": "drop_rate", "value": 5},
		{"type": "flat", "stat": "move_speed", "value": 10}]},
	{"gene": "drop_rate", "name": "欲張り", "effects": [
		{"type": "flat", "stat": "drop_rate", "value": 9},
		{"type": "flat", "stat": "defense", "value": -1}]},
]
