# If this component depends on other components - be it ESP-IDF or project-specific ones - enumerate those in the double-quotes below, separated by spaces
# Note that pthread should always be there, or else STD will not work
#
# HACK - FOR NOW: All drivers, esp_adc and sdmmc are included as a workaround for the fact that `esp-idf-hal` still lacks per-driver component cfgs
#
#set(RUST_DEPS "pthread" "driver" "esp_adc" "sdmmc" "esp_driver_cam" "esp_driver_dac" "esp_driver_gpio" "esp_driver_gptimer" "esp_driver_i2c" "esp_driver_i2s" "esp_driver_ledc" "esp_driver_mcpwm" "esp_driver_parlio" "esp_driver_pcnt" "esp_driver_ppa" "esp_driver_rmt" "esp_driver_sdio" "esp_driver_sdm" "esp_driver_sdmmc" "esp_driver_sdspi" "esp_driver_spi" "esp_driver_touch_sens" "esp_driver_tsens" "esp_driver_twai" "esp_driver_uart" "esp_driver_usb_serial_jtag")

# Here's a non-minimal, reasonable set of ESP-IDF components that one might want enabled for Rust
# (`lwip` is there because the HTTP and MQTT clients of `esp-idf-svc` need it):
set(RUST_DEPS "pthread" "driver" "vfs" "console" "fatfs" "spiffs" "lwip" "esp_http_client" "esp_http_server" "espcoredump" "nvs_flash" "spi_flash" "esp_adc" "sdmmc" "esp_driver_cam" "esp_driver_dac" "esp_driver_gpio" "esp_driver_gptimer" "esp_driver_i2c" "esp_driver_i2s" "esp_driver_ledc" "esp_driver_mcpwm" "esp_driver_parlio" "esp_driver_pcnt" "esp_driver_ppa" "esp_driver_rmt" "esp_driver_sdio" "esp_driver_sdm" "esp_driver_sdmmc" "esp_driver_sdspi" "esp_driver_spi" "esp_driver_touch_sens" "esp_driver_tsens" "esp_driver_twai" "esp_driver_uart" "esp_driver_usb_serial_jtag")

# ESP-IDF 6 moved `mqtt` out of the tree and into the component registry. To keep using it there,
# add `espressif/mqtt` to an `idf_component.yml` next to this file and "espressif__mqtt" to RUST_DEPS
if(IDF_VERSION_MAJOR LESS 6)
    list(APPEND RUST_DEPS "mqtt")
endif()

idf_component_register(
    SRCS "placeholder.c"
    INCLUDE_DIRS ""
    PRIV_REQUIRES "${RUST_DEPS}"
)

if(CONFIG_IDF_TARGET_ARCH_RISCV)
    if (CONFIG_IDF_TARGET_ESP32C2 OR CONFIG_IDF_TARGET_ESP32C3)
        set(RUST_TARGET "riscv32imc-esp-espidf")
    elseif (CONFIG_IDF_TARGET_ESP32P4 OR CONFIG_IDF_TARGET_ESP32S31)
        set(RUST_TARGET "riscv32imafc-esp-espidf")
    else()
        set(RUST_TARGET "riscv32imac-esp-espidf")
    endif()
elseif(CONFIG_IDF_TARGET_ESP32)
    set(RUST_TARGET "xtensa-esp32-espidf")
elseif(CONFIG_IDF_TARGET_ESP32S2)
    set(RUST_TARGET "xtensa-esp32s2-espidf")
elseif(CONFIG_IDF_TARGET_ESP32S3)
    set(RUST_TARGET "xtensa-esp32s3-espidf")
else()
    message(FATAL_ERROR "Unsupported target ${CONFIG_IDF_TARGET}")
endif()

if(CMAKE_BUILD_TYPE STREQUAL "Debug")
    set(CARGO_BUILD_TYPE "debug")
    set(CARGO_BUILD_ARG "")
else()
    set(CARGO_BUILD_TYPE "release")
    set(CARGO_BUILD_ARG "--release")
endif()

set(CARGO_BUILD_STD_ARG -Zbuild-std=std,panic_abort)

if(IDF_VERSION_MAJOR GREATER "4")
set(ESP_RUSTFLAGS "--cfg espidf_time64")
endif()

# The `libc` crate has to know whether ESP-IDF uses picolibc (the default since ESP-IDF v6.0)
if(CONFIG_LIBC_PICOLIBC)
string(APPEND ESP_RUSTFLAGS " --cfg espidf_picolibc")
endif()

set(CARGO_PROJECT_DIR "${CMAKE_CURRENT_LIST_DIR}")
set(CARGO_BUILD_DIR "${CMAKE_CURRENT_BINARY_DIR}")
set(CARGO_TARGET_DIR "${CARGO_BUILD_DIR}/target")

set(RUST_INCLUDE_DIR "${CARGO_TARGET_DIR}")
set(RUST_STATIC_LIBRARY "${CARGO_TARGET_DIR}/${RUST_TARGET}/${CARGO_BUILD_TYPE}/librust_{{crate_name}}.a")

# if this component uses CBindGen to generate a C header, uncomment the lines below and adjust the header name accordingly
#set(RUST_INCLUDE_HEADER "${RUST_INCLUDE_DIR}/RustApi.h")
#set_source_files_properties("${RUST_INCLUDE_HEADER}" PROPERTIES GENERATED true)

idf_build_get_property(sdkconfig SDKCONFIG)
idf_build_get_property(idf_path IDF_PATH)

ExternalProject_Add(
    project_rust_{{crate_name}}
    PREFIX "${CARGO_PROJECT_DIR}"
    DOWNLOAD_COMMAND ""
    CONFIGURE_COMMAND ${CMAKE_COMMAND} -E env
        cargo clean --target ${RUST_TARGET} --target-dir ${CARGO_TARGET_DIR}
    USES_TERMINAL_BUILD true
    BUILD_COMMAND ${CMAKE_COMMAND} -E env
        CARGO_CMAKE_BUILD_INCLUDES=$<TARGET_PROPERTY:${COMPONENT_LIB},INCLUDE_DIRECTORIES>
        CARGO_CMAKE_BUILD_LINK_LIBRARIES=$<TARGET_PROPERTY:${COMPONENT_LIB},LINK_LIBRARIES>
        CARGO_CMAKE_BUILD_SDKCONFIG=${sdkconfig}
        CARGO_CMAKE_BUILD_ESP_IDF=${idf_path}
        CARGO_CMAKE_BUILD_COMPILER=${CMAKE_C_COMPILER}
        RUSTFLAGS=${ESP_RUSTFLAGS}
        MCU=${CONFIG_IDF_TARGET}
        cargo build --target ${RUST_TARGET} --target-dir ${CARGO_TARGET_DIR} ${CARGO_BUILD_ARG} ${CARGO_BUILD_STD_ARG}
    INSTALL_COMMAND ""
    BUILD_ALWAYS TRUE
    TMP_DIR "${CARGO_BUILD_DIR}/tmp"
    STAMP_DIR "${CARGO_BUILD_DIR}/stamp"
    DOWNLOAD_DIR "${CARGO_BUILD_DIR}"
    SOURCE_DIR "${CARGO_PROJECT_DIR}"
    BINARY_DIR "${CARGO_PROJECT_DIR}"
    INSTALL_DIR "${CARGO_BUILD_DIR}"
    BUILD_BYPRODUCTS
        "${RUST_INCLUDE_HEADER}"
        "${RUST_STATIC_LIBRARY}"
)

add_prebuilt_library(library_rust_{{crate_name}} "${RUST_STATIC_LIBRARY}" PRIV_REQUIRES "${RUST_DEPS}")
add_dependencies(library_rust_{{crate_name}} project_rust_{{crate_name}})

target_include_directories(${COMPONENT_LIB} PUBLIC "${RUST_INCLUDE_DIR}")
target_link_libraries(${COMPONENT_LIB} PRIVATE library_rust_{{crate_name}})
