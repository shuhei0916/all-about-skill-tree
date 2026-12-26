class_name Stats
extends RefCounted
## キャラクターのステータスの定義と計算。

const NAMES: Array[String] = [
	"hp", "attack", "defense", "speed", "crit_chance", "crit_damage", "move_speed", "range",
	"dodge", "hp_regen", "life_steal", "knockback", "exp_gain", "drop_rate", "projectile_count", "pierce",
	"melee_damage", "ranged_damage", "elemental_damage", "engineering",
]

const LABELS := {
	"hp": "HP",
	"attack": "攻撃力",
	"defense": "防御力",
	"speed": "攻撃速度",
	"crit_chance": "クリティカル率",
	"crit_damage": "クリティカルダメージ",
	"move_speed": "移動速度",
	"range": "射程",
	"dodge": "回避率",
	"hp_regen": "毎分のHP回復",
	"life_steal": "ライフスティール",
	"knockback": "ノックバック",
	"exp_gain": "EXP獲得量",
	"drop_rate": "ドロップ率",
	"projectile_count": "投射物の数",
	"pierce": "貫通",
	"melee_damage": "近距離ダメージ",
	"ranged_damage": "遠距離ダメージ",
	"elemental_damage": "属性ダメージ",
	"engineering": "工学",
}

const BASE := {
	"hp": 100,
	## 武器のダメージに掛ける倍率（%）
	"attack": 100,
	"defense": 0,
	## 武器が攻撃する速さに掛ける倍率（%）
	"speed": 100,
	"crit_chance": 5,
	"crit_damage": 150,
	## ピクセル/秒
	"move_speed": 200,
	## ピクセル。弾はこの1.5倍まで飛ぶ
	"range": 300,
	## 接触ダメージを避ける確率（%）
	"dodge": 0,
	## 1分あたりに回復するHP
	"hp_regen": 0,
	## 弾で与えたダメージのうち、HPとして回復する割合（%）
	"life_steal": 0,
	## 弾が当たった敵を押す強さ。1 につき Stage.KNOCKBACK_DISTANCE ピクセル
	"knockback": 0,
	## 倒した敵のEXPに掛ける倍率（%）
	"exp_gain": 100,
	## 敵ごとのアイテムが落ちる確率（StageEnemy.KINDS の drop_rate）に足す値（%）。Stage.drop_chance を参照。
	## 落ちるもののレアリティは、そのあとプレイヤーのレベルで決まる
	"drop_rate": 0,
	## 1回の攻撃で撃つ弾の数
	"projectile_count": 1,
	## 弾が貫ける敵の数
	"pierce": 0,
	## 武器の基礎ダメージに、武器ごとの割合（Item.weapon の scaling）を掛けて足す値（Brotato に倣う）
	"melee_damage": 0,
	"ranged_damage": 0,
	"elemental_damage": 0,
	## 設置物を強くする（Brotato のエンジニアリングに倣う）。とげの壁を一度に置く枚数が Skills.ENGINEERING_PER_WALL ごとに1枚増える
	"engineering": 0,
}

## 武器の基礎ダメージに足すステータス。武器は scaling（ステータス -> %）で、どれでどれだけ伸びるかを持つ
const DAMAGE_STATS: Array[String] = ["melee_damage", "ranged_damage", "elemental_damage"]

## 受けるダメージが半分になる防御力
const DEFENSE_HALF := 15.0
## 武器を持っていないときのダメージ
const BASE_DAMAGE := 10.0

## 整数で使うステータス。計算結果の小数点以下は切り捨てる
const INTEGER_STATS: Array[String] = ["projectile_count", "pierce"]

## ステータスの上限。計算の時点でこの値に収める
const CAPS := {"dodge": 60.0, "drop_rate": 100.0}
## ステータスの下限。代償が重なっても、動けない・攻撃できない状態にはしない
const MINIMUMS := {
	"hp": 1.0, "attack": 10.0, "speed": 10.0, "move_speed": 50.0, "range": 50.0, "projectile_count": 1.0,
	"crit_chance": 0.0, "dodge": 0.0, "hp_regen": 0.0, "life_steal": 0.0, "pierce": 0.0,
	"knockback": 0.0, "drop_rate": 0.0, "engineering": 0.0,
}

## 武器が自分の値を持つステータス（Brotato に倣う）。ツリーや装備で伸ばした分は、どの武器の値にも足される。
## BASE の値は、何も武器を持っていないときの基本の攻撃のもの。ダメージ（damage）も武器が持つ
const WEAPON_STATS: Array[String] = [
	"range", "knockback", "life_steal", "projectile_count", "pierce",
]

## ステータスの一覧での分類。ノックバック・投射物の数・貫通は武器ごとのものなので、一覧には出さず武器の説明に出す
const GROUPS := [
	{"label": "生存", "stats": ["hp", "defense", "hp_regen", "life_steal"]},
	{"label": "火力", "stats": ["attack", "melee_damage", "ranged_damage", "elemental_damage", "speed", "crit_chance", "crit_damage", "range", "engineering"]},
	{"label": "機動", "stats": ["move_speed", "dodge"]},
	{"label": "成長", "stats": ["exp_gain", "drop_rate"]},
]

## 百分率で表示するステータス
const PERCENT_STATS: Array[String] = ["attack", "speed", "crit_chance", "crit_damage", "dodge", "life_steal", "exp_gain", "drop_rate"]

## 条件付き効果の条件。戦闘中の状況（context）に同じキーで true が入っていれば成立する。
const CONDITION_LABELS := {
	"enemy_blinded": "敵が盲目のとき",
	"enemy_poisoned": "敵が毒のとき",
	"low_hp": "HPが半分以下のとき",
	"standing_still": "立ち止まっている間",
	"moving": "動いている間",
}

## grow（ウェーブ中に育つ効果）が数えるもの。context の同じキーの値を every で割った回数だけ育つ
const GROW_LABELS := {
	"time": "%d秒ごとに",
	"kills": "%d体倒すごとに",
}

## trigger（きっかけで発動する効果）のきっかけと、起こすこと
const TRIGGER_LABELS := {
	"dodge": "回避したとき",
	"hurt": "ダメージを受けたとき",
	"kill": "敵を倒したとき",
	"crit": "クリティカルのとき",
}
const TRIGGER_ACTIONS := {
	"heal": "HPを %d 回復",
	"burst": "衝撃波（武器のダメージの%d%%）",
}

## on_hit で敵に付与する状態異常
const STATUS_LABELS := {
	"blind": "盲目",
	"poison": "毒",
}


## ステータスのアイコン（assets/icons/<ステータス名>.svg）
static func icon_path(stat: String) -> String:
	return "res://assets/icons/%s.svg" % stat


## 効果がかかるステータス。変換は変換先、状態異常の付与ときっかけで発動する効果は ""。
static func effect_stat(effect: Dictionary) -> String:
	match effect["type"]:
		"convert":
			return effect["to"]
		"on_hit", "trigger", "skill", "skill_mod":
			return ""
	return effect["stat"]


## 武器に加わるステータスか。一覧では、値そのものではなく上乗せの分（0 から始まる）を出す。
static func is_bonus(stat: String) -> bool:
	return stat == "attack" or stat == "speed" or WEAPON_STATS.has(stat)


## 防御力が defense のときに、受けるダメージに掛ける倍率。Brotato の Armor と同じ式で、
## 防御力1ごとに、耐えられるダメージの合計が 1/15（約6.7%）ずつ増える。マイナスならダメージが増えるが、2倍は超えない。
static func damage_rate(defense: float) -> float:
	var rate := DEFENSE_HALF / (DEFENSE_HALF + absf(defense))
	return rate if defense >= 0.0 else 2.0 - rate


## ステータスが stats のときの、weapon（Item.weapon。空なら基本の攻撃）の弾1発のダメージ（Brotato に倣う）。
static func weapon_damage(stats: Dictionary, weapon: Dictionary) -> float:
	return skill_damage(stats, {"base": weapon.get("damage", BASE_DAMAGE), "scaling": weapon.get("scaling", {}), "multiplier": 1.0})


## ステータスが stats のときの、spec（Skills.damage_spec）の1回のダメージ（クリティカルの前）。
## （基礎値 + Σ ステータス × 割合）× 倍率 × 攻撃力 を四捨五入し、1を下回らない（Brotato に倣う）。
static func skill_damage(stats: Dictionary, spec: Dictionary) -> float:
	var value: float = spec["base"]
	for stat in spec["scaling"]:
		value += stats[stat] * spec["scaling"][stat] / 100.0
	return maxf(roundf(value * spec.get("multiplier", 1.0) * stats["attack"] / 100.0), 1.0)



## 一覧に出す値。武器に加わるものは「+3」「0」「-2%」、ほかは「100」「5%」。
static func panel_value(stat: String, value: float) -> String:
	if not is_bonus(stat):
		return format_value(stat, value)
	var bonus := roundi(value) - roundi(BASE[stat])
	return "%s%d%s" % ["+" if bonus > 0 else "", bonus, _unit(stat)]


## stat の分類の名前（GROUPS）。一覧に出さないものは ""。
static func group_label(stat: String) -> String:
	for group in GROUPS:
		if group["stats"].has(stat):
			return group["label"]
	return ""


## 値を基礎値と比べて、高ければ 1、同じなら 0、低ければ -1 を返す。表示に合わせて整数に丸めて比べる。
static func compare_to_base(stat: String, value: float) -> int:
	return signi(roundi(value) - roundi(BASE[stat]))


## ステータスの値を「100」「5%」「60%（上限）」のような表示用の文字列にする。
static func format_value(stat: String, value: float) -> String:
	var text := "%d%%" % roundi(value) if PERCENT_STATS.has(stat) else str(roundi(value))
	if CAPS.has(stat) and value >= CAPS[stat]:
		text += "（上限）"
	return text


## 効果を「攻撃力 +3」「攻撃力 +10%」「攻撃力 ×1.3」のような表示用の文字列にする。
static func describe(effects: Array) -> String:
	var lines: Array[String] = []
	for effect in effects:
		lines.append(_describe_one(effect))
	return "\n".join(lines)


static func _describe_one(effect: Dictionary) -> String:
	if effect["type"] == "on_hit":
		return "攻撃時 %d%%で%sを付与" % [effect["chance"], STATUS_LABELS[effect["apply"]]]
	if effect["type"] == "trigger":
		var chance := "" if effect["chance"] >= 100 else "%d%%で" % effect["chance"]
		return "%s %s%s" % [TRIGGER_LABELS[effect["on"]], chance, TRIGGER_ACTIONS[effect["do"]] % effect["value"]]
	if effect["type"] == "convert":
		var unit := "%" if PERCENT_STATS.has(effect["from"]) else ""
		return "%sを%sに変換する（1%sにつき%s +%s）" % [LABELS[effect["from"]], LABELS[effect["to"]],
			unit, LABELS[effect["to"]], _format_number(effect["ratio"] / 100.0)]
	if effect["type"] == "override":
		return "%sは常に%s" % [LABELS[effect["stat"]], format_value(effect["stat"], effect["value"])]
	if effect["type"] == "skill":
		return "スキル：%s（%s）" % [Skills.label(effect["skill"]), Skills.DEFS[effect["skill"]]["text"]]
	if effect["type"] == "skill_mod":
		return Skills.describe_mod(effect)
	var label: String = LABELS[effect["stat"]]
	var text := ""
	match effect["type"]:
		"flat", "per", "grow":
			text = "%s %s%s" % [label, _signed(effect["value"]), _unit(effect["stat"])]
		"increased":
			text = "%s %s%%" % [label, _signed(effect["value"])]
		"more":
			text = "%s ×%s" % [label, snappedf(1.0 + effect["value"] / 100.0, 0.01)]
	match effect["type"]:
		"per":
			text = "%s %d%s ごとに%s" % [LABELS[effect["from"]], effect["unit"], _unit(effect["from"]), text]
		"grow":
			text = "%s%s（ウェーブ終了まで）" % [GROW_LABELS[effect["by"]] % effect["every"], text]
	if effect.has("condition"):
		text = "%s %s" % [CONDITION_LABELS[effect["condition"]], text]
	return text


static func _unit(stat: String) -> String:
	return "%" if PERCENT_STATS.has(stat) else ""


## stat の内訳を「基礎 10」（上乗せの分を出すステータスでは省く）「出どころの名前　+5、+10%」の行にする。sources は {"label", "effects"} の配列。
## 同じ名前の出どころはまとめ、flat と increased は足し、more は掛け合わせて1つにする。
## 変換・上書き・条件付きの効果は1つずつ出す。stat に効かない出どころは出さない。
static func breakdown(stat: String, sources: Array) -> Array[String]:
	var labels: Array[String] = []
	var totals := {}
	var others := {}
	for source in sources:
		var label: String = source["label"]
		for effect in source["effects"]:
			var piece := _breakdown_piece(stat, effect)
			if piece == "" and not _is_plain(stat, effect):
				continue
			if not labels.has(label):
				labels.append(label)
				totals[label] = {"flat": 0.0, "increased": 0.0, "more": 1.0}
				others[label] = []
			if piece != "":
				others[label].append(piece)
			elif effect["type"] == "more":
				totals[label]["more"] *= 1.0 + effect["value"] / 100.0
			else:
				totals[label][effect["type"]] += effect["value"]
	var lines: Array[String] = []
	if not is_bonus(stat):
		lines.append("基礎 %s" % format_value(stat, BASE[stat]))
	for label in labels:
		var pieces: Array[String] = []
		var total: Dictionary = totals[label]
		if total["flat"] != 0.0:
			pieces.append("%s%s" % [_signed(total["flat"]), "%" if PERCENT_STATS.has(stat) else ""])
		if total["increased"] != 0.0:
			pieces.append("%s%%" % _signed(total["increased"]))
		if not is_equal_approx(total["more"], 1.0):
			pieces.append("×%s" % _format_number(total["more"]))
		pieces.append_array(others[label])
		lines.append("%s　%s" % [label, "、".join(pieces)])
	return lines


## 条件のない flat / increased / more で stat に効くもの（内訳でまとめられる効果）
static func _is_plain(stat: String, effect: Dictionary) -> bool:
	return ["flat", "increased", "more"].has(effect["type"]) and effect.get("stat") == stat \
		and not effect.has("condition")


## まとめられない効果の内訳での表し方。stat に効かないかまとめられる効果なら ""。
static func _breakdown_piece(stat: String, effect: Dictionary) -> String:
	match effect["type"]:
		"on_hit", "trigger", "skill", "skill_mod":
			return ""
		"convert":
			if effect["from"] == stat:
				return "%sに変換されて0になる" % LABELS[effect["to"]]
			if effect["to"] == stat:
				var unit := "%" if PERCENT_STATS.has(effect["from"]) else ""
				return "%sから変換（1%sにつき +%s）" % [LABELS[effect["from"]], unit, _format_number(effect["ratio"] / 100.0)]
			return ""
	if effect["stat"] != stat:
		return ""
	if effect["type"] == "override":
		return "常に%s" % format_value(stat, effect["value"])
	if effect["type"] == "per" or effect["type"] == "grow":
		return _describe_one(effect).replace("%s " % LABELS[stat], " ")
	if effect.has("condition"):
		# 「敵が毒のとき 防御力 +20%」からステータス名を除く
		return _describe_one(effect).replace("%s " % LABELS[stat], "")
	return ""


## 正の数には + を付ける
static func _signed(value: float) -> String:
	return ("+" if value > 0 else "") + _format_number(value)


## 2.0 は「2」、1.5 は「1.5」のように、余計な小数点を付けずに表す。
static func _format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return str(snappedf(value, 0.01))


## 効果を集計して最終的なステータスを返す。
## 最終値 = (基礎 + Σflat) × (1 + Σincreased%) × Π(1 + more%)
## convert は from の値（上限を掛ける前）の ratio% を to の flat に足し、from を0にする。
## override はほかの効果に関係なく、そのステータスを指定の値にする。
## 条件付き効果は、context でその条件が true のときだけ含める。
## grow は、context の time（秒）や kills（倒した数）に応じて flat を足す。
## per は、ほかの効果をすべて計算したあとの from が基礎値から増えた分を見て flat を足す。per どうしは連鎖しない。
## weapon を渡すと、そこにあるステータスは基礎値の代わりに武器の値を元にする。
static func calculate(effects: Array, context := {}, weapon := {}) -> Dictionary:
	var pers := effects.filter(func(e: Dictionary): return e["type"] == "per" \
		and (not e.has("condition") or context.get(e["condition"], false)))
	var result := _combine(effects, context, {}, weapon)
	if pers.is_empty():
		return result
	var extra := {}
	for per in pers:
		var gained: float = result[per["from"]] - _base(per["from"], weapon)
		extra[per["stat"]] = extra.get(per["stat"], 0.0) + maxf(floorf(gained / per["unit"] + 0.0001), 0.0) * per["value"]
	return _combine(effects, context, extra, weapon)


static func _base(stat: String, weapon: Dictionary) -> float:
	return float(weapon.get(stat, BASE[stat])) if WEAPON_STATS.has(stat) else float(BASE[stat])


## per 以外の効果を集計する。extra はステータスごとに flat に足す値。
static func _combine(effects: Array, context: Dictionary, extra: Dictionary, weapon: Dictionary) -> Dictionary:
	var flat := {}
	var increased := {}
	var more := {}
	var overrides := {}
	var converts := []
	for stat in NAMES:
		flat[stat] = _base(stat, weapon) + extra.get(stat, 0.0)
		increased[stat] = 1.0
		more[stat] = 1.0
	for effect in effects:
		if effect["type"] in ["on_hit", "trigger", "per", "skill", "skill_mod"]:
			continue
		if effect.has("condition") and not context.get(effect["condition"], false):
			continue
		if effect["type"] == "convert":
			converts.append(effect)
			continue
		var stat: String = effect["stat"]
		match effect["type"]:
			"flat":
				flat[stat] += effect["value"]
			"grow":
				flat[stat] += effect["value"] * floorf(context.get(effect["by"], 0.0) / effect["every"] + 0.0001)
			"increased":
				increased[stat] += effect["value"] / 100.0
			"more":
				more[stat] *= 1.0 + effect["value"] / 100.0
			"override":
				overrides[stat] = float(effect["value"])
	var converted_away := {}
	for convert in converts:
		var from: String = convert["from"]
		flat[convert["to"]] += flat[from] * increased[from] * more[from] * convert["ratio"] / 100.0
		converted_away[from] = true
	var result := {}
	for stat in NAMES:
		result[stat] = flat[stat] * increased[stat] * more[stat]
		if converted_away.has(stat):
			result[stat] = 0.0
		if overrides.has(stat):
			result[stat] = overrides[stat]
		if INTEGER_STATS.has(stat):
			# 1.0 が 0.9999… になって切り捨てで減らないよう、わずかに足してから切り捨てる
			result[stat] = floorf(result[stat] + 0.0001)
		if CAPS.has(stat):
			result[stat] = minf(result[stat], CAPS[stat])
		if MINIMUMS.has(stat):
			result[stat] = maxf(result[stat], MINIMUMS[stat])
	return result
