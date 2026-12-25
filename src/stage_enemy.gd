class_name StageEnemy
extends RefCounted
## ウェーブに出てくる敵1体の状態。
## 種類（kind）で振る舞いが変わる:
## - chaser: プレイヤーを追いかけてくる
## - charger: 近づくと溜めてから一直線に突進する。打たれ強い
## - shooter: 間合いを保ち、プレイヤーに向けて弾を撃つ。打たれ弱い

## 種類ごとの1ウェーブ目の強さと、倒したときにアイテムを落とす確率（drop_rate、%。Stage.drop_chance）。
## 突進と射撃の敵は手ごわいぶん落としやすい（Brotato も敵ごとに落とす確率が違う）
const KINDS := {
	"chaser": {"hp": 20.0, "attack": 8.0, "move_speed": 80.0, "radius": 14.0, "knockback_resistance": 0.0, "drop_rate": 10.0},
	"charger": {"hp": 36.0, "attack": 12.0, "move_speed": 60.0, "radius": 17.0, "knockback_resistance": 0.8, "drop_rate": 15.0},
	"shooter": {"hp": 14.0, "attack": 7.0, "move_speed": 70.0, "radius": 13.0, "knockback_resistance": 0.3, "drop_rate": 15.0},
}

var kind := "chaser"
var position: Vector2
var hp := 20.0
var max_hp := 20.0
var attack := 8.0
var defense := 0.0
## 移動速度（ピクセル/秒）
var move_speed := 80.0
var radius := 14.0
## ノックバックをどれだけ打ち消すか（0〜1。1 なら押されない）
var knockback_resistance := 0.0
## ノックバックでこれから押される残りの移動量
var push := Vector2.ZERO
## 倒したときに得られるEXP
var exp := 1
## 倒したときにアイテムを落とす確率（%）
var drop_rate := 10.0
## 状態異常名 -> 残り秒数
var statuses := {}
## 毒の毎秒ダメージ（付与したときの攻撃力で決まる）
var poison_dps := 0.0
## 最後に攻撃が当たった時刻（ウェーブの経過秒）。当たっていなければ負。命中したときに白く光らせるのに使う
var hit_at := -1.0
## 次に接触ダメージを与えられるようになるまでの秒数
var contact_cooldown := 0.0
## 盲目でうろつく向きと、次に向きを変えるまでの秒数
var wander_direction := Vector2.ZERO
var wander_timer := 0.0
## 突進・射撃の行動の段階（"" / "windup" / "dash"）と、その段階の残り秒数
var action := ""
var action_timer := 0.0
## 突進の向き（溜めはじめたときのプレイヤーの方向）
var dash_direction := Vector2.ZERO
## 次に突進・射撃できるまでの秒数
var cooldown := 0.0


func _init(p_position: Vector2, p_kind := "chaser") -> void:
	position = p_position
	kind = p_kind
	var base: Dictionary = KINDS[kind]
	max_hp = base["hp"]
	hp = max_hp
	attack = base["attack"]
	move_speed = base["move_speed"]
	radius = base["radius"]
	knockback_resistance = base["knockback_resistance"]
	drop_rate = base["drop_rate"]
