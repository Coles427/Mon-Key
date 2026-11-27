# Invoked as `cmake -P print-size.cmake` from a POST_BUILD step (see
# report_binary_size() in report-size.cmake) with -D SIZE_TOOL, ELF_FILE,
# FLASH_SIZE and RAM_SIZE already set. Runs `size` on the just-linked ELF
# and reports flash/RAM usage against this target's actual memory budget,
# rather than just dumping size's raw text/data/bss columns.

execute_process(
    COMMAND ${SIZE_TOOL} --format=berkeley ${ELF_FILE}
    OUTPUT_VARIABLE SIZE_OUTPUT
    RESULT_VARIABLE SIZE_RESULT
)
if(NOT SIZE_RESULT EQUAL 0)
    message(FATAL_ERROR "size failed on ${ELF_FILE}")
endif()

# Berkeley format: a header line, then "   text    data     bss     dec     hex filename".
string(REGEX MATCH "([0-9]+)[ \t]+([0-9]+)[ \t]+([0-9]+)[ \t]+[0-9]+[ \t]+[0-9a-fA-F]+[ \t]+" SIZE_LINE "${SIZE_OUTPUT}")
if(NOT SIZE_LINE)
    message(FATAL_ERROR "could not parse `size` output:\n${SIZE_OUTPUT}")
endif()
set(TEXT_BYTES "${CMAKE_MATCH_1}")
set(DATA_BYTES "${CMAKE_MATCH_2}")
set(BSS_BYTES "${CMAKE_MATCH_3}")

# .data lives in both: its initial image is stored in flash (to be copied
# at startup) and it occupies RAM at runtime, same as .bss.
math(EXPR FLASH_USED "${TEXT_BYTES} + ${DATA_BYTES}")
math(EXPR RAM_USED "${DATA_BYTES} + ${BSS_BYTES}")
math(EXPR FLASH_TOTAL "${FLASH_SIZE}")
math(EXPR RAM_TOTAL "${RAM_SIZE}")
math(EXPR FLASH_PERCENT "100 * ${FLASH_USED} / ${FLASH_TOTAL}")
math(EXPR RAM_PERCENT "100 * ${RAM_USED} / ${RAM_TOTAL}")

message(STATUS "Flash: ${FLASH_USED} / ${FLASH_TOTAL} bytes (${FLASH_PERCENT}%)")
message(STATUS "RAM:   ${RAM_USED} / ${RAM_TOTAL} bytes (${RAM_PERCENT}%)")
