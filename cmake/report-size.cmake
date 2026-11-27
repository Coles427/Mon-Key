# report_binary_size(target flash_size ram_size): print flash/RAM usage
# right after `target` finishes linking. flash_size/ram_size should match
# the MEMORY block in config/linker/nrf52840_xxaa.ld -- update both if you
# change the memory map there.

# Captured at include() time (file scope), not inside the function: CMake
# only added CMAKE_CURRENT_FUNCTION_LIST_DIR in 3.17, newer than this
# project's cmake_minimum_required(3.15), but CMAKE_CURRENT_LIST_DIR has
# always worked and is exactly this file's directory as long as nothing
# else re-includes this file from elsewhere.
set(REPORT_SIZE_SCRIPT_DIR "${CMAKE_CURRENT_LIST_DIR}")

function(report_binary_size target flash_size ram_size)
    if(NOT CMAKE_SIZE)
        message(WARNING "arm-none-eabi-size not found; skipping ${target} size report")
        return()
    endif()

    add_custom_command(TARGET ${target} POST_BUILD
        COMMAND ${CMAKE_COMMAND}
            -D "SIZE_TOOL=${CMAKE_SIZE}"
            -D "ELF_FILE=$<TARGET_FILE:${target}>"
            -D "FLASH_SIZE=${flash_size}"
            -D "RAM_SIZE=${ram_size}"
            -P "${REPORT_SIZE_SCRIPT_DIR}/print-size.cmake"
        VERBATIM
        COMMAND_EXPAND_LISTS
    )
endfunction()
