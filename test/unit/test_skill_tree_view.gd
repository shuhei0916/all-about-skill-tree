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
