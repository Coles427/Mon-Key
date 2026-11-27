# 1. Target OS and CPU architecture
# Setting CMAKE_SYSTEM_NAME automatically sets CMAKE_CROSSCOMPILING to TRUE
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR arm)

# 2. Specify the cross-compilers
set(CMAKE_C_COMPILER arm-none-eabi-gcc)
set(CMAKE_CXX_COMPILER arm-none-eabi-g++)

# 3. Sysroot (where target headers and libraries live)
set(CMAKE_SYSROOT /opt/arm-sysroot)

# Picolibc in the sysroot is only built for specific Cortex-M multilib
# variants (thumb/v7e-m+fp/hard, etc.) -- not the no-flags default variant
# CMake's compiler-check try_compile uses. Give it real target flags so the
# check (and the real build) link against a multilib variant that exists.
set(CPU_FLAGS "-mcpu=cortex-m4 -mthumb -mfloat-abi=hard -mfpu=fpv4-sp-d16")
set(CMAKE_C_FLAGS_INIT "${CPU_FLAGS}")
set(CMAKE_CXX_FLAGS_INIT "${CPU_FLAGS}")
set(CMAKE_EXE_LINKER_FLAGS_INIT "${CPU_FLAGS}")

# Skip the full link during compiler detection -- no linker script yet.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# 4. Control how CMake searches for dependencies during cross-compilation
# Never search the host machine for target programs
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
# Only search the sysroot/target paths for libraries, headers, and packages
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
