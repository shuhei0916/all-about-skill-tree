class_name Skills
extends RefCounted
## スキル。武器の初期スキル（WEAPON_SKILLS。武器ごとの間隔で撃つ）と、スキル列に並べるスキル（DEFS。並べた順に一定間隔で撃つ）がある。
## どちらもダメージは武器のダメージに倍率（%）を掛けたもので（PoE2 の攻撃スキルに倣う）、スキル列のスキルは1つ目の武器を使う。
## 命中したときの扱い（攻撃力・クリティカル・命中時の効果・ライフスティール・ノックバック）は武器の攻撃と同じ。
## スキル列には、敵に状態を「付ける」スキルと、その状態を「使う」スキルがあり、付けた直後に使うと強い。
## 状態はすぐに消える（Stage.STATUS_DURATION）ので、付けるスキルの直後に使うスキルを並べるのがよい。

## 武器の初期スキル -> 表示名と、短い説明、強化できる項目。射撃は弾を撃ち、ストライクは射程内の敵をすぐに打つ（弾は出ない）。
## スキル列の先頭に固定で並び、武器の攻撃の速さで撃つ（武器ごとの速さの違いを残すため、スキル列の順番には混ぜない）
const WEAPON_SKILLS := {
	"shot": {"name": "射撃", "text": "いちばん近い敵に弾を撃つ", "mods": {"percent": "のダメージ"},
		"flavor": "弦が鳴るたび、ひとつ数が減る。", "detail": "いちばん近い敵に弾を撃ち、{damage} のダメージを与える"},
	"strike": {"name": "ストライク", "text": "いちばん近い敵を突く", "mods": {"percent": "のダメージ"},
		"flavor": "間合いに入ったものは、まず突く。", "detail": "いちばん近い敵を突き、{damage} のダメージを与える"},
}

## スキル列のスキル名 -> 表示名、短い説明、ツリーで置かれやすい系統、強化できる項目（MODS の名前 -> 説明での呼び方）、
## フレーバーテキスト、計算した値を入れる説明の型（{damage} などは skill_values のキー。カーソルを合わせたときに出す）。
## スキルはツリーのスキルのノード（kind "skill"）を取ると使えるようになり、その先のノードで強化する（Diablo 4 に倣う）。
const DEFS := {
	"slam": {"name": "叩きつけ", "text": "周りの敵すべてにダメージを与え、崩す", "archetype": "warrior",
		"mods": {"percent": "のダメージ", "radius": "の範囲", "duration": "の崩しの時間"},
		"flavor": "大地を叩けば、立っている者はいなくなる。", "detail": "周りの敵すべてに {damage} のダメージを与え、崩す"},
	"brand": {"name": "烙印", "text": "近い敵3体に烙印を付ける", "archetype": "assassin",
		"mods": {"percent": "のダメージ", "count": "を付ける数", "duration": "の時間"},
		"flavor": "焼き付けた印は、次の一撃への招待状だ。", "detail": "近い敵{count}体に {damage} のダメージを与え、烙印を付ける"},
	"shatter": {"name": "骨砕き", "text": "近い敵を打つ。崩れていれば衝撃波が出る", "archetype": "warrior",
		"mods": {"percent": "のダメージ", "radius": "の衝撃波の範囲"},
		"flavor": "ひびの入った骨ほど、よく砕ける。", "detail": "近い敵に {damage} のダメージ。崩れていれば、周りに {burst} の衝撃波が出る"},
	"sweep": {"name": "薙ぎ払い", "text": "近い敵5体を打つ。烙印の敵には3倍", "archetype": "ranger",
		"mods": {"percent": "のダメージ", "count": "で打つ数"},
		"flavor": "印のある者から順に、刈り取る。", "detail": "近い敵{count}体に {damage} のダメージ。烙印の敵には {branded}"},
}
## スキルの強化（効果の type "skill_mod"）の項目 -> 単位、ツリーで出る値の範囲、値に掛ける倍率。
## percent はダメージの倍率（%）に、radius は範囲に、count は数に足す。duration は付けた状態の残り時間に 0.1 秒単位で足す
const MODS := {
	"percent": {"unit": "%", "range": [20, 40], "scale": 1.0},
	"radius": {"unit": "", "range": [20, 40], "scale": 1.0},
	"count": {"unit": "", "range": [1, 1], "scale": 1.0},
	"duration": {"unit": " 秒", "range": [3, 6], "scale": 0.1},
}
## 並べられるスキルの数。空いた枠は ""
const SLOT_COUNT := 3

## 叩きつけ: 自分を中心にこの半径の敵に当たる
const SLAM_RADIUS := 110.0
const SLAM_PERCENT := 120.0
## 烙印: 届く距離と、付ける敵の数
const BRAND_RANGE := 300.0
const BRAND_COUNT := 3
const BRAND_PERCENT := 40.0
## 骨砕き: いちばん近い敵を打つ。崩れていれば、その敵を中心に衝撃波が出る
const SHATTER_RANGE := 300.0
const SHATTER_PERCENT := 200.0
const SHATTER_BURST_RADIUS := 90.0
const SHATTER_BURST_PERCENT := 300.0
## 薙ぎ払い: 近い敵から決まった数を打つ。烙印の敵には倍率が掛かる
const SWEEP_RANGE := 260.0
const SWEEP_COUNT := 5
const SWEEP_PERCENT := 100.0
const BRAND_MULTIPLIER := 3.0


## skill が届く距離。この距離に敵がいなければ撃たずに待つ。radius_bonus は範囲の強化（叩きつけの届く距離が延びる）
static func reach(skill: String, radius_bonus := 0.0) -> float:
	match skill:
		"slam":
			return SLAM_RADIUS + radius_bonus
		"brand":
			return BRAND_RANGE
		"shatter":
			return SHATTER_RANGE
		"sweep":
			return SWEEP_RANGE
	return 0.0


## effects の強化を含めた、skill の説明の型に入れる値。damage・burst・branded は武器のダメージに掛ける倍率（%）、count は数。
static func skill_values(skill: String, effects: Array) -> Dictionary:
	var percent := mod_total(effects, skill, "percent")
	var count := int(mod_total(effects, skill, "count"))
	match skill:
		"slam":
			return {"damage": SLAM_PERCENT + percent}
		"brand":
			return {"damage": BRAND_PERCENT + percent, "count": BRAND_COUNT + count}
		"shatter":
			return {"damage": SHATTER_PERCENT + percent, "burst": SHATTER_BURST_PERCENT + percent}
		"sweep":
			return {"damage": SWEEP_PERCENT + percent, "branded": (SWEEP_PERCENT + percent) * BRAND_MULTIPLIER, "count": SWEEP_COUNT + count}
	return {"damage": 100.0 + percent}


## effects のうち、skill の強化 mod の合計（MODS の倍率を掛けたもの）
static func mod_total(effects: Array, skill: String, mod: String) -> float:
	var total := 0.0
	for effect in effects:
		if effect["type"] == "skill_mod" and effect["skill"] == skill and effect["mod"] == mod:
			total += effect["value"]
	return total * MODS[mod]["scale"]


static func label(skill: String) -> String:
	if skill == "":
		return "（空き）"
	return definition(skill)["name"]


## スキルの強化の効果の説明。例:「叩きつけのダメージ +30%」
static func describe_mod(effect: Dictionary) -> String:
	var mod: Dictionary = MODS[effect["mod"]]
	var value: float = effect["value"] * mod["scale"]
	var number := str(int(value)) if is_equal_approx(value, roundf(value)) else str(snappedf(value, 0.1))
	var def := definition(effect["skill"])
	return "%s%s +%s%s" % [def["name"], def["mods"][effect["mod"]], number, mod["unit"]]


## skill の定義（スキル列のスキルか、武器の初期スキル）
static func definition(skill: String) -> Dictionary:
	return DEFS[skill] if DEFS.has(skill) else WEAPON_SKILLS[skill]


## 枠をクリックしたときに、skill の次に入るもの。空き（""）と options（使えるスキル）を順に一巡する。
static func next(skill: String, options: Array) -> String:
	var cycle := [""] + options
	return cycle[(cycle.find(skill) + 1) % cycle.size()]
