# song_analysis

music-shooter（../music-shooter/addons/song_analysis）から持ってきた、曲に合わせるための部品（2026-12-23）。
今使う分（時計・拍の格子・解析の JSON の読み込み）だけを写した。パートごとの音（PartTrack・StemMix）と曲の一覧（SongLibrary）、解析の Python（analyze.py）は元のリポジトリにある。

- 曲の解析: `../music-shooter/tools/.venv/Scripts/python.exe ../music-shooter/addons/song_analysis/python/analyze.py 曲.mp3` で、曲の隣に `曲.beats.json` を書き出す
