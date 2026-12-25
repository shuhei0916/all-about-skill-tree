class_name ItemGlyph
extends RefCounted
## アイテムの種類ごとの簡単な絵。インベントリと説明のカードで使う。

const COLOR_GLYPH := Color("d9d2c3")


## ベースごとの簡単な絵。
static func draw(canvas: CanvasItem, base_id: String, rect: Rect2, alpha := 1.0) -> void:
	var c := rect.get_center()
	var w := rect.size.x
	var h := rect.size.y
	var glyph := Color(COLOR_GLYPH, alpha)
	match base_id:
		"short_bow", "long_bow":
			# 弓: 左に張り出した弧と、まっすぐな弦
			var top := Vector2(c.x + w * 0.15, rect.position.y)
			var bottom := Vector2(c.x + w * 0.15, rect.end.y)
			# 縦長の弓でもマスからはみ出さないよう、張り出しは幅に合わせる
			var limb := PackedVector2Array()
			for i in 25:
				var t := PI * i / 24.0
				limb.append(Vector2(top.x - w * 0.6 * sin(t), c.y - h * 0.5 * cos(t)))
			canvas.draw_polyline(limb, glyph, 4.0, true)
			canvas.draw_line(top, bottom, glyph, 1.5)
		"wand":
			canvas.draw_line(Vector2(c.x, rect.end.y), Vector2(c.x, rect.position.y + 10), glyph, 5.0)
			canvas.draw_circle(Vector2(c.x, rect.position.y + 8), 7.0, Color(Color("9fd3ff"), alpha))
		"crossbow":
			canvas.draw_line(Vector2(c.x, rect.position.y), Vector2(c.x, rect.end.y), glyph, 5.0)
			canvas.draw_arc(Vector2(c.x, rect.position.y + h * 0.45), w * 0.45, PI * 1.1, PI * 1.9, 16, glyph, 4.0)
		"throwing_knives":
			for i in 2:
				var x := c.x + (i - 0.5) * w * 0.4
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(x, rect.position.y), Vector2(x + 6, c.y), Vector2(x - 6, c.y)]), glyph)
				canvas.draw_line(Vector2(x, c.y), Vector2(x, rect.end.y), Color(Color("8a6a4a"), alpha), 4.0)
		"far_bow":
			draw(canvas, "long_bow", rect, alpha)
			canvas.draw_circle(c, 4.0, Color(Color("9fd3ff"), alpha))
		"shield_bow":
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(c.x - w * 0.4, rect.position.y + h * 0.15), Vector2(c.x + w * 0.4, rect.position.y + h * 0.15),
				Vector2(c.x + w * 0.35, c.y + h * 0.1), Vector2(c.x, rect.end.y), Vector2(c.x - w * 0.35, c.y + h * 0.1)]),
				Color(Color("7a8aa0"), alpha))
			canvas.draw_line(Vector2(c.x, rect.position.y), Vector2(c.x, rect.end.y), glyph, 4.0)
		"wind_ring":
			canvas.draw_arc(c, minf(w, h) * 0.42, 0.0, TAU, 32, Color(Color("8fe0c0"), alpha), 5.0)
			canvas.draw_arc(c, minf(w, h) * 0.26, 0.3, PI, 16, glyph, 2.0)
		"pulse_staff":
			canvas.draw_line(Vector2(c.x, rect.end.y), Vector2(c.x, rect.position.y + 10), glyph, 5.0)
			canvas.draw_circle(Vector2(c.x, rect.position.y + 8), 8.0, Color(Color("5fcf6f"), alpha))
		"mist_dagger", "keen_needle":
			var blade := Color("b9a8e8") if base_id == "mist_dagger" else Color("ffd27a")
			var half := w * (0.22 if base_id == "mist_dagger" else 0.1)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(c.x, rect.position.y), Vector2(c.x + half, c.y + h * 0.15), Vector2(c.x - half, c.y + h * 0.15)]), Color(blade, alpha))
			canvas.draw_line(Vector2(c.x, c.y + h * 0.15), Vector2(c.x, rect.end.y), Color(Color("8a6a4a"), alpha), 5.0)
		"sword":
			# 剣: 長い刃と横に張り出した鍔
			var guard := c.y + h * 0.2
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(c.x, rect.position.y), Vector2(c.x + w * 0.16, rect.position.y + h * 0.12), Vector2(c.x + w * 0.16, guard),
				Vector2(c.x - w * 0.16, guard), Vector2(c.x - w * 0.16, rect.position.y + h * 0.12)]), Color(Color("d9dce6"), alpha))
			canvas.draw_line(Vector2(c.x, guard), Vector2(c.x, rect.end.y), Color(Color("8a5a32"), alpha), 6.0)
			canvas.draw_line(Vector2(c.x - w * 0.4, guard), Vector2(c.x + w * 0.4, guard), Color(Color("e2b53e"), alpha), 5.0)
		"blood_sickle":
			canvas.draw_arc(c, minf(w, h) * 0.4, PI, TAU + 0.4, 24, Color(Color("d0405a"), alpha), 6.0)
			canvas.draw_line(Vector2(c.x - w * 0.4, c.y), Vector2(c.x - w * 0.1, rect.end.y), glyph, 5.0)
		"giant_sling":
			canvas.draw_line(Vector2(c.x, rect.end.y), c, glyph, 6.0)
			canvas.draw_line(c, Vector2(c.x - w * 0.35, rect.position.y + h * 0.15), glyph, 5.0)
			canvas.draw_line(c, Vector2(c.x + w * 0.35, rect.position.y + h * 0.15), glyph, 5.0)
			canvas.draw_circle(Vector2(c.x, rect.position.y + h * 0.2), w * 0.18, Color(Color("8d8577"), alpha))
		"double_barrel":
			# 二連散弾銃: 縦に2本並んだ銃身と木の台尻
			for i in 2:
				var x := c.x + (i - 0.5) * w * 0.22
				canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, c.y + h * 0.1), glyph, 5.0)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(c.x - w * 0.25, c.y + h * 0.1), Vector2(c.x + w * 0.25, c.y + h * 0.1),
				Vector2(c.x + w * 0.35, rect.end.y), Vector2(c.x - w * 0.1, rect.end.y)]), Color(Color("8a5a32"), alpha))
		"burst_rifle":
			# 三連銃: 長い銃身と弾倉、銃口の先に3つの弾
			canvas.draw_line(Vector2(c.x, rect.position.y + h * 0.25), Vector2(c.x, rect.end.y), glyph, 6.0)
			canvas.draw_rect(Rect2(c.x + 3, c.y, w * 0.18, h * 0.18), Color(Color("6a7280"), alpha))
			for i in 3:
				canvas.draw_circle(Vector2(c.x, rect.position.y + 3 + i * h * 0.075), 2.5, Color(Color("f2c14e"), alpha))
		"smg":
			canvas.draw_rect(Rect2(c.x - w * 0.3, c.y - h * 0.2, w * 0.6, h * 0.22), glyph)
			canvas.draw_line(Vector2(c.x + w * 0.3, c.y - h * 0.1), Vector2(rect.end.x, c.y - h * 0.1), glyph, 3.0)
			canvas.draw_line(Vector2(c.x - w * 0.1, c.y), Vector2(c.x - w * 0.15, rect.end.y - h * 0.05), Color(Color("6a7280"), alpha), 6.0)
		"revolver":
			canvas.draw_line(Vector2(c.x - w * 0.05, c.y - h * 0.15), Vector2(rect.end.x - 2, c.y - h * 0.15), glyph, 5.0)
			canvas.draw_circle(Vector2(c.x - w * 0.05, c.y - h * 0.1), w * 0.14, Color(Color("9aa3ad"), alpha))
			canvas.draw_line(Vector2(c.x - w * 0.15, c.y), Vector2(c.x - w * 0.35, rect.end.y - 2), Color(Color("8a5a32"), alpha), 7.0)
		"lightning_shiv":
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(c.x + w * 0.1, rect.position.y), Vector2(c.x - w * 0.25, c.y), Vector2(c.x, c.y),
				Vector2(c.x - w * 0.1, c.y + h * 0.2), Vector2(c.x + w * 0.25, c.y - h * 0.1), Vector2(c.x + w * 0.02, c.y - h * 0.1)]),
				Color(Color("9fd3ff"), alpha))
			canvas.draw_line(Vector2(c.x - w * 0.05, c.y + h * 0.15), Vector2(c.x - w * 0.05, rect.end.y), Color(Color("8a6a4a"), alpha), 5.0)
		"leather_armor", "robe", "chainmail":
			# 鎧: 肩のある胴の形
			var color: Color = {"leather_armor": Color("a0764a"), "robe": Color("6a7fc0"), "chainmail": Color("9aa3ad")}[base_id]
			var top := rect.position.y + h * 0.1
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(rect.position.x, top + h * 0.12), Vector2(c.x - w * 0.18, top), Vector2(c.x + w * 0.18, top),
				Vector2(rect.end.x, top + h * 0.12), Vector2(rect.end.x - w * 0.15, top + h * 0.35),
				Vector2(rect.end.x - w * 0.12, rect.end.y), Vector2(rect.position.x + w * 0.12, rect.end.y),
				Vector2(rect.position.x + w * 0.15, top + h * 0.35)]), Color(color, alpha))
		"iron_ring", "ruby_ring", "gold_ring":
			var band: Color = {"iron_ring": Color("9aa3ad"), "ruby_ring": Color("d9b45a"), "gold_ring": Color("f2c14e")}[base_id]
			var radius := minf(w, h) * 0.38
			canvas.draw_arc(c + Vector2(0, radius * 0.2), radius, 0.0, TAU, 24, Color(band, alpha), 4.0)
			if base_id == "ruby_ring":
				canvas.draw_circle(c + Vector2(0, -radius * 0.8), radius * 0.35, Color(Color("e0405a"), alpha))
		_:
			canvas.draw_rect(rect.grow(-rect.size.x * 0.3), glyph)
