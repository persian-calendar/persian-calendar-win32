#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

MINGW_PREFIX="$(brew --prefix mingw-w64)"
SYSROOT="$MINGW_PREFIX/toolchain-i686"
INCLUDE="$SYSROOT/i686-w64-mingw32/include"
LIB="$SYSROOT/i686-w64-mingw32/lib"
LLVM_PREFIX="$(brew --prefix llvm)"
CLANG_CL="$LLVM_PREFIX/bin/clang-cl"
WINDRES="$LLVM_PREFIX/bin/llvm-windres"

CFLAGS=(
    --target=i686-w64-mingw32
    -Xclang -isystem -Xclang "$INCLUDE"
    /I.
    /std:c++latest
    -Xclang -std=c++23
    /O1 -Xclang -Oz -flto /GS- /Zl /Gy /EHs-c- /GR-
    /permissive- /Zc:__cplusplus /Zc:preprocessor /utf-8
    # /Wall /WX /external:... are MSVC-target flags that do not behave
    # correctly with the MinGW target; see README notes.
    -Xclang -ffreestanding -Xclang -fno-threadsafe-statics -Xclang -mframe-pointer=none
    -Wno-unused-command-line-argument
)

LINKFLAGS=(
    /nologo -fuse-ld=lld
)

LDFLAGS=(
    /link
    /ENTRY:start /NODEFAULTLIB /SUBSYSTEM:WINDOWS
    /INCREMENTAL:NO /OPT:REF /OPT:ICF /FIXED
    /MERGE:.rdata=.text /ignore:4254 /SAFESEH:NO
    /LIBPATH:"$LIB"
)

LIBS_MAIN=(libkernel32.a libuser32.a libshell32.a libgdi32.a libadvapi32.a libshlwapi.a)
LIBS_SETUP=("${LIBS_MAIN[@]}" libole32.a libgdiplus.a libuuid.a)

echo "==> Building PersianCalendar.exe"
"$WINDRES" -I"$INCLUDE" persian-calendar.rc -o persian-calendar.res
"$CLANG_CL" "${CFLAGS[@]}" -c persian-calendar.cc /Fopersian-calendar.obj
"$CLANG_CL" "${LINKFLAGS[@]}" persian-calendar.obj persian-calendar.res "${LDFLAGS[@]}" /OUT:PersianCalendar.exe "${LIBS_MAIN[@]}"

echo "==> Building PersianCalendarSetup.exe"
"$WINDRES" -I"$INCLUDE" setup.rc -o setup.res
"$CLANG_CL" "${CFLAGS[@]}" -Wno-c23-extensions -mno-stack-arg-probe -c setup.cc /Fosetup.obj
"$CLANG_CL" "${LINKFLAGS[@]}" setup.obj setup.res "${LDFLAGS[@]}" /OUT:PersianCalendarSetup.exe "${LIBS_SETUP[@]}"

echo "==> Done."
