class_name SkillTreeView
extends Control
## スキルツリーを描画し、クリックでノードをアンロックする。
## ツリーは表示領域に収まるよう、中心を原点として拡大縮小して描く。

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
const COLOR_KEYSTONE_RING := Color("b48ef0")
const COLOR_NOTABLE_RING := Color("5b9cf0")

var tree: SkillTree
var allocation: SkillAllocation
var _hovered: SkillNode
var _time := 0.0


func set_tree(p_tree: SkillTree, p_allocation: SkillAllocation) -> void:
	tree = p_tree
	allocation = p_allocation
	_hovered = null
	queue_redraw()


func to_screen(world_pos: Vector2) -> Vector2:
	return size / 2.0 + world_pos * _view_scale()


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
	return minf(size.x, size.y) * FIT_RATIO / max_radius


func _radius_of(node: SkillNode) -> float:
	return RADIUS_BY_KIND[node.kind]


func _draw() -> void:
	if tree == null:
		return
	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		var color := COLOR_EDGE_UNLOCKED if allocation.is_unlocked(node.id) else COLOR_EDGE_LOCKED
		draw_line(to_screen(tree.get_node(node.parent_id).position), to_screen(node.position), color, 3.0, true)
	for node in tree.nodes:
		var center := to_screen(node.position)
		if is_highlighted(node):
			_draw_glow(node, center)
		draw_circle(center, _radius_of(node), _color_of(node))
		_draw_kind_marker(node, center)
		if node == _hovered:
			draw_arc(center, _radius_of(node) + 3.0, 0.0, TAU, 32, COLOR_HOVER, 2.0, true)


## 取得可能なノードかどうか。光の輪を付けて、ほかのノードと見分けられるようにする。
func is_highlighted(node: SkillNode) -> bool:
	return allocation.can_unlock(node.id)


func _draw_glow(node: SkillNode, center: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * TAU * GLOW_PULSE)
	var color := COLOR_AVAILABLE_GLOW
	color.a = lerpf(0.35, 0.9, pulse)
	draw_arc(center, _radius_of(node) + GLOW_GAP + pulse * 2.0, 0.0, TAU, 40, color, GLOW_WIDTH, true)


## notable と keystone は縁取りで目立たせる。keystone は二重の縁で特別感を出す。
func _draw_kind_marker(node: SkillNode, center: Vector2) -> void:
	var radius := _radius_of(node)
	match node.kind:
		"notable":
			draw_arc(center, radius, 0.0, TAU, 32, COLOR_NOTABLE_RING, 2.0, true)
		"keystone":
			draw_arc(center, radius, 0.0, TAU, 40, COLOR_KEYSTONE_RING, 3.0, true)
			draw_arc(center, radius - 6.0, 0.0, TAU, 32, COLOR_KEYSTONE_RING, 2.0, true)


func _color_of(node: SkillNode) -> Color:
	if allocation.is_unlocked(node.id):
		return COLOR_UNLOCKED
	if allocation.can_unlock(node.id):
		return COLOR_AVAILABLE
	return COLOR_LOCKED


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hovered := node_at(event.position)
		if hovered != _hovered:
			_hovered = hovered
			node_hovered.emit(hovered)
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := node_at(event.position)
		if clicked == null:
			return
		var reason := allocation.unlock_error(clicked.id)
		if reason != "":
			unlock_failed.emit(clicked, reason)
		elif allocation.unlock(clicked.id):
			node_unlocked.emit(clicked)
			queue_redraw()


## 取得可能なノードがあるあいだは、光の輪を脈打たせるために描き直し続ける
func _process(delta: float) -> void:
	if tree == null or not is_visible_in_tree() or allocation.points <= 0:
		return
	_time += delta
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
