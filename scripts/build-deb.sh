#!/usr/bin/env bash
set -euo pipefail

# Build cube-example-apps Debian packages (.deb) inside a Debian-trixie container,
# and optionally deploy them to the cube device.
#
#   ./scripts/build-deb.sh                       # build arm64 (the cube device)
#   ./scripts/build-deb.sh amd64                 # fast local sanity build
#   ./scripts/build-deb.sh arm64 --deploy        # build + install on the cube
#   ./scripts/build-deb.sh --deploy --host cube@10.0.0.5
#

CUBE_HOST="${CUBE_HOST:-cube@cub.local}"
ARCH_ARG=arm64
DEPLOY=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        arm64|aarch64|linux/arm64) ARCH_ARG=arm64 ;;
        amd64|x86_64|linux/amd64)  ARCH_ARG=amd64 ;;
        --deploy)    DEPLOY=1 ;;
        --host)      CUBE_HOST="${2:?--host needs an argument}"; shift ;;
        --host=*)    CUBE_HOST="${1#--host=}" ;;
        -h|--help)   awk 'NR>=4 && /^#/{sub(/^# ?/,"");print;next} NR>=4{exit}' "$0"; exit 0 ;;
        *) echo "unknown argument: $1 (try --help)" >&2; exit 1 ;;
    esac
    shift
done

case "$ARCH_ARG" in
    arm64) TAG=arm64 ;;
    amd64) TAG=amd64 ;;
esac

if [[ "${DEPLOY}" == 1 && "${TAG}" != arm64 ]]; then
    echo "error: --deploy targets the arm64 cube device; build arm64 (the default)" >&2
    exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${REPO_ROOT}/dist/${TAG}"

# The build itself lives in the cube-toolchain repository (same organization).
TOOLCHAIN="${CUBE_TOOLCHAIN:-${REPO_ROOT}/../cube-toolchain}"
if [[ ! -x "${TOOLCHAIN}/build-local" ]]; then
    echo "error: cube-toolchain not found at ${TOOLCHAIN}" >&2
    echo "Clone it next to this repository, or set CUBE_TOOLCHAIN to its path." >&2
    exit 1
fi
"${TOOLCHAIN}/build-local" --arch "${TAG}" --out "/work/dist/${TAG}" "${REPO_ROOT}"

if [[ "${DEPLOY}" != 1 ]]; then
    exit 0
fi

# ── Deploy to the cube device ────────────────────────────────────────────────
APPS_DEB="$(ls -1t "${OUT}"/cube-example-apps_*_arm64.deb 2>/dev/null | head -1 || true)"
if [[ -z "${APPS_DEB}" ]]; then
    echo "error: no cube-example-apps .deb found in ${OUT}" >&2
    exit 1
fi

echo "==> Deploying to ${CUBE_HOST}: $(basename "${APPS_DEB}")"
scp "${APPS_DEB}" "${CUBE_HOST}:/tmp/$(basename "${APPS_DEB}")"

ssh "${CUBE_HOST}" "sudo dpkg -i /tmp/$(basename "${APPS_DEB}") || sudo apt-get install -f -y; rm -f /tmp/$(basename "${APPS_DEB}")"

echo "==> Installed on ${CUBE_HOST}:"
ssh "${CUBE_HOST}" "dpkg-query -W -f='  \${Package} \${Version} \${Architecture}\n' cube-example-apps 2>/dev/null"
