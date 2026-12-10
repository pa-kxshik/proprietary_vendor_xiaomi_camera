#
# SPDX-FileCopyrightText: Paranoid Android
# SPDX-License-Identifier: Apache-2.0
#

MIUICAMERA_PATH=vendor/xiaomi/camera

# Rebuild the split MIUI Camera APK.
MIUICAMERA_APK=$MIUICAMERA_PATH/proprietary/system/priv-app/MiuiCamera/MiuiCamera.apk
if [ ! -f "$MIUICAMERA_APK" ] || [ -n "$(find "$MIUICAMERA_APK".part* -newer "$MIUICAMERA_APK")" ]; then
    cat "$MIUICAMERA_APK".part* > "$MIUICAMERA_APK"
fi

# Apply the framework patches MIUI Camera needs. Each patch is skipped when a
# commit with the same subject is already in the target project, so this is
# safe to run on every envsetup.
miuicamera_apply_patch() (
    local target_dir=$1 patch=$2
    local subject
    subject=$(git mailinfo /dev/null /dev/null < "$patch" | sed -n 's/^Subject: //p')

    cd "$target_dir" || exit 1
    if [ -n "$subject" ] && git log -F --grep="$subject" -n 1 --oneline | grep -q .; then
        exit 0
    fi

    # Some ROMs carry these changes under other subjects; applying them
    # again duplicates the constructors.
    if git apply --reverse --check "$patch" 2>/dev/null; then
        exit 0
    fi

    if git am -q --3way "$patch"; then
        echo "miuicamera: applied ${patch##*/} to $target_dir"
    else
        echo "miuicamera: failed to apply ${patch##*/} to $target_dir" >&2
        git am --abort
        exit 1
    fi
)

for patch in "$PWD"/$MIUICAMERA_PATH/patches/frameworks/base/*.patch; do
    miuicamera_apply_patch frameworks/base "$patch"
done
unset patch
