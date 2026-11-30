#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

MINGW_PREFIX="$(brew --prefix mingw-w64)"
SYSROOT="$MINGW_PREFIX/toolchain-i686"
INCLUDE="$SYSROOT/i686-w64-mingw32/include"
LIB="$SYSROOT/i686-w64-mingw32/lib"
LLVM_PREFIX="$(brew --prefix llvm)"
CLANG_CL="$LLVM_PREFIX/bin/clang-cl"
CLANG="$LLVM_PREFIX/bin/clang"
WINDRES="$LLVM_PREFIX/bin/llvm-windres"

CFLAGS=(
    --target=i686-w64-mingw32
    -I"$INCLUDE" -I.
    /clang:-std=c++23
    /clang:-Oz -flto
    /clang:-ffreestanding
    /clang:-ffunction-sections
    /clang:-fno-exceptions
    /clang:-fno-rtti
    /clang:-fno-threadsafe-statics
    /clang:-mframe-pointer=none
    /clang:-finput-charset=UTF-8
    /clang:-fexec-charset=UTF-8
    /GS-
    /Zl
    -Wno-unused-command-line-argument
)

LDFLAGS=(
    --target=i686-w64-mingw32 --sysroot="$SYSROOT"
    -fuse-ld=lld -flto
    -nostdlib -nodefaultlibs
    -Wl,--entry=start
    -Wl,--subsystem,windows
    -Wl,--disable-reloc-section
    -Wl,--gc-sections
    -Wl,--icf=all
    -Wl,--build-id=none
    -Wl,--strip-all
    # ld.lld's MinGW driver has no --merge equivalent.
    -Wl,/merge:.rdata=.text
    -L"$LIB"
)

LIBS_MAIN=(-lkernel32 -luser32 -lshell32 -lgdi32 -ladvapi32 -lshlwapi)
LIBS_SETUP=("${LIBS_MAIN[@]}" -lole32 -lgdiplus -luuid)

echo "==> Building PersianCalendar.exe"
"$WINDRES" -I"$INCLUDE" persian-calendar.rc -o persian-calendar.res
"$CLANG_CL" "${CFLAGS[@]}" -c persian-calendar.cc /Fopersian-calendar-unix.obj
"$CLANG" "${LDFLAGS[@]}" persian-calendar-unix.obj persian-calendar.res -o PersianCalendar-unix.exe "${LIBS_MAIN[@]}"

echo "==> Building PersianCalendarSetup.exe"
"$WINDRES" -I"$INCLUDE" setup.rc -o setup.res
"$CLANG_CL" "${CFLAGS[@]}" -Wno-c23-extensions -mno-stack-arg-probe -c setup.cc /Fosetup-unix.obj
"$CLANG" "${LDFLAGS[@]}" setup-unix.obj setup.res -o PersianCalendarSetup-unix.exe "${LIBS_SETUP[@]}"

echo "==> Done."
