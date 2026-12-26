class_name Archetype
extends RefCounted
## スキルツリーの枝の系統（大まかなビルドの方向性）。Enshrouded のツリーのように、系統ごとに枝の背景を色分けする。
## ルート直下の枝ごとに1つ割り当てる。枝の色と、見えない親の遺伝子の選ばれやすさ（Genetics）を決める。

const NAMES := ["warrior", "ranger", "assassin"]
const LABELS := {
	"warrior": "戦士",
	"ranger": "狩人",
	"assassin": "暗殺者",
}
## 系統のノードが伸ばすステータスと、選ばれやすさの重み。EXP獲得量とドロップ率はどの系統にも入れず、まれに混ざるだけにする。
const STAT_WEIGHTS := {
	"warrior": {"attack": 3, "melee_damage": 3, "hp": 3, "defense": 3, "hp_regen": 2, "knockback": 2, "engineering": 2},
	"ranger": {"ranged_damage": 3, "range": 3, "move_speed": 3, "dodge": 3, "pierce": 1},
	"assassin": {"elemental_damage": 3, "crit_chance": 3, "crit_damage": 3, "speed": 3, "life_steal": 2},
}
const COLORS := {
	"warrior": Color("d9643a"),
	"ranger": Color("8fbf4a"),
	"assassin": Color("6f8ae0"),
}


## 重みに従って archetype のステータスを1つ選ぶ。allowed に入っているものだけから選ぶ。
static func pick_stat(archetype: String, allowed: Array, rng: RandomNumberGenerator) -> String:
	var weights: Dictionary = STAT_WEIGHTS[archetype]
	var stats := weights.keys().filter(func(s): return allowed.has(s))
	var total := 0
	for stat in stats:
		total += weights[stat]
	var roll := rng.randi_range(1, total)
	for stat in stats:
		roll -= weights[stat]
		if roll <= 0:
			return stat
	return stats[-1]
