class_name TooltipPicture
extends Control
## 説明のカードの左上に出す絵。アイテムの絵（base_id）か、ステータスのアイコン（icon）を、暗い四角の上に描く。

const SIZE := 52.0
const COLOR_BACK := Color("2a2b31")

var base_id := ""
var icon: Texture2D


func _init() -> void:
	custom_minimum_size = Vector2.ONE * SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_item(p_base_id: String) -> void:
	base_id = p_base_id
	icon = null
	show()
	queue_redraw()


func show_icon(p_icon: Texture2D) -> void:
	base_id = ""
	icon = p_icon
	show()
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, Vector2.ONE * SIZE)
	draw_rect(rect, COLOR_BACK)
	if icon != null:
		draw_texture_rect(icon, rect.grow(-10.0), false)
	elif base_id != "":
		# インベントリと同じ縦横比にして、細長い武器が横に広がらないようにする
		var shape := Vector2(ItemGenerator.find_base(base_id).get("size", Vector2i.ONE))
		var drawn := shape * (SIZE - 12.0) / maxf(shape.x, shape.y)
		ItemGlyph.draw(self, base_id, Rect2(rect.get_center() - drawn / 2.0, drawn))
