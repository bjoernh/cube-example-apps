#!/usr/bin/env bash
# smoke-test.sh — build all example apps against libcube and run each one
# headless for a few seconds. Runs inside the cube-build image (as root) in CI.
#
# There is no cubed and no panel here: libcube opens its SDL simulator on a
# virtual X server with software OpenGL. This proves that each app links and runs
# and catches bugs unrelated to the hardware. Without audio, IMU or controller,
# libcube falls back to neutral input.
#
# An app passes if it is still running at the timeout or exits cleanly. Anything
# else fails, e.g. a segfault or a missing parameter in schema.toml.
#
# LIBCUBE_URL    libcube repository (default: libcube next to this repository on
#                the same server)
# SMOKE_SECONDS  run time per app (default: 5)
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="$PWD"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "==> installing test dependencies"
apt-get update -qq
apt-get install -y -qq --no-install-recommends \
  libgl1-mesa-dev libimlib2-dev xvfb xauth libgl1-mesa-dri >/dev/null

echo "==> building libcube from source"
auth=()
if [ -z "${LIBCUBE_URL:-}" ]; then
  origin="$(git remote get-url origin)"
  LIBCUBE_URL="${origin%/*}/libcube.git"
  # Same server as this repository, so the login that actions/checkout stored
  # for it is valid there too. Never send it to a custom LIBCUBE_URL.
  header="$(git config --get-regexp '^http\..*\.extraheader$' | head -1 | cut -d' ' -f2- || true)"
  [ -z "$header" ] || auth=(-c "http.extraheader=$header")
fi
if ! git "${auth[@]}" clone -q --depth 1 "$LIBCUBE_URL" "$WORK/libcube"; then
  echo "Cannot fetch libcube from $LIBCUBE_URL." >&2
  echo "In CI, the organization must allow jobs to read it: Settings > Actions >" >&2
  echo "General > Cross-Repository Access. Or set LIBCUBE_URL to a public copy." >&2
  exit 1
fi
cmake -S "$WORK/libcube" -B "$WORK/libcube/build" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DLIBCUBE_BUILD_TESTS=OFF -DCMAKE_INSTALL_PREFIX="$WORK/prefix" >/dev/null
cmake --build "$WORK/libcube/build"
cmake --install "$WORK/libcube/build" >/dev/null

echo "==> building the example apps"
libdir="$(dirname "$(find "$WORK/prefix" -name 'libcube.so' | head -1)")"
export PKG_CONFIG_PATH="$libdir/pkgconfig" LD_LIBRARY_PATH="$libdir"
cmake -S "$SRC" -B "$WORK/apps" -G Ninja -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$WORK/apps"

export LIBGL_ALWAYS_SOFTWARE=1
APPS=(genetic breakout3d pixelflow3 matrixrain snake
      picture imutest pixelflow pixelflow2 rainbow)

# Runs one app on its own virtual display; the exit code ends up in $app.rc.
run_app() {  # <app> <display number>
  local app="$1" display="$2" bin dir rc=0
  bin="$(find "$WORK/apps" -name "$app" -type f -executable | head -1)"
  if [ -z "$bin" ]; then echo "not built" >"$WORK/$app.log"; echo 127 >"$WORK/$app.rc"; return; fi

  # libcube reads parameter defaults from the app's schema.toml.
  dir="$(dirname "${bin#"$WORK/apps/"}")"
  unset CUBE_SCHEMA_PATH
  [ ! -f "$SRC/$dir/schema.toml" ] || export CUBE_SCHEMA_PATH="$SRC/$dir/schema.toml"

  timeout --preserve-status "$SMOKE_SECONDS" \
    xvfb-run -n "$display" "$bin" </dev/null >"$WORK/$app.log" 2>&1 || rc=$?
  echo "$rc" >"$WORK/$app.rc"
}

# Each app renders in software, so run at most one per two CPU cores at a time.
jobs=$(( $(nproc) / 2 )); [ "$jobs" -ge 1 ] || jobs=1
echo "==> running each app for ${SMOKE_SECONDS:=5} s, $jobs at a time"
display=100
for app in "${APPS[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "$jobs" ]; do wait -n || true; done
  run_app "$app" "$display" &
  display=$((display + 1))
done
wait

fail=0
for app in "${APPS[@]}"; do
  rc="$(cat "$WORK/$app.rc" 2>/dev/null || echo "none")"
  case "$rc" in
    0|124|143) echo "ok   $app" ;;
    *) echo "FAIL $app (exit code $rc)"; tail -n 20 "$WORK/$app.log" || true; fail=1 ;;
  esac
done
exit "$fail"
