#!/usr/bin/env bash
# tools/*.sh のテスト（Linux 用）。本物の Godot と Xvfb は使わず、呼ばれ方を記録する偽物に差し替えて確かめる。
#   tools/test/test_tools.sh
set -u
TOOLS_DIR=$(cd "$(dirname "$0")/.." && pwd)
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
failed=0

# 偽物の Godot: 引数と DISPLAY を記録する。GODOT_SLEEP・GODOT_EXIT で長引く・失敗する場合を作る
mkdir -p "$WORK_DIR/bin" "$WORK_DIR/xvfb"
cat >"$WORK_DIR/bin/fake_godot" <<'EOF'
#!/usr/bin/env bash
case " $* " in *" --import "*) exit 0 ;; esac
echo "godot DISPLAY=${DISPLAY:-} args=$*"
sleep "${GODOT_SLEEP:-0}"
exit "${GODOT_EXIT:-0}"
EOF
# 偽物の xvfb-run: 自分の引数（-a と -s <値>）を読み飛ばし、DISPLAY を付けて残りを実行する
cat >"$WORK_DIR/xvfb/xvfb-run" <<'EOF'
#!/usr/bin/env bash
while [ "${1#-}" != "$1" ]; do
	if [ "$1" = "-s" ]; then echo "xvfb screen=$2"; shift; fi
	shift
done
DISPLAY=:fake "$@"
EOF
chmod +x "$WORK_DIR/bin/fake_godot" "$WORK_DIR/xvfb/xvfb-run"
# xvfb-run の無い PATH（使うコマンドだけを並べる）
mkdir -p "$WORK_DIR/minimal"
for name in bash env git dirname sleep timeout; do
	ln -s "$(command -v "$name")" "$WORK_DIR/minimal/$name"
done

# assert_contains <テスト名> <出力> <含まれるはずの文字列>
assert_contains() {
	case "$2" in
	*"$3"*) echo "ok   $1" ;;
	*) echo "FAIL $1: 「$3」が無い。出力: $2"; failed=1 ;;
	esac
}

# assert_status <テスト名> <終了コード> <期待する終了コード>
assert_status() {
	if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: 終了コード $2（期待 $3）"; failed=1; fi
}

shot() {
	env -u DISPLAY -u WAYLAND_DISPLAY GODOT="$WORK_DIR/bin/fake_godot" "$@" 2>&1
}

out=$(shot PATH="$WORK_DIR/xvfb:$PATH" "$TOOLS_DIR/screenshot.sh" --depth=0)
assert_contains "仮想ディスプレイの中で起動する" "$out" "DISPLAY=:fake"
assert_contains "Vulkan が無くても描ける OpenGL で起動する" "$out" "--rendering-method gl_compatibility"
assert_contains "引数をそのまま渡す" "$out" "-- --depth=0"

out=$(shot PATH="$WORK_DIR/xvfb:$PATH" RESOLUTION=1920x1080 "$TOOLS_DIR/screenshot.sh")
assert_contains "仮想ディスプレイを RESOLUTION の大きさにする" "$out" "xvfb screen=-screen 0 1920x1080x24"

out=$(shot PATH="$WORK_DIR/xvfb:$PATH" GODOT_EXIT=3 "$TOOLS_DIR/screenshot.sh")
assert_status "Godot の終了コードを返す" $? 3

out=$(shot PATH="$WORK_DIR/xvfb:$PATH" GODOT_SLEEP=5 TIMEOUT=1 "$TOOLS_DIR/screenshot.sh")
assert_status "TIMEOUT を過ぎたら 124 で終わる" $? 124

out=$(shot PATH="$WORK_DIR/minimal" "$TOOLS_DIR/screenshot.sh")
assert_status "画面も xvfb-run も無ければ失敗する" $? 1
assert_contains "足りないものを伝える" "$out" "xvfb-run"

mkdir -p "$WORK_DIR/home/.local/share/godot"
touch "$WORK_DIR/home/.local/share/godot/Godot_v4.7-stable_linux.x86_64"
out=$(env -u GODOT HOME="$WORK_DIR/home" PATH="$WORK_DIR/minimal" "$TOOLS_DIR/find_godot.sh" 2>&1)
assert_contains "install_godot_linux.sh が置いた Godot を見つける" "$out" \
	"$WORK_DIR/home/.local/share/godot/Godot_v4.7-stable_linux.x86_64"

exit $failed
