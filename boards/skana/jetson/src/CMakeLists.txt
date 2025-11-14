############################################################################
# Minimal Bullshark board sources (none required yet).
# Create an empty drivers_board library so CMake targets resolve uniformly.
############################################################################

add_library(drivers_board
    board_driver_stub.cpp
)

target_include_directories(drivers_board PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
)
