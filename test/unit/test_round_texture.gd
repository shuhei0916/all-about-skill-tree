extends GutTest
## 円と輪の画像。戦闘画面で、敵などの丸いものを軽く描くために使い回す。


func _alpha(texture: Texture2D, from_center: float) -> float:
	var image := texture.get_image()
	var half := image.get_width() / 2.0
	return image.get_pixel(int(half + from_center * (half - 1.0)), int(half)).a


func test_円は中が塗られ四隅は透明():
	var disc := RoundTexture.disc()

	assert_almost_eq(_alpha(disc, 0.0), 1.0, 0.01)
	assert_almost_eq(_alpha(disc, 0.9), 1.0, 0.01)
	assert_eq(disc.get_image().get_pixel(0, 0).a, 0.0)


func test_輪は縁だけが塗られる():
	var ring := RoundTexture.ring()

	assert_eq(_alpha(ring, 0.0), 0.0)
	assert_eq(_alpha(ring, 0.7), 0.0)
	assert_almost_eq(_alpha(ring, 0.93), 1.0, 0.05)


func test_同じ画像を使い回す():
	assert_same(RoundTexture.disc(), RoundTexture.disc())
	assert_same(RoundTexture.ring(), RoundTexture.ring())
