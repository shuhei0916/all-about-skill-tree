extends GutTest

var message: FloatingMessage


func before_each():
	message = add_child_autofree(FloatingMessage.new())


func test_指定した位置に文章を出す():
	message.popup("スキルポイントが足りません", Vector2(200, 100))

	assert_true(message.visible)
	assert_eq(message.text, "スキルポイントが足りません")
	assert_almost_eq(message.position.y + message.size.y, 100.0, 1.0, "カーソルの少し上に出す")


func test_しばらくすると消える():
	message.popup("スキルポイントが足りません", Vector2(200, 100))

	message._process(FloatingMessage.DURATION - 0.1)
	assert_true(message.visible)
	message._process(0.2)
	assert_false(message.visible)


func test_続けて出すと時間が戻る():
	message.popup("a", Vector2.ZERO)
	message._process(FloatingMessage.DURATION - 0.1)

	message.popup("b", Vector2.ZERO)
	message._process(0.2)

	assert_true(message.visible)
	assert_eq(message.text, "b")
