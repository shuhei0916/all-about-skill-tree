extends GutTest
## ルートの帯と残り時間。


func test_残り時間が少なくなると数字を赤くする():
	var bar: RouteBar = autofree(RouteBar.new())

	bar.time_left = RouteBar.TIMER_WARNING + 1.0
	assert_eq(bar.timer_color(), Color.WHITE)
	bar.time_left = RouteBar.TIMER_WARNING
	assert_eq(bar.timer_color(), RouteBar.COLOR_TIMER_WARNING)
