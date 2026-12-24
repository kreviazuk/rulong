#!/bin/zsh
set -eu
cd "$(dirname "$0")"
dir="$PWD/../.tools/voice"
sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export PATH="$sdk/cmake/3.22.1/bin:$PATH"
target="${1:-android}"
cmake_args=()
if [[ "$target" == android ]]; then
 cmake_args+=("-DCMAKE_TOOLCHAIN_FILE=$sdk/ndk/28.2.13676358/build/cmake/android.toolchain.cmake" -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-24 -DANDROID_STL=c++_static -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON)
fi
cmake -B "$dir/$target" -G Ninja -DCMAKE_BUILD_TYPE=Release "${cmake_args[@]}" -S .
cmake --build "$dir/$target" --target maplechat -j 4
if [[ "$target" == android ]]; then
 mkdir -p src/main/jniLibs/arm64-v8a
 cp "$dir/android/libmaplechat.so" src/main/jniLibs/arm64-v8a/
fi
