class_name NodeTooltip
extends PanelContainer
## スキルツリーのノードやアイテムにカーソルを合わせたときに、カーソルの近くに出す説明。
## ノードの名前・効果、アイテムの名前・効果を見せる。
## アイテムは PoE2 のように、Shift を押している間だけ装備中のアイテムの説明を横に並べて比べられる（並べるのは Main）。

## 説明の最小の幅。長い行は折り返さず、行に合わせて広げる
const WIDTH := 280.0
## 行の頭に付けるステータスのアイコンの大きさ
const ICON_SIZE := 16
## カーソルからツールチップの角までのずれ
const CURSOR_OFFSET := Vector2(16, 16)
const BORDER_COLOR := Color("5b6070")
## 比較の説明どうしの隙間
const GAP := 6.0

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
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = WIDTH
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	hide()


## node の説明を表示する。node が null なら隠れる。show_genes は遺伝子も書くか（F3 のデバッグ表示用）。
func show_node(node: SkillNode, allocation: SkillAllocation, show_genes := false) -> void:
	if node == null:
		hide()
		return
	_style.border_color = BORDER_COLOR
	_show_text(_describe(node, allocation, show_genes))


## item の説明を表示する。枠はレアリティの色にする。mergeable は合成できる相手がいるか。
func show_item(item: Item, equipment: Equipment, mergeable := false) -> void:
	_style.border_color = Item.RARITY_COLORS[item.rarity]
	var lines: Array[String] = [
		"【%s】" % item.base_name,
		"[color=#%s]%s[/color]" % [Item.RARITY_COLORS[item.rarity].to_html(false), Item.RARITY_LABELS[item.rarity]],
	]
	lines.append_array(_effect_lines(item.effects))
	if mergeable:
		lines.append("[color=#7ee07e]右クリックで合成[/color]")
	if equipment.slot_of(item) != "":
		lines.append("[color=#f2c14e]装備中[/color]")
	elif not equipment.compare_targets(item).is_empty():
		lines.append("[color=#6f7483]Shift で装備中のアイテムと比較[/color]")
	_show_text("\n".join(lines))


## stat の値と、何に効くか、基礎値からの変化、それが何によるものか（出どころごとの内訳）を表示する。stat が "" なら隠れる。
func show_stat(stat: String, allocation: SkillAllocation) -> void:
	if stat == "":
		hide()
		return
	_style.border_color = BORDER_COLOR
	var value: float = allocation.stats()[stat]
	var lines: Array[String] = ["%s%s %s" % [_icon(stat), Stats.LABELS[stat], Stats.format_value(stat, value)]]
	lines.append_array(StatInfo.meaning(stat, value))
	var color: Color = {1: StatPanel.COLOR_UP, 0: BORDER_COLOR.lightened(0.3), -1: StatPanel.COLOR_DOWN}[Stats.compare_to_base(stat, value)]
	lines.append("[color=#%s]%s[/color]" % [color.to_html(false), StatInfo.change(stat, value)])
	lines.append("――――――――")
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


## 比較の説明を、元の説明（main）の左に並べたときの位置を [元の説明, 比較の説明…] の順で返す。
## 左に入りきらなければ全体を右にずらす。上端はそろえ、いちばん背の高い説明が bounds に収まる高さにする。
static func place_beside(main: Rect2, sizes: Array, bounds: Rect2) -> Array[Vector2]:
	var left := main.position.x
	var tallest := main.size.y
	for s: Vector2 in sizes:
		left -= GAP + s.x
		tallest = maxf(tallest, s.y)
	var shift := maxf(bounds.position.x - left, 0.0)
	var y := clampf(main.position.y, bounds.position.y, maxf(bounds.end.y - tallest, bounds.position.y))
	var x := main.position.x + shift
	var positions: Array[Vector2] = [Vector2(x, y)]
	for s: Vector2 in sizes:
		x -= GAP + s.x
		positions.append(Vector2(x, y))
	return positions


func _describe(node: SkillNode, allocation: SkillAllocation, show_genes: bool) -> String:
	if node.kind == "root":
		return "スタート地点"
	# 名前のないノードは、種類名を出さずに効果から始める
	var lines: Array[String] = []
	if node.name != "":
		lines.append("【%s】" % node.name)
	lines.append_array(_effect_lines(node.effects))
	if show_genes and not node.genes.is_empty():
		lines.append("[color=#8a90a0]遺伝子：%s%s[/color]" % ["・".join(node.genes.map(func(g): return Stats.LABELS[g])),
			"（純系）" if Genetics.is_pure(node.genes) else ""])
	if allocation.is_unlocked(node.id):
		lines.append("取得済み")
	return "\n".join(lines)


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
