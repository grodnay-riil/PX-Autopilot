# Board-specific CMake rules for Skana Jetson
# Copy board-specific rcS.skana to build directory

set(BOARD_RC_S "${CMAKE_CURRENT_SOURCE_DIR}/init/rcS.skana")
if(EXISTS ${BOARD_RC_S})
    set(BINARY_ETC_INITD_DIR "${CMAKE_BINARY_DIR}/etc/init.d")

    add_custom_command(
        OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/rcS.skana.stamp
        COMMAND ${CMAKE_COMMAND} -E make_directory ${BINARY_ETC_INITD_DIR}
        COMMAND ${CMAKE_COMMAND} -E copy_if_different ${BOARD_RC_S} ${BINARY_ETC_INITD_DIR}/rcS.skana
        COMMAND ${CMAKE_COMMAND} -E touch ${CMAKE_CURRENT_BINARY_DIR}/rcS.skana.stamp
        DEPENDS ${BOARD_RC_S}
        COMMENT "ROMFS: copying board-specific rcS.skana"
    )

    add_custom_target(board_rcS_skana ALL DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/rcS.skana.stamp)

    # Make sure this happens after ROMFS is set up
    if(TARGET romfs_gen_files_target)
        add_dependencies(board_rcS_skana romfs_gen_files_target)
    endif()

    message(STATUS "ROMFS: Will copy board rcS.skana to ${BINARY_ETC_INITD_DIR}/rcS.skana")
endif()
