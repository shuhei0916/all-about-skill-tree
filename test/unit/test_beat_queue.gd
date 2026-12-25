extends GutTest
## 演出（効果音・ダメージの数字・倒れる演出）を、曲の次の拍の線まで待たせてから出す。

var clock: TimerClock
var queue: BeatQueue


func before_each():
	clock = TimerClock.new(1000.0)
	# BPM 60 なら1拍は1秒。16分音符（1/4 拍）は 0.25 秒ごと
	queue = BeatQueue.new(clock, BeatGrid.new(60.0))


func test_次の16分音符の線まで待ってから出す():
	clock.advance(0.1)
	queue.add("hit", 0.25)

	assert_eq(queue.take_due(), [])
	clock.advance(0.14)
	assert_eq(queue.take_due(), [])
	clock.advance(0.02)
	assert_eq(queue.take_due(), ["hit"])
	assert_eq(queue.take_due(), [], "出したものは消える")


func test_待つ拍の長さは物ごとに変えられる():
	clock.advance(0.55)
	queue.add("hit", 0.25)
	queue.add("kill", 0.5)

	clock.advance(0.21)
	assert_eq(queue.take_due(), ["hit"], "16分音符の線（0.75 秒）")
	clock.advance(0.2)
	assert_eq(queue.take_due(), [])
	clock.advance(0.05)
	assert_eq(queue.take_due(), ["kill"], "8分音符の線（1 秒）")


func test_ちょうど線の上で起きたものはその線で出す():
	clock.advance(0.5)
	queue.add("hit", 0.25)

	assert_eq(queue.take_due(), ["hit"])


func test_線を過ぎた直後のフレームで起きたものはその線で出す():
	# 拍の線で撃つ攻撃は、線をまたいだあとのフレームで当たる
	clock.advance(0.77)
	queue.add("hit", 0.25)

	assert_eq(queue.take_due(), ["hit"], "0.75 秒の線のもの")


func test_時計がなければすぐに出す():
	var immediate := BeatQueue.new(null, null)
	immediate.add("hit", 0.25)

	assert_eq(immediate.take_due(), ["hit"])
