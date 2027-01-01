class_name Skills
extends RefCounted
## スキル。武器の初期スキル（WEAPON_SKILLS）と、ツリーで取るスキル（DEFS）がある。どちらもスキル列に並べ、並べた順に一定間隔で撃つ。
## ダメージは TFT の書き方に倣い、基礎値にステータス × 割合を足したもの（damage_spec）。射撃・ストライクは基礎値と割合を
## 装備中の武器から取り、スキル列のスキルは武器に関係なく自分の値を持つ。攻撃力とクリティカルはどのスキルにも掛かる。
## スキル列には、敵に状態を「付ける」スキルと、その状態を「使う」スキルがあり、付けた直後に使うと強い。
## 状態（スタン・烙印）はすぐに消える（Stage.STATUS_DURATION）ので、付けるスキルの直後に使うスキルを並べるのがよい。

## 武器の攻撃の型 -> 表示名と、短い説明、強化できる項目。射撃は弾を撃ち、ストライクは射程内の敵をすぐに打つ（弾は出ない）。
## スキル列の武器の枠は「武器の攻撃」として武器の名前で見せ、説明はこの型をその武器の値で書く（左クリックの通常攻撃のような扱い）。
## 射撃の説明の {noun} は武器の放つもの（武器の noun。なければ弾）。
## rhythm は1回撃つ間に攻撃を出す位置（拍。0.75 は付点8分音符のあと）。
## スキル列では WEAPON の枠に入り、装備中の武器の初期スキルになる
const WEAPON_SKILLS := {
	"shot": {"name": "射撃", "text": "いちばん近い敵に弾を撃つ", "mods": {"percent": "のダメージ"},
		"detail": "{damage} のダメージを与える{noun}を放つ"},
	"strike": {"name": "ストライク", "text": "いちばん近い敵を突く", "mods": {"percent": "のダメージ"},
		"detail": "いちばん近い敵を突いて {damage} のダメージ"},
	"spin_slash": {"name": "回転斬り", "text": "射程内の敵すべてを薙ぐ", "mods": {"percent": "のダメージ"},
		"detail": "自分の周りを薙ぎ、射程内の敵すべてに {damage} のダメージ"},
}

## 誰でも使える基本のスキル。ランの始めのスキル列に入っていて、ツリーのスキルと入れ替えて使う
const BASIC_SKILLS := {
	"potion": {"name": "HPポーション", "text": "HPを回復する。満タンなら何もしない", "mods": {},
		"cases": [{"when": "HPが満タンでないとき", "detail": "HPを {heal} 回復する"},
			{"when": "HPが満タンのとき", "detail": "何もしない"}]},
}
const POTION := "potion"
const POTION_HEAL := 3

## スキル列のスキル名 -> 表示名、短い説明、ツリーで置かれやすい系統、強化できる項目（MODS の名前 -> 説明での呼び方）、
## 計算した値を入れる説明の型（{damage} などは skill_values のキー。カーソルを合わせたときに出す）。
## 条件で効果が変わるスキルは、説明を cases に場合分けして書く（条件 when と、そのときの効果 detail）。
## detail があれば、場合分けの前に共通の説明として書く。
## スキルはツリーのスキルのノード（kind "skill"）を取ると使えるようになり、その先のノードで強化する（Diablo 4 に倣う）。
const DEFS := {
	"slam": {"name": "叩きつけ", "text": "周りの敵すべてにダメージを与え、スタンさせる", "archetype": "warrior",
		"mods": {"percent": "のダメージ", "radius": "の範囲", "duration": "のスタンの時間"},
		"damage": {"base": 12, "scaling": {"melee_damage": 150}},
		"detail": "周りの敵すべてに {damage} のダメージを与えてスタンさせる"},
	"brand": {"name": "烙印", "text": "近い敵3体に烙印を付ける", "archetype": "assassin",
		"mods": {"percent": "のダメージ", "count": "を付ける数", "duration": "の烙印の時間"},
		"damage": {"base": 4, "scaling": {"elemental_damage": 50}},
		"detail": "近い敵{count}体に {damage} のダメージを与えて烙印を付ける"},
	"shatter": {"name": "骨砕き", "text": "近い敵を打つ。スタンしていれば衝撃波が出る", "archetype": "warrior",
		"mods": {"percent": "のダメージ", "radius": "の衝撃波の範囲"},
		"damage": {"base": 20, "scaling": {"melee_damage": 200}}, "burst": {"base": 30, "scaling": {"melee_damage": 300}},
		"cases": [{"when": "敵がスタンしていないとき", "detail": "近い敵に {damage} のダメージ"},
			{"when": "敵がスタンしているとき", "detail": "近い敵に {damage} のダメージを与え、周りに {burst} の衝撃波"}]},
	"sweep": {"name": "薙ぎ払い", "text": "近い敵5体を打つ。烙印の敵には3倍", "archetype": "ranger",
		"mods": {"percent": "のダメージ", "count": "で打つ数"},
		"damage": {"base": 10, "scaling": {"ranged_damage": 100}},
		"detail": "近い敵{count}体を打つ",
		"cases": [{"when": "敵に烙印がないとき", "detail": "{damage} のダメージ"},
			{"when": "敵に烙印があるとき", "detail": "{branded} のダメージ"}]},
	"thorn_wall": {"name": "とげの壁", "text": "内側にとげの付いた壁を、輪に並べて1枚ずつ足す。押されて内側から当たった敵は激突する", "archetype": "warrior",
		"mods": {"percent": "の激突のダメージ", "radius": "の輪の大きさ"},
		"damage": {"base": 30, "scaling": {"melee_damage": 250}},
		"detail": "最初に置いた所を囲む輪に、とげの壁を{count}枚足す（最大8枚）。敵は壁を越えられず、押されて内側から当たると激突して {damage} のダメージ"},
	"blast": {"name": "吹き飛ばし", "text": "周りの敵すべてを大きく押しのける", "archetype": "warrior",
		"mods": {"percent": "のダメージ", "radius": "の範囲", "push": "の押す距離"},
		"damage": {"base": 4, "scaling": {"melee_damage": 50}},
		"detail": "周りの敵すべてに {damage} のダメージを与え、{push} 押しのける"},
}
## 状態の言葉 -> 意味。説明の中の言葉には下線を引き、意味は Alt を押している間だけ出す（NodeTooltip）。
## スタン・盲目・毒は状態異常（それだけで効く）、烙印は印（PoE2 の Mark に倣い、それだけでは効かず、別のスキルが使って消す）
const KEYWORDS := {
	"スタン": "動けず、触れてもダメージを与えない。骨砕きで衝撃波になる",
	"烙印": "薙ぎ払いで3倍のダメージを受ける",
	"盲目": "プレイヤーを見失ってうろつく。触れても50%で外れる",
	"毒": "毎秒、受けた攻撃の30%のダメージを受け、動きが鈍る",
	"激突": "押されている敵がとげの壁の内側に当たると止まり、とげの壁のダメージを受ける",
}
## スキルの強化（効果の type "skill_mod"）の項目 -> 単位、ツリーで出る値の範囲、値に掛ける倍率。
## percent はダメージの倍率（%）に、radius は範囲（とげの壁なら輪の半径）に、count は数に足す。duration は付けた状態の残り時間に 0.1 秒単位で足す。
## push は吹き飛ばしの押す距離に足す
const MODS := {
	"percent": {"unit": "%", "range": [20, 40], "scale": 1.0},
	"radius": {"unit": "", "range": [20, 40], "scale": 1.0},
	"count": {"unit": "", "range": [1, 1], "scale": 1.0},
	"duration": {"unit": " 秒", "range": [3, 6], "scale": 0.1},
	"push": {"unit": "", "range": [30, 60], "scale": 1.0},
}
## スキル列の枠の数。1小節の拍の数と同じで、小節の何拍目かでどの枠を撃つかが決まる（空いた枠 "" は休み）
const SLOT_COUNT := 4
## スキル列の、装備中の武器の初期スキルが入る枠。いくつ置いてもよい
const WEAPON := "weapon"
## ランの始めのスキル列（射撃とポーションの交互）
const START_SKILLS: Array[String] = [WEAPON, POTION, WEAPON, POTION]

## 叩きつけ: 自分を中心にこの半径の敵に当たる
const SLAM_RADIUS := 110.0
## 烙印: 届く距離と、烙印を付ける敵の数
const BRAND_RANGE := 300.0
const BRAND_COUNT := 3
## 骨砕き: いちばん近い敵を打つ。スタンしていれば、その敵を中心に衝撃波が出る（PoE2 の Boneshatter に倣う）
const SHATTER_RANGE := 300.0
const SHATTER_BURST_RADIUS := 90.0
## 薙ぎ払い: 近い敵から決まった数を打つ。烙印の敵には倍率が掛かる
const SWEEP_RANGE := 260.0
const SWEEP_COUNT := 5
const BRAND_MULTIPLIER := 3.0
## とげの壁: 内側にとげの付いた板（長さ・厚さ）。そのウェーブで最初に撃った位置を原点にし、原点からこの半径の輪の上の
## THORN_WALL_SLOTS か所に、撃つたびに THORN_WALL_ORDER の順で1枚ずつ足す（向かい合う側から埋める）。壁はウェーブの終わりまで残る。
## 敵は板を越えられないが、板と板の隙間は通れる（プレイヤーと敵の弾は板も通る）
const THORN_WALL_RADIUS := 140.0
const THORN_WALL_SLOTS := 8
const THORN_WALL_ORDER: Array[int] = [0, 4, 2, 6, 1, 5, 3, 7]
const THORN_WALL_LENGTH := 64.0
const THORN_WALL_THICKNESS := 12.0
## 工学がこの値ごとに、とげの壁を一度に置く枚数が1枚増える
const ENGINEERING_PER_WALL := 3
## 激突: 残りのノックバックがこの距離以上ある敵が、板の内側に当たると激突する（歩いて当たる・軽く押されただけでは激突しない）
const CRASH_MIN_PUSH := 30.0
## 吹き飛ばし: 自分を中心にこの半径の敵を、この距離だけ押す（武器のノックバックの上限 Stage.KNOCKBACK_LIMIT を超えて押せる）
const BLAST_RADIUS := 130.0
const BLAST_PUSH := 260.0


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
		"blast":
			return BLAST_RADIUS + radius_bonus
	return 0.0


## skill の part（damage、骨砕きの衝撃波 burst、薙ぎ払いの烙印の敵 branded）のダメージの元。
## {base（基礎値）, scaling（ステータス -> %）, multiplier（スキルの強化などの倍率）}。Stats.skill_damage で計算する。
## 射撃・ストライクは weapon（装備中の武器。空なら基本の攻撃）の基礎ダメージと割合を使う。
static func damage_spec(skill: String, part: String, effects: Array, weapon: Dictionary) -> Dictionary:
	var multiplier := 1.0 + mod_total(effects, skill, "percent") / 100.0
	if WEAPON_SKILLS.has(skill):
		return {"base": weapon.get("damage", Stats.BASE_DAMAGE), "scaling": weapon.get("scaling", {}), "multiplier": multiplier}
	var def: Dictionary = DEFS[skill]
	if part == "branded":
		multiplier *= BRAND_MULTIPLIER
	var source: Dictionary = def["burst"] if part == "burst" else def["damage"]
	return {"base": source["base"], "scaling": source["scaling"], "multiplier": multiplier}


## effects の強化を含めた、skill の説明の型に入れる値。damage・burst・branded はダメージの元（damage_spec）、count は数。
static func skill_values(skill: String, effects: Array, weapon: Dictionary) -> Dictionary:
	if skill == POTION:
		return {"heal": POTION_HEAL}
	var count := int(mod_total(effects, skill, "count"))
	var values := {"damage": damage_spec(skill, "damage", effects, weapon)}
	if WEAPON_SKILLS.has(skill):
		values["noun"] = weapon.get("noun", "弾")
	match skill:
		"brand":
			values["count"] = BRAND_COUNT + count
		"shatter":
			values["burst"] = damage_spec(skill, "burst", effects, weapon)
		"sweep":
			values["branded"] = damage_spec(skill, "branded", effects, weapon)
			values["count"] = SWEEP_COUNT + count
		"thorn_wall":
			values["count"] = walls_per_cast(Stats.calculate(effects)["engineering"])
		"blast":
			values["push"] = int(BLAST_PUSH + mod_total(effects, skill, "push"))
	return values


## 工学が engineering のときに、とげの壁を一度に置く枚数
static func walls_per_cast(engineering: float) -> int:
	return 1 + maxi(floori(engineering / ENGINEERING_PER_WALL), 0)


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


## weapon の初期スキルを1回撃つ間に、攻撃を出す位置（拍）。スキルに決まったリズムがなければ、1拍を連射の数で等分する
## （2連射は8分音符、3連射は3連符、4連射は16分音符）。
static func rhythm(weapon: Dictionary) -> Array[float]:
	var result: Array[float] = []
	var def: Dictionary = WEAPON_SKILLS[weapon.get("skill", "shot")]
	if def.has("rhythm"):
		result.assign(def["rhythm"])
		return result
	var burst := int(weapon.get("burst", 1))
	for i in burst:
		result.append(float(i) / burst)
	return result


## スキルの強化の効果の説明。例:「叩きつけのダメージ +30%」
static func describe_mod(effect: Dictionary) -> String:
	var mod: Dictionary = MODS[effect["mod"]]
	var value: float = effect["value"] * mod["scale"]
	var number := str(int(value)) if is_equal_approx(value, roundf(value)) else str(snappedf(value, 0.1))
	var def := definition(effect["skill"])
	return "%s%s +%s%s" % [def["name"], def["mods"][effect["mod"]], number, mod["unit"]]


## skill の定義（スキル列のスキルか、武器の初期スキル）
static func definition(skill: String) -> Dictionary:
	if DEFS.has(skill):
		return DEFS[skill]
	return BASIC_SKILLS[skill] if BASIC_SKILLS.has(skill) else WEAPON_SKILLS[skill]


## skill の説明の場合分け（[{"when": 条件, "detail": 効果}…]）。場合分けのないスキルは []
static func cases(skill: String) -> Array:
	return definition(skill).get("cases", [])


## 武器の初期スキル skill が、弾を撃たずに武器で直接打つものか
static func is_melee(skill: String) -> bool:
	return skill != "shot"


## ダメージを与えるスキルか（ポーションは与えない）
static func deals_damage(skill: String) -> bool:
	return DEFS.has(skill) or WEAPON_SKILLS.has(skill)


## 状態を付けるスキル -> 付ける状態と、状態を使うスキル -> 使う状態。付けるスキルの直後の枠に使うスキルを並べると組み合わせになる
## （状態は次の拍までしかもたない。Stage.STATUS_DURATION）
const APPLIES := {"slam": "スタン", "brand": "烙印"}
const USES := {"shatter": "スタン", "sweep": "烙印"}


## skills の index 番目の枠に option を入れた列（元の列は変えない）。option がほかの枠にあれば、その枠と入れ替える。
## 武器とポーションはいくつ並べてもよいので入れ替えない
static func choose(skills: Array[String], index: int, option: String) -> Array[String]:
	var result := skills.duplicate()
	var other := result.find(option)
	if option not in [WEAPON, POTION] and other >= 0 and other != index:
		result[other] = result[index]
	result[index] = option
	return result


## before の直後に after を撃つと組み合わせになるときの状態の名前。ならなければ ""
static func link_status(before: String, after: String) -> String:
	var status: String = APPLIES.get(before, "")
	return status if status != "" and USES.get(after, "") == status else ""


## 枠ごとに、その枠と次の枠（最後の枠は最初の枠に回る）が組み合わせになるか
static func links(skills: Array) -> Array[bool]:
	var result: Array[bool] = []
	for i in skills.size():
		result.append(link_status(skills[i], skills[(i + 1) % skills.size()]) != "")
	return result


