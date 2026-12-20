class_name RoundTexture
extends RefCounted
## 白い円と輪の画像。一度だけ作って使い回す。
## draw_circle は描くたびに多角形を作り直すので、敵が百体を超えると60fpsに間に合わない。画像なら大勢をまとめて軽く描ける。

const SIZE := 64
## 輪の内側の半径（外側を1とする）
const RING_INNER := 0.87

static var _disc: ImageTexture
static var _ring: ImageTexture


static func disc() -> ImageTexture:
	if _disc == null:
		_disc = _make(0.0)
	return _disc


static func ring() -> ImageTexture:
	if _ring == null:
		_ring = _make(RING_INNER)
	return _ring


## 中心からの距離が inner〜1 の所を塗る。縁は1ピクセル分だけ薄めて滑らかにする。
static func _make(inner: float) -> ImageTexture:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var half := SIZE / 2.0
	for x in SIZE:
		for y in SIZE:
			var distance := Vector2(x + 0.5 - half, y + 0.5 - half).length()
			var alpha := clampf(half - distance, 0.0, 1.0)
			if inner > 0.0:
				alpha *= clampf(distance - inner * half + 0.5, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	# 縮めて描いても縁がギザギザにならないように
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
