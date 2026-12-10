#!/usr/bin/env bash
#
# Set up the exact CEF distribution pinned by this Pioneer project.
# Safe to rerun: downloads are verified, extraction happens in a staging
# directory, and the existing installation is replaced only after every
# verification succeeds.
#
# Usage:
#   chmod +x setup_cef.sh
#   ./setup_cef.sh
#
# Optional:
#   CEF_CACHE_HOME="$HOME/.cache" ./setup_cef.sh
#
set -Eeuo pipefail
IFS=$'\n\t'

readonly CEF_VERSION='150.0.10+g8042e43+chromium-150.0.7871.101'
readonly ARCHIVE_NAME="cef_binary_${CEF_VERSION}_linux64_minimal.tar.bz2"
readonly ARCHIVE_URL='https://cef-builds.spotifycdn.com/cef_binary_150.0.10%2Bg8042e43%2Bchromium-150.0.7871.101_linux64_minimal.tar.bz2'
readonly ARCHIVE_SIZE='314999633'
readonly ARCHIVE_SHA256='6c1d4891ef3886e3ccf65d09288d8304e3f7e3724a47c93293e2bd63e76528e4'
readonly EXPECTED_FILES='960'
readonly EXPECTED_TREE_SHA256='a5bdc95a4c961bc7b579c6fda6c1a91a7f45488bf4184a9f73e4475979e0cbcb'
readonly CACHE_HOME="${CEF_CACHE_HOME:-${XDG_CACHE_HOME:-$HOME/.cache}}"
readonly CEF_PARENT="$CACHE_HOME/pioneer/cef"
readonly CEF_ROOT="$CEF_PARENT/150.0.10-g8042e43-linux64-minimal"
readonly ARCHIVE="$CEF_PARENT/$ARCHIVE_NAME"

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

cleanup() {
    if [[ -n "${STAGE_DIR:-}" && -d "$STAGE_DIR" ]]; then
        rm -rf -- "$STAGE_DIR"
    fi
    if [[ -n "${DOWNLOAD_TMP:-}" && -f "$DOWNLOAD_TMP" ]]; then
        rm -f -- "$DOWNLOAD_TMP"
    fi
}
trap cleanup EXIT

for cmd in curl sha256sum tar find sort xargs awk stat mktemp; do
    need_cmd "$cmd"
done

mkdir -p -- "$CEF_PARENT"

printf '\nCEF setup\n'
printf 'Cache root: %s\n' "$CEF_ROOT"
printf 'Archive:    %s\n\n' "$ARCHIVE_NAME"

# Keep a known-good archive. If the current one is absent or fails either
# size/hash validation, download a fresh temporary copy and verify it first.
archive_is_valid() {
    [[ -f "$ARCHIVE" ]] || return 1
    local actual_size actual_hash
    actual_size="$(stat -c '%s' "$ARCHIVE")"
    [[ "$actual_size" == "$ARCHIVE_SIZE" ]] || return 1
    actual_hash="$(sha256sum "$ARCHIVE" | awk '{print $1}')"
    [[ "$actual_hash" == "$ARCHIVE_SHA256" ]]
}

if archive_is_valid; then
    printf '[OK] Existing archive has the pinned size and SHA-256.\n'
else
    printf '[INFO] Downloading the pinned CEF archive (~300 MB)...\n'
    DOWNLOAD_TMP="$CEF_PARENT/$ARCHIVE_NAME.part"
    rm -f -- "$DOWNLOAD_TMP"
    curl --fail --location --retry 3 --retry-delay 2 \
         --output "$DOWNLOAD_TMP" "$ARCHIVE_URL"

    actual_size="$(stat -c '%s' "$DOWNLOAD_TMP")"
    [[ "$actual_size" == "$ARCHIVE_SIZE" ]] ||
        die "Archive size mismatch: expected $ARCHIVE_SIZE, got $actual_size"

    actual_hash="$(sha256sum "$DOWNLOAD_TMP" | awk '{print $1}')"
    [[ "$actual_hash" == "$ARCHIVE_SHA256" ]] ||
        die "Archive SHA-256 mismatch. Refusing to install."

    mv -f -- "$DOWNLOAD_TMP" "$ARCHIVE"
    DOWNLOAD_TMP=''
    printf '[OK] Downloaded archive size and SHA-256 verified.\n'
fi

# Confirm the archive contains exactly 960 regular-file entries.
archive_file_count="$(
    tar -tvjf "$ARCHIVE" |
    awk 'substr($0, 1, 1) == "-" { n++ } END { print n+0 }'
)"
[[ "$archive_file_count" == "$EXPECTED_FILES" ]] ||
    die "Archive regular-file count mismatch: expected $EXPECTED_FILES, got $archive_file_count"
printf '[OK] Archive contains %s regular files.\n' "$archive_file_count"

# Extract into a brand-new staging directory. Never extract on top of the
# existing cache root: that is how stale files can accumulate.
STAGE_DIR="$(mktemp -d "$CEF_PARENT/.cef-stage.XXXXXX")"
STAGED_ROOT="$STAGE_DIR/root"
mkdir -p -- "$STAGED_ROOT"

printf '[INFO] Extracting into a clean temporary directory...\n'
tar -xjf "$ARCHIVE" --strip-components=1 -C "$STAGED_ROOT"

actual_count="$(find "$STAGED_ROOT" -type f -printf '.' | wc -c | tr -d ' ')"
[[ "$actual_count" == "$EXPECTED_FILES" ]] ||
    die "Extracted file count mismatch: expected $EXPECTED_FILES, got $actual_count"
printf '[OK] Extracted file count is %s.\n' "$actual_count"

# Match the project's documented inventory algorithm exactly:
# find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum
inventory_file="$STAGE_DIR/cef-inventory.txt"
(
    cd "$STAGED_ROOT"
    find . -type f -print0 |
        LC_ALL=C sort -z |
        xargs -0 sha256sum
) > "$inventory_file"

actual_tree_hash="$(sha256sum "$inventory_file" | awk '{print $1}')"
[[ "$actual_tree_hash" == "$EXPECTED_TREE_SHA256" ]] ||
    die "Extracted-tree SHA-256 mismatch: expected $EXPECTED_TREE_SHA256, got $actual_tree_hash"

printf '[OK] Extracted-tree inventory SHA-256 verified.\n'

# Check key files before promoting the staged directory.
for relative_path in \
    CMakeLists.txt \
    LICENSE.txt \
    CREDITS.html \
    include/cef_version.h \
    include/cef_api_hash.h \
    include/cef_api_versions.h \
    libcef_dll/CMakeLists.txt \
    Release/libcef.so \
    Release/chrome-sandbox \
    Resources/resources.pak \
    Resources/chrome_100_percent.pak \
    Resources/chrome_200_percent.pak \
    Resources/icudtl.dat \
    Resources/locales
do
    [[ -e "$STAGED_ROOT/$relative_path" ]] ||
        die "Required CEF path is missing: $relative_path"
done
printf '[OK] Required CEF files and directories are present.\n'

# Promote only after all checks pass. Keep the old installation as a backup
# until the new staged directory has been moved successfully.
BACKUP_ROOT=''
if [[ -e "$CEF_ROOT" ]]; then
    BACKUP_ROOT="$CEF_PARENT/150.0.10-g8042e43-linux64-minimal.backup.$(date +%Y%m%d%H%M%S)"
    printf '[INFO] Moving previous CEF directory to: %s\n' "$BACKUP_ROOT"
    mv -- "$CEF_ROOT" "$BACKUP_ROOT"
fi

if ! mv -- "$STAGED_ROOT" "$CEF_ROOT"; then
    if [[ -n "$BACKUP_ROOT" && -e "$BACKUP_ROOT" ]]; then
        mv -- "$BACKUP_ROOT" "$CEF_ROOT" || true
    fi
    die "Could not install staged CEF directory; attempted to restore the previous one."
fi

printf '\n[SUCCESS] CEF installed and verified:\n%s\n' "$CEF_ROOT"
if [[ -n "$BACKUP_ROOT" ]]; then
    printf 'Previous directory retained as backup:\n%s\n' "$BACKUP_ROOT"
    printf 'You may remove that backup manually after confirming your build works.\n'
fi

printf '\nNext, configure your project with its usual CMake options, for example:\n'
printf '  cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug\n'
