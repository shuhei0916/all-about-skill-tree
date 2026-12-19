class_name StageDrop
extends RefCounted
## ウェーブの地面に落ちているアイテム。

var position: Vector2
var item: Item


func _init(p_position: Vector2, p_item: Item) -> void:
	position = p_position
	item = p_item
