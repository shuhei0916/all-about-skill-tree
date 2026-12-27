extends Control
## ゲームの進行と画面の切り替え。ウェーブ（戦闘）から始まり、ウェーブの合間にツリー画面でノードを取得する。
## ツリー画面には、左にステータス、中央に結果の見出しとスキルツリー、右に装備とインベントリ、右下に次のウェーブへ進むボタンを置く。
## 装備し忘れないよう、切り替えずにすべて1画面で見せる。
## シードの入力・ツリーの保存と読み込みは開発用なので、一時停止メニュー（Esc）に置く。

const TREES_DIR := "user://trees"
## 左右の欄の枠の内側の余白
const FRAME_MARGIN := 12.0

var _generator := SkillTreeGenerator.new()
var _serializer := SkillTreeSerializer.new()
var _allocation: SkillAllocation
var _level: PlayerLevel
## 次に挑むウェーブ
var _stage_number := 1
## 曲の段階（鳴らす楽器の数。Bgm.next_step）。0 なら曲はまだ始まっていない
var _music_step := 0
var _route_bar: RouteBar
## ウェーブで拾ったアイテムと装備。ランをやり直すと空に戻る
var _inventory := Inventory.new()
var _equipment := Equipment.new()
## クレジットと、売却・EXPとアイテムの購入
var _shop := Shop.new()
## 店の品ぞろえ用の乱数
var _shop_rng := RandomNumberGenerator.new()

var _tree_screen: Control
var _stage_view: StageView
var _start_button: Button
var _pause_menu: Control
var _options_menu: OptionsMenu
## オプションの設定（音量・フルスクリーン）。起動したときに読んで効かせる
var _settings: Settings
## 起動したときに途中経過があれば出す、「続きから」「最初から」の選択
var _resume_menu: Control
var _resume_label: Label
var _view: SkillTreeView
var _inventory_view: InventoryView
var _seed_edit: LineEdit
## 戦闘中にスキルバーの枠にカーソルを合わせたときに出す説明
var _battle_tooltip: NodeTooltip
## ツリー画面の中央の上の見出し（「ウェーブ 3 クリア！」など）と、その下の一言
var _title_label: Label
var _shop_view: ShopView
## スキル列（試作）: 並べたスキルと、その枠のボタン
## スキル列。ツリーでスキルのノードを取ると空いた枠に入る。空いた枠は ""
var _skills: Array[String] = _empty_skills()
## ツリーの下の中央のスキルバー。先頭に装備している武器の初期スキル（押しても替わらない）、続けてスキル列の枠
var _skill_bar: SkillBar
## スキル列の枠をクリックしたときに枠の上に出す選択肢
var _skill_picker: SkillPicker
## ツリーの画面で、スキル列を曲の拍に合わせて試しに鳴らす。_preview_sound は最後に鳴らした音（確認用）
var _preview := SkillPreview.new()
var _preview_sound := ""
## 開発用のコマンド欄（開発中の実行でだけ作る）と、無敵か（コマンドの god）
var _debug_console: DebugConsole
var _god := false
var _reroll_button: Button
var _stat_panel: StatPanel
## 見出しの下に出す一言（結果の詳細や、保存・読み込みの結果）
var _exp_button: Button
var _message_label: Label
var _tooltip: NodeTooltip
## Shift を押している間、カーソルを合わせたアイテムの横に出す装備中のアイテムの説明（指輪は2つまで）
var _compare_tooltips: Array[NodeTooltip] = []
## カーソルを合わせているアイテム。なければ null
var _hovered_item: Item
## 説明を出す行の範囲。横に出すときだけ使う（左右の欄の説明は、一覧を隠さないよう欄の外に出す）
var _anchor := Rect2()
## 説明を出す側: -1 なら _anchor の左、1 なら右、0 ならカーソルの近く、ANCHOR_ABOVE なら _anchor（スキルバーの枠）の上
var _anchor_side := 0
const ANCHOR_ABOVE := 2
## 取得できないノードをクリックしたときに、カーソルのそばに理由を出す
var _floating_message: FloatingMessage
## ツリー上の最後のカーソル位置（画面の座標）。ツールチップをこの近くに出す
var _cursor := Vector2.ZERO
var _save_dialog: FileDialog
## 効果音。一時停止メニューのボタンでも鳴るよう、Main と同じく一時停止中も動く
var _sound: SoundPlayer
## BGM。流していれば、ウェーブのスキルは曲の拍で撃つ
var _bgm: Bgm
var _open_dialog: FileDialog


func _ready() -> void:
	# 一時停止中も Esc を受け取れるようにする。ウェーブだけは一時停止で止まる
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shop_rng.randomize()
	_settings = Settings.load_settings()
	_settings.apply()
	_build_ui()
	var run := RunSave.load_run()
	if run.is_empty():
		_start_new_run()
	else:
		_restore_run(run)
		_resume_label.text = "ウェーブ %d / %d　レベル %d" % [_stage_number, StageRoute.LENGTH, _level.level]
		_show_tree_screen()
		_resume_menu.show()
	if Bgm.autoplay:
		_bgm.play()
	if OS.is_debug_build():
		DebugCommands.run_args(self, OS.get_cmdline_user_args())


## 新しいツリーでランを始める。ゲームはツリー画面ではなく、ウェーブ1の戦闘から始まる。
func _start_new_run() -> void:
	_resume_menu.hide()
	_randomize_seed()
	_start_stage()


## 読み込んである途中経過の、ウェーブの合間の画面から続ける。
func _resume() -> void:
	_resume_menu.hide()


func _restore_run(run: Dictionary) -> void:
	_allocation = run["allocation"]
	_level = run["level"]
	_inventory = run["inventory"]
	_equipment = run["equipment"]
	_shop = run["shop"]
	_skills = run["skills"] if not run["skills"].is_empty() else _empty_skills()
	if _shop.offers.size() != Shop.OFFER_COUNT:
		_shop.restock(_shop_rng, _level)
	_stage_number = run["stage_number"]
	_music_step = run["music_step"]
	_title_label.text = "スキルツリー"
	_message_label.text = ""
	_show_run()


func _autosave() -> void:
	RunSave.save(_allocation, _level, _stage_number, _inventory, _equipment, _shop, _skills, _music_step)


func _build_ui() -> void:
	_sound = SoundPlayer.new()
	add_child(_sound)
	_bgm = Bgm.new()
	_bgm.song_changed.connect(_on_song_changed)
	add_child(_bgm)

	var background := ColorRect.new()
	background.color = Color("1b1d23")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var layout := HBoxContainer.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layout)
	_tree_screen = layout

	layout.add_theme_constant_override("separation", 0)
	layout.add_child(_make_status_column())

	# 中央は、上にラン（ルート）と結果、その下にツリーを置く
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 0)
	layout.add_child(center)
	_route_bar = RouteBar.new()
	center.add_child(_route_bar)

	_title_label = _make_label("")
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_title_label)
	_message_label = _make_label("")
	_message_label.add_theme_color_override("font_color", Color("b8bcc8"))
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 長い文で中央の列が広がって、左右の欄を押し出さないよう折り返す
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(_message_label)

	_view = SkillTreeView.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.node_unlocked.connect(_on_node_unlocked)
	_view.node_hovered.connect(_on_node_hovered)
	_view.unlock_failed.connect(_on_unlock_failed)
	_view.gui_input.connect(_on_view_gui_input.bind(_view))
	_view.mouse_exited.connect(func(): _hide_tooltip())
	center.add_child(_view)
	center.add_child(_make_skill_bar())
	center.add_child(_make_shop_row())

	var hint := _make_label("緑のノードをクリックで取得　ホイールで拡縮　ドラッグで移動　Esc でメニュー")
	hint.add_theme_color_override("font_color", Color("6f7483"))
	hint.add_theme_font_size_override("font_size", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(hint)

	layout.add_child(_make_inventory_column())

	_save_dialog = _make_file_dialog(FileDialog.FILE_MODE_SAVE_FILE)
	_save_dialog.file_selected.connect(_save_tree)
	_open_dialog = _make_file_dialog(FileDialog.FILE_MODE_OPEN_FILE)
	_open_dialog.file_selected.connect(_load_tree)

	_stage_view = StageView.new()
	_stage_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_view.finished.connect(_on_stage_finished)
	_stage_view.sound = _sound
	_stage_view.hide()
	_stage_view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_stage_view)

	_pause_menu = _make_pause_menu()
	add_child(_pause_menu)
	_options_menu = OptionsMenu.new(_settings)
	_options_menu.back_button.pressed.connect(func(): _sound.play("click"))
	_options_menu.closed.connect(func(): _pause_menu.show())
	add_child(_options_menu)
	# 開発用のコマンド欄は、開発中の実行（エディタからなど）でだけ作る
	if OS.is_debug_build():
		_debug_console = DebugConsole.new()
		_debug_console.main = self
		_debug_console.position = Vector2(16, 60)
		add_child(_debug_console)
	_resume_menu = _make_resume_menu()
	add_child(_resume_menu)

	# 戦闘の画面の上に重ねて出す
	_battle_tooltip = NodeTooltip.new()
	_stage_view.add_child(_battle_tooltip)
	_battle_tooltip.top_level = true
	_battle_tooltip.hide()
	_stage_view.skill_bar.slot_hovered.connect(_on_battle_slot_hovered)

	# ツリーの上に重ねて出すので、ツリー画面より後に足す
	_tooltip = NodeTooltip.new()
	_tree_screen.add_child(_tooltip)
	_tooltip.top_level = true
	for i in 2:
		var compare := NodeTooltip.new()
		_tree_screen.add_child(compare)
		compare.top_level = true
		_compare_tooltips.append(compare)
	_skill_picker = SkillPicker.new()
	_tree_screen.add_child(_skill_picker)
	_skill_picker.chosen.connect(_on_skill_chosen)
	_skill_picker.option_hovered.connect(_on_skill_option_hovered)
	_floating_message = FloatingMessage.new()
	_tree_screen.add_child(_floating_message)
	_floating_message.top_level = true


## 左右の列の外枠。中身は縦に並べる。
func _make_column(content: Array[Control]) -> Control:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	for control in content:
		column.add_child(control)
	return margin


## 列の高さいっぱいに広がる、暗い色の枠。
func _make_frame() -> PanelContainer:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("14151a")
	style.set_corner_radius_all(6)
	style.set_content_margin_all(FRAME_MARGIN)
	frame.add_theme_stylebox_override("panel", style)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return frame


## 左の列: EXP を買うボタンとステータスの表（取れるノードはツリーで光り、クレジットはショップの見出しに出る）。
func _make_status_column() -> Control:
	var frame := _make_frame()
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	frame.add_child(lines)
	_exp_button = _make_button("EXP +%d（%d クレジット）" % [Shop.EXP_AMOUNT, Shop.EXP_PRICE], _buy_exp)
	lines.add_child(_exp_button)
	lines.add_child(HSeparator.new())
	_stat_panel = StatPanel.new()
	_stat_panel.stat_hovered.connect(_on_stat_hovered)
	for group in Stats.GROUPS:
		for stat in group["stats"]:
			for control: Control in _stat_panel.row_controls(stat):
				control.gui_input.connect(_on_view_gui_input.bind(control))
	lines.add_child(_stat_panel)
	var column := _make_column([frame])
	column.custom_minimum_size.x = 276
	return column


## ツリーの下のスキルバー。スキル列の枠をクリックすると持っているスキルの選択肢が出て、ドラッグすると枠どうしが入れ替わり、
## カーソルを合わせると説明が出る。
func _make_skill_bar() -> Control:
	_skill_bar = SkillBar.new()
	_skill_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skill_bar.slot_pressed.connect(_on_skill_slot_pressed)
	_skill_bar.slot_dragged.connect(_on_skill_slot_dragged)
	_skill_bar.slot_hovered.connect(_on_skill_slot_hovered)
	return _skill_bar


## スキル列の枠の中身を、実際に撃つスキルにする。武器の枠は装備中の武器の初期スキル。
func _resolve_skill(skill: String) -> String:
	return _first_weapon().get("skill", "shot") if skill == Skills.WEAPON else skill


## 枠をクリックすると、その枠の上に持っているスキル（武器・ポーション・ツリーで取ったスキル）の選択肢を出す。
## 開いている枠をもう一度クリックすると閉じる
func _on_skill_slot_pressed(index: int) -> void:
	if _skill_picker.visible and _skill_picker.slot == index:
		_skill_picker.close()
		return
	var owned := [Skills.WEAPON, Skills.POTION] + _learned_skills()
	# 開発用のコマンド（skill）で枠に入れたスキルも選べるようにする
	for skill in _skills:
		if skill != "" and not owned.has(skill):
			owned.append(skill)
	var options := []
	for option in owned:
		var at := index if _skills[index] == option else _skills.find(option)
		options.append({"option": option, "skill": _resolve_skill(option), "slot": at})
	var rect := _skill_bar.slot_rects()[index]
	_hide_tooltip()
	_skill_picker.open(index, options, Rect2(_skill_bar.get_global_rect().position + rect.position, rect.size))


## 選択肢から選んだスキルを枠に入れる。ほかの枠にあればその枠と入れ替える（Skills.choose）
func _on_skill_chosen(index: int, option: String) -> void:
	_skills = Skills.choose(_skills, index, option)
	_hide_tooltip()
	_refresh_skills()
	_autosave()


func _on_skill_option_hovered(option: String) -> void:
	if option == "":
		_hide_tooltip()
		return
	_show_skill_tooltip(_resolve_skill(option), _first_weapon(), _skill_picker.get_global_rect())


## スキル列の枠どうしをドラッグすると入れ替える。武器の枠も動かせる。
func _on_skill_slot_dragged(from: int, to: int) -> void:
	var skill := _skills[from]
	_skills[from] = _skills[to]
	_skills[to] = skill
	_refresh_skills()
	_autosave()


func _on_skill_slot_hovered(index: int) -> void:
	if index < 0:
		_hide_tooltip()
		return
	var entry: Dictionary = _skill_bar.entries[index]
	if entry["skill"] == "":
		_hide_tooltip()
		return
	var weapon := _first_weapon()
	var rect := _skill_bar.slot_rects()[index]
	_show_skill_tooltip(entry["skill"], weapon, Rect2(_skill_bar.get_global_rect().position + rect.position, rect.size))


## ランの始めのスキル列（射撃とポーションの交互）
static func _empty_skills() -> Array[String]:
	return Skills.START_SKILLS.duplicate()


## ツリーで取ったスキル（取った順）
func _learned_skills() -> Array:
	var learned := []
	for effect in _allocation.unlocked_effects():
		if effect["type"] == "skill" and not learned.has(effect["skill"]):
			learned.append(effect["skill"])
	return learned


## 取ったスキルがまだ列になければ、ランの始めに置いてあった枠（空き・ポーション・2つ目からの武器の枠）を左から置き換える。
func _slot_new_skills() -> void:
	for skill in _learned_skills():
		if _skills.has(skill):
			continue
		var first_weapon := _skills.find(Skills.WEAPON)
		for i in range(1, _skills.size()):
			var placeholder := _skills[i] in ["", Skills.POTION] or (_skills[i] == Skills.WEAPON and i != first_weapon)
			if placeholder:
				_skills[i] = skill
				break


func _refresh_skills() -> void:
	var entries := []
	var links := Skills.links(_skills.map(_resolve_skill))
	for i in _skills.size():
		var skill := _skills[i]
		entries.append({"skill": _resolve_skill(skill), "weapon": skill == Skills.WEAPON, "charge": 1.0, "active": true,
			"link": links[i]})
	_skill_bar.entries = entries


## ツリーの下の店: 棚とリロールのボタン。
func _make_shop_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_shop_view = ShopView.new()
	_shop_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_view.item_hovered.connect(_on_shop_item_hovered)
	_shop_view.buy_requested.connect(_on_buy_requested)
	_shop_view.gui_input.connect(_on_view_gui_input.bind(_shop_view))
	row.add_child(_shop_view)
	_reroll_button = _make_button("", _reroll)
	_reroll_button.custom_minimum_size = Vector2(96, 0)
	_reroll_button.size_flags_vertical = Control.SIZE_SHRINK_END
	_reroll_button.custom_minimum_size.y = ShopView.HEIGHT - ShopView.HEADER
	row.add_child(_reroll_button)
	return row


## 右の列: 装備とインベントリ、その下に次のウェーブへ進むボタン。
func _make_inventory_column() -> Control:
	var frame := _make_frame()
	_inventory_view = InventoryView.new()
	_inventory_view.item_hovered.connect(_on_item_hovered)
	_inventory_view.equipment_changed.connect(_on_equipment_changed)
	_inventory_view.items_merged.connect(_on_items_merged)
	_inventory_view.merge_failed.connect(_on_merge_failed)
	_inventory_view.sell_requested.connect(_on_sell_requested)
	_inventory_view.gui_input.connect(_on_view_gui_input.bind(_inventory_view))
	_inventory_view.mouse_exited.connect(func(): _hide_tooltip())
	_inventory_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.add_child(_inventory_view)

	_start_button = _make_button("", _start_stage)
	_start_button.custom_minimum_size.y = 50
	_start_button.add_theme_font_size_override("font_size", 24)
	return _make_column([frame, _start_button])


## 後ろの画面を半透明の幕で覆って中央に出す、隠れた状態のメニュー。[幕, 中身を足すメニュー] を返す。
func _make_overlay(title_text: String) -> Array[Control]:
	# 幕はクリックも通さない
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

	var title := _make_label(title_text)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(title)
	return [overlay, menu]


func _make_resume_menu() -> Control:
	var parts := _make_overlay("前回の途中から始めますか？")
	_resume_label = _make_label("")
	_resume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parts[1].add_child(_resume_label)
	for button in [_make_button("続きから", _resume), _make_button("最初から", _start_new_run)]:
		button.custom_minimum_size.y = 44
		parts[1].add_child(button)
	return parts[0]


func _make_pause_menu() -> Control:
	var parts := _make_overlay("一時停止中")
	var overlay := parts[0]
	var menu := parts[1]
	menu.add_child(_make_button("再開", _toggle_pause))
	menu.add_child(_make_button("オプション", _open_options))
	menu.add_child(_make_button("ゲームを終了", func(): get_tree().quit()))

	# 開発用: シードからツリーを作り直す・ツリーを保存して読み込む。どれも実行するとツリー画面に戻る
	menu.add_child(HSeparator.new())
	var dev_title := _make_label("開発用")
	dev_title.add_theme_color_override("font_color", Color("8a8fa0"))
	menu.add_child(dev_title)
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "シード（数値または文字列）"
	_seed_edit.text_submitted.connect(func(_text): _run_dev_action(_generate))
	menu.add_child(_seed_edit)
	var buttons := HBoxContainer.new()
	menu.add_child(buttons)
	buttons.add_child(_make_button("生成", func(): _run_dev_action(_generate)))
	buttons.add_child(_make_button("ランダム", func(): _run_dev_action(_randomize_seed)))
	buttons.add_child(_make_button("リセット", func(): _run_dev_action(_reset)))
	var file_buttons := HBoxContainer.new()
	menu.add_child(file_buttons)
	file_buttons.add_child(_make_button("保存", func(): _save_dialog.popup_centered_ratio(0.6)))
	file_buttons.add_child(_make_button("読み込み", func(): _open_dialog.popup_centered_ratio(0.6)))
	return overlay


## 一時停止メニューの開発用の操作を実行し、メニューを閉じてツリー画面に戻る。
func _run_dev_action(action: Callable) -> void:
	action.call()
	_autosave()
	if _pause_menu.visible:
		_toggle_pause()
	_show_tree_screen()


func _show_tree_screen() -> void:
	_battle_tooltip.hide()
	_stage_view.stop()
	_stage_view.hide()
	_tree_screen.show()
	# ショップの画面では曲を小さく、水の中のようにくぐもらせる
	_bgm.muffle(true)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_SLASH and _debug_console != null and not _debug_console.visible:
		_debug_console.open()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE and not _resume_menu.visible and not _options_menu.visible:
		_toggle_pause()
		get_viewport().set_input_as_handled()


## 一時停止したまま、一時停止メニューの代わりにオプションを出す。戻ると一時停止メニューに戻る
func _open_options() -> void:
	_pause_menu.hide()
	_options_menu.open()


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
	button.pressed.connect(func(): _sound.play("click"))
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


## ウェーブ1からやり直す。表示中のツリーはそのまま使う。
func _reset() -> void:
	_show_tree(_allocation.tree)


func _show_tree(tree: SkillTree) -> void:
	_allocation = SkillAllocation.new(tree, 0)
	_level = PlayerLevel.new()
	_inventory = Inventory.new()
	_equipment = Equipment.starter()
	_shop = Shop.new()
	_shop.restock(_shop_rng, _level)
	_skills = _empty_skills()
	_allocation.extra_sources = _equipment.sources()
	_stage_number = 1
	_music_step = 0
	_title_label.text = "スキルツリー"
	_message_label.text = ""
	_show_run()


## 今のランのツリー・アイテム・ステータスを画面に出す。
func _show_run() -> void:
	_inventory_view.show_items(_inventory, _equipment)
	_shop_view.show_shop(_shop)
	_refresh_skills()
	_view.set_tree(_allocation.tree, _allocation)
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
	_autosave()
	_message_label.text = "読み込みました: %s" % path.get_file()
	if _pause_menu.visible:
		_toggle_pause()
	_show_tree_screen()


## 数値ならそのまま、それ以外の文字列はハッシュ値をシードにする。
func _seed_from_text(text: String) -> int:
	return text.to_int() if text.is_valid_int() else hash(text)


func _start_stage() -> void:
	_skill_picker.close()
	_tree_screen.hide()
	_hide_tooltip()
	_stage_view.show()
	var stage := Stage.new(_allocation.all_effects(), randi(), _stage_number, _level, _equipment.weapons())
	stage.invincible = _god
	# 空いた枠 "" は休みとして残す（小節の何拍目かで撃つ枠が決まる）
	stage.skills.assign(_skills.map(_resolve_skill))
	if _bgm.has_music():
		stage.use_music(_bgm.clock, _bgm.grid)
	_bgm.muffle(false)
	# ツリーのスキルが1つ入ると曲が始まり、ウェーブごとに楽器が1つ増える。変わるのは戦闘中（ショップの画面では今の曲のまま）
	_music_step = Bgm.next_step(_music_step, stage.skills)
	_bgm.set_step(_music_step)
	_set_climax(stage)
	# 攻撃速度が上がると曲のテンポが上がる（次の小節の頭から）
	_bgm.set_tempo(Bgm.tempo(stage._stats()["speed"]))
	_stage_view.start(stage, _level)


## 曲が替わったら、戦っているウェーブも新しい曲の拍で撃つ
func _on_song_changed() -> void:
	if _stage_view.stage != null:
		_stage_view.stage.use_music(_bgm.clock, _bgm.grid)
		_set_climax(_stage_view.stage)


## ウェーブの終わりの8小節で、リードの決めのフレーズを2回鳴らす（ウェーブは小節の頭で終わるので、フレーズの終わりとクリアが重なる）
func _set_climax(stage: Stage) -> void:
	if not _bgm.has_music() or stage.clock != _bgm.clock:
		return
	var end := stage.clock.time() + stage.duration - stage.time
	_bgm.set_climax(end - SynthSong.LEAD_BARS * 240.0 / stage.beat_grid.bpm)


func _on_stage_finished(stage: Stage) -> void:
	# 決着の演出（敵が消えて「ウェーブクリア！」が出る）は StageView が済ませてから finished を出す
	_show_tree_screen()
	if stage.state == Stage.State.CLEARED:
		if StageRoute.is_last(stage.number):
			_reset()
			_autosave()
			_title_label.text = "ラン完走！"
			_message_label.text = "全%dウェーブをクリア。ウェーブ1からやり直します（ツリーの形はそのまま）" % StageRoute.LENGTH
			return
		var gained := _level.add_exp(stage.exp)
		_allocation.points += gained
		_stage_number += 1
		_title_label.text = "ウェーブ %d クリア！" % stage.number
		_shop.credits += stage.credits
		_message_label.text = "%d体撃破　EXP +%d　レベル +%d　クレジット +%d　アイテム +%d" \
			% [stage.kills, stage.exp, gained, stage.credits, stage.loot.size()]
		_store_loot(stage.loot)
		_shop.restock(_shop_rng, _level)
		_refresh_status()
		_autosave()
	else:
		# 力尽きたら、新しいツリーで新しいランを始める（ローグライク）
		var reached := stage.number
		_randomize_seed()
		_autosave()
		_title_label.text = "ウェーブ %d で力尽きた" % reached
		_message_label.text = ""


## 拾ったアイテムを、レアリティの高いものから順にインベントリに入れる。入りきらないものは売り、結果の文に書き足す。
func _store_loot(loot: Array[Item]) -> void:
	var sorted := loot.duplicate()
	sorted.sort_custom(func(a: Item, b: Item): return Item.RARITIES.find(a.rarity) > Item.RARITIES.find(b.rarity))
	var before := _shop.credits
	var sold := 0
	for item in sorted:
		if not _inventory.add(item):
			_shop.sell(item, _inventory, _equipment)
			sold += 1
	if sold > 0:
		_message_label.text += "（入りきらない%d個を売却　クレジット +%d）" % [sold, _shop.credits - before]
	_inventory_view.queue_redraw()


func _refresh_status() -> void:
	_exp_button.disabled = not _shop.can_buy_exp()
	_reroll_button.text = "リロール\n%d" % _shop.reroll_price()
	_reroll_button.disabled = not _shop.can_reroll()
	_shop_view.queue_redraw()
	_start_button.text = "GO（ウェーブ %d / %d）" % [_stage_number, StageRoute.LENGTH]
	_route_bar.current = _stage_number
	var stats := _allocation.stats()
	_stat_panel.show_stats(stats)
	# ノードやアイテムで攻撃速度が変わったら、ツリーの画面でも次の小節の頭から曲のテンポを合わせる
	_bgm.set_tempo(Bgm.tempo(stats["speed"]))


func _on_node_hovered(node: SkillNode) -> void:
	_tooltip.show_node(node, _allocation, _view.debug_visible)
	_anchor_side = 0
	_move_tooltip()


func _on_node_unlocked(node: SkillNode) -> void:
	_sound.play("unlock")
	_slot_new_skills()
	_refresh_skills()
	_refresh_status()
	_autosave()
	# 取得済みになったので、出ている説明を更新する
	_on_node_hovered(node)


func _on_unlock_failed(_node: SkillNode, reason: String) -> void:
	_sound.play("deny")
	_floating_message.popup(reason, _cursor)


func _on_item_hovered(item: Item) -> void:
	if item == null:
		_hide_tooltip()
		return
	_hovered_item = item
	_tooltip.show_item(item, _equipment, _allocation.unlocked_effects())
	_anchor_to(_inventory_view, _inventory_view.item_rect(item).position.y, -1)
	_move_tooltip()
	_update_compare()


## スキルバーの枠にカーソルを合わせたときに、skill の説明を枠（rect、画面の座標）の上に出す。
## ダメージは weapon と、ツリー・装備の効果で計算する。
func _show_skill_tooltip(skill: String, weapon: Dictionary, rect: Rect2, tooltip: NodeTooltip = null) -> void:
	if tooltip == null:
		tooltip = _tooltip
	tooltip.show_skill(skill, _allocation.all_effects(), weapon)
	_anchor = rect
	_anchor_side = ANCHOR_ABOVE
	_move_tooltip(tooltip)


## 戦闘中のスキルバーの枠にカーソルを合わせた（外れたら -1）。ショップの画面と同じ説明を出す
func _on_battle_slot_hovered(index: int) -> void:
	var bar := _stage_view.skill_bar
	if index < 0 or index >= bar.entries.size() or bar.entries[index]["skill"] == "":
		_battle_tooltip.hide()
		return
	var rect := bar.slot_rects()[index]
	_show_skill_tooltip(bar.entries[index]["skill"], _first_weapon(), Rect2(bar.get_global_rect().position + rect.position, rect.size), _battle_tooltip)


## スキル列のスキルのダメージの元になる、1つ目の武器（なければ素手）
func _first_weapon() -> Dictionary:
	var weapons: Array = _equipment.weapons()
	return weapons[0] if not weapons.is_empty() else {}


## 説明と、比較のために横に出した説明をまとめて隠す。
func _hide_tooltip() -> void:
	_hovered_item = null
	_tooltip.hide()
	for compare in _compare_tooltips:
		compare.hide()


## Shift を押していれば、カーソルを合わせたアイテムと同じ欄の装備中のアイテムの説明を横に並べる。
func _update_compare() -> void:
	var targets: Array[Item] = []
	if _hovered_item != null and _tooltip.visible and Input.is_physical_key_pressed(KEY_SHIFT):
		targets = _equipment.compare_targets(_hovered_item)
	for i in _compare_tooltips.size():
		if i < targets.size():
			_compare_tooltips[i].show_item(targets[i], _equipment, _allocation.unlocked_effects(), true)
		else:
			_compare_tooltips[i].hide()
	_place_compare()


func _place_compare() -> void:
	var shown := _compare_tooltips.filter(func(t: NodeTooltip): return t.visible)
	if shown.is_empty():
		return
	var sizes := shown.map(func(t: NodeTooltip): return t.get_combined_minimum_size())
	var main := Rect2(_tooltip.position, _tooltip.get_combined_minimum_size())
	var positions := NodeTooltip.place_beside(main, sizes, get_viewport_rect())
	_tooltip.position = positions[0]
	for i in shown.size():
		shown[i].position = positions[i + 1]


## Alt を押している間だけ、出ている説明に状態の言葉の意味を足す。
## Alt+Tab で離したことが届かなくても戻るよう、押しているかを毎フレーム見る。
func _process(delta: float) -> void:
	_update_preview(delta)
	var detailed := Input.is_physical_key_pressed(KEY_ALT)
	if _tooltip.detailed == detailed:
		return
	for tooltip: NodeTooltip in [_tooltip, _battle_tooltip] + _compare_tooltips:
		tooltip.detailed = detailed
	for tooltip: NodeTooltip in [_tooltip, _battle_tooltip]:
		if tooltip.visible:
			_move_tooltip(tooltip)


## ツリーの画面で、拍の線をまたぐたびにスキル列の次の枠を光らせ、撃ったときと同じ音を小さく鳴らす（空いた枠は休み）。
## 曲が流れていれば曲の拍に合わせる。戦闘中と一時停止中は鳴らさない
func _update_preview(delta: float) -> void:
	if not _tree_screen.visible or get_tree().paused:
		return
	if _bgm.has_music() and (_preview.clock != _bgm.clock or _preview.grid != _bgm.grid):
		_preview.use(_bgm.clock, _bgm.grid)
	_preview.advance(delta)
	var slot := _preview.step(_skills.size())
	if slot >= 0:
		var sound := SkillPreview.sound(_resolve_skill(_skills[slot]))
		if sound != "":
			_sound.play(sound, SkillPreview.VOLUME_DB)
			_preview_sound = sound
	for i in _skill_bar.entries.size():
		_skill_bar.entries[i]["pulse"] = _preview.pulse(i)
	_skill_bar.queue_redraw()


## Shift の押し下げと離しは、どの画面部品がフォーカスを持っていても受け取る。
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_SHIFT and not event.echo and _hovered_item != null:
		_update_compare()


func _on_stat_hovered(stat: String) -> void:
	_tooltip.show_stat(stat, _allocation, ItemGenerator.rarity_odds(_level.level) if stat == "drop_rate" else [])
	if stat == "":
		return
	var row: Control = _stat_panel.row_controls(stat)[1]
	_anchor_to(_stat_panel, row.global_position.y - _stat_panel.global_position.y, 1)
	_move_tooltip()


func _on_items_merged(_item: Item) -> void:
	_sound.play("merge")
	_apply_equipment()


func _on_sell_requested(item: Item) -> void:
	_shop.sell(item, _inventory, _equipment)
	_sound.play("coin")
	_apply_equipment()


func _buy_exp() -> void:
	var gained := _shop.buy_exp(_level)
	_allocation.points += gained
	if gained > 0:
		_sound.play("unlock")
	_refresh_status()
	_autosave()


func _on_shop_item_hovered(item: Item) -> void:
	if item == null:
		_hide_tooltip()
		return
	_hovered_item = item
	_tooltip.show_item(item, _equipment, _allocation.unlocked_effects())
	_anchor_side = 0
	_move_tooltip()
	_update_compare()


func _on_buy_requested(index: int) -> void:
	var reason := _shop.buy_failure(index, _inventory)
	if reason != "":
		_sound.play("deny")
		_floating_message.popup(reason, _cursor)
		return
	_shop.buy(index, _inventory)
	_sound.play("coin")
	_inventory_view.queue_redraw()
	_refresh_status()
	_autosave()


func _reroll() -> void:
	if _shop.reroll(_shop_rng, _level):
		_hide_tooltip()
		_refresh_status()
		_autosave()


func _on_merge_failed(reason: String) -> void:
	_sound.play("deny")
	_floating_message.popup(reason, _cursor)


func _on_equipment_changed() -> void:
	_sound.play("equip")
	_apply_equipment()


func _apply_equipment() -> void:
	_allocation.extra_sources = _equipment.sources()
	_refresh_status()
	_refresh_skills()
	_autosave()


## ツリーやインベントリのホバー判定より先に呼ばれるので、ここでカーソル位置を覚えておく
func _on_view_gui_input(event: InputEvent, source: Control) -> void:
	if event is InputEventMouseMotion:
		_cursor = source.get_global_transform_with_canvas() * event.position
		if _tooltip.visible:
			_move_tooltip()


## 説明を、panel の外側（side が -1 なら左、1 なら右）の、panel の上端から y の高さに出すようにする。
func _anchor_to(panel: Control, y: float, side: int) -> void:
	var frame := panel.get_global_rect().grow(FRAME_MARGIN)
	_anchor = Rect2(frame.position.x, panel.global_position.y + y, frame.size.x, 0.0)
	_anchor_side = side


func _move_tooltip(tooltip: NodeTooltip = null) -> void:
	if tooltip == null:
		tooltip = _tooltip
	var tooltip_size := tooltip.get_combined_minimum_size()
	if _anchor_side == 0:
		tooltip.position = NodeTooltip.place(_cursor, tooltip_size, get_viewport_rect())
	elif _anchor_side == ANCHOR_ABOVE:
		tooltip.position = NodeTooltip.place_above(_anchor, tooltip_size, get_viewport_rect())
	else:
		tooltip.position = NodeTooltip.place_side(_anchor, tooltip_size, get_viewport_rect(), _anchor_side < 0)
	_place_compare()
