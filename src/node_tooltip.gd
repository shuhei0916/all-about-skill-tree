class_name NodeTooltip
extends PanelContainer
## スキルツリーのノードやアイテムにカーソルを合わせたときに、カーソルの近くに出す説明。
## ノードの名前・効果、アイテムの名前・効果を見せる。
## アイテムは PoE2 のように、Shift を押している間だけ装備中のアイテムの説明を横に並べて比べられる（並べるのは Main）。

## 説明の最小の幅。長い行は折り返さず、行に合わせて広げる
const WIDTH := 200.0
## 行の頭に付けるステータスのアイコンの大きさ
const ICON_SIZE := 16
## カーソルからツールチップの角までのずれ
const CURSOR_OFFSET := Vector2(16, 16)
const BORDER_COLOR := Color("5b6070")
## 名前のあるノードの、種類の表示名
const KIND_LABELS := {"notable": "ノータブル", "keystone": "キーストーン", "skill": "アクティブスキル"}
## アイテムの説明の外に出す操作の案内と、その文字の大きさ
const ITEM_HINT := "Shift で比較　Alt で詳細"
const HINT_FONT_SIZE := 11

## 比較の説明どうしの隙間
const GAP := 6.0

## 良くなる値・悪くなる値と、項目名・種類名・補足の色（Brotato の説明のカードに倣う）
const COLOR_GOOD := Color("4ce64c")
const COLOR_BAD := Color("ff5252")
const COLOR_LABEL := Color("eae2a6")
const COLOR_NOTE := Color("8a90a0")
## スキルの説明の場合分けの条件の色（種類名の黄色と分ける）
const COLOR_CONDITION := Color("8ec5ff")

## 表示している文章（見出しと本文。アイコンを除く）
var text: String:
	get:
		var parts: Array[String] = []
		if _header.visible:
			parts.append(_title.text)
			parts.append(_subtitle.text)
		parts.append(_label.get_parsed_text())
		return "\n".join(parts)

## 本文の、アイコンを含めた BBCode
var bbcode: String:
	get:
		return _label.text

## 状態の言葉（Skills.KEYWORDS）の意味も出すか（Alt を押している間）。出ている説明にもすぐ効く
var detailed := false:
	set(value):
		if detailed == value:
			return
		detailed = value
		_compose()

## 説明の枠の外の右下に小さく出す、操作の案内（アイテムだけ。本文は効果だけにする）
var hint := "":
	set(value):
		hint = value
		queue_redraw()

## 見出しの左の絵
var picture := TooltipPicture.new()

var _header := HBoxContainer.new()
var _title := Label.new()
var _subtitle := Label.new()
var _label := RichTextLabel.new()
var _style := StyleBoxFlat.new()
## 本文の行（状態の言葉の下線と意味を付ける前）
var _lines: Array[String] = []
## 符号の付いた数と、「×」の付いた倍率
var _number_pattern := RegEx.create_from_string("[+-]\\d+(?:\\.\\d+)?%?|×\\d+(?:\\.\\d+)?")


func _init() -> void:
	# ツールチップがカーソルの下に来ても、ツリーのホバーやクリックを邪魔しない
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style.bg_color = Color(0.02, 0.02, 0.03, 0.95)
	_style.border_color = BORDER_COLOR
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(8)
	_style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", _style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.add_child(_header)
	_header.add_theme_constant_override("separation", 10)
	_header.add_child(picture)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	_header.add_child(names)
	_title.add_theme_font_size_override("font_size", 20)
	names.add_child(_title)
	names.add_child(_subtitle)
	for container: Control in [column, _header, names]:
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = WIDTH
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_label)
	hide()


## node の説明を表示する。node が null なら隠れる。show_genes は遺伝子も書くか（F3 のデバッグ表示用）。
func show_node(node: SkillNode, allocation: SkillAllocation, show_genes := false) -> void:
	if node == null:
		hide()
		return
	_style.border_color = BORDER_COLOR
	hint = ""
	picture.hide()
	# 名前のないノードは、見出しを出さずに効果から始める
	_header.visible = node.name != ""
	_set_header(node.name, Color.WHITE, KIND_LABELS.get(node.kind, ""), COLOR_LABEL)
	_show_body(_describe(node, allocation, show_genes))


## item の説明を表示する。枠と名前はレアリティの色にする。comparing は、比較のために横に出す装備中のアイテムか。
## 武器は、スキルツリーの効果（tree_effects）とほかの装備も合わせた最終的な性能を書く。
func show_item(item: Item, equipment: Equipment, tree_effects := [], comparing := false) -> void:
	var color: Color = Item.RARITY_COLORS[item.rarity]
	_style.border_color = color
	hint = "" if comparing else ITEM_HINT
	picture.show_item(item.base_id)
	_header.show()
	var kind := "%s　%s" % [Item.RARITY_LABELS[item.rarity], Item.SLOT_LABELS[item.slot]]
	_set_header(item.base_name, color, kind + ("　装備中" if comparing else ""), COLOR_LABEL)
	var lines: Array[String] = []
	if item.slot == "weapon":
		for line in StatInfo.weapon_lines(item.weapon, tree_effects + equipment.effects_if_equipped(item)):
			lines.append(_field(line["label"], _paint(line["text"], _trend_color(line["trend"]))))
	lines.append_array(_effect_lines(item.effects))
	_show_body(lines)


## stat の値と基礎値からの変化、何に効くか、それが何によるものか（出どころごとの内訳）を表示する。stat が "" なら隠れる。
## rarity_odds（Item.RARITIES の順の確率 %）を渡すと、落ちるアイテムのレアリティごとの確率も出す（ドロップ率用）。
func show_stat(stat: String, allocation: SkillAllocation, rarity_odds := []) -> void:
	if stat == "":
		hide()
		return
	_style.border_color = BORDER_COLOR
	hint = ""
	var value: float = allocation.stats()[stat]
	picture.show_icon(load(Stats.icon_path(stat)))
	_header.show()
	var title := "%s %s" % [Stats.LABELS[stat], Stats.panel_value(stat, value)]
	if Stats.is_bonus(stat):
		# 見出しの値がそのまま上乗せの分なので、変化は書かない
		_set_header(title, Color.WHITE, Stats.group_label(stat), COLOR_LABEL)
	else:
		var trend := Stats.compare_to_base(stat, value)
		_set_header(title, Color.WHITE, StatInfo.change(stat, value), COLOR_NOTE if trend == 0 else _trend_color(trend))
	var lines: Array[String] = []
	lines.append_array(StatInfo.meaning(stat, value))
	for i in rarity_odds.size():
		var rarity: String = Item.RARITIES[i]
		lines.append(_paint("%s：%d%%" % [Item.RARITY_LABELS[rarity], rarity_odds[i]], Item.RARITY_COLORS[rarity]))
	var breakdown := Stats.breakdown(stat, allocation.sources())
	if not breakdown.is_empty():
		lines.append("")
	for line in breakdown:
		# 「基礎 10」「革の鎧　+8」を、項目名と値に分ける
		var separator := "　" if line.contains("　") else " "
		lines.append(_field(line.get_slice(separator, 0), _color_numbers(line.substr(line.find(separator) + 1))))
	_show_body(lines)


## skill の説明を表示する。ダメージは effects（ツリーと装備の効果）と weapon で計算した値にし、
## 後ろの括弧に武器のダメージに掛ける倍率と、効いているステータスのアイコンを出す（Brotato・TFT に倣う）。
func show_skill(skill: String, effects: Array, weapon: Dictionary) -> void:
	_style.border_color = BORDER_COLOR
	hint = ""
	picture.hide()
	_header.show()
	var kind: String = KIND_LABELS["skill"]
	if Skills.WEAPON_SKILLS.has(skill):
		kind = "武器の攻撃"
	elif Skills.BASIC_SKILLS.has(skill):
		kind = "基本のスキル"
	_set_header(Skills.label(skill), Color.WHITE, kind, COLOR_LABEL)
	var def := Skills.definition(skill)
	var stats := Stats.calculate(effects, {}, weapon)
	var values := Skills.skill_values(skill, effects, weapon)
	var fill := func(template: String) -> String:
		for key in values:
			var shown := _skill_damage_text(stats, values[key]) if values[key] is Dictionary else str(values[key])
			template = template.replace("{%s}" % key, shown)
		return template
	var lines: Array[String] = []
	if def.has("detail"):
		lines.append(fill.call(def["detail"]))
	# 場合分けは、条件と効果を1行ずつ書き、効果は条件の下に字下げする
	for case: Dictionary in Skills.cases(skill):
		lines.append(_paint(case["when"] + "：", COLOR_CONDITION))
		lines.append("[indent]%s[/indent]" % fill.call(case["detail"]))
	_show_body(lines)


## スキル列の武器の枠の説明。見出しは武器の名前で、説明は武器の攻撃の型（射撃・ストライク・回転斬り）をその武器の値で書く。
func show_weapon_attack(item: Item, effects: Array) -> void:
	show_skill(item.weapon.get("skill", "shot"), effects, item.weapon)
	_title.text = item.base_name


## スキルのダメージ。「20（15.6 + 1.95×[アイコン]）」のように、今のステータスで計算した値と、括弧に計算式（StatInfo.formula）を出す。
func _skill_damage_text(stats: Dictionary, spec: Dictionary) -> String:
	return _paint(_format(Stats.skill_damage(stats, spec)), COLOR_GOOD) + StatInfo.formula(spec)


## 小数第1位までの数。整数なら小数点を付けない
static func _format(value: float) -> String:
	var snapped := snappedf(value, 0.1)
	return str(int(snapped)) if is_equal_approx(snapped, roundf(snapped)) else str(snapped)


func _draw() -> void:
	if hint == "":
		return
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, size.y + HINT_FONT_SIZE + 3), hint,
		HORIZONTAL_ALIGNMENT_RIGHT, size.x, HINT_FONT_SIZE, COLOR_NOTE)


func _set_header(title: String, title_color: Color, subtitle: String, subtitle_color: Color) -> void:
	_title.text = title
	_title.add_theme_color_override("font_color", title_color)
	_subtitle.text = subtitle
	_subtitle.add_theme_color_override("font_color", subtitle_color)


func _show_body(lines: Array[String]) -> void:
	_lines = lines
	_compose()
	show()


## 本文を組み立てる。状態の言葉に下線を引き、詳しくするときは出てきた言葉の意味を下に続ける
func _compose() -> void:
	var body := "\n".join(_lines)
	var meanings := ""
	for word: String in Skills.KEYWORDS:
		if not body.contains(word):
			continue
		body = body.replace(word, "[u]%s[/u]" % word)
		if detailed:
			meanings += "\n" + _paint("%s：%s" % [word, Skills.KEYWORDS[word]], COLOR_LABEL)
	_label.text = body + meanings
	# 文章の長さが変わったので、大きさを中身に合わせて縮め直す
	reset_size()


static func _paint(content: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), content]


## 「項目名：値」の1行
static func _field(label: String, value: String) -> String:
	return _paint(label + "：", COLOR_LABEL) + value


static func _trend_color(trend: int) -> Color:
	return {1: COLOR_GOOD, 0: Color.WHITE, -1: COLOR_BAD}[trend]


## 文の中の「+9」「×1.5」を緑、「-4」「×0.75」を赤にする。
func _color_numbers(sentence: String) -> String:
	var result := ""
	var from := 0
	for found in _number_pattern.search_all(sentence):
		var number := found.get_string()
		var good := number.substr(1).to_float() >= 1.0 if number.begins_with("×") else number.begins_with("+")
		result += sentence.substr(from, found.get_start() - from) + _paint(number, COLOR_GOOD if good else COLOR_BAD)
		from = found.get_end()
	return result + sentence.substr(from)


## anchor の行の横で、枠に重ならない位置。to_left なら左、そうでなければ右に出す。上下は bounds に収める。
static func place_side(anchor: Rect2, tooltip_size: Vector2, bounds: Rect2, to_left: bool) -> Vector2:
	var x := anchor.position.x - GAP - tooltip_size.x if to_left else anchor.end.x + GAP
	return Vector2(x, anchor.position.y).clamp(bounds.position, (bounds.end - tooltip_size).max(bounds.position))


## slot（スキルバーの枠）の上に、左端をそろえて出す位置。
static func place_above(slot: Rect2, tooltip_size: Vector2, bounds: Rect2) -> Vector2:
	return Vector2(slot.position.x, slot.position.y - tooltip_size.y - GAP) \
		.clamp(bounds.position, (bounds.end - tooltip_size).max(bounds.position))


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


func _describe(node: SkillNode, allocation: SkillAllocation, show_genes: bool) -> Array[String]:
	if node.kind == "root":
		return ["スタート地点"]
	var lines := _effect_lines(node.effects)
	if show_genes and not node.genes.is_empty():
		lines.append(_paint("遺伝子：%s%s" % ["・".join(node.genes.map(func(g): return Stats.LABELS[g])),
			"（純系）" if Genetics.is_pure(node.genes) else ""], COLOR_NOTE))
	if allocation.is_unlocked(node.id):
		lines.append(_paint("取得済み", Color("f2c14e")))
	return lines


## 効果を1行ずつ、効くステータスのアイコンを付け、数値に色を付けて表す。
func _effect_lines(effects: Array) -> Array[String]:
	var lines: Array[String] = []
	for effect in effects:
		lines.append(_icon(Stats.effect_stat(effect)) + _color_numbers(Stats.describe([effect])))
	return lines


## ステータスのアイコンの BBCode。stat が "" なら空。
func _icon(stat: String) -> String:
	if stat == "":
		return ""
	return "[img=%d]%s[/img] " % [ICON_SIZE, Stats.icon_path(stat)]
