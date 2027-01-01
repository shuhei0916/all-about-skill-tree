#!/usr/bin/env bash
# 描画ありでシーンを起動し、入力シナリオを流してスクリーンショットを撮る。
# 引数は dump_tree.sh と同じ。撮影は --do の中の shot:<絶対パス.png> ステップで行う。
#   screenshot.sh "--do=wait:10;shot:C:/tmp/a.png" --depth=0
# ウィンドウの大きさは環境変数 RESOLUTION で決まる（既定 1280x720）。
#
# Windows では、見えない別のデスクトップでゲームを起動する（run_hidden.ps1）。
# ウィンドウは画面に出ず、フォーカスも奪わないので、ほかの作業の邪魔にならない。
# Linux では、仮想ディスプレイ（xvfb-run）の中で起動する。画面や GPU の無いクラウドの環境でも撮れる。
# どちらも、環境変数 TIMEOUT（秒、既定 120）を過ぎたら強制終了し、124 で終わる。
set -eu
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
PROJECT_DIR=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)
GODOT_BIN=$("$SCRIPT_DIR/find_godot.sh")
RESOLUTION=${RESOLUTION:-1280x720}
TIMEOUT=${TIMEOUT:-120}

cd "$PROJECT_DIR"
"$GODOT_BIN" --headless --import >/dev/null 2>&1 || true

if ! command -v cygpath >/dev/null 2>&1 || ! command -v powershell >/dev/null 2>&1; then
	GAME_ARGS=(--audio-driver Dummy --resolution "$RESOLUTION")
	SCRIPT_ARGS=(--script res://tools/dump_scene_tree.gd -- "$@")
	if command -v xvfb-run >/dev/null 2>&1; then
		# GPU も Vulkan も要らない OpenGL で描く（ソフトウェアでの描画。2D の画面なら Forward+ とほぼ同じ見た目になる）
		status=0
		xvfb-run -a -s "-screen 0 ${RESOLUTION}x24" timeout "$TIMEOUT" \
			"$GODOT_BIN" "${GAME_ARGS[@]}" --rendering-method gl_compatibility "${SCRIPT_ARGS[@]}" || status=$?
		[ "$status" -ne 124 ] || echo "FAILED: timed out after $TIMEOUT s (process killed)" >&2
		exit "$status"
	fi
	if [ "$(uname -s 2>/dev/null)" != "Darwin" ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
		echo "画面がありません。xvfb-run を入れてください（Ubuntu なら apt-get install xvfb）" >&2
		exit 1
	fi
	# 仮想ディスプレイが無ければ普通に起動する（ウィンドウが一瞬開く）
	"$GODOT_BIN" "${GAME_ARGS[@]}" "${SCRIPT_ARGS[@]}"
	exit $?
fi

# コンソール版は別のコンソール窓を伴うので、あればウィンドウ版の実行ファイルを使う
GUI_BIN=${GODOT_BIN/_console/}
[ -f "$GUI_BIN" ] || GUI_BIN=$GODOT_BIN

WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
LOG_FILE="$WORK_DIR/godot.log"
ARGS_FILE="$WORK_DIR/args.txt"
# 見えないデスクトップのプロセスの標準出力は受け取れないので、ログファイルに書かせてあとで出す
{
	cygpath -w "$GUI_BIN"
	echo "--path"
	cygpath -w "$PROJECT_DIR"
	echo "--log-file"
	cygpath -w "$LOG_FILE"
	# 動作確認では音を出さない（ユーザーの作業の邪魔になる）
	echo "--audio-driver"
	echo "Dummy"
	echo "--resolution"
	echo "$RESOLUTION"
	echo "--script"
	echo "res://tools/dump_scene_tree.gd"
	echo "--"
	for arg in "$@"; do
		echo "$arg"
	done
} >"$ARGS_FILE"

status=0
powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$SCRIPT_DIR/run_hidden.ps1")" \
	-ArgsFile "$(cygpath -w "$ARGS_FILE")" -Cwd "$(cygpath -w "$PROJECT_DIR")" \
	-TimeoutSeconds "$TIMEOUT" || status=$?
[ -f "$LOG_FILE" ] && cat "$LOG_FILE"
exit $status
