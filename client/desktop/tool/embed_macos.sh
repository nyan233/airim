#!/usr/bin/env bash
# Called by Runner after Flutter embeds its frameworks, before Xcode signs the app.
set -euo pipefail
source_library="$PROJECT_DIR/../native/libairim.dylib"
if [[ ! -f "$source_library" ]]; then
  echo 'Build the Go core first; see client/desktop/README.md.' >&2
  exit 1
fi
destination="$TARGET_BUILD_DIR/$FRAMEWORKS_FOLDER_PATH"
mkdir -p "$destination"
cp "$source_library" "$destination/libairim.dylib"
codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$destination/libairim.dylib"
