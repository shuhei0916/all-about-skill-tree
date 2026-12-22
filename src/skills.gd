class_name Skills
extends RefCounted
## スキル。武器の初期スキル（WEAPON_SKILLS。武器ごとの間隔で撃つ）と、スキル列に並べるスキル（DEFS。並べた順に一定間隔で撃つ）がある。
## どちらもダメージは武器のダメージに倍率（%）を掛けたもので（PoE2 の攻撃スキルに倣う）、スキル列のスキルは1つ目の武器を使う。
## 命中したときの扱い（攻撃力・クリティカル・命中時の効果・ライフスティール・ノックバック）は武器の攻撃と同じ。
## スキル列には、敵に状態を「付ける」スキルと、その状態を「使う」スキルがあり、付けた直後に使うと強い。
## 状態はすぐに消える（Stage.STATUS_DURATION）ので、付けるスキルの直後に使うスキルを並べるのがよい。

## 武器の初期スキル -> 表示名と、短い説明。射撃は弾を撃ち、ストライクは射程内の敵をすぐに打つ（弾は出ない）
const WEAPON_SKILLS := {
	"shot": {"name": "射撃", "text": "いちばん近い敵に弾を撃つ"},
	"strike": {"name": "ストライク", "text": "いちばん近い敵を突く"},
}

## スキル列のスキル名 -> 表示名と、短い説明
const DEFS := {
	"slam": {"name": "叩きつけ", "text": "周りの敵すべてにダメージを与え、崩す"},
	"brand": {"name": "烙印", "text": "近い敵3体に烙印を付ける"},
	"shatter": {"name": "骨砕き", "text": "近い敵を打つ。崩れていれば衝撃波が出る"},
	"sweep": {"name": "薙ぎ払い", "text": "近い敵5体を打つ。烙印の敵には3倍"},
}
## 並べられるスキルの数と、ランを始めたときの並び
const SLOT_COUNT := 3
const STARTER: Array[String] = ["slam", "shatter", "brand"]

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


## skill が届く距離。この距離に敵がいなければ撃たずに待つ
static func reach(skill: String) -> float:
	match skill:
		"slam":
			return SLAM_RADIUS
		"brand":
			return BRAND_RANGE
		"shatter":
			return SHATTER_RANGE
		"sweep":
			return SWEEP_RANGE
	return 0.0


static func label(skill: String) -> String:
	return DEFS[skill]["name"] if DEFS.has(skill) else WEAPON_SKILLS[skill]["name"]


## 枠をクリックしたときに、skill の次に入るスキル（DEFS の順に一巡する）。
static func next(skill: String) -> String:
	var ids := DEFS.keys()
	return ids[(ids.find(skill) + 1) % ids.size()]
