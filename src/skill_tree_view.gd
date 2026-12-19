class_name SkillTreeView
extends Control
## スキルツリーを描画し、クリックでノードをアンロックする。
## ツリーは表示領域に収まるよう、中心を原点として拡大縮小して描く。
## マウスホイールでさらに拡大でき、拡大中は何もない所の左ドラッグか、右・中ボタンのドラッグで動かせる。

signal node_unlocked(node: SkillNode)
signal node_hovered(node: SkillNode)
## 取得できないノードをクリックしたとき。reason は取得できない理由
signal unlock_failed(node: SkillNode, reason: String)

const NODE_RADIUS := 8.0
const RADIUS_BY_KIND := {
	"root": 16.0,
	"small": NODE_RADIUS,
	"notable": 13.0,
	"keystone": 18.0,
}
## 表示領域の短辺に対して、ツリーの半径が占める割合
const FIT_RATIO := 0.45
## ツリー全体が収まる大きさを1としたときの、拡大の上限
const MAX_ZOOM := 4.0
## ホイール1目盛りで拡大する倍率
const ZOOM_STEP := 1.15

const COLOR_UNLOCKED := Color("f2c14e")
const COLOR_AVAILABLE := Color("4ee06a")
## 取得可能なノードの外側で脈打つ光の輪
const COLOR_AVAILABLE_GLOW := Color("4ee06a")
const GLOW_WIDTH := 3.0
const GLOW_GAP := 4.0
## 光の輪が1秒に脈打つ回数
const GLOW_PULSE := 1.2
const COLOR_LOCKED := Color("4a4f5c")
const COLOR_EDGE_UNLOCKED := Color("f2c14e")
const COLOR_EDGE_LOCKED := Color("33373f")
const COLOR_HOVER := Color.WHITE
## 系統の色を、ノードの後ろにぼんやりと重ねる光の層（画面上の半径, 不透明度）。重なり合って枝ごとの色の雲になる
const ARCHETYPE_GLOW_LAYERS := [[52.0, 0.012], [44.0, 0.016], [36.0, 0.02], [28.0, 0.026], [20.0, 0.034], [13.0, 0.045]]
## 未取得のノードと線を系統の色に寄せる割合
const ARCHETYPE_TINT := 0.3
## 系統の名前を出す距離（ツリーの半径に対する割合）
const LABEL_RADIUS_RATIO := 0.62
const LABEL_FONT_SIZE := 30
const LABEL_ALPHA := 0.32
## F3 で見せる、見えない親（ノードの相手）の印
const PARTNER_RADIUS := 6.0
const PARTNER_GAP := 8.0
const COLOR_PARTNER := Color("f08cc0")
const GENE_ICON_SIZE := 12.0

var tree: SkillTree
var allocation: SkillAllocation
## F3 で切り替えるデバッグ表示（見えない親と、全員の遺伝子）
var debug_visible := false
## 拡大の倍率。1 でツリー全体が収まる
var zoom := 1.0
## 拡大中に、ツリーの中心を表示領域の中央からずらした量（画面上）
var _pan := Vector2.ZERO
## ドラッグで表示位置を動かしている途中か
var _panning := false
var _hovered: SkillNode
var _time := 0.0


func _init() -> void:
	# 拡大したツリーが左右の欄にはみ出さないようにする
	clip_contents = true


func set_tree(p_tree: SkillTree, p_allocation: SkillAllocation) -> void:
	tree = p_tree
	allocation = p_allocation
	_hovered = null
	zoom = 1.0
	_pan = Vector2.ZERO
	_panning = false
	queue_redraw()


func to_screen(world_pos: Vector2) -> Vector2:
	return size / 2.0 + _pan + world_pos * _view_scale()


func node_at(screen_pos: Vector2) -> SkillNode:
	if tree == null:
		return null
	for node in tree.nodes:
		if to_screen(node.position).distance_to(screen_pos) <= _radius_of(node):
			return node
	return null


func _view_scale() -> float:
	var max_radius := 1.0
	for node in tree.nodes:
		max_radius = maxf(max_radius, node.position.length())
	return _fit_radius() * zoom / max_radius


## 拡大していないときの、画面上のツリーの半径
func _fit_radius() -> float:
	return minf(size.x, size.y) * FIT_RATIO


## cursor の下にあるものを動かさずに、倍率を factor 倍にする。
func _zoom_at(cursor: Vector2, factor: float) -> void:
	var before := zoom
	zoom = clampf(zoom * factor, 1.0, MAX_ZOOM)
	var from_center := cursor - size / 2.0
	_move_to(from_center + (_pan - from_center) * zoom / before)


## ツリーの中心を pan だけずらす。ツリーの端が、拡大していないときの端より内側に来ない範囲に収める。
func _move_to(pan: Vector2) -> void:
	_pan = pan.limit_length(_fit_radius() * (zoom - 1.0))
	queue_redraw()


func _radius_of(node: SkillNode) -> float:
	return RADIUS_BY_KIND[node.kind] * zoom


## 系統の名前を出す位置（ツリーの座標）。ルート直下の枝の系統ごとに1つ、その系統の枝のノードの平均の方向に出す。
## [{"archetype": 系統, "position": 位置}] を、ルート直下の枝の順に返す。
func archetype_labels() -> Array:
	var sums := {}
	var max_radius := 0.0
	for branch in tree.children_of(tree.root().id):
		if branch.archetype == "":
			continue
		if not sums.has(branch.archetype):
			sums[branch.archetype] = Vector2.ZERO
		for node in _subtree(branch):
			sums[branch.archetype] += node.position
	for node in tree.nodes:
		max_radius = maxf(max_radius, node.position.length())
	var labels := []
	for archetype in sums:
		labels.append({"archetype": archetype,
			"position": sums[archetype].normalized() * max_radius * LABEL_RADIUS_RATIO})
	return labels


func _subtree(node: SkillNode) -> Array:
	var nodes := [node]
	for child in tree.children_of(node.id):
		nodes.append_array(_subtree(child))
	return nodes


func _draw() -> void:
	if tree == null:
		return
	_draw_archetype_glow()
	_draw_archetype_labels()
	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		var color := COLOR_EDGE_UNLOCKED if allocation.is_unlocked(node.id) else _tinted(COLOR_EDGE_LOCKED, node)
		draw_line(to_screen(tree.get_node(node.parent_id).position), to_screen(node.position), color, 3.0 * zoom, true)
	for node in tree.nodes:
		var center := to_screen(node.position)
		if is_highlighted(node):
			_draw_glow(node, center)
		draw_circle(center, _radius_of(node), _color_of(node))
		if node == _hovered:
			draw_arc(center, _radius_of(node) + 3.0, 0.0, TAU, 32, COLOR_HOVER, 2.0, true)
	if debug_visible:
		_draw_family()


## 見えない親（ノードの相手）を描く画面上の位置。相手のノードの、中心から見て横の隣に出す。
## 遺伝子のアイコンは、相手は下、見えない親は上に並べるので、隠さないよう上側を選ぶ。
func partner_position(node: SkillNode) -> Vector2:
	var side := node.position.normalized().orthogonal()
	if side.y > 0.0:
		side = -side
	return to_screen(node.position) + side * (_radius_of(node) + (PARTNER_GAP + PARTNER_RADIUS) * zoom)


## 見えない親の印と相手をつなぐ線、全員の遺伝子のアイコンを描く。子とは線でつながない（線が増えて読めなくなるため）。
func _draw_family() -> void:
	for node in tree.nodes:
		if node.partner_genes.is_empty():
			continue
		draw_line(to_screen(node.position), partner_position(node), COLOR_PARTNER, 2.0 * zoom, true)
	for node in tree.nodes:
		_draw_genes(node.genes, to_screen(node.position), _radius_of(node) + 1.0)
		if not node.partner_genes.is_empty():
			var partner := partner_position(node)
			draw_circle(partner, PARTNER_RADIUS * zoom, COLOR_PARTNER)
			_draw_genes(node.partner_genes, partner, -(PARTNER_RADIUS + GENE_ICON_SIZE) * zoom - 1.0)
	draw_string(get_theme_default_font(), Vector2(8, size.y - 8),
		"F3　ピンク：見えない親　アイコン：遺伝子（左は見える親、右は見えない親から）",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_PARTNER)


## 遺伝子のアイコンを2つ、center から縦に top だけずらした高さに並べる。
func _draw_genes(genes: Array[String], center: Vector2, top: float) -> void:
	var icon_size := GENE_ICON_SIZE * zoom
	for i in genes.size():
		var rect := Rect2(center + Vector2((i - 1) * icon_size, top), Vector2.ONE * icon_size)
		draw_rect(rect, Color(0, 0, 0, 0.6))
		draw_texture_rect(load(Stats.icon_path(genes[i])), rect, false)


## 取得可能なノードかどうか。光の輪を付けて、ほかのノードと見分けられるようにする。
func is_highlighted(node: SkillNode) -> bool:
	return allocation.can_unlock(node.id)


func _draw_glow(node: SkillNode, center: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * TAU * GLOW_PULSE)
	var color := COLOR_AVAILABLE_GLOW
	color.a = lerpf(0.35, 0.9, pulse)
	draw_arc(center, _radius_of(node) + GLOW_GAP + pulse * 2.0, 0.0, TAU, 40, color, GLOW_WIDTH, true)


func _color_of(node: SkillNode) -> Color:
	if allocation.is_unlocked(node.id):
		return COLOR_UNLOCKED
	if allocation.can_unlock(node.id):
		return COLOR_AVAILABLE
	return _tinted(COLOR_LOCKED, node)


## 系統のあるノードなら、color を系統の色に少し寄せる。
func _tinted(color: Color, node: SkillNode) -> Color:
	if node.archetype == "":
		return color
	return color.lerp(Archetype.COLORS[node.archetype], ARCHETYPE_TINT)


## ノードの後ろに系統の色の光を重ね、枝ごとの色の雲にする（Enshrouded のツリーに倣う）。
func _draw_archetype_glow() -> void:
	for layer in ARCHETYPE_GLOW_LAYERS:
		for node in tree.nodes:
			if node.archetype == "":
				continue
			var color: Color = Archetype.COLORS[node.archetype]
			color.a = layer[1]
			draw_circle(to_screen(node.position), layer[0] * zoom, color)


func _draw_archetype_labels() -> void:
	var font := get_theme_default_font()
	var font_size := roundi(LABEL_FONT_SIZE * zoom)
	for label in archetype_labels():
		var text: String = Archetype.LABELS[label["archetype"]]
		var color: Color = Archetype.COLORS[label["archetype"]]
		color.a = LABEL_ALPHA
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var center := to_screen(label["position"])
		draw_string(font, center + Vector2(-width / 2.0, font_size / 3.0), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _unhandled_input(event: InputEvent) -> void:
	if is_inside_tree() and not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		debug_visible = not debug_visible
		queue_redraw()
		# 遺伝子の有無が変わるので、出ている説明を出し直してもらう
		if _hovered != null:
			node_hovered.emit(_hovered)
		if is_inside_tree():
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if tree == null:
		return
	if event is InputEventMouseMotion:
		if _panning:
			_move_to(_pan + event.relative)
		_set_hovered(node_at(event.position))
	elif event is InputEventMouseButton and not event.pressed:
		_panning = false
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_at(event.position, ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP)
		_set_hovered(node_at(event.position))
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		_panning = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := node_at(event.position)
		if clicked == null:
			_panning = true
			return
		var reason := allocation.unlock_error(clicked.id)
		if reason != "":
			unlock_failed.emit(clicked, reason)
		elif allocation.unlock(clicked.id):
			node_unlocked.emit(clicked)
			queue_redraw()


func _set_hovered(node: SkillNode) -> void:
	if node != _hovered:
		_hovered = node
		node_hovered.emit(node)
		queue_redraw()


## 取得可能なノードがあるあいだは、光の輪を脈打たせるために描き直し続ける
func _process(delta: float) -> void:
	if tree == null or not is_visible_in_tree() or allocation.points <= 0:
		return
	_time += delta
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_move_to(_pan)
	elif what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(null)
