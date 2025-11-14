############################################################################
# Board-specific CMake rules for Skana Jetson
# Ensure board-provided rcS is staged into the ROMFS etc/init.d directory so
# the runtime rootfs contains the board's master startup script.
############################################################################

## Support either a renamed board rcS (rcS.skana) or the canonical rcS.
## If either file exists, stage it into the build/etc/init.d directory using
## the same filename so ROMFS generation picks it up.

set(BOARD_RC_S "${CMAKE_SOURCE_DIR}/boards/skana/jetson/init/rcS.skana")
if (EXISTS ${BOARD_RC_S})
    # Create a custom command to copy rcS.skana to the build directory
    # This ensures it's copied after ROMFS setup and overwrites the generic rcS
    get_filename_component(BOARD_RC_S_BASENAME ${BOARD_RC_S} NAME)
    set(BINARY_ETC_INITD_DIR "${CMAKE_BINARY_DIR}/etc/init.d")

    add_custom_command(
        OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/${BOARD_RC_S_BASENAME}.stamp
        COMMAND ${CMAKE_COMMAND} -E make_directory ${BINARY_ETC_INITD_DIR}
        COMMAND ${CMAKE_COMMAND} -E copy_if_different ${BOARD_RC_S} ${BINARY_ETC_INITD_DIR}/${BOARD_RC_S_BASENAME}
        COMMAND ${CMAKE_COMMAND} -E touch ${CMAKE_CURRENT_BINARY_DIR}/${BOARD_RC_S_BASENAME}.stamp
        DEPENDS ${BOARD_RC_S}
        COMMENT "ROMFS: copying board-specific ${BOARD_RC_S_BASENAME}"
    )

    add_custom_target(board_rcS ALL DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/${BOARD_RC_S_BASENAME}.stamp)

    # Make sure this happens after ROMFS is set up
    if(TARGET romfs_gen_files_target)
        add_dependencies(board_rcS romfs_gen_files_target)
    endif()

    message(STATUS "ROMFS: Will stage board ${BOARD_RC_S_BASENAME} into ${BINARY_ETC_INITD_DIR}/${BOARD_RC_S_BASENAME}")
endif()# Stage sbgECom settings JSON according to official documentation:
# Place file in board extras directory and install to /etc/extras/sbg_settings.json
# set(BOARD_SBG_SETTINGS_JSON "${CMAKE_SOURCE_DIR}/boards/skana/jetson/extras/sbg_settings.json")
# if (EXISTS ${BOARD_SBG_SETTINGS_JSON})
#     set(BINARY_ETC_EXTRAS_DIR "${CMAKE_BINARY_DIR}/etc/extras")
#     file(MAKE_DIRECTORY ${BINARY_ETC_EXTRAS_DIR})
#     file(COPY ${BOARD_SBG_SETTINGS_JSON} DESTINATION ${BINARY_ETC_EXTRAS_DIR})
#     message(STATUS "Staged sbg settings JSON into ${BINARY_ETC_EXTRAS_DIR}/sbg_settings.json")
# endif()
