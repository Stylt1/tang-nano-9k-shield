cmake_minimum_required(VERSION 3.13)

set(PICO_BOARD pico)
include($ENV{PICO_SDK_PATH}/external/pico_sdk_import.cmake)

project(vga_dip C CXX ASM)
pico_sdk_init()

add_executable(vga_dip main.c)
target_link_libraries(vga_dip pico_stdlib hardware_spi)
target_compile_definitions(vga_dip PRIVATE PICO_XOSC_STARTUP_DELAY_MULTIPLIER=64)
pico_enable_stdio_uart(vga_dip 0)
pico_enable_stdio_usb(vga_dip 1)
pico_add_extra_outputs(vga_dip)
