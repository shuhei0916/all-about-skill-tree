extends GutTest
## 画面の下の中央に出すスキルバー（Soulstone Survivors に倣う）。武器の初期スキル、少し空けてスキル列の枠をアイコンで並べる。
## 戦闘中は上に HP、下に EXP のバーも出す。

var bar: SkillBar


func before_each():
	bar = autofree(SkillBar.new())
	bar.size = Vector2(600, 140)


func _entries() -> Array:
	return [
		{"skill": "shot", "weapon": true, "charge": 0.5, "active": true},
		{"skill": "slam", "weapon": false, "charge": 0.0, "active": true},
		{"skill": "", "weapon": false, "charge": 0.0, "active": false},
	]


func test_枠は正方形で武器のスキルもほかのスキルも同じ隙間で横に並ぶ():
	bar.entries = _entries()
	var rects := bar.slot_rects()

	assert_eq(rects.size(), 3)
	for rect: Rect2 in rects:
		assert_eq(rect.size, Vector2.ONE * SkillBar.SLOT)
	assert_almost_eq(rects[2].position.x - rects[1].end.x, SkillBar.GAP, 0.01)
	assert_almost_eq(rects[1].position.x - rects[0].end.x, SkillBar.GAP, 0.01, "武器のスキルとの間も同じ")
	assert_almost_eq((rects[0].position.x + rects[2].end.x) / 2.0, bar.size.x / 2.0, 0.5, "中央にそろえる")


func test_位置から枠を引ける():
	bar.entries = _entries()
	var rects := bar.slot_rects()

	assert_eq(bar.slot_at(rects[1].get_center()), 1)
	assert_eq(bar.slot_at(Vector2(-10, -10)), -1)


func test_すべてのスキルにアイコンがある():
	for skill in Skills.DEFS.keys() + Skills.WEAPON_SKILLS.keys():
		assert_not_null(SkillBar.icon(skill), skill)


func test_バーを出すときは上からスキルの枠とHPとEXPの順に並べ枠より広い():
	bar.entries = _entries()
	bar.show_bars = true
	var slots := bar.slot_rects()
	var hp := bar.hp_rect()
	var exp := bar.exp_rect()

	assert_almost_eq(slots[0].position.y, 0.0, 0.01, "いちばん上がスキルの枠")
	assert_gt(hp.position.y, slots[0].end.y)
	assert_gt(exp.position.y, hp.end.y, "いちばん下が EXP")
	assert_lt(exp.size.y, hp.size.y, "EXP のバーは HP より細い")
	assert_eq(SkillBar.COLOR_EXP, Color.WHITE)
	assert_gte(hp.size.x, slots[-1].end.x - slots[0].position.x)
	assert_true(Rect2(Vector2.ZERO, bar.size).encloses(hp))
	assert_true(Rect2(Vector2.ZERO, bar.size).encloses(exp))


func test_最小の大きさは中身が収まる大きさ():
	bar.entries = _entries()
	bar.show_bars = true

	var minimum := bar.get_minimum_size()
	assert_gte(minimum.x, bar.hp_rect().size.x)
	assert_gte(minimum.y, bar.exp_rect().end.y)


func _mouse(position: Vector2, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = pressed
	bar._gui_input(event)


func _motion(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	bar._gui_input(event)


func test_枠をドラッグして別の枠で離すと入れ替えを頼む():
	bar.entries = _entries()
	var rects := bar.slot_rects()
	watch_signals(bar)

	_mouse(rects[1].get_center())
	_motion(rects[2].get_center())
	_mouse(rects[2].get_center(), false)

	assert_signal_emitted_with_parameters(bar, "slot_dragged", [1, 2])
	assert_signal_not_emitted(bar, "slot_pressed", "ドラッグはクリックとして扱わない")


func test_動かさずに離すとクリックになる():
	bar.entries = _entries()
	var rects := bar.slot_rects()
	watch_signals(bar)

	_mouse(rects[1].get_center())
	_mouse(rects[1].get_center() + Vector2(2, 0), false)

	assert_signal_emitted_with_parameters(bar, "slot_pressed", [1])
	assert_signal_not_emitted(bar, "slot_dragged")


func test_枠の外で離すと何も頼まない():
	bar.entries = _entries()
	var rects := bar.slot_rects()
	watch_signals(bar)

	_mouse(rects[1].get_center())
	_motion(Vector2(-50, -50))
	_mouse(Vector2(-50, -50), false)

	assert_signal_not_emitted(bar, "slot_dragged")
	assert_signal_not_emitted(bar, "slot_pressed")


func test_脈打っている枠は少し大きく描く():
	var entries := _entries()
	entries[0]["pulse"] = 1.0
	bar.entries = entries

	var still := bar.slot_rects()[0]
	assert_gt(bar.slot_draw_rect(0).size.x, still.size.x)
	assert_eq(bar.slot_draw_rect(0).get_center(), still.get_center(), "真ん中は動かない")
	assert_eq(bar.slot_draw_rect(1), bar.slot_rects()[1], "脈打っていない枠はそのまま")


func test_操作できないときはカーソルを合わせた知らせだけ出しクリックもドラッグも受けない():
	bar.entries = _entries()
	bar.interactive = false
	var rects := bar.slot_rects()
	watch_signals(bar)

	_motion(rects[1].get_center())
	assert_signal_emitted_with_parameters(bar, "slot_hovered", [1])
	_mouse(rects[1].get_center())
	_motion(rects[2].get_center())
	_mouse(rects[2].get_center(), false)
	assert_signal_not_emitted(bar, "slot_dragged")
	assert_signal_not_emitted(bar, "slot_pressed")
	assert_false(bar._dragging)


func test_組み合わせになる枠の間に印を出す():
	var entries := _entries()
	entries[0]["link"] = true
	bar.entries = entries
	var rects := bar.slot_rects()

	var marks := bar.link_marks()
	assert_eq(marks.size(), 1)
	assert_almost_eq(marks[0].get_center().x, (rects[0].end.x + rects[1].position.x) / 2.0, 0.5, "2つの枠の間")


func test_最後の枠と最初の枠の組み合わせは両端に印を出す():
	var entries := _entries()
	entries[2]["link"] = true
	bar.entries = entries
	var rects := bar.slot_rects()

	var marks := bar.link_marks()
	assert_eq(marks.size(), 2, "列は回るので、右端と左端に半分ずつ")
	assert_gt(marks[0].get_center().x, rects[2].end.x - 1.0)
	assert_lt(marks[1].get_center().x, rects[0].position.x + 1.0)
