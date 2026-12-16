class_name NodeTooltip
extends PanelContainer
## スキルツリーのノードにカーソルを合わせたときに、カーソルの近くに出す説明。
## ノードの名前・効果と、取得したときにステータスがどう変わるかを見せる。

const KIND_LABELS := {"small": "小ノード", "notable": "ノータブル", "keystone": "キーストーン"}
const WIDTH := 280.0

var text: String:
	get:
		return _label.text

var _label := Label.new()


func _init() -> void:
	# ツールチップがカーソルの下に来ても、ツリーのホバーやクリックを邪魔しない
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101216f0")
	style.border_color = Color("5b6070")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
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
	_label.text = _describe(node, allocation)
	# 文章の長さが変わったので、大きさを中身に合わせて縮め直す
	reset_size()
	show()


func _describe(node: SkillNode, allocation: SkillAllocation) -> String:
	if node.kind == "root":
		return "スタート地点"
	var title: String = node.name if node.name != "" else KIND_LABELS[node.kind]
	var lines: Array[String] = ["【%s】" % title, Stats.describe(node.effects)]
	if allocation.is_unlocked(node.id):
		lines.append("取得済み")
		return "\n".join(lines)
	# 取得した場合にステータスがどう変わるかを見せる（条件付き効果は条件が成立していないときの値）
	var before := allocation.stats()
	var after := allocation.stats_if_unlocked(node.id)
	for stat in Stats.NAMES:
		if roundi(after[stat]) != roundi(before[stat]):
			lines.append("  %s %s → %s" % [
				Stats.LABELS[stat], Stats.format_value(stat, before[stat]), Stats.format_value(stat, after[stat])])
	if not allocation.can_unlock(node.id):
		lines.append("（まだ取得できません）")
	return "\n".join(lines)
