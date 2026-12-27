class_name SkillPreview
extends RefCounted
## ツリーの画面で、スキル列を曲の拍に合わせて試しに鳴らす。戦闘（Stage._cast_skills）と同じく、拍の線の番号で枠が決まり
## （小節の頭が1番目の枠）、その枠を光らせて、撃ったときと同じ音を小さく鳴らす（Main）。並べた列が戦闘でどんなリズムになるかを、
## 戦う前に聞ける。曲が流れていれば曲の時計に合わせ、流れていなければ自分の時計で Stage.DEFAULT_BPM で刻む。

## 試しに鳴らす音の大きさ（戦闘の音からの差、dB）
const VOLUME_DB := -10.0

## 拍を数える時計と格子
var clock: SongClock = TimerClock.new(INF)
var grid := BeatGrid.new(Stage.DEFAULT_BPM)
var _own_clock := true
## 前に見た拍の線の番号（まだ見ていなければ null）
var _last_line: Variant = null
var _pulse_index := -1
var _pulse_time := 0.0


## 曲の時計と格子に合わせる。前の時計とは比べず、新しい時計の今から数え直す
func use(p_clock: SongClock, p_grid: BeatGrid) -> void:
	clock = p_clock
	grid = p_grid
	_own_clock = false
	_last_line = null


## 自分の時計を進める（曲の時計に合わせているときは曲が進めるので何もしない）
func advance(delta: float) -> void:
	if _own_clock:
		clock.advance(delta)


## 前に呼んでから拍の線をまたいでいれば、鳴らす枠の番号（count 個の枠のうち）。またいでいなければ -1。
## 何本もまたいだら（画面を離れていたなど）、最後の線だけ鳴らす
func step(count: int) -> int:
	var now := clock.time()
	var line := floori((now - grid.offset) / (grid.seconds_per_beat() * Stage.BEATS_PER_CAST) + 1e-6)
	if _last_line == null or line == _last_line or count <= 0:
		_last_line = line
		return -1
	_last_line = line
	_pulse_index = posmod(line, count)
	_pulse_time = now
	return _pulse_index


## index 番目の枠の光り方（鳴らした直後が 1。Stage.skill_pulse と同じ）
func pulse(index: int) -> float:
	if index != _pulse_index:
		return 0.0
	return clampf(1.0 - (clock.time() - _pulse_time) / Stage.PULSE_TIME, 0.0, 1.0)


## skill を撃ったときに戦闘で鳴る音（Stage._cast）。"" なら休み
static func sound(skill: String) -> String:
	match skill:
		"":
			return ""
		"shot":
			return "shoot"
		Skills.POTION:
			return "potion"
	if Skills.WEAPON_SKILLS.has(skill):
		return "strike"
	return "skill"
