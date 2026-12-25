#!/usr/bin/env bash
# Linux（クラウドの環境など）に Godot の公式ビルドを入れる。入れた場所は find_godot.sh が見つける。
# すでに入っていれば何もしない。ダウンロードしたファイルは SHA-512 で確かめる。
set -eu
VERSION=4.7-stable
NAME="Godot_v${VERSION}_linux.x86_64"
SHA512=b639ca9c1ddea39bb3df89bd5283a51ca6047467abe6b25e9436566f2b2082ede633025073989ecf39c7d5d3c2493d80ea13e3af6dd5e261bbf89e462d6d2214
INSTALL_DIR="$HOME/.local/share/godot"

if [ -x "$INSTALL_DIR/$NAME" ]; then
	echo "$INSTALL_DIR/$NAME"; exit 0
fi

WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
curl -sSfL -o "$WORK_DIR/godot.zip" \
	"https://github.com/godotengine/godot/releases/download/$VERSION/$NAME.zip"
echo "$SHA512  $WORK_DIR/godot.zip" | sha512sum --check --quiet
unzip -q "$WORK_DIR/godot.zip" "$NAME" -d "$WORK_DIR"
mkdir -p "$INSTALL_DIR"
mv "$WORK_DIR/$NAME" "$INSTALL_DIR/$NAME"
echo "$INSTALL_DIR/$NAME"
