extends GutTest

var view: StageView
var stage: Stage


func before_each():
	stage = Stage.new([], 1)
	stage.spawning = false
	# 最初にまたぐ線（0.5 秒）を小節の頭にして、1番目の枠から順に撃つようにする
	stage.beat_grid = BeatGrid.new(Stage.DEFAULT_BPM, Stage.SKILL_INTERVAL)
	view = autofree(StageView.new())
	view.start(stage)
	watch_signals(view)


func _advance(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		view._physics_process(0.1)
		t += 0.1


func test_クリアしても演出の間はfinishedを出さず演出が終わったら1回だけ出す():
	stage.time = stage.duration - 0.05
	_advance(0.1)
	assert_eq(stage.state, Stage.State.CLEARED)
	assert_signal_not_emitted(view, "finished")

	_advance(StageView.END_DELAY - 0.3)
	assert_signal_not_emitted(view, "finished")

	_advance(0.5)
	assert_signal_emit_count(view, "finished", 1)

	_advance(1.0)
	assert_signal_emit_count(view, "finished", 1)


func test_力尽きたときも演出が終わってからfinishedを出す():
	stage.player_hp = 1.0
	var enemy := stage.spawn_enemy(stage.player_position)
	_advance(0.1)
	assert_eq(stage.state, Stage.State.FAILED)
	assert_signal_not_emitted(view, "finished")

	_advance(StageView.END_DELAY + 0.1)
	assert_signal_emit_count(view, "finished", 1)


func test_演出の間の見出しはクリアならウェーブクリア力尽きたなら力尽きた():
	assert_eq(view.ending_text(), "")

	stage.time = stage.duration - 0.05
	_advance(0.1)

	assert_eq(view.ending_text(), "ウェーブクリア！")


func test_新しいウェーブを始めると演出の状態は戻る():
	stage.time = stage.duration - 0.05
	_advance(StageView.END_DELAY + 0.2)

	var next := Stage.new([], 2, 2)
	next.spawning = false
	view.start(next)

	assert_eq(view.ending_text(), "")
	_advance(0.5)
	assert_signal_emit_count(view, "finished", 1)


func test_finishedを受けてその場でstopしてもエラーにならない():
	# main は finished を受けるとすぐツリー画面に戻し、stop で stage を外す
	view.finished.connect(func(_stage): view.stop())
	stage.time = stage.duration - 0.05

	_advance(StageView.END_DELAY + 0.5)

	assert_signal_emit_count(view, "finished", 1)
	assert_null(view.stage)


func test_ウェーブで起きた出来事の効果音を鳴らす():
	var sound: SoundPlayer = add_child_autofree(SoundPlayer.new())
	view.sound = sound
	stage.drops.append(StageDrop.new(stage.player_position, Item.new()))

	# 拾う音は次の16分音符で鳴る
	_advance(0.2)

	var playing := sound.playing_streams()
	assert_eq(playing.size(), 1)
	if playing.size() == 1:
		assert_eq(playing[0].data, Sfx.make("pickup").data)


func test_効果音の鳴らし先がなくても進む():
	stage.drops.append(StageDrop.new(stage.player_position, Item.new()))

	_advance(0.1)

	assert_eq(stage.loot.size(), 1)


func _press(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	view._unhandled_input(event)


func test_F3でデバッグ表示を切り替える():
	assert_false(view.debug_visible)

	_press(KEY_F3)
	assert_true(view.debug_visible)

	_press(KEY_F3)
	assert_false(view.debug_visible)


func test_デバッグ表示の文章に湧き方と敵の内訳を出す():
	stage.spawn_enemy(Vector2(100, 100))
	stage.spawn_enemy(Vector2(100, 200), "charger")

	var text := "\n".join(view.debug_lines())

	assert_string_contains(text, "%.2f" % stage.spawn_rate(stage.time))
	assert_string_contains(text, "追跡 1")
	assert_string_contains(text, "突進 1")
	assert_string_contains(text, "必要 DPM %d" % roundi(Stage.required_dpm(stage.number)))


func test_デバッグ表示の文章に敵の総HPとプレイヤーのDPMを出す():
	stage.spawn_enemy(Vector2(100, 100))

	var text := "\n".join(view.debug_lines())

	assert_string_contains(text, "湧いたHP %d" % roundi(stage.spawned_hp))
	assert_string_contains(text, "DPM %d" % roundi(stage.dpm()))


func test_画面の下の中央にスキル列とHPとEXPのバーを出す():
	view.size = Vector2(1152, 648)
	stage.skills.assign(["shot", "slam", "shatter"])
	_advance(0.1)

	var bar := view.skill_bar
	assert_eq(bar.entries.map(func(e): return e["skill"]), ["shot", "slam", "shatter"])
	assert_eq(bar.entries.map(func(e): return e["weapon"]), [true, false, false], "武器の初期スキルの枠は武器と分かるように持つ")
	assert_true(bar.show_bars)
	var rect := Rect2(bar.position, bar.size)
	assert_true(Rect2(Vector2.ZERO, view.size).encloses(rect), str(rect))
	assert_gt(rect.position.y, view.size.y * 0.6, "画面の下")
	assert_almost_eq(rect.get_center().x, view.size.x / 2.0, 1.0, "中央")


func test_スキルバーは撃つ順番と溜まり具合を持つ():
	view.size = Vector2(1152, 648)
	stage.skills.assign(["shot", "slam", "shatter"])
	_advance(0.1)

	var entries := view.skill_bar.entries
	assert_true(entries[0]["active"], "次に撃つスキル")
	assert_false(entries[1]["active"])
	assert_almost_eq(entries[0]["charge"], stage.skill_charge(), 0.001)
	assert_almost_eq(view.skill_bar.hp, stage.player_hp, 0.001)


func test_武器の絵は狙う向きに回り撃った直後は手前に引く():
	var bow := ItemGenerator.create("short_bow", "common").weapon
	var armed := Stage.new([], 1, 1, null, [bow])
	armed.spawning = false
	view.start(armed)
	armed.weapon_aims[0] = Vector2.DOWN

	var still: Transform2D = view.weapon_transform(0)
	armed.weapon_fired_at[0] = armed.time
	var kicked: Transform2D = view.weapon_transform(0)

	# 弓の絵は左（弧の側）が前
	assert_almost_eq((still.basis_xform(Vector2.LEFT)).normalized().angle(), Vector2.DOWN.angle(), 0.01)
	assert_lt(kicked.origin.y, still.origin.y, "撃った直後は狙う向きの反対へ引く")


func test_武器の絵は攻撃したときだけ出してすぐ消す():
	var bow := ItemGenerator.create("short_bow", "common").weapon
	var armed := Stage.new([], 1, 1, null, [bow])
	armed.spawning = false
	view.start(armed)
	assert_eq(view.weapon_alpha(0), 0.0, "まだ撃っていなければ出さない")

	armed.weapon_fired_at[0] = armed.time
	assert_eq(view.weapon_alpha(0), 1.0, "撃った直後は出す")
	armed.time += StageView.WEAPON_SHOW_TIME - StageView.WEAPON_FADE_TIME / 2.0
	assert_almost_eq(view.weapon_alpha(0), 0.5, 0.01, "終わりぎわに薄くなる")
	armed.time += StageView.WEAPON_FADE_TIME
	assert_eq(view.weapon_alpha(0), 0.0, "しばらくすると消える")


func test_近接の武器は振っている間だけ出す():
	var dagger := Stage.new([], 1, 1, null, [ItemGenerator.create("mist_dagger", "common").weapon])
	view.start(dagger)
	dagger.weapon_fired_at[0] = dagger.time
	dagger.time += StageView.THRUST_TIME * 0.3
	assert_eq(view.weapon_alpha(0), 1.0)
	dagger.time += StageView.THRUST_TIME
	assert_eq(view.weapon_alpha(0), 0.0)

	var sword := Stage.new([], 1, 1, null, [ItemGenerator.create("sword", "common").weapon])
	view.start(sword)
	sword.weapon_fired_at[0] = sword.time
	sword.weapon_sweeping[0] = true
	sword.time += StageView.SWEEP_TIME * 0.3
	assert_eq(view.weapon_alpha(0), 1.0)
	sword.time += StageView.SWEEP_TIME
	assert_eq(view.weapon_alpha(0), 0.0)


func test_攻撃が当たった直後の敵は白く光りすぐに戻る():
	var enemy := stage.spawn_enemy(Vector2(100, 100))
	assert_eq(view.hit_flash(enemy), 0.0)

	# 時刻 0 は拍の線の上なので、当たってすぐ光る
	enemy.hit_at = stage.time
	assert_eq(view.hit_flash(enemy), 1.0)
	stage.time += StageView.HIT_FLASH_TIME
	stage.clock.advance(StageView.HIT_FLASH_TIME)
	assert_eq(view.hit_flash(enemy), 0.0)


func test_敵を倒すと破片が飛び散り消えたあとに染みが残る():
	var enemy := stage.spawn_enemy(Vector2(100, 100))
	stage._defeat(enemy)

	view._update_effects(0.0)
	assert_eq(view.particle_count(), StageView.DEATH_PARTICLES)
	view._update_effects(StageView.PARTICLE_LIFETIME + 0.01)
	assert_eq(view.particle_count(), 0)
	assert_eq(view.stain_count(), 1)


func test_染みは数に上限があり古いものから消える():
	for i in StageView.STAIN_LIMIT + 5:
		stage._defeat(stage.spawn_enemy(Vector2(100, 100)))
	view._update_effects(0.0)
	view._update_effects(StageView.PARTICLE_LIFETIME + 0.01)

	assert_eq(view.stain_count(), StageView.STAIN_LIMIT)


func test_プレイヤーがダメージを受けると赤い数字が出る():
	stage._hurt_player(3.0, {})

	view._update_effects(0.0)

	assert_eq(view.hurt_numbers().size(), 1)
	assert_eq(view.hurt_numbers()[0]["text"], "-3")


func test_ストライクの武器は打った敵まで突き出してから戻る():
	var dagger := ItemGenerator.create("mist_dagger", "common").weapon
	var armed := Stage.new([], 1, 1, null, [dagger])
	armed.spawning = false
	view.start(armed)
	var rest: Vector2 = view.weapon_transform(0).origin
	armed.weapon_fired_at[0] = armed.time
	armed.weapon_reach[0] = 100.0

	armed.time += StageView.THRUST_TIME / 2.0
	var out: Vector2 = view.weapon_transform(0).origin
	armed.time += StageView.THRUST_TIME
	var back: Vector2 = view.weapon_transform(0).origin

	assert_gt(out.x - rest.x, 50.0 * view._view_scale(), "狙った向き（右）へ突き出す")
	assert_almost_eq(back.x, rest.x, 0.01, "戻る")


func test_剣は薙ぐときに武器を1周させて元の向きに戻す():
	var armed := Stage.new([], 1, 1, null, [ItemGenerator.create("sword", "common").weapon])
	armed.spawning = false
	view.start(armed)
	var rest: float = view.weapon_transform(0).get_rotation()
	armed.weapon_fired_at[0] = armed.time
	armed.weapon_sweeping[0] = true

	armed.time += StageView.SWEEP_TIME / 2.0
	var half: float = view.weapon_transform(0).get_rotation()
	armed.time += StageView.SWEEP_TIME
	var back: float = view.weapon_transform(0).get_rotation()

	assert_almost_eq(absf(angle_difference(rest, half)), PI, 0.01)
	assert_almost_eq(angle_difference(rest, back), 0.0, 0.01)


func test_自分の周りに出すスキルの輪は動いても今のプレイヤーの位置に描く():
	view._skill_effects = [{"cast": {"skill": "slam", "position": Vector2(100, 100), "targets": [], "bursts": []}, "age": 0.0}]
	stage.player_position = Vector2(300, 200)

	assert_eq(view._effect_origin(view._skill_effects[0]["cast"]), stage.player_position)


func test_自分の位置で起きた衝撃波の輪は動いても今のプレイヤーの位置に描く():
	stage._bursts.append(stage.player_position)
	stage._bursts.append(stage.player_position + Vector2(200, 0))
	view._update_burst_rings(0.0)
	stage.player_position += Vector2(50, 0)

	assert_eq(view._ring_center(view._burst_rings[0]), stage.player_position, "自分の位置で起きたものは付いていく")
	assert_ne(view._ring_center(view._burst_rings[1]), stage.player_position, "敵の位置で起きたものはその場に残る")


# --- カメラ（Brotato に倣い、プレイヤーを追って大きく映す） ---

func test_プレイヤーは画面の高さの6から8パーセントの大きさに映る():
	view.size = Vector2(1152, 648)

	var ratio := Stage.PLAYER_RADIUS * 2.0 * view._view_scale() / view.size.y
	assert_between(ratio, 0.06, 0.08)


func test_カメラはプレイヤーを追い画面の中央に映す():
	view.size = Vector2(1152, 648)
	stage.player_position = Stage.ARENA_SIZE / 2.0 + Vector2(-100, 60)

	assert_almost_eq(view.to_screen(stage.player_position), view.size / 2.0, Vector2.ONE * 0.01)


func test_アリーナの端ではカメラが止まり外側を映さない():
	view.size = Vector2(1152, 648)
	stage.player_position = Vector2(10, 10)

	assert_almost_eq(view.to_screen(Vector2.ZERO), Vector2.ZERO, Vector2.ONE * 0.01)
	stage.player_position = Stage.ARENA_SIZE - Vector2(10, 10)
	assert_almost_eq(view.to_screen(Stage.ARENA_SIZE), view.size, Vector2.ONE * 0.01)


func test_スキルバーは撃った枠の脈も持つ():
	view.size = Vector2(1152, 648)
	stage.skills.assign(["shot", "slam"])
	_advance(Stage.SKILL_INTERVAL)

	var entries := view.skill_bar.entries
	assert_almost_eq(entries[0]["pulse"], stage.skill_pulse(0), 0.001)
	assert_gt(entries[0]["pulse"], 0.0)


# --- 演出を曲の拍に合わせる（music-shooter に倣う） ---

## 鳴らした効果音を記録するだけの効果音の係
class RecordingSound extends SoundPlayer:
	var played: Array[String] = []

	func play(name: String, _volume_db := 0.0) -> bool:
		played.append(name)
		return true


## 曲の時計（BPM 60。16分音符は 0.25 秒、8分音符は 0.5 秒ごと）で、時刻 0.1 から始める
func _on_beat() -> RecordingSound:
	stage.skills.clear()
	var clock := TimerClock.new(1000.0)
	clock.advance(0.1)
	stage.use_music(clock, BeatGrid.new(60.0))
	view.start(stage)
	var recorder := RecordingSound.new()
	add_child_autofree(recorder)
	view.sound = recorder
	return recorder


func test_当たりの音は次の16分音符まで待ち被弾の音はすぐ鳴らす():
	var recorder := _on_beat()
	stage._events.append_array(["hit", "hurt"])

	view._physics_process(0.02)
	assert_eq(recorder.played, ["hurt"])
	view._physics_process(0.1)
	view._physics_process(0.05)
	assert_eq(recorder.played, ["hurt", "hit"], "0.25 秒の線で鳴る")


func test_倒した音と倒れる演出は次の8分音符まで待つ():
	var recorder := _on_beat()
	stage._events.append("kill")
	stage._deaths.append({"position": stage.player_position + Vector2(100, 0), "kind": "chaser", "radius": 14.0})

	view._physics_process(0.2)
	assert_false(recorder.played.has("kill"))
	assert_eq(view.particle_count(), 0)
	assert_eq(view.dying_count(), 1, "倒れる演出を待つ間も敵の所に残して描く")
	view._physics_process(0.21)
	assert_true(recorder.played.has("kill"), "0.5 秒の線で鳴る")
	assert_gt(view.particle_count(), 0)
	assert_eq(view.dying_count(), 0)


func test_ダメージの数字は次の16分音符で出す():
	_on_beat()
	stage._hits.append({"position": stage.player_position, "damage": 10.0, "crit": false})

	view._physics_process(0.02)
	assert_eq(view._damage_numbers.size(), 0)
	view._physics_process(0.15)
	assert_eq(view._damage_numbers.size(), 1)


func test_当たった敵は次の16分音符から白く光る():
	_on_beat()
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(200, 0))
	enemy.hit_at = stage.time

	assert_eq(view.hit_flash(enemy), 0.0, "まだ線の前")
	view._physics_process(0.16)
	assert_eq(view.hit_flash(enemy), 1.0, "0.25 秒の線を越えた")


func test_クレジットを拾う音は次の16分音符まで待つ():
	var recorder := _on_beat()
	stage._events.append("coin_2")

	view._physics_process(0.02)
	assert_eq(recorder.played, [])
	view._physics_process(0.15)
	assert_eq(recorder.played, ["coin_2"])


func test_ドロップの柱は現れてから伸びきる():
	_on_beat()
	var item := Item.new()
	item.rarity = "rare"
	var drop := stage.drop_item(stage.player_position + Vector2(300, 0), item)

	assert_eq(view.pillar(drop), 0.0, "現れる前は柱がない")
	# BPM 60 の次の拍（1 秒）で現れる
	view._physics_process(0.5)
	assert_eq(view.pillar(drop), 0.0)
	view._physics_process(0.42)
	assert_between(view.pillar(drop), 0.0, 1.0, "伸びている途中")
	view._physics_process(StageView.PILLAR_GROW_TIME)
	assert_eq(view.pillar(drop), 1.0)


func test_戦闘中のスキルバーはカーソルを合わせられるが操作はできない():
	assert_ne(view.skill_bar.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_false(view.skill_bar.interactive)


func test_剣の軌跡は刃先を追って伸び刃先が1周したあと尾が追いついて消える():
	assert_eq(StageView.slash_trail(0.0).y - StageView.slash_trail(0.0).x, 0.0, "振り始めは長さがない")
	var mid := StageView.slash_trail(StageView.SWEEP_TIME / 2.0)
	assert_almost_eq(mid.y, PI, 0.01, "先は刃先の角度")
	assert_almost_eq(mid.y - mid.x, StageView.SWEEP_TIME / 2.0 / StageView.SWEEP_TIME * TAU, 0.01, "振り始めから伸びる")
	var late := StageView.slash_trail(StageView.SWEEP_TIME)
	assert_almost_eq(late.y, TAU, 0.01)
	assert_almost_eq(late.y - late.x, StageView.SLASH_TRAIL_LAG / StageView.SWEEP_TIME * TAU, 0.01, "尾は刃先から遅れて追う")
	var gone := StageView.slash_trail(StageView.SWEEP_TIME + StageView.SLASH_TRAIL_LAG)
	assert_almost_eq(gone.y - gone.x, 0.0, 0.01, "尾が追いつくと消える")


# --- 右上の戦績（Brotato に倣い、記号と数で出す。撃破数は出さない） ---

func test_右上にクレジットを硬貨の記号と数で出す():
	view.size = Vector2(1280, 720)
	stage.credits = 12

	var hud := view.hud_layout()

	assert_eq(hud["credit_text"], "12")
	assert_gt(hud["coin"].x, view.size.x / 2.0, "右側")
	assert_lt(hud["coin"].y, 80.0, "上の端")
	assert_false(hud.has("kills"), "撃破数は出さない")


func test_拾ったアイテムはレアリティの色の記号を1つずつ右上に並べる():
	view.size = Vector2(1280, 720)
	stage.loot.assign([ItemGenerator.create("iron_ring", "common"), ItemGenerator.create("ruby_ring", "epic")])

	var items: Array = view.hud_layout()["items"]

	assert_eq(items.size(), 2)
	assert_eq(items[1]["color"], Item.RARITY_COLORS["epic"])
	for item: Dictionary in items:
		assert_true(Rect2(Vector2.ZERO, view.size).has_point(item["center"]), "画面の中")
		assert_gt(item["center"].x, view.size.x / 2.0)
	assert_lt(items[0]["center"].x, items[1]["center"].x, "拾った順に左から")


func test_拾ったアイテムが多いと記号は決まった数までにして残りは数で出す():
	view.size = Vector2(1280, 720)
	for i in StageView.HUD_ITEM_LIMIT + 3:
		stage.loot.append(ItemGenerator.create("iron_ring", "common"))

	var hud := view.hud_layout()

	assert_eq(hud["items"].size(), StageView.HUD_ITEM_LIMIT)
	assert_eq(hud["more_text"], "+3")
