# 1. Target OS and CPU architecture
# Setting CMAKE_SYSTEM_NAME automatically sets CMAKE_CROSSCOMPILING to TRUE
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR arm)

# 2. Specify the cross-compilers
set(CMAKE_C_COMPILER arm-none-eabi-gcc)
set(CMAKE_CXX_COMPILER arm-none-eabi-g++)
find_program(CMAKE_SIZE arm-none-eabi-size)

# 3. Sysroot (where target headers and libraries live)
set(CMAKE_SYSROOT /opt/arm-sysroot)

# Picolibc in the sysroot is only built for specific Cortex-M multilib
# variants (thumb/v7e-m+fp/hard, etc.) -- not the no-flags default variant
# CMake's compiler-check try_compile uses. Give it real target flags so the
# check (and the real build) link against a multilib variant that exists.
set(CPU_FLAGS "-mcpu=cortex-m4 -mthumb -mfloat-abi=hard -mfpu=fpv4-sp-d16")

# Picolibc ships picolibc.specs (C) and picolibcpp.specs (C++). Each selects
# the matching picolibc*.ld linker script and startup objects -- without one
# of these, the link fails (missing __data_size/__bss_size/__stack, which
# only the picolibc linker scripts define). The C++ variant also pulls in
# crtbegin/crtend so static constructors run.
#
# picolibc implements no syscalls of its own (no _exit, no stdout backing,
# no open/read/write/...) -- every link, even a bare printf("hi"), needs an
# OS layer providing those. --crt0=semihost/--oslib=semihost selects
# picolibc's ARM semihosting implementation, which satisfies the link and
# works under a debugger/QEMU. It does NOT work standalone on real hardware
# with no debug probe attached -- replace it with a real retarget (e.g. a
# UART backend) before shipping firmware that runs untethered.
set(OS_FLAGS "--crt0=semihost --oslib=semihost")
set(CMAKE_C_FLAGS_INIT "${CPU_FLAGS} -specs=picolibc.specs ${OS_FLAGS}")
set(CMAKE_CXX_FLAGS_INIT "${CPU_FLAGS} -specs=picolibcpp.specs ${OS_FLAGS}")
# CMAKE_<LANG>_FLAGS are already reused on the final link line for whichever
# language links the target, so -specs doesn't need to be repeated here --
# doing so passes it twice and GCC fatal-errors on redefining the same spec.
set(CMAKE_EXE_LINKER_FLAGS_INIT "${CPU_FLAGS}")

# A picolibc-native libstdc++/libsupc++, built from GCC 16.2.0 source against
# this picolibc sysroot (see scratchpad notes from the build) and installed
# here, isolated from and taking no files from the distro arm-none-eabi-gcc
# package's own (newlib-targeted) libstdc++. Only this project is pointed at
# it -- nothing system-wide changed.
set(PICOLIBC_CXX_PREFIX /opt/arm-sysroot/picolibc-gnucxx)
set(PICOLIBC_CXX_MULTILIB thumb/v7e-m+fp/hard)
set(CMAKE_CXX_FLAGS_INIT
    "${CMAKE_CXX_FLAGS_INIT} -nostdinc++ \
-isystem ${PICOLIBC_CXX_PREFIX}/include/c++/16.2.0 \
-isystem ${PICOLIBC_CXX_PREFIX}/include/c++/16.2.0/arm-none-eabi")
set(CMAKE_EXE_LINKER_FLAGS_INIT
    "${CMAKE_EXE_LINKER_FLAGS_INIT} -L${PICOLIBC_CXX_PREFIX}/lib/${PICOLIBC_CXX_MULTILIB}")

# Skip the full link during compiler detection -- no linker script yet.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# 4. Control how CMake searches for dependencies during cross-compilation
# Never search the host machine for target programs
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
# Only search the sysroot/target paths for libraries, headers, and packages
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
