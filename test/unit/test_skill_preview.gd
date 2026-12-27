extends GutTest
## ツリーの画面で、スキル列を曲の拍に合わせて試しに鳴らす（SkillPreview）。戦闘と同じく、小節の頭が1番目の枠。

var preview: SkillPreview
var beat: float


func before_each():
	preview = SkillPreview.new()
	beat = preview.grid.seconds_per_beat()


func test_拍の線をまたぐたびに次の枠を鳴らす():
	assert_eq(preview.step(4), -1, "始めは鳴らさない")

	var fired := []
	for i in 6:
		preview.advance(beat)
		fired.append(preview.step(4))

	assert_eq(fired, [1, 2, 3, 0, 1, 2], "戦闘と同じく、拍の線の番号で枠が決まる")


func test_拍の間では鳴らさない():
	preview.step(4)
	preview.advance(beat * 0.4)
	assert_eq(preview.step(4), -1)


func test_鳴らした枠は少しのあいだ光る():
	preview.step(4)
	preview.advance(beat)
	var slot := preview.step(4)

	assert_eq(preview.pulse(slot), 1.0)
	assert_eq(preview.pulse((slot + 1) % 4), 0.0, "ほかの枠は光らない")
	preview.advance(Stage.PULSE_TIME + 0.01)
	assert_eq(preview.pulse(slot), 0.0)


func test_曲の時計に合わせる():
	var clock := TimerClock.new(INF)
	var grid := BeatGrid.new(150.0, 0.1)
	preview.use(clock, grid)
	preview.step(4)

	preview.advance(10.0)
	assert_eq(preview.step(4), -1, "曲の時計は曲が進める（advance では進めない）")
	clock.advance(0.1 + grid.seconds_per_beat() * 5)
	assert_eq(preview.step(4), 1, "5拍目の線 → 2番目の枠")


func test_スキルごとに戦闘で撃ったときと同じ音を鳴らす():
	assert_eq(SkillPreview.sound("shot"), "shoot")
	assert_eq(SkillPreview.sound("strike"), "strike")
	assert_eq(SkillPreview.sound("spin_slash"), "strike")
	assert_eq(SkillPreview.sound("potion"), "potion")
	assert_eq(SkillPreview.sound("slam"), "skill")
	assert_eq(SkillPreview.sound(""), "", "空いた枠は休み")
