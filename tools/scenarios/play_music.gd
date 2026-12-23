extends RefCounted
## 動作確認用。music/ の曲を順に流し（Bgm.play_next）、曲の長さと解析の BPM・最初の拍を出力する。曲がなければそう出す。
## 続けてウェーブを始め、ウェーブが曲の時計と拍の格子を使っているかを出力する。


func run(scene: Node) -> void:
	var bgm: Bgm = scene._bgm
	for i in SongLibrary.songs(Bgm.music_dir).size():
		bgm.play_next()
		print("曲 %s　長さ %.1f 秒　BPM %.1f　最初の拍 %.3f 秒" % [bgm.player.stream.resource_path.get_file(), bgm.player.stream.get_length(), bgm.grid.bpm, bgm.grid.offset])
	if not bgm.has_music():
		print("曲がない（music/ に曲と 曲.beats.json を置く）")
		return
	scene._start_stage()
	var stage: Stage = scene._stage_view.stage
	print("ウェーブの時計は曲の時計: %s　拍の格子の BPM: %.1f" % [stage.clock == bgm.clock, stage.beat_grid.bpm])
