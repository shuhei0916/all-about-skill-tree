class_name StageView
extends Control
## ウェーブを描画し、WASD／矢印キーの入力でプレイヤーを動かす。Brotato の戦闘画面を参考にする。
## 決着したら（Brotato に倣い）敵を消して見出しを出し、END_DELAY 秒の演出のあとに finished を出す。演出の間も描画は続ける。
## F3 でデバッグ表示（湧き方のグラフと敵の内訳）を切り替える。
## アリーナは画面の高さいっぱいに拡大縮小して中央に描き、その上に HUD（左上の HP・EXP バー、上部のルートと残り時間）を重ねる。

signal finished(stage: Stage)

const COLOR_OUTSIDE := Color("121317")
const COLOR_ARENA := Color("2b2d33")
const COLOR_ARENA_BORDER := Color("0d0e11")
const COLOR_ROCK := Color("383b43")
const COLOR_GRASS := Color("3b4a3c")
const COLOR_COIN := Color("f2c14e")
const COLOR_OUTLINE := Color("101114")
const COLOR_PLAYER := Color("f2c14e")
const COLOR_RANGE := Color(1, 1, 1, 0.05)
const COLOR_PROJECTILE := Color("fff2b3")
const COLOR_ENEMY := Color("9b6bd6")
## 種類ごとの敵の色
const ENEMY_COLORS := {"chaser": Color("9b6bd6"), "charger": Color("e0773f"), "shooter": Color("3fb6c9")}
const KIND_LABELS := {"chaser": "追跡", "charger": "突進", "shooter": "射撃"}
const COLOR_ENEMY_PROJECTILE := Color("ff7a5c")
const COLOR_CHARGE_WARNING := Color(1.0, 0.3, 0.2, 0.35)
## デバッグ表示
const DEBUG_PANEL_SIZE := Vector2(440, 520)
const DEBUG_GRAPH_HEIGHT := 170.0
const COLOR_DEBUG_BACK := Color(0, 0, 0, 0.6)
const COLOR_DEBUG_GRID := Color(1, 1, 1, 0.12)
const COLOR_DEBUG_EXPECTED := Color("8a8fa0")
const COLOR_DEBUG_SPAWNED := Color("f2c14e")
const COLOR_DEBUG_ALIVE := Color("e05a5a")
const COLOR_DEBUG_DPM := Color("5aa9e6")
const COLOR_BLIND := Color("8a8fa0")
const COLOR_POISON := Color("7bd36a")
const COLOR_ENEMY_HP_BACK := Color("33373f")
const COLOR_ENEMY_HP := Color("e05a5a")
const COLOR_TEXT := Color.WHITE
const COLOR_CRIT := Color("ffd23f")
const COLOR_LABEL_BACK := Color(0, 0, 0, 0.75)
## ダメージの数値が浮いている秒数と、その間に上がる高さ
const DAMAGE_NUMBER_LIFETIME := 0.7
const DAMAGE_NUMBER_RISE := 36.0
## 地面の模様の数。アリーナの座標で一度だけ決める
const GROUND_DECORATIONS := 130
## 決着してから finished を出すまでの秒数と、そのうち消える敵の演出の秒数
const END_DELAY := 1.5
const DESPAWN_TIME := 0.4
const COLOR_CLEAR := Color("ffe680")
const COLOR_FAILED := Color("ff6b6b")

var stage: Stage
## ウェーブ中のEXPを足したレベルを出すための、ウェーブ開始時のレベル
var level: PlayerLevel
## 画面の下の中央の、スキルのアイコンと HP・EXP のバー
var skill_bar: SkillBar
## ウェーブで起きた出来事の効果音を鳴らす先。null なら鳴らさない
var sound: SoundPlayer
## 拍の線まで待たせている演出。{type: sound / number / death, ...}
var _beats: BeatQueue
## F3 で切り替えるデバッグ表示
var debug_visible := false
var _route_bar: RouteBar
## 浮いているダメージの数値: {position（アリーナの座標）, text, crit, age}
var _damage_numbers: Array[Dictionary] = []
## 広がって消える衝撃波の輪: {position（アリーナの座標）, age}
var _burst_rings: Array[Dictionary] = []
const BURST_LIFETIME := 0.3
const COLOR_BURST := Color("ffd27a")
## スキルの演出: {cast（Stage.take_casts の要素）, age}
var _skill_effects: Array[Dictionary] = []
const SKILL_EFFECT_LIFETIME := 0.35
## スキルごとの色。スタン（叩きつけ・骨砕き）は黄、烙印（烙印・薙ぎ払い）は赤
const SKILL_COLORS := SkillBar.COLORS
## 画面の下の端とスキルバーの隙間
const SKILL_BAR_MARGIN := 12.0
const COLOR_BREAK := Color("ffcf5a")
## とげの壁の板の色と、内側に並べるとげの数・幅・長さ（アリーナの座標）
const COLOR_WALL := Color("8a6a44")
const COLOR_WALL_SPIKE := Color("d9dce6")
const WALL_SPIKES := 4
const WALL_SPIKE_WIDTH := 10.0
const WALL_SPIKE_LENGTH := 12.0
const COLOR_BRAND := Color("ff5a6e")
## 戦闘中に浮かべる武器の絵の、長いほうの辺の長さ（アリーナの座標）と、撃った直後に手前へ引く距離・時間
const WEAPON_LENGTH := 46.0
## 武器の絵を描くときの1マスの大きさ。インベントリ（36）より小さく描いてから縮めると、線が太く見える
const WEAPON_CELL := 20.0
const WEAPON_KICK := 7.0
const WEAPON_KICK_TIME := 0.12
## ストライクの武器が敵まで突き出して戻るまでの秒数
const THRUST_TIME := 0.16
## 薙ぐ武器がプレイヤーの周りを1周する秒数
const SWEEP_TIME := 0.16
## 武器の絵は攻撃したときだけ出す（このゲームはスキルで戦うので、Brotato のように常には浮かべない）。
## 射撃の武器を撃ってから消えるまでの秒数と、終わりぎわに薄くなっていく秒数
const WEAPON_SHOW_TIME := 0.3
const WEAPON_FADE_TIME := 0.1
## 回転斬りの三日月の軌跡: 尾が刃先から遅れる秒数（軌跡の長さ）、刃先の側の太さ（アリーナの座標）、色
const SLASH_TRAIL_LAG := 0.08
const SLASH_TRAIL_WIDTH := 80.0
const COLOR_SLASH := Color(1.0, 1.0, 1.0, 0.7)
const COLOR_SLASH_EDGE := Color("ffe6a0")
## 武器の絵の、前（狙う向き）にあたる向き。弓は弧の側（左）、ほかは上
const WEAPON_FORWARD := {"short_bow": Vector2.LEFT, "long_bow": Vector2.LEFT, "far_bow": Vector2.LEFT}
## 手触りの演出（Brotato のプレイ動画に倣う）
## 攻撃が当たった敵を白く光らせる秒数と、そのとき膨らませる割合
const HIT_FLASH_TIME := 0.08
## 演出を待たせる拍の線（music-shooter に倣う）。当たり（音・数字・光）は16分音符、倒れる（音・煙・破片）は8分音符。被弾などほかの音はすぐ鳴らす
const HIT_BEATS := 0.25
const DEATH_BEATS := 0.5
const BEAT_SOUNDS := {"hit": HIT_BEATS, "crit": HIT_BEATS, "kill": DEATH_BEATS, "pickup": HIT_BEATS}
## レア以上のドロップの光の柱が、現れてから伸びきるまでの秒数。レジェンダリーの柱は画面の上から落ちてくる
const PILLAR_GROW_TIME := 0.15
const HIT_SQUASH := 0.18
## 倒した敵から飛び散る破片の数・飛ぶ速さの範囲・消えるまでの秒数・減速（毎秒、速さの何倍が残るか）
const DEATH_PARTICLES := 9
const PARTICLE_SPEED := Vector2(90, 260)
const PARTICLE_LIFETIME := 0.45
const PARTICLE_DRAG := 0.02
const COLOR_BLOOD := Color("b3202a")
## 破片が止まったあとに地面に残る染み。数に上限があり、時間で薄くなる
const STAIN_LIMIT := 150
const STAIN_LIFETIME := 4.0
## 倒した瞬間に広がる白い煙
const PUFF_LIFETIME := 0.25
const COLOR_PUFF := Color(1, 1, 1, 0.85)
## プレイヤーが攻撃を受けたときの、赤い数字・放射状の線・HPバーの点滅の秒数
const HURT_NUMBER_LIFETIME := 0.6
const HURT_RAYS_TIME := 0.18
const HURT_BAR_FLASH_TIME := 0.2
const COLOR_HURT := Color("ff3b3b")
## ダメージの数字が出た瞬間の大きさの倍率（すぐに1に戻る）と、戻るまでの秒数
const NUMBER_POP := 1.6
const NUMBER_POP_TIME := 0.08
## 決着の演出で画面を暗くする濃さと、拾ったものがプレイヤーに吸い寄せられる秒数
const END_DIM := 0.35
const COLLECT_TIME := 0.45
## 飛び散っている破片 {position, velocity, color, size, age}・地面の染み {position, color, size, age}・煙 {position, radius, age}・プレイヤーの頭上の赤い数字 {text, age}
var _particles: Array[Dictionary] = []
var _stains: Array[Dictionary] = []
var _puffs: Array[Dictionary] = []
var _hurt_numbers: Array[Dictionary] = []
## 破片の飛び方の乱数（見た目だけなので戦闘の乱数とは分ける）
var _fx_rng := RandomNumberGenerator.new()
## 地面の模様: {position, kind, size, angle}
var _ground: Array[Dictionary] = []
## プレイヤーの目の向き（最後に動いた向き）
var _facing := Vector2.RIGHT
## 決着してからの秒数。まだ決着していなければ -1
var _end_time := -1.0
var _finished_emitted := false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_route_bar = RouteBar.new()
	_route_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(_route_bar)
	skill_bar = SkillBar.new()
	skill_bar.show_bars = true
	# 戦闘中はクリックもドラッグも受けない。カーソルを合わせるとスキルの説明が出る（Main）
	skill_bar.interactive = false
	add_child(skill_bar)
	_ground = _make_ground()


func start(p_stage: Stage, p_level: PlayerLevel = null) -> void:
	stage = p_stage
	level = p_level if p_level != null else PlayerLevel.new()
	_damage_numbers.clear()
	_particles.clear()
	_stains.clear()
	_puffs.clear()
	_hurt_numbers.clear()
	_burst_rings.clear()
	_skill_effects.clear()
	_beats = BeatQueue.new(stage.clock, stage.beat_grid)
	_end_time = -1.0
	_finished_emitted = false
	_route_bar.current = stage.number
	_route_bar.time_left = stage.duration
	_update_skill_bar()
	queue_redraw()


## 進行中のウェーブを止める（開発用の操作でツリー画面に戻るとき）。
func stop() -> void:
	stage = null


func _physics_process(delta: float) -> void:
	if stage == null:
		return
	if stage.state == Stage.State.PLAYING:
		var direction := _input_direction()
		if direction != Vector2.ZERO:
			_facing = direction.normalized()
		stage.step(delta, direction)
		_play_sounds()
		_route_bar.time_left = stage.duration - stage.time
		if stage.state != Stage.State.PLAYING:
			_end_time = 0.0
	else:
		_end_time += delta
		if _end_time >= END_DELAY and not _finished_emitted:
			_finished_emitted = true
			# 受け取った側がその場で stop（stage を null に）することがあるので、ここで終える
			finished.emit(stage)
			return
	_update_effects(delta)
	_update_burst_rings(delta)
	_update_skill_effects(delta)
	_update_skill_bar()
	queue_redraw()


## 画面の下のスキルバーに、スキル列の溜まり具合と、HP・EXP を写す。
func _update_skill_bar() -> void:
	var entries := []
	for i in stage.skills.size():
		var next := i == stage.skill_index
		entries.append({"skill": stage.skills[i], "weapon": Skills.WEAPON_SKILLS.has(stage.skills[i]),
			"charge": stage.skill_charge() if next else 0.0, "active": next, "pulse": stage.skill_pulse(i)})
	skill_bar.entries = entries
	skill_bar.hp = stage.player_hp
	skill_bar.max_hp = stage.player_max_hp
	skill_bar.hp_flash = _since_player_hit() < HURT_BAR_FLASH_TIME
	var preview := level.preview(stage.exp)
	skill_bar.level = preview["level"]
	skill_bar.exp_ratio = preview["ratio"]
	# 画面の下の中央に置く
	skill_bar.size = skill_bar.get_minimum_size()
	skill_bar.position = Vector2((size.x - skill_bar.size.x) / 2.0, size.y - skill_bar.size.y - SKILL_BAR_MARGIN)
	skill_bar.queue_redraw()


func _play_sounds() -> void:
	for event in stage.take_events():
		var beats := _sound_beats(event)
		if beats > 0.0:
			_beats.add({"type": "sound", "name": event}, beats)
		elif sound != null:
			sound.play(event)


## 効果音 event を待たせる拍の線（待たせないなら 0）。続けて拾うクレジットの音（coin_0 など）も16分音符に乗せる
func _sound_beats(event: String) -> float:
	if event.begins_with("coin_"):
		return HIT_BEATS
	return BEAT_SOUNDS.get(event, 0.0)


## レア以上のドロップの光の柱の伸び具合（0〜1）。現れる前は 0
func pillar(drop: StageDrop) -> float:
	if not stage.is_revealed(drop):
		return 0.0
	if drop.reveal_at == -INF:
		return 1.0
	return clampf((stage.clock.time() - drop.reveal_at) / PILLAR_GROW_TIME, 0.0, 1.0)


## 待たせている演出のうち、拍の線が来たものを出す。ウェーブが終わったら、時計が止まるので残りもすべて出す
func _release_beats() -> void:
	if not _beats.uses(stage.clock, stage.beat_grid):
		# 曲が替わった。待っていたものは今出して、新しい時計で数え直す
		_play_beat_items(_beats.take_all())
		_beats = BeatQueue.new(stage.clock, stage.beat_grid)
	_play_beat_items(_beats.take_due() if stage.state == Stage.State.PLAYING else _beats.take_all())


func _play_beat_items(items: Array) -> void:
	for item: Dictionary in items:
		match item["type"]:
			"sound":
				if sound != null:
					sound.play(item["name"])
			"number":
				_damage_numbers.append(item["number"])
			"death":
				_add_death(item["death"])


## 倒れる演出を待っている敵の数
func dying_count() -> int:
	return _beats.pending().filter(func(item: Dictionary): return item["type"] == "death").size()


## 決着後の演出で出す見出し。決着していなければ ""。
func ending_text() -> String:
	if stage == null or _end_time < 0.0:
		return ""
	return "ウェーブクリア！" if stage.state == Stage.State.CLEARED else "力尽きた…"


func _update_burst_rings(delta: float) -> void:
	for ring in _burst_rings:
		ring["age"] += delta
	_burst_rings = _burst_rings.filter(func(r: Dictionary): return r["age"] < BURST_LIFETIME)
	for center in stage.take_bursts():
		# 回避・被弾で自分の位置に出た衝撃波は、動いても自分に付いていく
		_burst_rings.append({"position": center, "follow": center.is_equal_approx(stage.player_position), "age": 0.0})


func _ring_center(ring: Dictionary) -> Vector2:
	return stage.player_position if ring["follow"] else ring["position"]


func _update_skill_effects(delta: float) -> void:
	for effect in _skill_effects:
		effect["age"] += delta
	_skill_effects = _skill_effects.filter(func(e: Dictionary): return e["age"] < SKILL_EFFECT_LIFETIME)
	for cast in stage.take_casts():
		_skill_effects.append({"cast": cast, "age": 0.0})


## 叩きつけと剣の薙ぎは広がる輪、狙うスキルは自分から敵への線、骨砕きの衝撃波は大きな輪。
func _draw_skill_effects(view_scale: float) -> void:
	for effect in _skill_effects:
		var cast: Dictionary = effect["cast"]
		var t: float = effect["age"] / SKILL_EFFECT_LIFETIME
		var color: Color = SKILL_COLORS[cast["skill"]]
		var origin := to_screen(_effect_origin(cast))
		# 回転斬りは輪ではなく三日月の軌跡で見せる（_draw_slash_trails）
		if cast.has("radius") and cast["skill"] != "spin_slash":
			var radius: float = cast["radius"] * view_scale * lerpf(0.5, 1.0, sqrt(t))
			draw_circle(origin, radius, Color(color, 0.25 * (1.0 - t)))
			draw_arc(origin, radius, 0.0, TAU, 48, Color(color, 1.0 - t), 4.0, true)
		for target: Vector2 in cast["targets"]:
			var width := (6.0 if cast.get("combo", false) or cast["skill"] == "shatter" else 3.0) * (1.0 - t)
			draw_line(origin, to_screen(target), Color(color, 0.9 * (1.0 - t)), maxf(width, 1.0), true)
		for center: Vector2 in cast["bursts"]:
			var burst: float = cast.get("burst_radius", Skills.SHATTER_BURST_RADIUS) * view_scale * lerpf(0.3, 1.0, sqrt(t))
			draw_circle(to_screen(center), burst, Color(color, 0.35 * (1.0 - t)))
			draw_arc(to_screen(center), burst, 0.0, TAU, 40, Color(Color.WHITE, 1.0 - t), 5.0, true)


## スキルの演出の起点。叩きつけの輪や狙う線は自分から出るので、撃った位置ではなく今のプレイヤーの位置に付いていく。
func _effect_origin(_cast: Dictionary) -> Vector2:
	return stage.player_position


func _draw_burst_rings(view_scale: float) -> void:
	for ring in _burst_rings:
		var t: float = ring["age"] / BURST_LIFETIME
		var radius := Stage.BURST_RADIUS * view_scale * lerpf(0.4, 1.0, t)
		var center := to_screen(_ring_center(ring))
		draw_circle(center, radius, Color(COLOR_BURST, 0.2 * (1.0 - t)))
		draw_arc(center, radius, 0.0, TAU, 40, Color(COLOR_BURST, 1.0 - t), 3.0, true)


## ダメージの数字・破片・染み・煙・プレイヤーの頭上の数字を delta 秒進め、戦闘で新しく起きた分を足す。
func _update_effects(delta: float) -> void:
	for number in _damage_numbers:
		number["age"] += delta
	_damage_numbers = _damage_numbers.filter(func(n: Dictionary): return n["age"] < DAMAGE_NUMBER_LIFETIME)
	for hit in stage.take_hits():
		_beats.add({"type": "number", "number": {"position": hit["position"], "text": str(maxi(roundi(hit["damage"]), 1)), "crit": hit["crit"], "age": 0.0}}, HIT_BEATS)
	for particle in _particles:
		particle["age"] += delta
		particle["position"] += particle["velocity"] * delta
		particle["velocity"] *= pow(PARTICLE_DRAG, delta)
		if particle["age"] >= PARTICLE_LIFETIME and particle.get("stain", false):
			_stains.append({"position": particle["position"], "color": particle["color"], "size": particle["size"], "age": 0.0})
	_particles = _particles.filter(func(p: Dictionary): return p["age"] < PARTICLE_LIFETIME)
	for stain in _stains:
		stain["age"] += delta
	_stains = _stains.filter(func(s: Dictionary): return s["age"] < STAIN_LIFETIME)
	if _stains.size() > STAIN_LIMIT:
		_stains = _stains.slice(_stains.size() - STAIN_LIMIT)
	for puff in _puffs:
		puff["age"] += delta
	_puffs = _puffs.filter(func(p: Dictionary): return p["age"] < PUFF_LIFETIME)
	for number in _hurt_numbers:
		number["age"] += delta
	_hurt_numbers = _hurt_numbers.filter(func(n: Dictionary): return n["age"] < HURT_NUMBER_LIFETIME)
	for death in stage.take_deaths():
		_beats.add({"type": "death", "death": death}, DEATH_BEATS)
	_release_beats()
	for damage in stage.take_hurts():
		_hurt_numbers.append({"text": "-%d" % maxi(roundi(damage), 1), "age": 0.0})


## 倒した敵の所に白い煙を出し、血と敵の色の破片を飛び散らせる。1つの破片だけ、止まったあとに染みを残す。
func _add_death(death: Dictionary) -> void:
	_puffs.append({"position": death["position"], "radius": death["radius"], "age": 0.0})
	for i in DEATH_PARTICLES:
		var velocity := Vector2.from_angle(_fx_rng.randf() * TAU) * _fx_rng.randf_range(PARTICLE_SPEED.x, PARTICLE_SPEED.y)
		var color: Color = COLOR_BLOOD if i % 3 != 0 else ENEMY_COLORS[death["kind"]].darkened(0.2)
		_particles.append({"position": death["position"], "velocity": velocity, "color": color,
			"size": _fx_rng.randf_range(3.5, 6.5), "age": 0.0, "stain": i == 0})


func particle_count() -> int:
	return _particles.size()


func stain_count() -> int:
	return _stains.size()


func hurt_numbers() -> Array[Dictionary]:
	return _hurt_numbers


## 攻撃が当たった敵を白く光らせる強さ（0〜1）。当たった時刻のあとの16分音符の線から HIT_FLASH_TIME 秒だけ光る
func hit_flash(enemy: StageEnemy) -> float:
	if enemy.hit_at < 0.0:
		return 0.0
	var now := stage.clock.time()
	# 当たった時刻を曲の時計で表す（ウェーブの時刻と曲の時計は同じ速さで進む）
	var hit_time := now - (stage.time - enemy.hit_at)
	var since := now - BeatQueue.line_time(stage.beat_grid, hit_time, HIT_BEATS)
	return 1.0 if since >= -0.0001 and since < HIT_FLASH_TIME else 0.0


## プレイヤーが攻撃を受けてからの秒数。受けていなければ INF
func _since_player_hit() -> float:
	return stage.time - stage.player_hit_at if stage.player_hit_at >= 0.0 else INF


func _draw_stains(view_scale: float) -> void:
	for stain in _stains:
		var alpha: float = 0.55 * (1.0 - stain["age"] / STAIN_LIFETIME)
		_draw_ellipse(to_screen(stain["position"]), Vector2(1.6, 1.1) * stain["size"] * view_scale, Color(stain["color"], alpha))


func _draw_particles(view_scale: float) -> void:
	for particle in _particles:
		var t: float = particle["age"] / PARTICLE_LIFETIME
		_draw_disc(to_screen(particle["position"]), particle["size"] * view_scale * (1.0 - 0.4 * t), particle["color"])
	for puff in _puffs:
		var t: float = puff["age"] / PUFF_LIFETIME
		var radius: float = puff["radius"] * view_scale * lerpf(0.9, 1.8, sqrt(t))
		_draw_disc(to_screen(puff["position"]), radius, Color(COLOR_PUFF, COLOR_PUFF.a * (1.0 - t)))


## 攻撃を受けた瞬間に、プレイヤーから白い線を放射状に出し、頭上に赤い数字を出す。
func _draw_hurt(player: Vector2, view_scale: float) -> void:
	var since := _since_player_hit()
	if since < HURT_RAYS_TIME:
		var t := since / HURT_RAYS_TIME
		for i in 8:
			var direction := Vector2.from_angle(TAU * i / 8.0 + 0.3)
			var inner := (Stage.PLAYER_RADIUS + 4.0 + 18.0 * t) * view_scale
			var outer := (Stage.PLAYER_RADIUS + 16.0 + 26.0 * t) * view_scale
			draw_line(player + direction * inner, player + direction * outer, Color(1, 1, 1, 1.0 - t), 3.0 * (1.0 - t) + 1.0)
	var font := ThemeDB.fallback_font
	for number in _hurt_numbers:
		var t: float = number["age"] / HURT_NUMBER_LIFETIME
		var color := Color(COLOR_HURT, clampf((1.0 - t) * 3.0, 0.0, 1.0))
		var position := player + Vector2(-30, -Stage.PLAYER_RADIUS * view_scale - 12.0 - 22.0 * t)
		var font_size := roundi(24 * _pop(number["age"]))
		draw_string_outline(font, position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 60, font_size, 5, Color(COLOR_OUTLINE, color.a))
		draw_string(font, position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 60, font_size, color)


## 出た直後だけ大きく、すぐに1に戻る倍率
func _pop(age: float) -> float:
	return lerpf(NUMBER_POP, 1.0, clampf(age / NUMBER_POP_TIME, 0.0, 1.0))


## 決着の演出: 画面を少し暗くし、自動で拾ったクレジットとアイテムをプレイヤーへ吸い寄せる。
func _draw_end_effects(view_scale: float) -> void:
	if _end_time < 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, END_DIM * clampf(_end_time / 0.3, 0.0, 1.0)))
	if stage.state != Stage.State.CLEARED or _end_time >= COLLECT_TIME:
		return
	var t := _end_time / COLLECT_TIME
	for position in stage.collected:
		var at := to_screen(position.lerp(stage.player_position, t * t))
		_draw_disc(at, 6.0 * view_scale, COLOR_OUTLINE)
		_draw_disc(at, 4.5 * view_scale, COLOR_COIN)


func _unhandled_input(event: InputEvent) -> void:
	# ツリー画面の F3 を横取りしない
	if is_inside_tree() and not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		debug_visible = not debug_visible
		queue_redraw()
		if is_inside_tree():
			get_viewport().set_input_as_handled()


## デバッグ表示の文章。
func debug_lines() -> Array[String]:
	var counts := {}
	for kind in StageEnemy.KINDS:
		counts[kind] = 0
	for enemy in stage.enemies:
		counts[enemy.kind] += 1
	var alive := PackedStringArray()
	for kind in counts:
		alive.append("%s %d" % [KIND_LABELS[kind], counts[kind]])
	var weights := PackedStringArray()
	var kind_weights := Stage.kind_weights(stage.number)
	for kind in kind_weights:
		weights.append("%s %.2f" % [KIND_LABELS[kind], kind_weights[kind]])
	return [
		"デバッグ（F3）　ウェーブ %d　%.1f / %.0f 秒" % [stage.number, stage.time, stage.duration],
		"毎秒の湧く数 %.2f（始め %.2f → 終わり %.2f）" % [stage.spawn_rate(stage.time), stage.spawn_rate(0.0), stage.spawn_rate(stage.duration)],
		"湧いた数 %d（予定 %.1f / ウェーブ全体 %.1f）" % [stage.spawned, stage.expected_spawns(stage.time), stage.expected_spawns(stage.duration)],
		"画面上の敵 %d（%s）" % [stage.enemies.size(), "　".join(alive)],
		"種類の重み %s" % "　".join(weights),
		"必要 DPM %d（総HP %d）" % [roundi(Stage.required_dpm(stage.number)), roundi(stage.expected_hp(stage.duration))],
		"湧いたHP %d（画面上 %d）　DPM %d（敵5体なら %d）" % [roundi(stage.spawned_hp), roundi(_alive_hp()), roundi(stage.dpm()), roundi(stage.dpm(5))],
	]


func _alive_hp() -> float:
	var total := 0.0
	for enemy in stage.enemies:
		total += maxf(enemy.hp, 0.0)
	return total


## 入力マップを増やさずに済むよう、キーを直接見る。
func _input_direction() -> Vector2:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direction.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direction.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direction.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direction.y += 1
	return direction


## 画面の高さに映すアリーナの長さ。Brotato に倣い、プレイヤーが画面の高さの7%ほどの大きさに映るようにする
const VIEW_HEIGHT := 450.0


func _view_scale() -> float:
	return maxf(size.y / VIEW_HEIGHT, 0.01)


## カメラが見ているアリーナの位置（画面の中央に映る）。プレイヤーを追い、アリーナの端では外側を映さないよう止まる。
## アリーナが画面より小さい向きは、アリーナの中央に固定する
func camera_position() -> Vector2:
	var half := size / _view_scale() / 2.0
	var camera := stage.player_position
	for axis in 2:
		if Stage.ARENA_SIZE[axis] <= half[axis] * 2.0:
			camera[axis] = Stage.ARENA_SIZE[axis] / 2.0
		else:
			camera[axis] = clampf(camera[axis], half[axis], Stage.ARENA_SIZE[axis] - half[axis])
	return camera


func to_screen(arena_pos: Vector2) -> Vector2:
	return size / 2.0 + (arena_pos - camera_position()) * _view_scale()


## 毎回同じ模様になるよう、乱数のシードを固定して決める。
func _make_ground() -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216
	var result: Array[Dictionary] = []
	for i in GROUND_DECORATIONS:
		result.append({
			# 模様がアリーナの枠の外にはみ出さないよう、端から少し内側に置く
			"position": Vector2(rng.randf_range(20.0, Stage.ARENA_SIZE.x - 20.0), rng.randf_range(20.0, Stage.ARENA_SIZE.y - 20.0)),
			"kind": "rock" if rng.randf() < 0.55 else "grass",
			"size": rng.randf_range(4.0, 9.0),
			"angle": rng.randf_range(-0.4, 0.4),
		})
	return result


func _draw() -> void:
	if stage == null:
		return
	var view_scale := _view_scale()
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_OUTSIDE)
	var arena := Rect2(to_screen(Vector2.ZERO), Stage.ARENA_SIZE * view_scale)
	draw_rect(arena, COLOR_ARENA)
	_draw_ground(view_scale)
	_draw_stains(view_scale)
	draw_rect(arena, COLOR_ARENA_BORDER, false, 4.0)

	var player := to_screen(stage.player_position)
	_draw_range(player, stage.attack_range() * view_scale, arena)
	for coin in stage.coins:
		var coin_center := to_screen(coin)
		_draw_disc(coin_center, 6.0 * view_scale, COLOR_OUTLINE)
		_draw_disc(coin_center, 4.5 * view_scale, COLOR_COIN)
	for drop in stage.drops:
		_draw_drop(drop, view_scale)
	_draw_walls(view_scale)
	for enemy in stage.enemies:
		_draw_enemy(enemy, view_scale)
	_draw_despawned(view_scale)
	_draw_dying(view_scale)
	_draw_particles(view_scale)
	_draw_burst_rings(view_scale)
	_draw_skill_effects(view_scale)
	_draw_slash_trails(view_scale)
	_draw_player(player, view_scale)
	_draw_weapons()
	_draw_hurt(player, view_scale)
	for projectile in stage.enemy_projectiles:
		var center := to_screen(projectile.position)
		_draw_disc(center, (Stage.ENEMY_PROJECTILE_RADIUS + 2.0) * view_scale, COLOR_OUTLINE)
		_draw_disc(center, Stage.ENEMY_PROJECTILE_RADIUS * view_scale, COLOR_ENEMY_PROJECTILE)
	for projectile in stage.projectiles:
		var tip := to_screen(projectile.position)
		# 進行方向に短い尾を引いて、飛んでいる向きが分かるようにする
		var tail := tip - projectile.velocity.normalized() * 10.0 * view_scale
		draw_line(tail, tip, COLOR_PROJECTILE, Stage.PROJECTILE_RADIUS * view_scale)
		_draw_disc(tip, Stage.PROJECTILE_RADIUS * view_scale, COLOR_PROJECTILE)
	_draw_damage_numbers()
	_draw_end_effects(view_scale)
	_draw_hud()
	if debug_visible:
		_draw_debug()
	_draw_ending()


func _draw_ground(view_scale: float) -> void:
	for deco in _ground:
		var center := to_screen(deco["position"])
		var s: float = deco["size"] * view_scale
		if deco["kind"] == "rock":
			_draw_ellipse(center, Vector2(s, s * 0.65), COLOR_ROCK)
		else:
			for i in 3:
				var angle: float = deco["angle"] + (i - 1) * 0.45
				draw_line(center, center + Vector2.UP.rotated(angle) * s * 1.4, COLOR_GRASS, 2.0)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_texture_rect(RoundTexture.disc(), Rect2(center - radius, radius * 2.0), false, color)


## 塗った円。数が多いので、draw_circle ではなく画像で描く（RoundTexture）。
func _draw_disc(center: Vector2, radius: float, color: Color) -> void:
	_draw_ellipse(center, Vector2.ONE * radius, color)


## 射程の円は、アリーナの外にはみ出す部分を切り取って描く。
func _draw_range(center: Vector2, radius: float, arena: Rect2) -> void:
	var circle := PackedVector2Array()
	for i in 64:
		circle.append(center + Vector2.from_angle(TAU * i / 64.0) * radius)
	var rect := PackedVector2Array([arena.position, Vector2(arena.end.x, arena.position.y), arena.end, Vector2(arena.position.x, arena.end.y)])
	for polygon in Geometry2D.intersect_polygons(circle, rect):
		draw_colored_polygon(polygon, COLOR_RANGE)


## とげの壁の板。暗い縁の付いた木の板を描き、輪の内側の面にだけとげを並べる
func _draw_walls(view_scale: float) -> void:
	for wall in stage.walls:
		var normal: Vector2 = wall["normal"]
		var along: Vector2 = normal.orthogonal() * wall["length"] / 2.0
		var across := normal * Skills.THORN_WALL_THICKNESS / 2.0
		var center: Vector2 = wall["position"]
		var board := PackedVector2Array([to_screen(center - along - across), to_screen(center + along - across),
			to_screen(center + along + across), to_screen(center - along + across)])
		for i in WALL_SPIKES:
			# 内側の面から、原点に向けてとげを出す
			var base := center - across + along * lerpf(-0.8, 0.8, (i + 0.5) / WALL_SPIKES)
			var side := normal.orthogonal() * WALL_SPIKE_WIDTH / 2.0
			var spike := PackedVector2Array([to_screen(base - side), to_screen(base - normal * WALL_SPIKE_LENGTH), to_screen(base + side)])
			draw_colored_polygon(spike, COLOR_WALL_SPIKE)
			draw_polyline(spike, COLOR_OUTLINE, 1.5, true)
		draw_colored_polygon(board, COLOR_WALL)
		board.append(board[0])
		draw_polyline(board, COLOR_OUTLINE, 2.5 * view_scale, true)


func _draw_player(center: Vector2, view_scale: float) -> void:
	var radius := Stage.PLAYER_RADIUS * view_scale
	_draw_disc(center, radius + 2.5, COLOR_OUTLINE)
	_draw_disc(center, radius, COLOR_PLAYER.lerp(Color.WHITE, 0.8) if _since_player_hit() < HIT_FLASH_TIME * 1.5 else COLOR_PLAYER)
	_draw_eyes(center, radius, _facing)


## index 番目の武器の絵を描く変換。絵の中心を武器の位置に置き、前を狙う向きに回し、撃った直後は手前に引く。
## 絵は1マス WEAPON_CELL の大きさで描いて縮める。
func weapon_transform(index: int) -> Transform2D:
	var id: String = stage.weapons[index].get("base_id", "")
	var cells: Vector2 = Vector2(ItemGenerator.find_base(id).get("size", Vector2i.ONE))
	var shrink := WEAPON_LENGTH * _view_scale() / (maxf(cells.x, cells.y) * WEAPON_CELL)
	var aim: Vector2 = stage.weapon_aims[index]
	var since: float = stage.time - stage.weapon_fired_at[index]
	var offset := 0.0
	var center := stage.weapon_position(index)
	if stage.weapon_fired_at[index] >= 0.0:
		if stage.weapon_sweeping[index]:
			# プレイヤーの周りを1周して戻る
			var t := clampf(since / SWEEP_TIME, 0.0, 1.0)
			if t < 1.0:
				center = stage.player_position
				aim = aim.rotated(TAU * t)
				offset = Stage.WEAPON_DISTANCE + stage.weapons[index]["range"] * 0.5 * sin(PI * t)
		elif Skills.is_melee(stage.weapons[index].get("skill", "shot")):
			# 打った敵まで突き出して戻る（Brotato の近接武器に倣う）
			offset = stage.weapon_reach[index] * sin(PI * clampf(since / THRUST_TIME, 0.0, 1.0))
		else:
			offset = -WEAPON_KICK * clampf(1.0 - since / WEAPON_KICK_TIME, 0.0, 1.0)
	var origin := to_screen(center + aim * offset)
	var forward: Vector2 = WEAPON_FORWARD.get(id, Vector2.UP)
	return Transform2D(aim.angle() - forward.angle(), Vector2.ONE * shrink, 0.0, origin)


## 回転斬りの軌跡が、振り始めから since 秒のときにかかる角度の範囲（狙った向きから測る）。x が尾、y が刃先。
## 刃先は SWEEP_TIME で1周し、尾は SLASH_TRAIL_LAG 遅れて追う。x == y なら何も描かない
static func slash_trail(since: float) -> Vector2:
	var head := TAU * clampf(since / SWEEP_TIME, 0.0, 1.0)
	var tail := TAU * clampf((since - SLASH_TRAIL_LAG) / SWEEP_TIME, 0.0, 1.0)
	return Vector2(tail, head)


## 回転斬りの三日月の軌跡。外側は届く範囲（射程）の弧で、刃先の側が太く、尾に向かって細くなる。
## 尾が追いつくにつれて薄くなる
func _draw_slash_trails(view_scale: float) -> void:
	for i in stage.weapons.size():
		if not stage.weapon_sweeping[i] or stage.weapon_fired_at[i] < 0.0:
			continue
		var trail := slash_trail(stage.time - stage.weapon_fired_at[i])
		if trail.y - trail.x < 0.01:
			continue
		var start: float = stage.weapon_aims[i].angle()
		var center := to_screen(stage.player_position)
		var outer: float = stage.weapons[i]["range"] * view_scale
		var width := minf(SLASH_TRAIL_WIDTH * view_scale, outer * 0.5)
		var fade := 1.0 - trail.x / TAU
		var steps := maxi(int((trail.y - trail.x) / 0.08), 4)
		var edge := PackedVector2Array()
		var inner := PackedVector2Array()
		for step in steps + 1:
			var u := float(step) / steps
			var angle := start + lerpf(trail.x, trail.y, u)
			var direction := Vector2.from_angle(angle)
			edge.append(center + direction * outer)
			# 刃先（u = 1）で太く、尾（u = 0）で細い
			inner.append(center + direction * (outer - width * u * u))
		var crescent := edge.duplicate()
		inner.reverse()
		crescent.append_array(inner)
		draw_colored_polygon(crescent, Color(COLOR_SLASH, COLOR_SLASH.a * fade))
		draw_polyline(edge, Color(COLOR_SLASH_EDGE, fade), 3.0 * view_scale, true)


## index 番目の武器の絵の濃さ。攻撃したときだけ出し、射撃は WEAPON_SHOW_TIME、突きと薙ぎは動きの間だけ出して、
## 終わりぎわに薄くする。まだ攻撃していなければ 0
func weapon_alpha(index: int) -> float:
	if stage.weapon_fired_at[index] < 0.0:
		return 0.0
	var since: float = stage.time - stage.weapon_fired_at[index]
	var shown := WEAPON_SHOW_TIME
	if stage.weapon_sweeping[index]:
		shown = SWEEP_TIME
	elif Skills.is_melee(stage.weapons[index].get("skill", "shot")):
		shown = THRUST_TIME
	var fade := minf(WEAPON_FADE_TIME, shown * 0.5)
	return clampf((shown - since) / fade, 0.0, 1.0)


## 攻撃した武器を、自分と狙う敵を結ぶ線の上に、敵の方へ向けて出す。
func _draw_weapons() -> void:
	for i in stage.weapons.size():
		var id: String = stage.weapons[i].get("base_id", "")
		var alpha := weapon_alpha(i)
		if id == "" or alpha <= 0.0:
			continue
		var cells := Vector2(ItemGenerator.find_base(id)["size"]) * WEAPON_CELL
		draw_set_transform_matrix(weapon_transform(i))
		ItemGlyph.draw(self, id, Rect2(-cells / 2.0, cells), alpha)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 白目と黒目。黒目は looking の向きに寄せる。
func _draw_eyes(center: Vector2, radius: float, looking: Vector2) -> void:
	var side := Vector2(-looking.y, looking.x)
	for side_sign: float in [-1.0, 1.0]:
		var eye: Vector2 = center + looking * radius * 0.35 + side * side_sign * radius * 0.35
		_draw_disc(eye, radius * 0.26, Color.WHITE)
		_draw_disc(eye + looking * radius * 0.1, radius * 0.13, COLOR_OUTLINE)


func _draw_enemy(enemy: StageEnemy, view_scale: float) -> void:
	var center := to_screen(enemy.position)
	var flash := hit_flash(enemy)
	var radius := enemy.radius * view_scale * (1.0 + HIT_SQUASH * flash)
	var color: Color = ENEMY_COLORS[enemy.kind]
	var blind := enemy.statuses.has("blind")
	# 盲目ならうろついている向き、そうでなければプレイヤーを見る
	var looking := enemy.wander_direction if blind and enemy.wander_direction != Vector2.ZERO \
		else enemy.position.direction_to(stage.player_position)
	if enemy.action == "windup":
		# 突進の溜め: 進む先を赤く示し、震わせる
		var reach := Stage.CHARGE_SPEED * Stage.CHARGE_DURATION * view_scale
		draw_line(center, center + enemy.dash_direction * reach, COLOR_CHARGE_WARNING, radius * 2.0)
		center += Vector2(sin(enemy.action_timer * 90.0), cos(enemy.action_timer * 70.0)) * 2.0 * view_scale
		color = color.lerp(Color.WHITE, 0.5 * (1.0 - enemy.action_timer / Stage.CHARGE_WINDUP))
		looking = enemy.dash_direction
	if blind:
		color = color.lerp(COLOR_BLIND, 0.6)
	_draw_disc(center, radius + 2.5, COLOR_OUTLINE)
	match enemy.kind:
		"charger":
			# 頭の角
			var side := Vector2(-looking.y, looking.x)
			for side_sign: float in [-1.0, 1.0]:
				var base := center + looking * radius * 0.5 + side * side_sign * radius * 0.6
				var horn := COLOR_OUTLINE.lerp(color, 0.3)
				draw_primitive(PackedVector2Array([base - side * side_sign * radius * 0.3, base + side * side_sign * radius * 0.25,
					base + (looking * 0.9 + side * side_sign * 0.5) * radius * 0.8]), PackedColorArray([horn, horn, horn]), PackedVector2Array())
		"shooter":
			# 砲身
			draw_line(center, center + looking * radius * 1.5, COLOR_OUTLINE, radius * 0.7)
			draw_line(center, center + looking * radius * 1.4, color.darkened(0.3), radius * 0.45)
	_draw_disc(center, radius, color.lerp(Color.WHITE, 0.9 * flash))
	_draw_eyes(center, radius, looking)
	if blind:
		var font := ThemeDB.fallback_font
		var mark := center + Vector2(-radius, -radius - 6.0)
		draw_string_outline(font, mark, "?", HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 18, 4, COLOR_OUTLINE)
		draw_string(font, mark, "?", HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 18, Color.WHITE)
	if enemy.statuses.has("poison"):
		var outer := Vector2.ONE * (radius + 5.0)
		draw_texture_rect(RoundTexture.ring(), Rect2(center - outer, outer * 2.0), false, COLOR_POISON)
	if enemy.statuses.has("stun"):
		# スタン: 黄色の×印
		var s := radius * 0.55
		draw_line(center + Vector2(-s, -s), center + Vector2(s, s), COLOR_BREAK, 3.0)
		draw_line(center + Vector2(s, -s), center + Vector2(-s, s), COLOR_BREAK, 3.0)
	if enemy.statuses.has("mark"):
		# 烙印: 頭の上の赤い菱形
		var top := center + Vector2(0, -radius - 14.0)
		var d := 6.0
		var mark := PackedVector2Array([top + Vector2(0, -d), top + Vector2(d, 0), top + Vector2(0, d), top + Vector2(-d, 0)])
		draw_colored_polygon(mark, COLOR_BRAND)
		draw_polyline(mark + PackedVector2Array([mark[0]]), COLOR_OUTLINE, 1.5)
	if enemy.hp < enemy.max_hp:
		var top_left := center + Vector2(-radius, -radius - 8.0)
		draw_rect(Rect2(top_left, Vector2(radius * 2.0, 4.0)), COLOR_ENEMY_HP_BACK)
		draw_rect(Rect2(top_left, Vector2(radius * 2.0 * clampf(enemy.hp / enemy.max_hp, 0.0, 1.0), 4.0)), COLOR_ENEMY_HP)


## 落ちているアイテム。PoE のように、レアリティの色の名前を黒い札に乗せて上に出す。
## レア以上は光の柱を立てて目立たせる。
func _draw_drop(drop: StageDrop, view_scale: float) -> void:
	var center := to_screen(drop.position)
	var color: Color = Item.RARITY_COLORS[drop.item.rarity]
	if not stage.is_revealed(drop):
		# 現れる前は、地面に小さな光る点だけを出す（何が出たかはまだ見せない）
		_draw_disc(center, 3.0 * view_scale, Color(1, 1, 1, 0.9))
		draw_arc(center, 6.0 * view_scale, 0.0, TAU, 16, Color(1, 1, 1, 0.4), 1.5)
		return
	if drop.item.rarity in Stage.ANNOUNCED_RARITIES:
		_draw_pillar(drop, center, color, view_scale)
	var s := 7.0 * view_scale
	var diamond := PackedVector2Array([center + Vector2(0, -s), center + Vector2(s, 0), center + Vector2(0, s), center + Vector2(-s, 0)])
	draw_colored_polygon(diamond, color)
	draw_polyline(diamond + PackedVector2Array([diamond[0]]), COLOR_OUTLINE, 2.0)
	var font := ThemeDB.fallback_font
	var font_size := 14
	var text := drop.item.base_name
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var label := Rect2(center + Vector2(-text_size.x / 2.0 - 4, -s - 8 - text_size.y), text_size + Vector2(8, 4))
	draw_rect(label, COLOR_LABEL_BACK)
	draw_rect(label, color, false, 1.0)
	draw_string(font, label.position + Vector2(4, text_size.y - 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## ドロップの光の柱。エピック以上は太く、レジェンダリーは画面の上から落ちてきて地面に届く
func _draw_pillar(drop: StageDrop, center: Vector2, color: Color, view_scale: float) -> void:
	var grow := pillar(drop)
	var width: float = {"rare": 8.0, "epic": 12.0, "legendary": 16.0}[drop.item.rarity] * view_scale
	var beam := Color(color, 0.25 if drop.item.rarity == "rare" else 0.35)
	if drop.item.rarity == "legendary":
		var bottom := lerpf(0.0, center.y, grow)
		draw_rect(Rect2(center.x - width / 2.0, 0.0, width, bottom), beam)
		if grow >= 1.0:
			# 地面に届いたら、根もとに光の輪を出す
			draw_arc(center, width, 0.0, TAU, 24, Color(color, 0.6), 2.0)
		return
	var height := 90.0 * view_scale * grow
	draw_rect(Rect2(center.x - width / 2.0, center.y - height, width, height), beam)


## 倒れる演出を待っている敵。倒した所に、白く光った姿で残す
func _draw_dying(view_scale: float) -> void:
	for item: Dictionary in _beats.pending():
		if item["type"] != "death":
			continue
		var death: Dictionary = item["death"]
		var center := to_screen(death["position"])
		var radius: float = death["radius"] * view_scale
		_draw_disc(center, radius + 2.5, COLOR_OUTLINE)
		_draw_disc(center, radius, ENEMY_COLORS[death["kind"]].lerp(Color.WHITE, 0.85))


## クリアで消した敵。縮みながら薄くなり、白い輪が広がって消える。
func _draw_despawned(view_scale: float) -> void:
	if _end_time < 0.0 or _end_time >= DESPAWN_TIME:
		return
	var t := _end_time / DESPAWN_TIME
	for enemy in stage.despawned:
		var center := to_screen(enemy.position)
		var radius := enemy.radius * view_scale
		_draw_disc(center, radius * (1.0 - t), Color(ENEMY_COLORS[enemy.kind], 1.0 - t))
		draw_arc(center, radius * (1.0 + t), 0.0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - t)), 2.0)


## 決着後の見出し。最初に少し大きく出てから落ち着く。
func _draw_ending() -> void:
	var text := ending_text()
	if text == "":
		return
	var font := ThemeDB.fallback_font
	var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - _end_time / 0.2)
	var font_size := roundi(64 * pop)
	var color := COLOR_CLEAR if stage.state == Stage.State.CLEARED else COLOR_FAILED
	var position := Vector2(0, size.y * 0.45 + font_size * 0.35)
	draw_string_outline(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 10, COLOR_OUTLINE)
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)


## 当たった位置から浮き上がり、消える直前に薄くなる。クリティカルは黄色で大きく出す。
func _draw_damage_numbers() -> void:
	var font := ThemeDB.fallback_font
	for number in _damage_numbers:
		var t: float = number["age"] / DAMAGE_NUMBER_LIFETIME
		var font_size := roundi((22 if number["crit"] else 16) * _pop(number["age"]))
		var color: Color = COLOR_CRIT if number["crit"] else COLOR_TEXT
		color.a = clampf((1.0 - t) * 3.0, 0.0, 1.0)
		var outline := COLOR_OUTLINE
		outline.a = color.a
		var position := to_screen(number["position"]) + Vector2(-20, -10.0 - DAMAGE_NUMBER_RISE * t)
		draw_string_outline(font, position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 40, font_size, 4, outline)
		draw_string(font, position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 40, font_size, color)


## 右上の戦績の、画面の端からの余白、行の高さ（中心）、アイテムの記号の間隔と大きさ、文字の大きさ。
## アイテムの記号は HUD_ITEM_LIMIT 個まで並べ、残りは「+3」のように数で出す
const HUD_MARGIN := 24.0
const HUD_CREDIT_Y := 34.0
const HUD_ITEM_Y := 72.0
const HUD_ITEM_STEP := 24.0
const HUD_ITEM_SIZE := 8.0
const HUD_ITEM_LIMIT := 12
const HUD_FONT_SIZE := 26


## 右上の戦績の置き方（Brotato に倣い、記号と数で出す。撃破数は出さない）。
## coin（硬貨の中心）と credit_text（数。右端にそろえる）、items（拾ったアイテム1つずつの center と、レアリティの color）、more_text（並べきれない数）
func hud_layout() -> Dictionary:
	var font := ThemeDB.fallback_font
	var right := size.x - HUD_MARGIN
	var credit_text := str(stage.credits)
	var text_width := font.get_string_size(credit_text, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE).x
	var shown := mini(stage.loot.size(), HUD_ITEM_LIMIT)
	var more := stage.loot.size() - shown
	var more_text := "+%d" % more if more > 0 else ""
	var items_right := right - (font.get_string_size(more_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 8.0 if more > 0 else 0.0)
	var items := []
	for i in shown:
		var x := items_right - HUD_ITEM_SIZE - (shown - 1 - i) * HUD_ITEM_STEP
		items.append({"center": Vector2(x, HUD_ITEM_Y), "color": Item.RARITY_COLORS[stage.loot[i].rarity]})
	return {"coin": Vector2(right - text_width - 18.0, HUD_CREDIT_Y), "credit_text": credit_text, "credit_right": right,
		"items": items, "more_text": more_text}


func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var hud := hud_layout()
	var coin: Vector2 = hud["coin"]
	_draw_disc(coin, 12.0, COLOR_OUTLINE)
	_draw_disc(coin, 9.5, COLOR_COIN)
	_draw_disc(coin, 4.0, COLOR_COIN.darkened(0.25))
	var text_pos := Vector2(coin.x + 18.0, HUD_CREDIT_Y + HUD_FONT_SIZE * 0.36)
	draw_string_outline(font, text_pos, hud["credit_text"], HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE, 5, COLOR_OUTLINE)
	draw_string(font, text_pos, hud["credit_text"], HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE, COLOR_TEXT)
	for item: Dictionary in hud["items"]:
		# 地面に落ちているアイテムと同じひし形
		var c: Vector2 = item["center"]
		var r := HUD_ITEM_SIZE
		var diamond := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(diamond, item["color"])
		draw_polyline(diamond + PackedVector2Array([diamond[0]]), COLOR_OUTLINE, 2.0)
	if hud["more_text"] != "":
		var pos := Vector2(hud["credit_right"] - font.get_string_size(hud["more_text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, HUD_ITEM_Y + 7)
		draw_string_outline(font, pos, hud["more_text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, COLOR_OUTLINE)
		draw_string(font, pos, hud["more_text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COLOR_TEXT)


## 右上にデバッグ表示を出す。グラフは横軸がウェーブの時間で、上は敵の数、下は敵のHP。
## 上: 予定の湧く数の累計（灰）・実際に湧いた数の累計（黄）・画面上の敵の数（赤）
## 下: 予定の湧くHPの累計（灰）・湧いた敵のHPの累計（黄）・画面上の敵のHPの合計（赤）・プレイヤーの DPM で削れる量の累計（青。敵1体に当て続けた場合）
func _draw_debug() -> void:
	var font := ThemeDB.fallback_font
	var panel := Rect2(Vector2(size.x - DEBUG_PANEL_SIZE.x - 16, 100), DEBUG_PANEL_SIZE)
	draw_rect(panel, COLOR_DEBUG_BACK)
	var y := panel.position.y + 22
	for line in debug_lines():
		draw_string(font, Vector2(panel.position.x + 12, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COLOR_TEXT)
		y += 20

	draw_string(font, Vector2(panel.position.x + 12, y + 14), "敵の数", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COLOR_DEBUG_EXPECTED)
	var count_graph := Rect2(Vector2(panel.position.x + 48, y + 24), Vector2(panel.size.x - 64, DEBUG_GRAPH_HEIGHT - 50))
	var expected := []
	var expected_hp := []
	for i in 41:
		var t := stage.duration * i / 40.0
		expected.append(Vector2(t, stage.expected_spawns(t)))
		expected_hp.append(Vector2(t, stage.expected_hp(t)))
	var spawned := [Vector2.ZERO]
	var alive := [Vector2.ZERO]
	var spawned_hp := [Vector2.ZERO]
	var alive_hp := [Vector2.ZERO]
	for record in stage.history:
		spawned.append(Vector2(record["time"], record["spawned"]))
		alive.append(Vector2(record["time"], record["alive"]))
		spawned_hp.append(Vector2(record["time"], record["spawned_hp"]))
		alive_hp.append(Vector2(record["time"], record["alive_hp"]))
	# 倒していなければ湧いた累計と画面上の線は重なるので、湧いた累計を上に細く描く
	_draw_graph(count_graph, [[expected, COLOR_DEBUG_EXPECTED, 1.5], [alive, COLOR_DEBUG_ALIVE, 3.0], [spawned, COLOR_DEBUG_SPAWNED, 1.5]])

	draw_string(font, Vector2(panel.position.x + 12, count_graph.end.y + 36), "敵のHP", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COLOR_DEBUG_EXPECTED)
	var hp_graph := Rect2(Vector2(count_graph.position.x, count_graph.end.y + 46), count_graph.size)
	var dpm := stage.dpm()
	var damage := [Vector2.ZERO, Vector2(stage.duration, dpm / 60.0 * stage.duration)]
	_draw_graph(hp_graph, [[expected_hp, COLOR_DEBUG_EXPECTED, 1.5], [damage, COLOR_DEBUG_DPM, 1.5], [alive_hp, COLOR_DEBUG_ALIVE, 3.0], [spawned_hp, COLOR_DEBUG_SPAWNED, 1.5]])

	var legend := Vector2(panel.position.x + 12, panel.end.y - 30)
	for entry in [["予定の累計", COLOR_DEBUG_EXPECTED], ["湧いた累計", COLOR_DEBUG_SPAWNED], ["画面上の敵", COLOR_DEBUG_ALIVE]]:
		draw_line(legend + Vector2(0, -5), legend + Vector2(18, -5), entry[1], 3.0)
		draw_string(font, legend + Vector2(24, 0), entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COLOR_TEXT)
		legend.x += 130
	legend = Vector2(panel.position.x + 12, panel.end.y - 8)
	for entry in [["DPM で削れる量", COLOR_DEBUG_DPM]]:
		draw_line(legend + Vector2(0, -5), legend + Vector2(18, -5), entry[1], 3.0)
		draw_string(font, legend + Vector2(24, 0), entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COLOR_TEXT)
		legend.x += 170


## graph の枠に、横軸が時間の折れ線を描く。lines は [点（Vector2(秒, 値)）の配列, 色, 太さ] の配列。縦軸の上限は値の最大から決める。
func _draw_graph(graph: Rect2, lines: Array) -> void:
	var font := ThemeDB.fallback_font
	var top := 0.0
	for line in lines:
		for point in line[0]:
			top = maxf(top, point.y)
	top = maxf(ceilf(top * 1.1 / 5.0) * 5.0, 5.0)
	for i in 6:
		var gy := graph.end.y - graph.size.y * i / 5.0
		draw_line(Vector2(graph.position.x, gy), Vector2(graph.end.x, gy), COLOR_DEBUG_GRID)
		draw_string(font, Vector2(graph.position.x - 44, gy + 5), "%d" % roundi(top * i / 5.0), HORIZONTAL_ALIGNMENT_RIGHT, 40, 12, COLOR_DEBUG_EXPECTED)
	draw_string(font, Vector2(graph.end.x - 60, graph.end.y + 16), "%d 秒" % roundi(stage.duration), HORIZONTAL_ALIGNMENT_RIGHT, 60, 12, COLOR_DEBUG_EXPECTED)
	var to_graph := func(point: Vector2) -> Vector2:
		return graph.position + Vector2(graph.size.x * point.x / stage.duration, graph.size.y * (1.0 - point.y / top))
	for line in lines:
		if line[0].size() < 2:
			continue
		var points := PackedVector2Array()
		for point in line[0]:
			points.append(to_graph.call(point))
		draw_polyline(points, line[1], line[2], true)
	var now_x: float = to_graph.call(Vector2(stage.time, 0.0)).x
	draw_line(Vector2(now_x, graph.position.y), Vector2(now_x, graph.end.y), Color(1, 1, 1, 0.4))
