class_name StatPanel
extends GridContainer
## ステータスを「アイコン・名前・値」の行で並べる（Brotato のステータス画面に倣う）。
## 値は基礎値より高ければ緑、低ければ赤で出す。

const ICON_SIZE := 20
const COLOR_UP := Color("7ee07e")
const COLOR_DOWN := Color("ff6b6b")
const COLOR_SAME := Color("e8e8e8")

var _name_labels := {}
var _value_labels := {}


func _init() -> void:
	columns = 3
	add_theme_constant_override("h_separation", 8)
	add_theme_constant_override("v_separation", 2)
	for stat in Stats.NAMES:
		var icon := TextureRect.new()
		icon.texture = load(Stats.icon_path(stat))
		icon.custom_minimum_size = Vector2.ONE * ICON_SIZE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(icon)
		var name_label := Label.new()
		name_label.text = Stats.LABELS[stat]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(name_label)
		_name_labels[stat] = name_label
		var value_label := Label.new()
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(value_label)
		_value_labels[stat] = value_label


func show_stats(stats: Dictionary) -> void:
	for stat in Stats.NAMES:
		var color: Color = {1: COLOR_UP, 0: COLOR_SAME, -1: COLOR_DOWN}[Stats.compare_to_base(stat, stats[stat])]
		_value_labels[stat].text = Stats.format_value(stat, stats[stat])
		_value_labels[stat].add_theme_color_override("font_color", color)
		_name_labels[stat].add_theme_color_override("font_color", color)
