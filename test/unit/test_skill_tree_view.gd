extends GutTest

var view: SkillTreeView
var tree: SkillTree
var node: SkillNode


func before_each():
	tree = SkillTree.new()
	tree.add_node(-1, 0)
	node = tree.add_node(0, 1)
	node.position = Vector2(100, 0)
	view = autofree(SkillTreeView.new())
	view.size = Vector2(400, 400)
	view.set_tree(tree, SkillAllocation.new(tree, 5))


func test_ノードが描かれている位置からそのノードを特定できる():
	var screen_pos := view.to_screen(node.position)

	assert_eq(view.node_at(screen_pos), node)


func test_ノードの少し外側でもノード半径内なら特定できる():
	var screen_pos := view.to_screen(node.position) + Vector2(SkillTreeView.NODE_RADIUS - 1, 0)

	assert_eq(view.node_at(screen_pos), node)


func test_何もない位置ではnullを返す():
	assert_null(view.node_at(Vector2(5, 5)))


func _click(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	view._gui_input(ev)


func test_取得できないノードをクリックすると理由を知らせる():
	var far := tree.add_node(node.id, 2)
	far.position = Vector2(-100, 0)
	view.set_tree(tree, SkillAllocation.new(tree, 5))
	watch_signals(view)

	_click(view.to_screen(far.position))

	assert_signal_emitted_with_parameters(view, "unlock_failed", [far, "隣のノードを先に取得してください"])
	assert_signal_not_emitted(view, "node_unlocked")


func test_取得済みのノードをクリックしても理由は知らせない():
	watch_signals(view)

	_click(view.to_screen(Vector2.ZERO))

	assert_signal_not_emitted(view, "unlock_failed")


func test_取得可能なノードだけに光の輪を付ける():
	var far := tree.add_node(node.id, 2)

	assert_true(view.is_highlighted(node))
	assert_false(view.is_highlighted(far), "隣が未取得")
	assert_false(view.is_highlighted(tree.get_node(0)), "取得済み")


# root ─┬ 戦士の枝（右へ2つ）
#       ├ 戦士の枝（右下）
#       └ 狩人の枝（左）
func _archetype_tree() -> SkillTree:
	var t := SkillTree.new()
	t.add_node(-1, 0)
	var w1 := t.add_node(0, 1)
	w1.archetype = "warrior"
	w1.position = Vector2(80, 0)
	var w1b := t.add_node(w1.id, 2)
	w1b.archetype = "ranger"
	w1b.position = Vector2(160, 0)
	var w2 := t.add_node(0, 1)
	w2.archetype = "warrior"
	w2.position = Vector2(0, 80)
	var r := t.add_node(0, 1)
	r.archetype = "ranger"
	r.position = Vector2(-80, 0)
	return t


func test_系統の名前はルート直下の枝の系統ごとに1つその枝の方向に出す():
	var t := _archetype_tree()
	view.set_tree(t, SkillAllocation.new(t, 5))

	var labels := view.archetype_labels()

	assert_eq(labels.map(func(l): return l["archetype"]), ["warrior", "ranger"], "途中で変わった系統には出さない")
	var warrior: Vector2 = labels[0]["position"]
	assert_gt(warrior.x, 0.0, "戦士の枝は右と下")
	assert_gt(warrior.y, 0.0)
	assert_lt(labels[1]["position"].x, 0.0, "狩人の枝は左")
	assert_almost_eq(warrior.length(), 160.0 * SkillTreeView.LABEL_RADIUS_RATIO, 0.01, "ツリーの半径に対して決まった距離")


func test_系統のないツリーでは系統の名前を出さない():
	assert_eq(view.archetype_labels(), [])


func _press_f3() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F3
	event.pressed = true
	view._unhandled_input(event)


func test_F3で見えない親の表示を切り替える():
	assert_false(view.debug_visible)

	_press_f3()
	assert_true(view.debug_visible)

	_press_f3()
	assert_false(view.debug_visible)


func test_画面に出ていないときはF3に反応しない():
	add_child(view)
	view.hide()

	_press_f3()

	assert_false(view.debug_visible)


func test_見えない親は相手のノードに重ならない隣に出す():
	node.partner_genes.assign(["attack", "hp"])

	var distance := view.partner_position(node).distance_to(view.to_screen(node.position))

	assert_gt(distance, SkillTreeView.NODE_RADIUS + SkillTreeView.PARTNER_RADIUS)
	assert_lt(distance, 40.0)


func test_見えない親は相手の遺伝子のアイコンを隠さないよう上側に出す():
	for i in 8:
		node.position = Vector2.from_angle(TAU * i / 8 + 0.1) * 100.0

		assert_lt(view.partner_position(node).y, view.to_screen(node.position).y, "向き %d" % i)


func _wheel(button: MouseButton, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = pos
	view._gui_input(ev)


func _release(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	view._gui_input(ev)


func _move(pos: Vector2, relative := Vector2.ZERO) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.relative = relative
	view._gui_input(ev)


func test_ホイールで拡大するとカーソルの下の位置は動かずほかは離れる():
	var cursor := view.to_screen(node.position)
	var root_before := view.to_screen(Vector2.ZERO)

	_wheel(MOUSE_BUTTON_WHEEL_UP, cursor)

	assert_almost_eq(view.to_screen(node.position), cursor, Vector2.ONE * 0.01)
	assert_gt(view.to_screen(Vector2.ZERO).distance_to(cursor), root_before.distance_to(cursor))


func test_拡大するとノードも大きくなりクリックできる範囲も広がる():
	var edge := Vector2(SkillTreeView.NODE_RADIUS + 3, 0)
	assert_null(view.node_at(view.to_screen(node.position) + edge))

	for i in 5:
		_wheel(MOUSE_BUTTON_WHEEL_UP, view.size / 2.0)

	assert_eq(view.node_at(view.to_screen(node.position) + edge), node)


func test_縮小し切るとツリー全体が中央に収まる表示に戻る():
	var before := view.to_screen(node.position)
	for i in 4:
		_wheel(MOUSE_BUTTON_WHEEL_UP, Vector2(350, 150))

	for i in 30:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN, Vector2(10, 10))

	assert_almost_eq(view.to_screen(node.position), before, Vector2.ONE * 0.01)


func test_拡大には上限がある():
	for i in 100:
		_wheel(MOUSE_BUTTON_WHEEL_UP, view.size / 2.0)

	assert_almost_eq(view.zoom, SkillTreeView.MAX_ZOOM, 0.001)


func test_拡大中は何もない所をドラッグして表示位置を動かせる():
	for i in 5:
		_wheel(MOUSE_BUTTON_WHEEL_UP, view.size / 2.0)
	var before := view.to_screen(node.position)

	_click(Vector2(5, 5))
	_move(Vector2(-5, 15), Vector2(-10, 10))
	assert_almost_eq(view.to_screen(node.position), before + Vector2(-10, 10), Vector2.ONE * 0.01)

	_release(Vector2(-5, 15))
	_move(Vector2(50, 50), Vector2(30, 30))
	assert_almost_eq(view.to_screen(node.position), before + Vector2(-10, 10), Vector2.ONE * 0.01, "離したあとは動かない")


func test_ドラッグしてもツリーを見失うほどは動かない():
	_wheel(MOUSE_BUTTON_WHEEL_UP, view.size / 2.0)

	_click(Vector2(5, 5))
	_move(Vector2(5, 5), Vector2(-9999, 0))

	assert_true(Rect2(Vector2.ZERO, view.size).has_point(view.to_screen(node.position)))


func test_新しいツリーを見せると拡大と位置は元に戻る():
	_wheel(MOUSE_BUTTON_WHEEL_UP, Vector2(350, 150))

	view.set_tree(tree, SkillAllocation.new(tree, 5))

	assert_eq(view.zoom, 1.0)
	assert_eq(view.to_screen(Vector2.ZERO), view.size / 2.0)


func test_カーソルを合わせたままF3を押すと説明を出し直す():
	_move(view.to_screen(node.position))
	watch_signals(view)

	_press_f3()

	assert_signal_emitted_with_parameters(view, "node_hovered", [node])


func test_カーソルが外に出るとどのノードにも合っていないことになる():
	_move(view.to_screen(node.position))
	watch_signals(view)

	view.notification(Control.NOTIFICATION_MOUSE_EXIT)

	assert_signal_emitted_with_parameters(view, "node_hovered", [null])
