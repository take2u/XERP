#!/bin/bash
# XERP macOS 自动更新检查（由 T-ERP.command 在启动前调用）
# 断网/超时/解析失败均静默退出，不影响启动。
set -u

ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION_FILE="$ROOT/version.txt"
LOCAL_VER="0.0.0"
[ -f "$VERSION_FILE" ] && LOCAL_VER="$(tr -d '[:space:]' < "$VERSION_FILE")"

REMOTE_VER=""
ASSET_URL=""

# 从列表中选择版本最大的 release，输出「版本」和「macUpdateGit.zip 下载地址」两行
pick_latest() {
  python3 -c '
import sys,json
d=json.load(sys.stdin)
def vk(r):
    try: return [int(x) for x in r.get("tag_name","").lstrip("v").split(".")]
    except Exception: return [0,0,0,0]
cand=[r for r in d if any(a.get("name")=="macUpdateGit.zip" for a in r.get("assets",[]))]
rel=max(cand, key=vk) if cand else {}
print(rel.get("tag_name","").lstrip("v"))
print(next((a["browser_download_url"] for a in rel.get("assets",[]) if a.get("name")=="macUpdateGit.zip"), ""))
' 2>/dev/null
}

# 优先 GitHub，失败回退 Gitee（均无需登录）
GH_JSON="$(curl -fsSL --max-time 8 'https://api.github.com/repos/take2u/XERP/releases?per_page=50' 2>/dev/null || true)"
if [ -n "$GH_JSON" ]; then
  read -r REMOTE_VER ASSET_URL <<< "$(printf '%s' "$GH_JSON" | pick_latest)"
fi
if [ -z "$REMOTE_VER" ] || [ -z "$ASSET_URL" ]; then
  GEE_JSON="$(curl -fsSL --max-time 8 'https://gitee.com/api/v5/repos/heartz88/XERP/releases' 2>/dev/null || true)"
  if [ -n "$GEE_JSON" ]; then
    read -r REMOTE_VER ASSET_URL <<< "$(printf '%s' "$GEE_JSON" | pick_latest)"
  fi
fi
[ -n "$REMOTE_VER" ] && [ -n "$ASSET_URL" ] || exit 0

# 版本比较：年.月.日[.序号]
ver_gt() {
  [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | head -1)" = "$2" ]
}
ver_gt "$REMOTE_VER" "$LOCAL_VER" || exit 0

# 下载更新包
TMP_ZIP="$(mktemp "${TMPDIR:-/tmp}/xerp-update.XXXXXX").zip"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/xerp-update.XXXXXX")"
curl -fsSL --max-time 180 -o "$TMP_ZIP" "$ASSET_URL" 2>/dev/null || { rm -f "$TMP_ZIP"; rmdir "$TMP_DIR" 2>/dev/null; exit 0; }

# 解压并应用（后端尚未启动，可安全覆盖；保留 web/uploads 和 data）
unzip -o -q "$TMP_ZIP" -d "$TMP_DIR" 2>/dev/null || { rm -f "$TMP_ZIP"; rm -rf "$TMP_DIR"; exit 0; }

if [ -f "$TMP_DIR/tse-erp" ]; then
  cp -f "$ROOT/tse-erp" "$TMP_DIR/tse-erp.bak" 2>/dev/null || true
  cp -f "$TMP_DIR/tse-erp" "$ROOT/tse-erp" 2>/dev/null || { cp -f "$TMP_DIR/tse-erp.bak" "$ROOT/tse-erp" 2>/dev/null || true; }
  chmod +x "$ROOT/tse-erp" 2>/dev/null || true
fi
if [ -d "$TMP_DIR/web" ] && [ -d "$ROOT/web" ]; then
  cp -Rf "$TMP_DIR/web/"* "$ROOT/web/" 2>/dev/null || true
fi
[ -f "$TMP_DIR/config.yaml" ] && cp -f "$TMP_DIR/config.yaml" "$ROOT/config.yaml" 2>/dev/null || true
if [ -f "$TMP_DIR/停止系统.command" ]; then
  cp -f "$TMP_DIR/停止系统.command" "$ROOT/停止系统.command" 2>/dev/null || true
  chmod +x "$ROOT/停止系统.command" 2>/dev/null || true
fi

printf '%s' "$REMOTE_VER" > "$VERSION_FILE" 2>/dev/null || true

rm -f "$TMP_ZIP" "$TMP_DIR/tse-erp.bak" 2>/dev/null
rm -rf "$TMP_DIR" 2>/dev/null
exit 0
