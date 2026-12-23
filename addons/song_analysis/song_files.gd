class_name SongFiles
extends RefCounted
## 曲の隣に置く解析のファイルの名前の決まり（python/song_files.py と同じ）
## 曲.beats.json（拍・小節・セクション）、曲.parts.json（パートごとの大きさと鳴った瞬間）、曲.stems/（分けたパート）

## 読める JSON の形式の版（python/song_files.py の FORMAT_VERSION と合わせる）。版の無い JSON は版 1 とみなす
const FORMAT_VERSION := 1
const BEATS_SUFFIX := ".beats.json"
const PARTS_SUFFIX := ".parts.json"
const STEMS_SUFFIX := ".stems"


static func beats_path(song_path: String) -> String:
	return song_path.get_basename() + BEATS_SUFFIX


static func parts_path(song_path: String) -> String:
	return song_path.get_basename() + PARTS_SUFFIX


static func stems_folder(song_path: String) -> String:
	return song_path.get_basename() + STEMS_SUFFIX


## 解析の JSON を読んだ data が、この版のコードで読める形式か。知らない新しい版なら false
static func is_supported(data: Dictionary) -> bool:
	return int(data.get("version", 1)) <= FORMAT_VERSION


## ファイルの中身。無ければ空の文字
static func read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)
