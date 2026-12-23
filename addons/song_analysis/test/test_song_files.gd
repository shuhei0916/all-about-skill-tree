extends GutTest

const SONG := "res://music/Artist - Song [NCS Release].mp3"


func test_拍の解析は曲の隣の曲の名前のbeats_json():
	assert_eq(SongFiles.beats_path(SONG), "res://music/Artist - Song [NCS Release].beats.json")


func test_パートの解析は曲の隣の曲の名前のparts_json():
	assert_eq(SongFiles.parts_path(SONG), "res://music/Artist - Song [NCS Release].parts.json")


func test_分けたパートは曲の隣の曲の名前のstemsフォルダ():
	assert_eq(SongFiles.stems_folder(SONG), "res://music/Artist - Song [NCS Release].stems")


func test_ファイルが無ければ中身は空の文字():
	assert_eq(SongFiles.read_text("res://music/no_such_song.beats.json"), "")


func test_版が無いか知っている版までなら読める():
	assert_true(SongFiles.is_supported({}))
	assert_true(SongFiles.is_supported({"version": 1}))
	assert_false(SongFiles.is_supported({"version": SongFiles.FORMAT_VERSION + 1}))
