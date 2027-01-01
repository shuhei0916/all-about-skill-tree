extends GutTest
## スキル列の枠をクリックしたときに、枠の上に出す選択肢。持っているスキルを横に並べ、1クリックで選ぶ。

var picker: SkillPicker


func before_each():
	picker = autofree(SkillPicker.new())
	add_child(picker)


func _options() -> Array:
	return [{"option": Skills.WEAPON, "skill": "shot", "slot": 0},
		{"option": "potion", "skill": "potion", "slot": -1},
		{"option": "slam", "skill": "slam", "slot": 2}]


func test_選択肢を横に並べ大きさを中身に合わせる():
	picker.open(1, _options(), Rect2(200, 300, 56, 56))

	var rects := picker.option_rects()
	assert_eq(rects.size(), 3)
	assert_true(picker.visible)
	assert_almost_eq(rects[1].position.y, rects[0].position.y, 0.01)
	assert_gt(rects[1].position.x, rects[0].end.x - 0.01)
	assert_true(Rect2(Vector2.ZERO, picker.size).encloses(rects[2]))


func test_枠の上に出す():
	var slot := Rect2(200, 300, 56, 56)
	picker.open(1, _options(), slot)

	assert_lte(picker.get_global_rect().end.y, slot.position.y)


func test_選択肢をクリックするとそのスキルを選んで閉じる():
	watch_signals(picker)
	picker.open(1, _options(), Rect2(200, 300, 56, 56))

	_click(picker.option_rects()[2].get_center())

	assert_signal_emitted_with_parameters(picker, "chosen", [1, "slam"])
	assert_false(picker.visible)


func test_カーソルを合わせた選択肢を知らせる():
	watch_signals(picker)
	picker.open(1, _options(), Rect2(200, 300, 56, 56))

	var motion := InputEventMouseMotion.new()
	motion.position = picker.option_rects()[1].get_center()
	picker._gui_input(motion)

	assert_signal_emitted_with_parameters(picker, "option_hovered", ["potion"])


func test_外をクリックするかEscで閉じる():
	picker.open(1, _options(), Rect2(200, 300, 56, 56))
	var outside := InputEventMouseButton.new()
	outside.button_index = MOUSE_BUTTON_LEFT
	outside.pressed = true
	outside.position = Vector2(5, 5)
	picker._input(outside)
	assert_false(picker.visible)

	picker.open(1, _options(), Rect2(200, 300, 56, 56))
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	picker._input(escape)
	assert_false(picker.visible)


func test_開いた枠の上のクリックでは閉じない():
	var slot := Rect2(200, 300, 56, 56)
	picker.open(1, _options(), slot)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = slot.get_center()
	picker._input(press)

	assert_true(picker.visible, "枠のクリックはスキルバーが受ける（同じ枠ならそこで閉じる）")


func _click(local: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = local
	picker._gui_input(press)
