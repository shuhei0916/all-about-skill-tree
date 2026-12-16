extends Control
## シード入力・ステータス表示・スキルツリーを並べたメイン画面。

const TREES_DIR := "user://trees"

var _generator := SkillTreeGenerator.new()
var _serializer := SkillTreeSerializer.new()
var _allocation: SkillAllocation
var _level: PlayerLevel
## 次に挑むステージ
var _stage_number := 1
var _route_bar: RouteBar

var _tree_screen: Control
var _stage_view: StageView
var _start_button: Button
var _pause_menu: Control
var _view: SkillTreeView
var _seed_edit: LineEdit
var _points_label: Label
var _stats_label: Label
## ステージの結果や操作説明など、右のパネルに出すメッセージ
var _message_label: Label
var _tooltip: NodeTooltip
## ツリー上の最後のカーソル位置（画面の座標）。ツールチップをこの近くに出す
var _cursor := Vector2.ZERO
var _save_dialog: FileDialog
var _open_dialog: FileDialog


func _ready() -> void:
	# 一時停止中も Esc を受け取れるようにする。ステージだけは一時停止で止まる
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_randomize_seed()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("1b1d23")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var layout := HBoxContainer.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layout)
	_tree_screen = layout

	# 左側は、上にラン（ルート）、その下にツリーを置く
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	layout.add_child(left)
	_route_bar = RouteBar.new()
	left.add_child(_route_bar)

	_view = SkillTreeView.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.node_unlocked.connect(_on_node_unlocked)
	_view.node_hovered.connect(_on_node_hovered)
	_view.gui_input.connect(_on_view_gui_input)
	_view.mouse_exited.connect(func(): _tooltip.hide())
	left.add_child(_view)

	var margin := MarginContainer.new()
	margin.custom_minimum_size.x = 300
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	layout.add_child(margin)

	# ノードの説明が長くなってもはみ出さないよう、パネルはスクロールできるようにする
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation", 8)
	scroll.add_child(panel)

	panel.add_child(_make_label("シード"))
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "数値または文字列"
	_seed_edit.text_submitted.connect(func(_text): _generate())
	panel.add_child(_seed_edit)

	var buttons := HBoxContainer.new()
	panel.add_child(buttons)
	buttons.add_child(_make_button("生成", _generate))
	buttons.add_child(_make_button("ランダム", _randomize_seed))
	buttons.add_child(_make_button("リセット", _reset))

	var file_buttons := HBoxContainer.new()
	panel.add_child(file_buttons)
	file_buttons.add_child(_make_button("保存", func(): _save_dialog.popup_centered_ratio(0.6)))
	file_buttons.add_child(_make_button("読み込み", func(): _open_dialog.popup_centered_ratio(0.6)))

	panel.add_child(HSeparator.new())
	_points_label = _make_label("")
	panel.add_child(_points_label)
	_start_button = _make_button("", _start_stage)
	panel.add_child(_start_button)
	_stats_label = _make_label("")
	panel.add_child(_stats_label)

	panel.add_child(HSeparator.new())
	_message_label = _make_label("")
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	panel.add_child(_message_label)

	_save_dialog = _make_file_dialog(FileDialog.FILE_MODE_SAVE_FILE)
	_save_dialog.file_selected.connect(_save_tree)
	_open_dialog = _make_file_dialog(FileDialog.FILE_MODE_OPEN_FILE)
	_open_dialog.file_selected.connect(_load_tree)

	_stage_view = StageView.new()
	_stage_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_view.finished.connect(_on_stage_finished)
	_stage_view.hide()
	_stage_view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_stage_view)

	_pause_menu = _make_pause_menu()
	add_child(_pause_menu)

	# ツリーの上に重ねて出すので、ツリー画面より後に足す
	_tooltip = NodeTooltip.new()
	_tree_screen.add_child(_tooltip)
	_tooltip.top_level = true


func _make_pause_menu() -> Control:
	# 半透明の幕で後ろの画面を覆い、クリックも通さない
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.hide()

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 220
	menu.add_theme_constant_override("separation", 12)
	center.add_child(menu)

	var title := _make_label("一時停止中")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(title)
	menu.add_child(_make_button("再開", _toggle_pause))
	menu.add_child(_make_button("ゲームを終了", func(): get_tree().quit()))
	return overlay


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	var paused := not _pause_menu.visible
	_pause_menu.visible = paused
	get_tree().paused = paused


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func _make_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	return button


func _make_file_dialog(mode: FileDialog.FileMode) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json ; スキルツリー"])
	DirAccess.make_dir_recursive_absolute(TREES_DIR)
	dialog.current_dir = ProjectSettings.globalize_path(TREES_DIR)
	add_child(dialog)
	return dialog


func _randomize_seed() -> void:
	_seed_edit.text = str(randi())
	_generate()


func _generate() -> void:
	_show_tree(_generator.generate(_seed_from_text(_seed_edit.text)))


## ステージ1からやり直す。表示中のツリーはそのまま使う。
func _reset() -> void:
	_show_tree(_allocation.tree)


func _show_tree(tree: SkillTree) -> void:
	_allocation = SkillAllocation.new(tree, 0)
	_level = PlayerLevel.new()
	_stage_number = 1
	_view.set_tree(tree, _allocation)
	_message_label.text = "ステージで敵を倒してレベルを上げると、スキルポイントがもらえます。\nWASD／矢印キーで移動、攻撃は自動。\n\nノードにカーソルを合わせると効果が出ます。緑のノードをクリックで取得。"
	_refresh_status()


func _save_tree(path: String) -> void:
	var error := _serializer.save(_allocation.tree, path)
	_message_label.text = "保存しました: %s" % path if error == OK \
		else "保存に失敗しました: %s" % error_string(error)


func _load_tree(path: String) -> void:
	var tree := _serializer.load_file(path)
	if tree == null:
		_message_label.text = "読み込みに失敗しました:\n" + "\n".join(_serializer.errors)
		return
	_seed_edit.text = ""
	_seed_edit.placeholder_text = path.get_file()
	_show_tree(tree)


## 数値ならそのまま、それ以外の文字列はハッシュ値をシードにする。
func _seed_from_text(text: String) -> int:
	return text.to_int() if text.is_valid_int() else hash(text)


func _start_stage() -> void:
	_tree_screen.hide()
	_tooltip.hide()
	_stage_view.show()
	_stage_view.start(Stage.new(_allocation.unlocked_effects(), randi(), _stage_number))


func _on_stage_finished(stage: Stage) -> void:
	# 決着の瞬間が見えるよう、少し待ってからツリー画面に戻す
	# 一時停止中は待ち時間も止める
	await get_tree().create_timer(1.0, false).timeout
	_stage_view.hide()
	_tree_screen.show()
	if stage.state == Stage.State.CLEARED:
		if StageRoute.is_last(stage.number):
			_reset()
			_message_label.text = "ラン完走！\n全%dステージをクリアしました。\nステージ1からやり直します（ツリーはそのまま）。" % StageRoute.LENGTH
			return
		var gained := _level.add_exp(stage.exp)
		_allocation.points += gained
		_stage_number += 1
		_message_label.text = "ステージ %d クリア！\n%d体撃破、EXP +%d\nレベルが %d 上がりました。" % [stage.number, stage.kills, stage.exp, gained]
		_refresh_status()
	else:
		var reached := stage.number
		_reset()
		_message_label.text = "ステージ %d で力尽きました。\nステージ1からやり直します（ツリーはそのまま）。" % reached


func _refresh_status() -> void:
	_points_label.text = "レベル %d（EXP %d / %d）\nスキルポイント: %d" % [
		_level.level, _level.exp, _level.exp_to_next(), _allocation.points]
	_start_button.text = "ステージ %d / %d へ" % [_stage_number, StageRoute.LENGTH]
	_route_bar.current = _stage_number
	var stats := _allocation.stats()
	var base := Stats.calculate([])
	var lines: Array[String] = []
	for stat in Stats.NAMES:
		var diff := roundi(stats[stat]) - roundi(base[stat])
		var suffix := "  (%+d)" % diff if diff != 0 else ""
		lines.append("%s: %s%s" % [Stats.LABELS[stat], Stats.format_value(stat, stats[stat]), suffix])
	_stats_label.text = "\n".join(lines)


func _on_node_hovered(node: SkillNode) -> void:
	_tooltip.show_node(node, _allocation)
	_move_tooltip()


func _on_node_unlocked(node: SkillNode) -> void:
	_refresh_status()
	# 取得済みになったので、出ている説明を更新する
	_on_node_hovered(node)


## ツリーのホバー判定（node_hovered）より先に呼ばれるので、ここでカーソル位置を覚えておく
func _on_view_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_cursor = _view.get_global_transform_with_canvas() * event.position
		if _tooltip.visible:
			_move_tooltip()


func _move_tooltip() -> void:
	_tooltip.position = NodeTooltip.place(
		_cursor, _tooltip.get_combined_minimum_size(), get_viewport_rect())
