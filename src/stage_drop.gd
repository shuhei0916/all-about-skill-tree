class_name StageDrop
extends RefCounted
## ウェーブの地面に落ちているアイテム。

var position: Vector2
var item: Item
## 現れる曲の時刻（Stage.drop_item が決める）。現れるまでは拾えない
var reveal_at := -INF
## 現れたことを知らせたか
var announced := false


func _init(p_position: Vector2, p_item: Item) -> void:
	position = p_position
	item = p_item
