class_name NodeTooltip
extends PanelContainer
## スキルツリーのノードやアイテムにカーソルを合わせたときに、カーソルの近くに出す説明。
## ノード（アイテム）の名前・効果と、取得（装備）したときにステータスがどう変わるかを見せる。

const WIDTH := 280.0
## 行の頭に付けるステータスのアイコンの大きさ
const ICON_SIZE := 16
## カーソルからツールチップの角までのずれ
const CURSOR_OFFSET := Vector2(16, 16)
const BORDER_COLOR := Color("5b6070")

## 表示している文章（アイコンを除く）
var text: String:
	get:
		return _label.get_parsed_text()

## アイコンを含めた BBCode
var bbcode: String:
	get:
		return _label.text

var _label := RichTextLabel.new()
var _style := StyleBoxFlat.new()


func _init() -> void:
	# ツールチップがカーソルの下に来ても、ツリーのホバーやクリックを邪魔しない
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style.bg_color = Color("101216")
	_style.border_color = BORDER_COLOR
	_style.set_border_width_all(1)
	_style.set_corner_radius_all(4)
	_style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", _style)
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_label.custom_minimum_size.x = WIDTH
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	hide()


## node の説明を表示する。node が null なら隠れる。
func show_node(node: SkillNode, allocation: SkillAllocation) -> void:
	if node == null:
		hide()
		return
	_style.border_color = BORDER_COLOR
	_show_text(_describe(node, allocation))


## item の説明を表示する。枠はレアリティの色にする。
## allocation の extra_sources には、equipment の出どころが入っているものとする。
func show_item(item: Item, allocation: SkillAllocation, equipment: Equipment) -> void:
	_style.border_color = Item.RARITY_COLORS[item.rarity]
	var lines: Array[String] = [
		"【%s】" % item.display_name(),
		"%s　%s　アイテムレベル %d" % [item.base_name, Item.RARITY_LABELS[item.rarity], item.item_level],
	]
	lines.append_array(_effect_lines(item.implicits))
	if not item.affixes.is_empty():
		lines.append("――――――――")
		lines.append_array(_effect_lines(item.affixes.map(func(a: Dictionary): return a["effect"])))
	if equipment.slot_of(item) != "":
		lines.append("装備中")
	else:
		# 入るスロットのアイテムと入れ替えたときの変化（指輪は空いている指輪欄に入る）
		lines.append("装備すると:")
		lines.append_array(_changes(allocation.stats(),
			Stats.calculate(allocation.unlocked_effects() + equipment.effects_if_equipped(item))))
	_show_text("\n".join(lines))


## stat の値と、それが何によって上がっているか（出どころごとの内訳）を表示する。stat が "" なら隠れる。
func show_stat(stat: String, allocation: SkillAllocation) -> void:
	if stat == "":
		hide()
		return
	_style.border_color = BORDER_COLOR
	var lines: Array[String] = [
		"%s%s %s" % [_icon(stat), Stats.LABELS[stat], Stats.format_value(stat, allocation.stats()[stat])],
		"――――――――",
	]
	lines.append_array(Stats.breakdown(stat, allocation.sources()))
	_show_text("\n".join(lines))


func _show_text(text: String) -> void:
	_label.text = text
	# 文章の長さが変わったので、大きさを中身に合わせて縮め直す
	reset_size()
	show()


## カーソルの右下に出す位置。右や下にはみ出すときはカーソルの反対側に出し、それでもはみ出すなら bounds に収める。
static func place(cursor: Vector2, tooltip_size: Vector2, bounds: Rect2) -> Vector2:
	var pos := cursor + CURSOR_OFFSET
	if pos.x + tooltip_size.x > bounds.end.x:
		pos.x = cursor.x - CURSOR_OFFSET.x - tooltip_size.x
	if pos.y + tooltip_size.y > bounds.end.y:
		pos.y = cursor.y - CURSOR_OFFSET.y - tooltip_size.y
	return pos.clamp(bounds.position, (bounds.end - tooltip_size).max(bounds.position))


func _describe(node: SkillNode, allocation: SkillAllocation) -> String:
	if node.kind == "root":
		return "スタート地点"
	# 名前のないノードは、種類名を出さずに効果から始める
	var lines: Array[String] = []
	if node.name != "":
		lines.append("【%s】" % node.name)
	lines.append_array(_effect_lines(node.effects))
	if allocation.is_unlocked(node.id):
		lines.append("取得済み")
		return "\n".join(lines)
	# 取得した場合にステータスがどう変わるかを見せる（条件付き効果は条件が成立していないときの値）
	lines.append_array(_changes(allocation.stats(), allocation.stats_if_unlocked(node.id)))
	if not allocation.can_unlock(node.id):
		lines.append("（まだ取得できません）")
	return "\n".join(lines)


## 表示上の値が変わるステータスを「  攻撃力 10 → 13」の行にする。
func _changes(before: Dictionary, after: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for stat in Stats.NAMES:
		if roundi(after[stat]) != roundi(before[stat]):
			lines.append("  %s%s %s → %s" % [_icon(stat),
				Stats.LABELS[stat], Stats.format_value(stat, before[stat]), Stats.format_value(stat, after[stat])])
	return lines


## 効果を1行ずつ、効くステータスのアイコンを付けて表す。
func _effect_lines(effects: Array) -> Array[String]:
	var lines: Array[String] = []
	for effect in effects:
		lines.append(_icon(Stats.effect_stat(effect)) + Stats.describe([effect]))
	return lines


## ステータスのアイコンの BBCode。stat が "" なら空。
func _icon(stat: String) -> String:
	if stat == "":
		return ""
	return "[img=%d]%s[/img] " % [ICON_SIZE, Stats.icon_path(stat)]
