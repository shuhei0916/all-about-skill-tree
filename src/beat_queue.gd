class_name BeatQueue
extends RefCounted
## 演出（効果音・ダメージの数字・倒れる演出）を、曲の次の拍の線まで待たせてから出す（music-shooter の敵の演出に倣う）。
## ゲームの計算はすぐに済ませ、見せ方と聞かせ方だけを拍に乗せる。時計か格子が無ければすぐに出す。

## 線を過ぎてからこの秒数までに起きたものは、その線のものとみなす。拍の線で撃つ攻撃は、線をまたいだあとのフレームで
## 当たるので、次の線まで待たせるとリズムがずれる（BPM 180 の16分音符 0.083 秒より十分短くする）
const LATE := 0.03

var _clock: SongClock
var _grid: BeatGrid
## [{item, at（出す曲の時刻）}]。足した順
var _pending: Array[Dictionary] = []


func _init(clock: SongClock, grid: BeatGrid) -> void:
	_clock = clock
	_grid = grid


## time に起きたものを出す線の時刻
static func line_time(grid: BeatGrid, time: float, beats: float) -> float:
	return grid.next_time(time - LATE, beats)


## item を、今のあとで最初に来る beats 拍ごとの線で出す。今がちょうど線の上ならその線で出す
func add(item: Variant, beats: float) -> void:
	var at := -INF
	if _clock != null and _grid != null:
		at = line_time(_grid, _clock.time(), beats)
	_pending.append({"item": item, "at": at})


## 出す時刻になったものを、足した順に取り出す
func take_due() -> Array:
	var now := _clock.time() if _clock != null else INF
	var due := []
	var rest: Array[Dictionary] = []
	for entry in _pending:
		if now >= entry["at"] - 0.0001:
			due.append(entry["item"])
		else:
			rest.append(entry)
	_pending = rest
	return due


## 待っているものをすべて、足した順に取り出す（ウェーブが終わって時計が止まったとき）
func take_all() -> Array:
	var all := pending()
	_pending.clear()
	return all


## 時計と格子が clock・grid か（曲が替わったら作り直すため）
func uses(clock: SongClock, grid: BeatGrid) -> bool:
	return _clock == clock and _grid == grid


## まだ出していないもの（倒れる演出を待っている敵を描くため）
func pending() -> Array:
	return _pending.map(func(e: Dictionary): return e["item"])
