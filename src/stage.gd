class_name Stage
extends RefCounted
## 移動操作型の対CPU戦1ウェーブ分のロジック。描画からは切り離し、step で時間を進める。
## ダメージ = 武器のダメージ × 攻撃力% × (クリティカルならクリティカルダメージ%) × 相手の防御力による倍率（Stats.damage_rate）

enum State { PLAYING, CLEARED, FAILED }

const ARENA_SIZE := Vector2(1200, 800)
const PLAYER_RADIUS := 16.0
## 弾の速さ（ピクセル/秒）と当たり判定の半径。弾は射程のこの倍率まで飛ぶと消える
const PROJECTILE_SPEED := 600.0
const PROJECTILE_RADIUS := 4.0
const PROJECTILE_RANGE_RATIO := 1.5
## 投射物が複数あるとき、隣り合う弾の間の角度（ラジアン）
const PROJECTILE_SPREAD := deg_to_rad(12.0)
## 武器はプレイヤーの中心からこの距離に浮かべる（Brotato に倣う）。1つなら右、2つなら左右。弾は武器の位置から出る
const WEAPON_DISTANCE := 30.0
## ノックバック 1 につき敵を押す距離（ピクセル）と、続けて当てたときに溜まる距離の上限、押す速さ（毎秒、残りの何倍か）
const KNOCKBACK_DISTANCE := 2.0
const KNOCKBACK_LIMIT := 120.0
const KNOCKBACK_RATE := 12.0
## HPがこの割合以下なら low_hp の条件が成立する
const LOW_HP_RATIO := 0.5
## 盲目: 敵はプレイヤーを見失ってうろつき、接触ダメージも一定確率で外れる。突進や射撃もしない
const BLIND_MISS_CHANCE := 0.5
## 盲目の敵がうろつく速さ（移動速度に対する割合）と、向きを変えるまでの秒数の範囲
const BLIND_WANDER_SPEED := 0.6
const BLIND_WANDER_TIME := Vector2(0.4, 1.0)
## 毒: 毒の敵は弱って動きが鈍る（移動速度に対する割合）
const POISON_SLOW := 0.6
## 毒: 付与した弾のダメージに対するこの割合のダメージを毎秒与える
const POISON_DAMAGE_RATIO := 0.3
## ライフスティールで1秒に回復できる量の上限（最大HPに対する割合）。弾や貫通を増やしても不死身にならないようにする
const LIFE_STEAL_LIMIT := 0.1
## 衝撃波が届く半径
const BURST_RADIUS := 90.0
## とげの壁に激突したときの演出の輪の半径（ダメージは激突した敵だけ）
const CRASH_RING_RADIUS := 36.0
## 状態異常の持続時間（秒）。重ねがけすると持続時間が戻る。
## スタン（叩きつけ）と烙印（烙印のスキル）は、別のスキルが使って消す（骨砕き・薙ぎ払い）。間を空けると消えるよう、スキルの間隔の2倍より短くする
const STATUS_DURATION := {"blind": 3.0, "poison": 4.0, "stun": SKILL_INTERVAL * 1.5, "mark": SKILL_INTERVAL * 1.5}
## スキル列のスキルは、曲の拍の線で BEATS_PER_CAST 拍ごとに1つ撃つ（攻撃速度には左右されない）。
## 曲がなければ BPM DEFAULT_BPM の時計で数えるので、SKILL_INTERVAL 秒ごとになる
const BEATS_PER_CAST := 1.0
const DEFAULT_BPM := 120.0
const SKILL_INTERVAL := 0.5
## 撃った枠がスキルバーで脈打つ秒数（拍の表示。拍の半分ほどで収まる）
const PULSE_TIME := 0.2
## 敵が一度接触ダメージを与えてから、次に与えられるようになるまでの秒数
const CONTACT_COOLDOWN := 1.0
## 毎秒湧く敵の数の、ウェーブの始めと終わりの比（終わりは始めの 1.5 / 0.12 倍）。その間は指数関数的に増える（同じ時間ごとに同じ倍率）。
## 湧く数の合計は総HPから決まる（required_dpm）ので、ここで決まるのは湧き方の形だけ
const SPAWN_RATE_START := 0.12
const SPAWN_RATE_END := 1.5
## 敵どうしが重なったとき、重なりのうち1秒あたりに押し戻す割合（多少の重なりは残る）
const SEPARATION_RATE := 10.0
## 突進する敵: この距離まで近づくと溜め、溜めたあと一直線に突進し、しばらく突進しない
const CHARGE_RANGE := 260.0
const CHARGE_WINDUP := 0.6
const CHARGE_SPEED := 480.0
const CHARGE_DURATION := 0.45
const CHARGE_COOLDOWN := 2.5
## 弾を撃つ敵: プレイヤーとこの距離を保とうとし（前後 SHOOTER_BAND までは動かない）、一定間隔で撃つ
const SHOOTER_DISTANCE := 280.0
const SHOOTER_BAND := 40.0
const SHOOT_INTERVAL := 2.2
const ENEMY_PROJECTILE_SPEED := 260.0
const ENEMY_PROJECTILE_RADIUS := 6.0
const ENEMY_PROJECTILE_RANGE := 700.0
## 突進する敵と弾を撃つ敵が出はじめるウェーブ
const CHARGER_FROM := 4
## 敵は同じ種類の数体が同じ時刻に湧く（位置はそれぞれ外周のどこか。Brotato に倣う）。種類ごとの、同時に湧く数の範囲
const GROUP_SIZES := {"chaser": [3, 5], "charger": [2, 3], "shooter": [2, 3]}
const GROUP_SIZE_MAX := 5
## 画面上の敵の数の上限（Brotato も100）。上限に達している間は湧かせず、湧かなかった分は空きができたら湧く
const MAX_ALIVE := 100
const SHOOTER_FROM := 6
## 湧いた数と画面上の敵の数を記録する間隔（秒）。デバッグ表示のグラフに使う
const HISTORY_INTERVAL := 0.25
## ウェーブ1で必要な DPM と、ウェーブが1つ進むごとに掛ける倍率。ウェーブで湧く敵の総HPは「必要 DPM × ウェーブの時間」で、
## 湧く数はそれを敵1体の平均のHPで割って決める（Brotato の総HPも1ウェーブごとにおよそ1.4〜1.5倍）。
## 敵の強さはウェーブで変えない。敵が強くなると、こちらが強くなっても火力が伸びた実感がないため、難しさは数で上げる。
## 2026-12-22: ウェーブ1は基礎のステータスの DPM（約615）とほぼ同じ。それまでの湧き方（1ウェーブごとに約1.43倍）より後半を厳しくした
const REQUIRED_DPM_START := 650.0
const REQUIRED_DPM_GROWTH := 1.5
## 制限時間（秒）。Brotato のウェーブ時間に倣い、1ウェーブ目から1つ進むごとに伸びて上限で止まる
const DURATION_START := 20.0
const DURATION_GROWTH := 5.0
const DURATION_MAX := 60.0
## 落ちたアイテムを拾える、プレイヤーの縁からの距離
const PICKUP_RADIUS := 24.0
## ドロップが現れるまで待つ拍の線（レアなほど大きな区切り。レジェンダリーは小節の頭）
const REVEAL_BEATS := {"common": 0.5, "uncommon": 0.5, "rare": 1.0, "epic": 2.0, "legendary": 4.0}
## 知らせる（音を鳴らす）レアリティ
const ANNOUNCED_RARITIES: Array[String] = ["rare", "epic", "legendary"]
## この秒数のうちに続けてクレジットを拾うと、音が音階で上がる
const COIN_CHAIN_TIME := 0.6
## ウェーブは小節の頭で終える。1小節の拍の数
const BEATS_PER_BAR := 4.0
## 射程に敵がいないときに、撃つたびに向きを回す角度。黄金角なので、何度撃っても同じ向きに戻らず散らばる
const IDLE_AIM_TURN := TAU * (1.0 - 0.6180339887)
## 敵を倒したときに、1クレジットを落とす確率
const CREDIT_RATE := 0.2

## 何ウェーブ目か。1から始まる
var number: int
var state := State.PLAYING
var duration: float
var time := 0.0
## false にすると敵が自動では湧かない（テスト用）
var spawning := true
## false にすると倒してもアイテムを落とさない（テスト用）
var dropping := true
## このウェーブで落ちたアイテムの数（拾っても減らない）。多いほど次が落ちにくくなる（drop_chance）
var items_dropped := 0
var player_position := ARENA_SIZE / 2.0
var player_hp: float
var player_max_hp: float
var enemies: Array[StageEnemy] = []
var projectiles: Array[StageProjectile] = []
## 敵が撃った弾
var enemy_projectiles: Array[StageProjectile] = []
## 置いてあるとげの壁の板: {position（板の真ん中）, normal（輪の外向き）, length}。ウェーブの終わりまで残る。
## 敵は板を越えられない（Stage._keep_off_walls）
var walls: Array[Dictionary] = []
## とげの壁を並べる輪の原点（そのウェーブで最初に置いた位置）と半径
var wall_origin := Vector2.ZERO
var _has_wall_origin := false
var _wall_radius := Skills.THORN_WALL_RADIUS
## このウェーブで湧いた敵の数
var spawned := 0
## それまでに湧いた敵の最大HPの合計（ウェーブの総HPを測る）
var spawned_hp := 0.0
## 一定間隔で記録した {time, alive（画面上の敵の数）, spawned（それまでに湧いた数）,
## alive_hp（画面上の敵の今のHPの合計）, spawned_hp（それまでに湧いた敵の最大HPの合計）}
var history: Array[Dictionary] = []
## このウェーブで得たEXPと倒した敵の数
var exp := 0
var kills := 0
## 地面に落ちているアイテム
var drops: Array[StageDrop] = []
## このウェーブで拾ったアイテム
var loot: Array[Item] = []
## 地面に落ちているクレジットの位置。1つにつき1クレジット
var coins: Array[Vector2] = []
## 続けて拾ったクレジットの数と、最後に拾った時刻
var _coin_chain := 0
var _last_coin_time := -INF
## 拾ったクレジット
var credits := 0
## クリアしたときに画面から消した敵（消える演出用）。倒したことにはしない
var despawned: Array[StageEnemy] = []
## クリアしたときに自動で拾ったクレジットとアイテムの位置（プレイヤーに吸い寄せる演出用）
var collected: Array[Vector2] = []
## 最後にプレイヤーが攻撃を受けた時刻。受けていなければ負（HPバーを光らせる演出用）
var player_hit_at := -1.0

## 武器ごとの攻撃の値（Item.weapon）。何も持っていなければ、基本の攻撃（Stats.BASE）1つ
var weapons: Array
## スキル列（Skills のスキル名）。左から順に撃ち、最後まで行ったら最初に戻る
var skills: Array[String] = []
## 開発用。ダメージを受けない（DebugCommands の god）
var invincible := false

var _effects: Array
var _on_hits: Array
## きっかけで発動する効果
var _triggers: Array
## このステップでプレイヤーが動いているか
var _moving := false
## ライフスティールで、いま回復できる残りの量
var _steal_left := 0.0
## 衝撃波のダメージを与えている途中か（衝撃波で倒した敵から次の衝撃波を出さないため）
var _bursting := false
## 表示用に記録した衝撃波の中心。take_bursts で取り出す
var _bursts: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()
## ドロップ用の乱数。戦闘の乱数とは分け、ドロップの有無で戦闘の結果が変わらないようにする
var _loot_rng := RandomNumberGenerator.new()
var _credit_rng := RandomNumberGenerator.new()
## 武器ごとの向き（狙った敵の方向）と、最後に撃った時刻（撃っていなければ負）。表示用
var weapon_aims: Array[Vector2] = []
var weapon_fired_at: Array[float] = []
## ストライクで最後に打った敵までの距離（武器を突き出す長さ）。表示用
var weapon_reach: Array[float] = []
## 武器ごとの、最後の攻撃が薙ぎ（周りを1周）だったか。表示用
var weapon_sweeping: Array[bool] = []
## スキル列の、次に撃つスキルの位置と攻撃ゲージ
var skill_index := 0
## 続けて出す攻撃の残り {index（武器の番号）, hit（次は何回目か。0 から）, times（それぞれを出す時刻）}
var _volleys: Array[Dictionary] = []
## 拍を数える時計と拍の格子。曲を流すときは Main が合成した曲の時計と格子に差し替える
var clock: SongClock = TimerClock.new(INF)
var beat_grid := BeatGrid.new(DEFAULT_BPM)
## 前の step の時計の時刻。最初の step で決める
var _last_beat_time := NAN
## 最後に撃ったスキル列の枠と、撃った時刻（曲の時計）。スキルバーの脈に使う
var _pulse_index := -1
var _pulse_time := 0.0
## 表示用に記録した、撃ったスキル。take_casts で取り出す
var _casts: Array[Dictionary] = []
## ウェーブを始めたときのプレイヤーのレベル。ここでは変えない（EXP はクリアしたときに Main が足す）
var _level: PlayerLevel
## 自動で湧かせた敵の数
var _auto_spawned := 0
var _next_history_time := HISTORY_INTERVAL
## EXP獲得量の倍率を掛けたときの、まだ exp に足していない端数
var _exp_fraction := 0.0
## 表示用に記録した、弾が当たったときの位置・ダメージ・クリティカルかどうか。take_hits で取り出す
var _hits: Array[Dictionary] = []
## 演出用に記録した、倒した敵 {position, kind, radius} と、プレイヤーが受けたダメージ。take_deaths・take_hurts で取り出す
var _deaths: Array[Dictionary] = []
var _hurts: Array[float] = []
## 効果音用に記録した出来事（shoot / hit / crit / kill / hurt / pickup / coin / clear / fail）。take_events で取り出す
var _events: Array[String] = []


func _init(player_effects: Array, seed: int, p_number := 1, p_level: PlayerLevel = null, p_weapons := []) -> void:
	number = p_number
	weapons = p_weapons if not p_weapons.is_empty() else [{}]
	# スキル列を渡さなければ、武器の初期スキルだけを撃つ
	skills.assign([weapons[0].get("skill", "shot")])
	for i in weapons.size():
		weapon_aims.append(Vector2.RIGHT)
		weapon_fired_at.append(-1.0)
		weapon_reach.append(0.0)
		weapon_sweeping.append(false)
	_level = p_level if p_level != null else PlayerLevel.new()
	duration = minf(DURATION_START + DURATION_GROWTH * (number - 1), DURATION_MAX)
	_align_duration()
	_effects = player_effects
	_on_hits = player_effects.filter(func(e: Dictionary): return e["type"] == "on_hit")
	_triggers = player_effects.filter(func(e: Dictionary): return e["type"] == "trigger")
	_rng.seed = seed
	_loot_rng.seed = seed + 1
	_credit_rng.seed = seed + 2
	player_max_hp = Stats.calculate(_effects)["hp"]
	player_hp = player_max_hp
	_steal_left = player_max_hp * LIFE_STEAL_LIMIT


func spawn_enemy(position: Vector2, kind := "chaser") -> StageEnemy:
	var enemy := StageEnemy.new(position, kind)
	if kind == "shooter":
		enemy.cooldown = SHOOT_INTERVAL
	enemies.append(enemy)
	spawned += 1
	spawned_hp += enemy.max_hp
	return enemy


## ウェーブの番号ごとの、湧く敵の種類の重み。序盤は追いかけてくる敵だけで、中盤から突進と射撃の敵が加わり、だんだん増える
static func kind_weights(p_number: int) -> Dictionary:
	var weights := {"chaser": 1.0}
	if p_number >= CHARGER_FROM:
		weights["charger"] = 0.2 + 0.06 * (p_number - CHARGER_FROM)
	if p_number >= SHOOTER_FROM:
		weights["shooter"] = 0.2 + 0.06 * (p_number - SHOOTER_FROM)
	return weights


## ウェーブ p_number で必要な DPM（このくらいの火力がないと敵が溜まっていく）。
static func required_dpm(p_number: int) -> float:
	return REQUIRED_DPM_START * pow(REQUIRED_DPM_GROWTH, p_number - 1)


## ウェーブ p_number で湧く敵1体の平均の最大HP（種類の重みで平均する）。
static func average_hp(p_number: int) -> float:
	var weights := kind_weights(p_number)
	var total_weight := 0.0
	var weighted_hp := 0.0
	for kind in weights:
		total_weight += weights[kind]
		weighted_hp += weights[kind] * StageEnemy.KINDS[kind]["hp"]
	return weighted_hp / total_weight


## このウェーブで湧く予定の敵の数の合計（総HP ÷ 1体の平均のHP）。
func total_spawns() -> float:
	return required_dpm(number) / 60.0 * duration / average_hp(number)


## 時刻 t の、毎秒湧く敵の数。終わりに向けて指数関数的に増え、終わりは始めの SPAWN_RATE_END / SPAWN_RATE_START 倍になる。
func spawn_rate(t: float) -> float:
	var ratio := SPAWN_RATE_END / SPAWN_RATE_START
	return total_spawns() * log(ratio) / duration * pow(ratio, t / duration) / (ratio - 1.0)


## 時刻 t までに湧く予定の敵の数（spawn_rate を0から t まで積分したもの）。
func expected_spawns(t: float) -> float:
	var ratio := SPAWN_RATE_END / SPAWN_RATE_START
	return total_spawns() * (pow(ratio, t / duration) - 1.0) / (ratio - 1.0)


## 時刻 t までに湧く予定の敵の最大HPの合計。
func expected_hp(t: float) -> float:
	return expected_spawns(t) * average_hp(number)


## delta 秒だけ時間を進める。move はプレイヤーの移動方向。
func step(delta: float, move: Vector2) -> void:
	if state != State.PLAYING:
		return
	time += delta
	if is_nan(_last_beat_time):
		_last_beat_time = clock.time()
	clock.advance(delta)
	_reveal_drops()
	_moving = not move.is_zero_approx()
	player_position += move.limit_length(1.0) * _stats()["move_speed"] * delta
	player_position = player_position.clamp(Vector2.ONE * PLAYER_RADIUS, ARENA_SIZE - Vector2.ONE * PLAYER_RADIUS)
	_pick_up()
	_regenerate(delta)
	_player_attack(delta)
	_move_projectiles(delta)
	_enemies_act(delta)
	if state == State.FAILED:
		return
	_move_enemy_projectiles(delta)
	if state == State.FAILED:
		return
	_record_history()
	# 0.1 を足し続けたときの誤差で1回分ずれないよう、わずかな差は到達とみなす
	if time >= duration - 0.0001:
		time = duration
		state = State.CLEARED
		_events.append("clear")
		_clear_field()
		return
	if spawning:
		_spawn(delta)


func _regenerate(delta: float) -> void:
	_heal(_stats()["hp_regen"] / 60.0 * delta)
	var limit := player_max_hp * LIFE_STEAL_LIMIT
	_steal_left = minf(_steal_left + limit * delta, limit)


func _heal(amount: float) -> void:
	player_hp = minf(player_hp + amount, player_max_hp)


## いまの状況でのプレイヤーのステータス。enemy は相手にしている敵（いなければ null）。
## weapon（weapons の要素）を渡すと、その武器で攻撃するときのもの。
func _stats(enemy: StageEnemy = null, weapon := {}) -> Dictionary:
	return Stats.calculate(_effects, _context(enemy), weapon)


## 予定の累計（四捨五入）に追いつくまで、同じ種類の数体ずつ同時に湧かせる。その分だけ予定より先に湧くことがあるが、
## ウェーブ全体の予定の数は超えない。画面上の敵は MAX_ALIVE を超えない。
func _spawn(_delta: float) -> void:
	var total := roundi(expected_spawns(duration))
	while _auto_spawned < roundi(expected_spawns(time)) and enemies.size() < MAX_ALIVE:
		var kind := _random_kind()
		var size: Array = GROUP_SIZES[kind]
		var count := mini(mini(_rng.randi_range(size[0], size[1]), total - _auto_spawned), MAX_ALIVE - enemies.size())
		for i in maxi(count, 1):
			_auto_spawned += 1
			spawn_enemy(_edge_point(_rng.randf() * _perimeter()), kind)


func _random_kind() -> String:
	var weights := kind_weights(number)
	var total := 0.0
	for w in weights.values():
		total += w
	var roll := _rng.randf() * total
	for kind in weights:
		roll -= weights[kind]
		if roll < 0.0:
			return kind
	return "chaser"


func _record_history() -> void:
	while time >= _next_history_time - 0.0001:
		var alive_hp := 0.0
		for enemy in enemies:
			alive_hp += maxf(enemy.hp, 0.0)
		history.append({"time": _next_history_time, "alive": enemies.size(), "spawned": spawned,
			"alive_hp": alive_hp, "spawned_hp": spawned_hp})
		_next_history_time += HISTORY_INTERVAL


func _perimeter() -> float:
	return (ARENA_SIZE.x + ARENA_SIZE.y) * 2.0


## アリーナの外周を、左上から時計回りに d だけ進んだ点（一周を超えた分・負の分は回り込む）。
func _edge_point(d: float) -> Vector2:
	var w := ARENA_SIZE.x
	var h := ARENA_SIZE.y
	d = fposmod(d, _perimeter())
	if d < w:
		return Vector2(d, 0)
	d -= w
	if d < h:
		return Vector2(w, d)
	d -= h
	if d < w:
		return Vector2(w - d, h)
	return Vector2(0, h - (d - w))


## 武器を届く範囲でいちばん近い敵に向け、スキル列を順に撃つ。
func _player_attack(delta: float) -> void:
	var nearest := _nearest_enemy_within(_stats(null, weapons[0])["range"])
	if nearest != null:
		weapon_aims[0] = weapon_position(0).direction_to(nearest.position)
	_fire_volleys()
	_cast_skills(delta)


## 武器 index が狙う位置。射程の中でいちばん近い敵。いなければ、今向いている方向から IDLE_AIM_TURN 回した方向
## （空振りで同じ所を続けて撃たない）。
func _weapon_target(index: int) -> Vector2:
	var nearest := _nearest_enemy_within(_stats(null, weapons[index])["range"])
	if nearest != null:
		return nearest.position
	return weapon_position(index) + weapon_aims[index].rotated(IDLE_AIM_TURN) * 100.0


## 武器の初期スキルを撃つ。2回目からの攻撃は、武器のリズム（Skills.rhythm）の位置で出す。
## 位置は拍の線の時刻から曲の時計で数える。
func _fire_weapon(target: Vector2) -> void:
	_fire(0, target)
	var line_time := beat_grid.offset + _beat_line(clock.time()) * _cast_step()
	var times := Skills.rhythm(weapons[0]).map(func(beat: float): return line_time + beat * _cast_step())
	if times.size() > 1:
		_volleys.append({"index": 0, "hit": 1, "times": times})


## 残りの攻撃（連射の弾・剣の薙ぎ）を、決まった時刻に出す。撃つたびに届く所でいちばん近い敵を狙い直し、いなければ今向いている方向に撃つ。
func _fire_volleys() -> void:
	for volley in _volleys.duplicate():
		var times: Array = volley["times"]
		while volley["hit"] < times.size() and clock.time() >= times[volley["hit"]] - 0.0001:
			var index: int = volley["index"]
			_fire(index, _weapon_target(index), volley["hit"])
			volley["hit"] += 1
		if volley["hit"] >= times.size():
			_volleys.erase(volley)


## スキル列のスキル（武器の初期スキルも含む）を順に撃つ。次のスキルが届く所に敵がいなければ、来るまで待つ。
func _cast_skills(delta: float) -> void:
	if skills.is_empty():
		return
	var now := clock.time()
	# 前の step から今までにまたいだ拍の線ごとに撃つ。どの枠を撃つかは線の番号（小節の何拍目か）で決まり、
	# 小節の頭はいつも1番目の枠。空いた枠は休み。届く敵がいなくても撃つ（空振り）
	var last := _beat_line(now)
	for line in range(_beat_line(_last_beat_time) + 1, last + 1):
		var slot := posmod(line, skills.size())
		if skills[slot] == "":
			continue
		_pulse_index = slot
		_pulse_time = now
		_cast(skills[slot])
	_last_beat_time = now
	skill_index = posmod(last + 1, skills.size())


## 拍を数える時計と格子を替える（曲が替わったとき）。前の時計の時刻とは比べず、新しい時計の今から数え直す
func use_music(music_clock: SongClock, grid: BeatGrid) -> void:
	clock = music_clock
	beat_grid = grid
	_last_beat_time = NAN
	_align_duration()


## ウェーブの終わりを、曲の小節の頭まで伸ばす（クリアの音が小節の頭に乗る）
func _align_duration() -> void:
	var now := clock.time()
	var end := beat_grid.next_time(now + duration - time, BEATS_PER_BAR)
	duration = time + end - now


## time までに引かれた、スキルを撃つ拍の線の番号
func _beat_line(time: float) -> int:
	return floori((time - beat_grid.offset) / _cast_step() + 1e-6)


## スキルを撃つ間隔（秒）
func _cast_step() -> float:
	return beat_grid.seconds_per_beat() * BEATS_PER_CAST


## skill が届く距離。武器の初期スキルは武器の射程。
func _reach(skill: String) -> float:
	if Skills.WEAPON_SKILLS.has(skill):
		return _stats(null, weapons[0])["range"]
	return Skills.reach(skill, _skill_mod(skill, "radius"))


## 持っている武器とスキル列での DPM（Dpm.total）。crowd は届く所にいる敵の数
func dpm(crowd := 1) -> float:
	return Dpm.total(_effects, weapons, skills, crowd)


## ツリーで取った skill の強化 mod の合計（Skills.MODS の倍率を掛けたもの）
func _skill_mod(skill: String, mod: String) -> float:
	return Skills.mod_total(_effects, skill, mod)


func _cast(skill: String) -> void:
	if skill == Skills.POTION:
		# HP を回復する。満タンなら何もしない
		if player_hp < player_max_hp:
			player_hp = minf(player_hp + Skills.POTION_HEAL, player_max_hp)
			_events.append("potion")
		return
	var damage := Skills.damage_spec(skill, "damage", _effects, weapons[0])
	var radius := _skill_mod(skill, "radius")
	var count := int(_skill_mod(skill, "count"))
	var duration := _skill_mod(skill, "duration")
	var cast := {"skill": skill, "position": player_position, "targets": [] as Array[Vector2], "bursts": [] as Array[Vector2]}
	_casts.append(cast)
	if Skills.WEAPON_SKILLS.has(skill):
		_fire_weapon(_weapon_target(0))
		return
	_events.append("skill")
	match skill:
		"slam":
			cast["radius"] = Skills.SLAM_RADIUS + radius
			for enemy in _enemies_within(player_position, Skills.SLAM_RADIUS + radius):
				_apply_status(enemy, "stun", 0.0, duration)
				_skill_hit(enemy, damage)
		"brand":
			for enemy in _nearest_enemies(Skills.BRAND_RANGE, Skills.BRAND_COUNT + count):
				cast["targets"].append(enemy.position)
				_apply_status(enemy, "mark", 0.0, duration)
				_skill_hit(enemy, damage)
		"shatter":
			var target := _nearest_enemy_within(Skills.SHATTER_RANGE)
			if target == null:
				return
			cast["targets"].append(target.position)
			var broken := target.statuses.has("stun")
			target.statuses.erase("stun")
			var center := target.position
			_skill_hit(target, damage)
			if broken:
				_events.append("combo")
				cast["bursts"].append(center)
				cast["burst_radius"] = Skills.SHATTER_BURST_RADIUS + radius
				for enemy in _enemies_within(center, Skills.SHATTER_BURST_RADIUS + radius):
					_skill_hit(enemy, Skills.damage_spec(skill, "burst", _effects, weapons[0]))
		"thorn_wall":
			add_walls(Skills.walls_per_cast(_stats()["engineering"]))
		"blast":
			cast["radius"] = Skills.BLAST_RADIUS + radius
			var distance := Skills.BLAST_PUSH + _skill_mod(skill, "push")
			for enemy in _enemies_within(player_position, Skills.BLAST_RADIUS + radius):
				var away := player_position.direction_to(enemy.position)
				_skill_hit(enemy, damage)
				# 武器のノックバックの上限を超えて押す
				enemy.push += away * distance * (1.0 - enemy.knockback_resistance)
		"sweep":
			for enemy in _nearest_enemies(Skills.SWEEP_RANGE, Skills.SWEEP_COUNT + count):
				cast["targets"].append(enemy.position)
				var branded := enemy.statuses.has("mark")
				enemy.statuses.erase("mark")
				if branded:
					cast["combo"] = true
				_skill_hit(enemy, Skills.damage_spec(skill, "branded", _effects, weapons[0]) if branded else damage)
			if cast.get("combo", false):
				_events.append("combo")





## スキル列の index 番目の枠の脈（撃った瞬間が 1、PULSE_TIME 秒で 0）。表示用
func skill_pulse(index: int) -> float:
	if index != _pulse_index:
		return 0.0
	return clampf(1.0 - (clock.time() - _pulse_time) / PULSE_TIME, 0.0, 1.0)


## 次のスキルを撃つまでの溜まり具合（0〜1）。表示用。ウェーブが終わったら 0（曲の時計は進み続けるが、もう撃たない）
func skill_charge() -> float:
	if state != State.PLAYING:
		return 0.0
	var position := (clock.time() - beat_grid.offset) / _cast_step()
	return clampf(position - floorf(position + 1e-6), 0.0, 1.0)


## スキル列のスキルの攻撃（ダメージの元 spec）を当てる。プレイヤーから離れる向きに押す。
func _skill_hit(enemy: StageEnemy, spec: Dictionary) -> void:
	_strike(enemy, weapons[0], spec, player_position.direction_to(enemy.position))


## center から radius 以内（敵の縁まで）の敵。
func _enemies_within(center: Vector2, radius: float) -> Array[StageEnemy]:
	return enemies.filter(func(e: StageEnemy): return e.position.distance_to(center) <= radius + e.radius)


## プレイヤーから reach 以内の敵を、近い順に count 体まで。
func _nearest_enemies(reach: float, count: int) -> Array[StageEnemy]:
	var near := enemies.filter(func(e: StageEnemy): return e.position.distance_to(player_position) <= reach)
	near.sort_custom(func(a: StageEnemy, b: StageEnemy):
		return a.position.distance_squared_to(player_position) < b.position.distance_squared_to(player_position))
	var result: Array[StageEnemy] = []
	result.assign(near.slice(0, count))
	return result


## index 番目の武器が浮かんでいる位置。1つなら右、2つなら左と右に並べる
func weapon_position(index: int) -> Vector2:
	if weapons.size() == 1:
		return player_position + Vector2.RIGHT * WEAPON_DISTANCE
	return player_position + Vector2.LEFT.rotated(TAU * index / weapons.size()) * WEAPON_DISTANCE


## index 番目の武器の初期スキルで target を攻撃する。射撃なら投射物の数だけ扇状に弾を撃ち、ストライクならすぐに打つ。
func _fire(index: int, target: Vector2, hit := 0) -> void:
	var stats := _stats(null, weapons[index])
	var muzzle := weapon_position(index)
	var direction := muzzle.direction_to(target)
	weapon_aims[index] = direction
	weapon_fired_at[index] = time
	weapon_sweeping[index] = false
	var skill: String = weapons[index].get("skill", "shot")
	var spec := Skills.damage_spec(skill, "damage", _effects, weapons[index])
	if skill == "spin_slash":
		_sweep_weapon(index, stats["range"], spec)
		return
	if Skills.is_melee(skill):
		_events.append("strike")
		var enemy := _nearest_enemy_within(stats["range"])
		if enemy != null:
			weapon_reach[index] = muzzle.distance_to(enemy.position)
			_strike(enemy, weapons[index], spec, direction)
		return
	_events.append("shoot")
	var count := int(stats["projectile_count"])
	var spread: float = deg_to_rad(weapons[index]["spread"]) if weapons[index].has("spread") else PROJECTILE_SPREAD
	for i in count:
		var angle := (i - (count - 1) / 2.0) * spread
		var projectile := StageProjectile.new(muzzle, direction.rotated(angle) * PROJECTILE_SPEED)
		projectile.max_distance = stats["range"] * PROJECTILE_RANGE_RATIO
		projectile.pierce_left = int(stats["pierce"])
		projectile.weapon = weapons[index]
		projectile.spec = spec.duplicate()
		projectiles.append(projectile)


## 剣の回転斬り。プレイヤーから reach 以内の敵すべてを打つ
func _sweep_weapon(index: int, reach: float, spec: Dictionary) -> void:
	_events.append("strike")
	weapon_sweeping[index] = true
	_casts.append({"skill": "spin_slash", "position": player_position, "radius": reach,
		"targets": [] as Array[Vector2], "bursts": [] as Array[Vector2]})
	for enemy in _nearest_enemies(reach, enemies.size()):
		_strike(enemy, weapons[index], spec, player_position.direction_to(enemy.position))


func _move_projectiles(delta: float) -> void:
	for projectile in projectiles.duplicate():
		var from: Vector2 = projectile.position
		projectile.position += projectile.velocity * delta
		projectile.traveled += projectile.velocity.length() * delta
		if _hit_enemies_on_path(projectile, from):
			projectiles.erase(projectile)
		elif projectile.traveled >= projectile.max_distance:
			projectiles.erase(projectile)


## 弾が from から今の位置まで動く間に触れた敵に、近い順に当てる。弾が止まったら true を返す。
func _hit_enemies_on_path(projectile: StageProjectile, from: Vector2) -> bool:
	while true:
		var hit := _first_enemy_on_segment(from, projectile.position, projectile.hit_enemies)
		if hit == null:
			return false
		projectile.hit_enemies.append(hit)
		_hit(hit, projectile)
		if projectile.pierce_left <= 0:
			return true
		projectile.pierce_left -= 1
		# 貫通するたびに、武器の pierce_falloff（%）ずつダメージが減る
		projectile.spec["multiplier"] *= 1.0 - projectile.weapon.get("pierce_falloff", 0.0) / 100.0
	return false


## from から to へ動いた弾が触れる敵のうち、from にいちばん近いもの。exclude の敵は除く。
func _first_enemy_on_segment(from: Vector2, to: Vector2, exclude: Array[StageEnemy] = []) -> StageEnemy:
	var first: StageEnemy = null
	var first_distance := INF
	for enemy in enemies:
		if exclude.has(enemy):
			continue
		var closest := Geometry2D.get_closest_point_to_segment(enemy.position, from, to)
		if closest.distance_to(enemy.position) > enemy.radius + PROJECTILE_RADIUS:
			continue
		var distance := from.distance_to(closest)
		if distance < first_distance:
			first = enemy
			first_distance = distance
	return first


## 弾が当たった敵に、弾を撃った武器の攻撃を当てる。
func _hit(enemy: StageEnemy, projectile: StageProjectile) -> void:
	_strike(enemy, projectile.weapon, projectile.spec, projectile.velocity.normalized())


## ダメージの元 spec（Skills.damage_spec）の攻撃を enemy に当てる。武器の攻撃もスキルもここを通る。
## 攻撃力・クリティカル・ライフスティール・命中時の効果が掛かり、weapon のノックバックで direction の向きに押す。
## 条件付き効果はその敵の状態で判定する。
func _strike(enemy: StageEnemy, weapon: Dictionary, spec: Dictionary, direction: Vector2) -> void:
	if not enemies.has(enemy):
		return
	var stats := _stats(enemy, weapon)
	var base_damage := Stats.skill_damage(stats, spec)
	var damage := base_damage
	var crit: bool = _rng.randf() * 100.0 < stats["crit_chance"]
	if crit:
		damage *= stats["crit_damage"] / 100.0
	var dealt := _damage(damage, enemy.defense)
	var stolen := minf(minf(dealt, enemy.hp) * stats["life_steal"] / 100.0, _steal_left)
	_steal_left -= stolen
	_heal(stolen)
	enemy.hp -= dealt
	enemy.hit_at = time
	_hits.append({"position": enemy.position, "damage": dealt, "crit": crit})
	var pushed: float = stats["knockback"] * KNOCKBACK_DISTANCE * (1.0 - enemy.knockback_resistance)
	enemy.push = (enemy.push + direction * pushed).limit_length(KNOCKBACK_LIMIT)
	_events.append("crit" if crit else "hit")
	for on_hit in _on_hits:
		if _rng.randf() * 100.0 < on_hit["chance"]:
			_apply_status(enemy, on_hit["apply"], base_damage)
	if enemy.hp <= 0.0:
		_defeat(enemy)
	if crit:
		_trigger("crit", enemy.position)


## きっかけ on が position で起きたときの効果を、それぞれの確率で発動する。
func _trigger(on: String, position: Vector2) -> void:
	for trigger in _triggers:
		if trigger["on"] != on or _rng.randf() * 100.0 >= trigger["chance"]:
			continue
		match trigger["do"]:
			"heal":
				_heal(trigger["value"])
			"burst":
				_burst(position, trigger["value"])


## center の近くの敵すべてに、ダメージが大きいほうの武器の percent% のダメージを与える。衝撃波で倒した敵からは次の衝撃波は出ない。
func _burst(center: Vector2, percent: int) -> void:
	if _bursting:
		return
	_bursting = true
	_bursts.append(center)
	var attack: float = weapons.map(func(w: Dictionary): return Stats.weapon_damage(_stats(null, w), w)).max() * percent / 100.0
	for enemy in enemies.duplicate():
		if enemy.position.distance_to(center) > BURST_RADIUS + enemy.radius:
			continue
		var dealt := _damage(attack, enemy.defense)
		enemy.hp -= dealt
		enemy.hit_at = time
		_hits.append({"position": enemy.position, "damage": dealt, "crit": false})
		if enemy.hp <= 0.0:
			_defeat(enemy)
	_bursting = false


## 条件付き効果の判定に使う状況。敵の状態は、いま相手にしている敵で判定する。
## 敵の弾のように、相手の敵がいないときは enemy を null にする。
func _context(enemy: StageEnemy) -> Dictionary:
	return {
		"enemy_blinded": enemy != null and enemy.statuses.has("blind"),
		"enemy_poisoned": enemy != null and enemy.statuses.has("poison"),
		"low_hp": player_hp <= player_max_hp * LOW_HP_RATIO,
		"standing_still": not _moving,
		"moving": _moving,
		"time": time,
		"kills": kills,
	}


## 重ねがけすると持続時間が戻る。damage は付与した弾のダメージ、extra は持続時間に足す秒数（スキルの強化）。
func _apply_status(enemy: StageEnemy, status: String, damage: float, extra := 0.0) -> void:
	enemy.statuses[status] = STATUS_DURATION[status] + extra
	if status == "poison":
		enemy.poison_dps = damage * POISON_DAMAGE_RATIO


func _defeat(enemy: StageEnemy) -> void:
	enemies.erase(enemy)
	_deaths.append({"position": enemy.position, "kind": enemy.kind, "radius": enemy.radius})
	_events.append("kill")
	# EXP獲得量の倍率を掛ける。整数にならない分は次の撃破に持ち越す
	_exp_fraction += enemy.exp * _stats()["exp_gain"] / 100.0
	var whole := floori(_exp_fraction + 0.0001)
	exp += whole
	_exp_fraction -= whole
	kills += 1
	if dropping and _loot_rng.randf() < drop_chance(enemy.drop_rate, _stats()["drop_rate"], items_dropped):
		items_dropped += 1
		# ウェーブ中に溜めた EXP で上がった分も含めた、画面に出ているレベルで決める
		var level: int = _level.preview(exp)["level"]
		drop_item(enemy.position, ItemGenerator.generate(_loot_rng, level))
	if _credit_rng.randf() < CREDIT_RATE:
		# アイテムと重ならないよう、少しずらして落とす
		coins.append(enemy.position + Vector2(14, 10))
	_trigger("kill", enemy.position)


## 敵を倒したときにアイテムが落ちる確率（0〜1）。敵のドロップ率 enemy_rate にステータスのドロップ率 bonus を足し、
## このウェーブで落ちた数 dropped + 1 で割る（Brotato の箱と同じ。1つ落ちると半分、2つ落ちると3分の1）。
## 敵が増える後半でも、落ちる数は撃破数の平方根くらいでしか増えない
static func drop_chance(enemy_rate: float, bonus: float, dropped: int) -> float:
	return clampf((enemy_rate + bonus) / 100.0 / (1 + dropped), 0.0, 1.0)


## アイテムを落とす。レアなほど大きな曲の区切り（REVEAL_BEATS）まで待って現れる
func drop_item(position: Vector2, item: Item) -> StageDrop:
	var drop := StageDrop.new(position, item)
	drop.reveal_at = beat_grid.next_time(clock.time(), REVEAL_BEATS.get(item.rarity, 0.5))
	drops.append(drop)
	return drop


func is_revealed(drop: StageDrop) -> bool:
	return clock.time() >= drop.reveal_at - 0.0001


## 現れたドロップを知らせる（レア以上は音を鳴らす）
func _reveal_drops() -> void:
	for drop in drops:
		if drop.announced or not is_revealed(drop):
			continue
		drop.announced = true
		if drop.item.rarity in ANNOUNCED_RARITIES and drop.reveal_at > -INF:
			_events.append("drop_" + drop.item.rarity)


## プレイヤーの近くに落ちているアイテムとクレジットを拾う。
func _pick_up() -> void:
	for coin in coins.duplicate():
		if coin.distance_to(player_position) <= PLAYER_RADIUS + PICKUP_RADIUS:
			coins.erase(coin)
			credits += 1
			# 続けて拾うと音階で上がる
			_coin_chain = _coin_chain + 1 if time - _last_coin_time <= COIN_CHAIN_TIME else 0
			_last_coin_time = time
			_events.append("coin_%d" % mini(_coin_chain, Sfx.COIN_NOTES - 1))
	for drop in drops.duplicate():
		if is_revealed(drop) and drop.position.distance_to(player_position) <= PLAYER_RADIUS + PICKUP_RADIUS:
			drops.erase(drop)
			loot.append(drop.item)
			_events.append("pickup")


## クリアしたときの後片付け。Brotato と同じく、画面上の敵と弾を消し、拾い忘れたアイテムとクレジットもすべて拾う。
func _clear_field() -> void:
	despawned = enemies.duplicate()
	enemies.clear()
	projectiles.clear()
	enemy_projectiles.clear()
	walls.clear()
	collected.assign(coins)
	for drop in drops:
		collected.append(drop.position)
	for drop in drops:
		loot.append(drop.item)
	drops.clear()
	credits += coins.size()
	coins.clear()


## 前回取り出してから弾が当たった記録を返し、記録を空にする（ダメージの数値の表示用）。
## 毒のような継続ダメージは、毎フレーム出ると数字で埋まるので記録しない。
func take_hits() -> Array[Dictionary]:
	var hits := _hits
	_hits = []
	return hits


## 前回取り出してから倒した敵 {position, kind, radius} を返し、記録を空にする（撃破の演出用）。
func take_deaths() -> Array[Dictionary]:
	var deaths := _deaths
	_deaths = []
	return deaths


## 前回取り出してからプレイヤーが受けたダメージを返し、記録を空にする（被弾の演出用）。
func take_hurts() -> Array[float]:
	var hurts := _hurts
	_hurts = []
	return hurts


## 前回取り出してから撃ったスキルを返し、記録を空にする（表示用）。
## {skill, position（撃った位置）, targets（狙った敵の位置）, bursts（衝撃波の中心）}
func take_casts() -> Array[Dictionary]:
	var casts := _casts
	_casts = []
	return casts


## 前回取り出してから出た衝撃波の中心を返し、記録を空にする（表示用）。
func take_bursts() -> Array[Vector2]:
	var bursts := _bursts
	_bursts = []
	return bursts


## 前回取り出してから起きた出来事を起きた順に返し、記録を空にする（効果音用）。
func take_events() -> Array[String]:
	var events := _events
	_events = []
	return events


## いちばん射程の長い武器の射程。この距離以内の敵を狙う
func attack_range() -> float:
	return weapons.map(func(w: Dictionary): return _stats(null, w)["range"]).max()


func _nearest_enemy_within(reach: float) -> StageEnemy:
	var nearest: StageEnemy = null
	var nearest_distance := reach
	for enemy in enemies:
		var distance := enemy.position.distance_to(player_position)
		if distance <= nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest


func _enemies_act(delta: float) -> void:
	# 動く前の位置と残りのノックバック（とげの壁のどちら側にいたかと、激突するか）
	var before := {}
	for enemy in enemies:
		before[enemy] = [enemy.position, enemy.push.length()]
	# 倒した敵はリストから消えるので、複製を回す
	for enemy in enemies.duplicate():
		# この途中で衝撃波に倒された敵は、もう動かない
		if enemy.hp <= 0.0:
			continue
		if enemy.statuses.has("poison"):
			enemy.hp -= enemy.poison_dps * delta
			if enemy.hp <= 0.0:
				_defeat(enemy)
				continue
		for status in enemy.statuses.keys():
			enemy.statuses[status] -= delta
			if enemy.statuses[status] <= 0.0:
				enemy.statuses.erase(status)
		_move_enemy(enemy, delta)
		enemy.contact_cooldown = maxf(enemy.contact_cooldown - delta, 0.0)
		# スタンしている間は、触れてもダメージを与えない
		if enemy.attack > 0.0 and enemy.contact_cooldown <= 0.0 and not enemy.statuses.has("stun") and _touches_player(enemy):
			enemy.contact_cooldown = CONTACT_COOLDOWN
			if enemy.statuses.has("blind") and _rng.randf() < BLIND_MISS_CHANCE:
				continue
			_hurt_player(enemy.attack, _context(enemy))
			if state == State.FAILED:
				return
	_separate_enemies(delta)
	_keep_off_walls(before)


## とげの壁を count 枚、輪の空いている場所に THORN_WALL_ORDER の順で足す。最初に置くときの位置を原点にし、
## 輪の半径もそのときに決める。輪が埋まっていたら足さない。
func add_walls(count: int) -> void:
	if not _has_wall_origin:
		_has_wall_origin = true
		wall_origin = player_position
		_wall_radius = Skills.THORN_WALL_RADIUS + _skill_mod("thorn_wall", "radius")
	for i in count:
		if walls.size() >= Skills.THORN_WALL_SLOTS:
			return
		var normal := Vector2.RIGHT.rotated(TAU * Skills.THORN_WALL_ORDER[walls.size()] / Skills.THORN_WALL_SLOTS)
		walls.append({"position": wall_origin + normal * _wall_radius, "normal": normal, "length": Skills.THORN_WALL_LENGTH})


## とげの壁の板を越えた・板に重なった敵を、動く前にいた側へ戻す。before は敵 -> [動く前の位置, 動く前の残りのノックバック]。
## 板の端は丸く押し返すので、板と板の隙間は通れる。押されている勢い（Skills.CRASH_MIN_PUSH 以上）で
## 板の内側（とげのある面）に当たった敵は激突し、勢いが止まってとげの壁のダメージを受ける。
func _keep_off_walls(before: Dictionary) -> void:
	if walls.is_empty():
		return
	for enemy in enemies.duplicate():
		if not before.has(enemy) or not enemies.has(enemy):
			continue
		var from: Vector2 = before[enemy][0]
		for wall: Dictionary in walls:
			var center: Vector2 = wall["position"]
			var normal: Vector2 = wall["normal"]
			var tangent := normal.orthogonal()
			var half: float = wall["length"] / 2.0
			var reach: float = Skills.THORN_WALL_THICKNESS / 2.0 + enemy.radius
			# 板を基準にした座標（x は板に沿う向き、y は外向き）
			var local := Vector2((enemy.position - center).dot(tangent), (enemy.position - center).dot(normal))
			var side := 1.0 if (from - center).dot(normal) >= 0.0 else -1.0
			var on_face := false
			if absf(local.x) <= half:
				if absf(local.y) >= reach and signf(local.y) == side:
					continue
				# 面に重なったか、1ステップで反対側へ抜けた
				local.y = side * reach
				on_face = true
			else:
				var end := Vector2(signf(local.x) * half, 0.0)
				var offset := local - end
				if offset.length() >= reach:
					continue
				local = end + (offset.normalized() if offset.length() > 0.001 else Vector2(signf(local.x), 0.0)) * reach
			enemy.position = _clamp_to_arena(center + tangent * local.x + normal * local.y, enemy.radius)
			if on_face and side < 0.0 and before[enemy][1] >= Skills.CRASH_MIN_PUSH:
				_crash(enemy)
				break


## 押された敵がとげの壁に激突する。勢いはそこで止まる。演出のために、激突した位置を小さな衝撃の輪として記録する
func _crash(enemy: StageEnemy) -> void:
	enemy.push = Vector2.ZERO
	_events.append("combo")
	_casts.append({"skill": "thorn_wall", "position": enemy.position, "targets": [] as Array[Vector2],
		"bursts": [enemy.position] as Array[Vector2], "burst_radius": CRASH_RING_RADIUS})
	_strike(enemy, weapons[0], Skills.damage_spec("thorn_wall", "damage", _effects, weapons[0]), Vector2.ZERO)


## ノックバックで押してから、種類と状態異常に応じて敵を動かす。
func _move_enemy(enemy: StageEnemy, delta: float) -> void:
	var pushed := enemy.push * minf(KNOCKBACK_RATE * delta, 1.0)
	enemy.push -= pushed
	if not pushed.is_zero_approx():
		enemy.position = _clamp_to_arena(enemy.position + pushed, enemy.radius)
	if enemy.statuses.has("stun"):
		# 動けない。溜めていた突進もやめる
		enemy.action = ""
		return
	var speed := enemy.move_speed * (POISON_SLOW if enemy.statuses.has("poison") else 1.0)
	enemy.cooldown = maxf(enemy.cooldown - delta, 0.0)
	if enemy.statuses.has("blind"):
		# 見失ったので、溜めていた突進もやめる
		enemy.action = ""
		_wander(enemy, speed * BLIND_WANDER_SPEED, delta)
		return
	match enemy.kind:
		"charger":
			_act_charger(enemy, speed, delta)
		"shooter":
			_act_shooter(enemy, speed, delta)
		_:
			enemy.position = enemy.position.move_toward(player_position, speed * delta)


## 盲目の敵は、ときどき向きを変えながらでたらめな方向に歩く。
func _wander(enemy: StageEnemy, speed: float, delta: float) -> void:
	enemy.wander_timer -= delta
	if enemy.wander_timer <= 0.0:
		enemy.wander_direction = Vector2.from_angle(_rng.randf() * TAU)
		enemy.wander_timer = _rng.randf_range(BLIND_WANDER_TIME.x, BLIND_WANDER_TIME.y)
	enemy.position = _clamp_to_arena(enemy.position + enemy.wander_direction * speed * delta, enemy.radius)


func _act_charger(enemy: StageEnemy, speed: float, delta: float) -> void:
	if enemy.action == "":
		if enemy.cooldown <= 0.0 and enemy.position.distance_to(player_position) <= CHARGE_RANGE:
			enemy.action = "windup"
			enemy.action_timer = CHARGE_WINDUP
			enemy.dash_direction = enemy.position.direction_to(player_position)
			_events.append("charge")
		else:
			enemy.position = enemy.position.move_toward(player_position, speed * delta)
		return
	if enemy.action == "windup":
		enemy.action_timer -= delta
		if enemy.action_timer > 0.0001:
			return
		# 溜め終わったフレームから突進する
		enemy.action = "dash"
		enemy.action_timer = CHARGE_DURATION
	enemy.position = _clamp_to_arena(enemy.position + enemy.dash_direction * CHARGE_SPEED * delta, enemy.radius)
	enemy.action_timer -= delta
	if enemy.action_timer <= 0.0001:
		enemy.action = ""
		enemy.cooldown = CHARGE_COOLDOWN


func _act_shooter(enemy: StageEnemy, speed: float, delta: float) -> void:
	var distance := enemy.position.distance_to(player_position)
	if distance > SHOOTER_DISTANCE + SHOOTER_BAND:
		enemy.position = enemy.position.move_toward(player_position, speed * delta)
	elif distance < SHOOTER_DISTANCE - SHOOTER_BAND:
		var away := player_position.direction_to(enemy.position)
		if away == Vector2.ZERO:
			away = Vector2.LEFT
		enemy.position = _clamp_to_arena(enemy.position + away * speed * delta, enemy.radius)
	if enemy.cooldown <= 0.0 and distance <= SHOOTER_DISTANCE + SHOOTER_BAND * 2.0:
		enemy.cooldown = SHOOT_INTERVAL
		var projectile := StageProjectile.new(enemy.position, enemy.position.direction_to(player_position) * ENEMY_PROJECTILE_SPEED)
		projectile.max_distance = ENEMY_PROJECTILE_RANGE
		projectile.damage = enemy.attack
		enemy_projectiles.append(projectile)
		_events.append("enemy_shoot")


func _move_enemy_projectiles(delta: float) -> void:
	for projectile in enemy_projectiles.duplicate():
		projectile.position += projectile.velocity * delta
		projectile.traveled += projectile.velocity.length() * delta
		if projectile.position.distance_to(player_position) <= PLAYER_RADIUS + ENEMY_PROJECTILE_RADIUS:
			enemy_projectiles.erase(projectile)
			_hurt_player(projectile.damage, _context(null))
			if state == State.FAILED:
				return
		elif projectile.traveled >= projectile.max_distance:
			enemy_projectiles.erase(projectile)


## 敵の攻撃をプレイヤーに当てる。回避率の確率で避ける。無敵（開発用の god）なら受けない。
func _hurt_player(attack: float, context: Dictionary) -> void:
	if invincible:
		return
	var stats := Stats.calculate(_effects, context)
	if stats["dodge"] > 0.0 and _rng.randf() * 100.0 < stats["dodge"]:
		_trigger("dodge", player_position)
		return
	var dealt := _damage(attack, stats["defense"])
	player_hp -= dealt
	player_hit_at = time
	_hurts.append(dealt)
	_events.append("hurt")
	if player_hp <= 0.0:
		player_hp = 0.0
		state = State.FAILED
		_events.append("fail")
		return
	_trigger("hurt", player_position)


## 重なった敵どうしを押し離す。一度に全部は戻さないので、群れると多少は重なる。
func _separate_enemies(delta: float) -> void:
	var ratio := minf(SEPARATION_RATE * delta, 1.0)
	# 総当たりだと数百体で間に合わないので、横に並べて、横の距離だけで届かない相手が出たら打ち切る
	var sorted := enemies.duplicate()
	sorted.sort_custom(func(a: StageEnemy, b: StageEnemy): return a.position.x < b.position.x)
	var xs := PackedFloat32Array()
	var widest := 0.0
	for enemy in sorted:
		xs.append(enemy.position.x)
		widest = maxf(widest, enemy.radius)
	for i in sorted.size():
		var a: StageEnemy = sorted[i]
		for j in range(i + 1, sorted.size()):
			if xs[j] - xs[i] >= a.radius + widest:
				break
			var b: StageEnemy = sorted[j]
			var offset := b.position - a.position
			var reach := a.radius + b.radius
			var distance: float = offset.length()
			if distance >= reach:
				continue
			# まったく同じ位置なら、組み合わせごとに決まった向きに離す
			var direction := offset / distance if distance > 0.001 else Vector2.from_angle(i * 2.4 + j)
			var push := direction * (reach - distance) * ratio / 2.0
			a.position = _clamp_to_arena(a.position - push, a.radius)
			b.position = _clamp_to_arena(b.position + push, b.radius)


func _clamp_to_arena(position: Vector2, radius: float) -> Vector2:
	return position.clamp(Vector2.ONE * radius, ARENA_SIZE - Vector2.ONE * radius)


func _touches_player(enemy: StageEnemy) -> bool:
	return enemy.position.distance_to(player_position) <= PLAYER_RADIUS + enemy.radius


func _damage(attack: float, target_defense: float) -> float:
	return attack * Stats.damage_rate(target_defense)
