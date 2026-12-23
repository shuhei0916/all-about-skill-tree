class_name OptionsMenu
extends ColorRect
## オプションの画面（一時停止メニューから開く）。動かすとすぐに効き、その場で保存する。

signal closed

var settings: Settings
var master_slider: HSlider
var sfx_slider: HSlider
var music_slider: HSlider
## オン・オフを文字で出す切り替えのボタン
var fullscreen_check: Button
var back_button: Button


func _init(target: Settings) -> void:
	settings = target
	# 一時停止中に開くので、止まらないようにする
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 後ろの画面を覆い、クリックも通さない
	color = Color(0, 0, 0, 0.6)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("23262e")
	style.border_color = Color("3a3f4b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 320
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)

	var title := Label.new()
	title.text = "オプション"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	master_slider = _add_slider(grid, "全体の音量", func(value: float): settings.master_volume = value)
	sfx_slider = _add_slider(grid, "効果音の音量", func(value: float): settings.sfx_volume = value)
	music_slider = _add_slider(grid, "音楽の音量", func(value: float): settings.music_volume = value)
	fullscreen_check = Button.new()
	fullscreen_check.toggle_mode = true
	fullscreen_check.custom_minimum_size.x = 80
	fullscreen_check.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fullscreen_check.toggled.connect(func(on: bool):
		settings.fullscreen = on
		_update_toggle_text()
		_changed())
	grid.add_child(_label("フルスクリーン"))
	grid.add_child(fullscreen_check)

	back_button = Button.new()
	back_button.text = "戻る"
	back_button.pressed.connect(close)
	column.add_child(back_button)


## 今の設定を画面に出して開く。
func open() -> void:
	master_slider.set_value_no_signal(settings.master_volume)
	sfx_slider.set_value_no_signal(settings.sfx_volume)
	music_slider.set_value_no_signal(settings.music_volume)
	fullscreen_check.set_pressed_no_signal(settings.fullscreen)
	_update_toggle_text()
	show()


func _update_toggle_text() -> void:
	fullscreen_check.text = "オン" if fullscreen_check.button_pressed else "オフ"


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _add_slider(grid: GridContainer, text: String, assign: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size.x = 180
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float):
		assign.call(value)
		_changed())
	grid.add_child(_label(text))
	grid.add_child(slider)
	return slider


func _changed() -> void:
	settings.apply()
	settings.save()


static func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label
