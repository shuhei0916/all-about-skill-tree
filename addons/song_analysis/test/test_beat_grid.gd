extends GutTest


func test_BPM120なら1拍は0点5秒():
	assert_almost_eq(BeatGrid.new(120.0).seconds_per_beat(), 0.5, 0.0001)


func test_前回から今までのあいだに拍の線をまたいだら撃つ():
	assert_true(BeatGrid.new(120.0).crossed(0.4, 0.6, 1.0))


func test_拍の線をまたいでいなければ撃たない():
	assert_false(BeatGrid.new(120.0).crossed(0.1, 0.4, 1.0))


func test_半拍ごとなら半拍の線をまたいだら撃つ():
	assert_true(BeatGrid.new(120.0).crossed(0.2, 0.3, 0.5))


func test_最初の拍の時刻があれば拍の線もその分だけずれる():
	var grid := BeatGrid.new(120.0, 0.45)
	assert_true(grid.crossed(0.4, 0.46, 1.0))


func test_最初の拍の時刻がずれていれば元の拍の線では撃たない():
	var grid := BeatGrid.new(120.0, 0.45)
	assert_false(grid.crossed(0.4, 0.44, 1.0))
	assert_false(grid.crossed(0.46, 0.6, 1.0))


func test_拍のJSONからBPMと最初の拍の時刻を読む():
	var grid := BeatGrid.from_json('{"bpm": 105.0, "offset": 0.4528}', 120.0)
	assert_almost_eq(grid.bpm, 105.0, 0.0001)
	assert_almost_eq(grid.offset, 0.4528, 0.0001)


func test_拍のJSONが空ならBPMは決めておいた値で最初の拍は0秒():
	var grid := BeatGrid.from_json("", 120.0)
	assert_almost_eq(grid.bpm, 120.0, 0.0001)
	assert_almost_eq(grid.offset, 0.0, 0.0001)


func test_拍のJSONに必要な値がなければBPMは決めておいた値で最初の拍は0秒():
	var grid := BeatGrid.from_json('{"bpm": 105.0}', 120.0)
	assert_almost_eq(grid.bpm, 120.0, 0.0001)
	assert_almost_eq(grid.offset, 0.0, 0.0001)


func test_拍のJSONが壊れていればBPMは決めておいた値で最初の拍は0秒():
	var grid := BeatGrid.from_json('{"bpm": 105', 120.0)
	assert_almost_eq(grid.bpm, 120.0, 0.0001)
	assert_almost_eq(grid.offset, 0.0, 0.0001)


func test_版が書かれていなければ版1として読む():
	var grid := BeatGrid.from_json('{"bpm": 105.0, "offset": 0.4528}', 120.0)
	assert_almost_eq(grid.bpm, 105.0, 0.0001)
	grid = BeatGrid.from_json('{"version": 1, "bpm": 105.0, "offset": 0.4528}', 120.0)
	assert_almost_eq(grid.bpm, 105.0, 0.0001)


func test_知らない新しい版の拍のJSONは読めないものとする():
	var grid := BeatGrid.from_json('{"version": 2, "bpm": 105.0, "offset": 0.4528}', 120.0)
	assert_almost_eq(grid.bpm, 120.0, 0.0001)
	assert_almost_eq(grid.offset, 0.0, 0.0001)


func test_次の拍の線の時刻を求める():
	assert_almost_eq(BeatGrid.new(120.0).next_time(0.3, 1.0), 0.5, 0.0001)


func test_四分の一拍ごとなら次の四分の一拍の線の時刻():
	assert_almost_eq(BeatGrid.new(120.0).next_time(0.3, 0.25), 0.375, 0.0001)


func test_ちょうど線の上なら今の時刻のまま():
	assert_almost_eq(BeatGrid.new(120.0).next_time(0.5, 1.0), 0.5, 0.0001)


func test_次の線の時刻も最初の拍の時刻の分だけずれる():
	assert_almost_eq(BeatGrid.new(120.0, 0.45).next_time(0.5, 1.0), 0.95, 0.0001)
