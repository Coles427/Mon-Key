add_executable(Mon-Key
    main.cpp
)

# add_custom_command(TARGET ... POST_BUILD) must be called from the same
# directory the target was created in, so this (unlike the
# target_link_libraries()/nrfx_target_link_options() calls for Mon-Key in
# the top-level CMakeLists.txt) can't live there. 0x100000/0x40000 must
# match the MEMORY block in config/linker/nrf52840_xxaa.ld.
report_binary_size(Mon-Key 0x100000 0x40000)