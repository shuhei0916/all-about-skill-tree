extends GutTest

# BPM 120（1拍 0.5 秒、1小節 2 秒）。最初の拍は 0.25 秒、最初の小節の頭は 0.75 秒。
# セクションは 0 小節目からの BUILD と、2 小節目からの DROP。曲は全部で 5 小節
const JSON_TEXT := """{
	"bpm": 120.0, "offset": 0.25, "beats_per_bar": 4, "downbeat": 0.75,
	"sections": [
		{"bar": 0, "start": 0.75, "energy": 0.3, "label": "BUILD"},
		{"bar": 2, "start": 4.75, "energy": 1.0, "label": "DROP"}
	],
	"bar_energy": [0.3, 0.3, 1.0, 1.0, 1.0]
}"""


func _map() -> SongMap:
	return SongMap.from_json(JSON_TEXT, 100.0)


func test_JSONから拍の線も作る():
	var grid := _map().grid
	assert_almost_eq(grid.bpm, 120.0, 0.0001)
	assert_almost_eq(grid.offset, 0.25, 0.0001)


func test_時刻からセクションと小節と拍を求める():
	# 2 小節目の頭（4.75 秒）から 1 拍と 0.1 秒あと
	var pos := _map().at(5.35)
	assert_eq(pos.section_index, 1)
	assert_eq(pos.section_count, 2)
	assert_eq(pos.label, "DROP")
	assert_almost_eq(pos.energy, 1.0, 0.0001)
	assert_eq([pos.bar_in_section, pos.bars_in_section], [0, 3])
	assert_eq(pos.beat_in_bar, 1)
	assert_almost_eq(pos.since_beat, 0.1, 0.0001)


func test_セクションの中の小節を数える():
	var pos := _map().at(0.75 + 2.0 + 0.1)
	assert_eq([pos.section_index, pos.bar_in_section, pos.bars_in_section], [0, 1, 2])
	assert_eq(pos.beat_in_bar, 0)


func test_最初の小節の頭より前は最初のセクションの最初の小節とする():
	# 0.25 秒の拍は、0.75 秒の小節の頭の 1 拍前なので 4 拍目
	var pos := _map().at(0.3)
	assert_eq([pos.section_index, pos.bar_in_section], [0, 0])
	assert_eq(pos.beat_in_bar, 3)
	assert_almost_eq(pos.since_beat, 0.05, 0.0001)


func test_小節の頭が書かれていなければ最初の拍を小節の頭とする():
	var pos := SongMap.from_json('{"bpm": 120.0, "offset": 0.25}', 100.0).at(0.8)
	assert_eq(pos.beat_in_bar, 1)
	assert_eq(pos.section_count, 0)
	assert_eq(pos.label, "")


func test_知らない新しい版のJSONはセクションも読まない():
	var map := SongMap.from_json(JSON_TEXT.replace('"bpm"', '"version": 2, "bpm"'), 100.0)
	assert_eq(map.sections, [])
	assert_almost_eq(map.grid.bpm, 100.0, 0.0001)


func test_JSONが読めなければ決めておいたBPMで0秒から拍を数える():
	var map := SongMap.from_json("", 120.0)
	assert_almost_eq(map.grid.bpm, 120.0, 0.0001)
	var pos := map.at(1.1)
	assert_eq(pos.beat_in_bar, 2)
	assert_almost_eq(pos.since_beat, 0.1, 0.0001)


func test_小節の頭の時刻を曲の長さまで並べる():
	# 小節の頭は 0.75 秒から 2 秒ごと。曲の長さは 9 秒
	var bars := _map().bars(9.0)
	assert_eq(bars.map(func(bar): return bar.time), [0.75, 2.75, 4.75, 6.75, 8.75])


func test_セクションの始まりの小節には印をつけ盛り上がりも添える():
	var bars := _map().bars(9.0)
	assert_eq(bars.map(func(bar): return bar.section_start), [true, false, true, false, false])
	assert_almost_eq(bars[2].energy, 1.0, 0.0001)
	assert_almost_eq(bars[0].energy, 0.3, 0.0001)


func test_小節にはセクションの名前とセクションの中の進み具合も添える():
	var bars := _map().bars(9.0)
	assert_eq(bars.map(func(bar): return bar.label), ["BUILD", "BUILD", "DROP", "DROP", "DROP"])
	assert_eq(bars.map(func(bar): return bar.progress), [0.0, 0.5, 0.0, 1.0 / 3, 2.0 / 3])


func test_セクションがなければ小節に印はつけない():
	var bars := SongMap.from_json("", 120.0).bars(4.0)
	assert_eq(bars.map(func(bar): return bar.time), [0.0, 2.0, 4.0])
	assert_eq(bars.map(func(bar): return bar.section_start), [false, false, false])


func test_小節の頭を除いた拍の時刻を並べる():
	# 拍は 0.25 秒から 0.5 秒ごと。0.75 秒と 2.75 秒は小節の頭なので除く
	assert_eq(_map().offbeat_times(3.3), [0.25, 1.25, 1.75, 2.25, 3.25])


func test_小節の頭からの拍の線は最初の小節の頭から引く():
	var grid := _map().bar_grid()
	assert_almost_eq(grid.bpm, 120.0, 0.0001)
	assert_almost_eq(grid.offset, 0.75, 0.0001)


## labels のセクションを、4 小節ずつ並べた曲（曲の長さは セクションの数 × 4 小節）
func _map_of(labels: Array) -> SongMap:
	var sections := []
	for i in labels.size():
		sections.append({"bar": i * 4, "label": labels[i], "energy": 0.5})
	return SongMap.new(BeatGrid.new(120.0, 0.0), 0.0, 4, sections, labels.size() * 4)


func test_サビは続けて並んだDROPの始まりの小節と終わりの次の小節():
	var map := _map_of(["BUILD", "DROP", "DROP", "BUILD", "DROP", "BREAK"])
	assert_eq(map.choruses(), [[4, 12], [16, 20]])


func test_最後のセクションのDROPは曲の終わりまで():
	assert_eq(_map_of(["VERSE", "DROP"]).choruses(), [[4, 8]])
	assert_eq(_map_of(["VERSE", "BREAK"]).choruses(), [])
