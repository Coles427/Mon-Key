add_executable(Mon-Key
    main.cpp
)

# .elf, not the bare target name: the Splat VS Code extension (and most
# flash/debug tooling) auto-detects the build's executable by searching the
# build directory for a filename containing ".elf".
set_target_properties(Mon-Key PROPERTIES OUTPUT_NAME "Mon-Key.elf" SUFFIX "")

# add_custom_command(TARGET ... POST_BUILD) must be called from the same
# directory the target was created in, so this (unlike the
# target_link_libraries()/nrfx_target_link_options() calls for Mon-Key in
# the top-level CMakeLists.txt) can't live there. 0x100000/0x40000 must
# match the MEMORY block in config/linker/nrf52840_xxaa.ld.
report_binary_size(Mon-Key 0x100000 0x40000)