set(SENTRY_CLI_VERSION "2.51.0" CACHE STRING "sentry-cli version to download")
set(FILES "" CACHE STRING "Semicolon-separated list of debug-info files to upload")
set(SENTRY_URL "" CACHE STRING "Sentry server base URL")
set(SENTRY_AUTH_TOKEN "" CACHE STRING "Sentry auth token")
set(SENTRY_ORG "" CACHE STRING "Sentry organization slug")
set(SENTRY_PROJECT "" CACHE STRING "Sentry project slug")
set(STAGE "" CACHE STRING "Build stage (e.g. stable, testing, nightly, devel)")

if(NOT FILES)
    message(FATAL_ERROR "FILES not set (pass -DFILES=path1;path2;...)")
endif()
if(NOT SENTRY_URL)
    message(FATAL_ERROR "SENTRY_URL not set")
endif()
if(NOT SENTRY_AUTH_TOKEN)
    message(FATAL_ERROR "SENTRY_AUTH_TOKEN not set")
endif()
if(NOT SENTRY_ORG)
    message(FATAL_ERROR "SENTRY_ORG not set")
endif()
if(NOT SENTRY_PROJECT)
    message(FATAL_ERROR "SENTRY_PROJECT not set")
endif()

foreach(F IN LISTS FILES)
    if(NOT EXISTS "${F}")
        message(FATAL_ERROR "Debug-info file does not exist: ${F}")
    endif()
endforeach()

message(STATUS "FILES:          ${FILES}")
message(STATUS "SENTRY_URL:     ${SENTRY_URL}")
message(STATUS "SENTRY_ORG:     ${SENTRY_ORG}")
message(STATUS "SENTRY_PROJECT: ${SENTRY_PROJECT}")
message(STATUS "STAGE:          ${STAGE}")
message(STATUS "sentry-cli:     ${SENTRY_CLI_VERSION}")

set(SENTRY_DOWNLOAD_BASE "https://downloads.sentry-cdn.com/sentry-cli/${SENTRY_CLI_VERSION}")
if(WIN32)
    set(SENTRY_CLI "${CMAKE_CURRENT_BINARY_DIR}/sentry-cli.exe")
    set(DOWNLOAD_URL "${SENTRY_DOWNLOAD_BASE}/sentry-cli-Windows-x86_64.exe")
elseif(APPLE)
    set(SENTRY_CLI "${CMAKE_CURRENT_BINARY_DIR}/sentry-cli")
    set(DOWNLOAD_URL "${SENTRY_DOWNLOAD_BASE}/sentry-cli-Darwin-universal")
elseif(UNIX)
    set(SENTRY_CLI "${CMAKE_CURRENT_BINARY_DIR}/sentry-cli")
    if(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "aarch64|arm64")
        set(DOWNLOAD_URL "${SENTRY_DOWNLOAD_BASE}/sentry-cli-Linux-aarch64")
    elseif(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "armv7|armhf")
        set(DOWNLOAD_URL "${SENTRY_DOWNLOAD_BASE}/sentry-cli-Linux-armv7")
    else()
        set(DOWNLOAD_URL "${SENTRY_DOWNLOAD_BASE}/sentry-cli-Linux-x86_64")
    endif()
else()
    message(FATAL_ERROR "Unsupported platform for sentry-cli")
endif()

if(NOT EXISTS "${SENTRY_CLI}")
    message(STATUS "Downloading sentry-cli from ${DOWNLOAD_URL}")
    file(DOWNLOAD "${DOWNLOAD_URL}" "${SENTRY_CLI}" STATUS dl_status)
    list(GET dl_status 0 dl_code)
    if(NOT dl_code EQUAL 0)
        message(FATAL_ERROR "Failed to download sentry-cli: ${dl_status}")
    endif()
    if(NOT WIN32)
        execute_process(COMMAND chmod +x "${SENTRY_CLI}")
    endif()
endif()

set(ENV{SENTRY_URL} "${SENTRY_URL}")
set(ENV{SENTRY_AUTH_TOKEN} "${SENTRY_AUTH_TOKEN}")

execute_process(
    COMMAND "${SENTRY_CLI}" debug-files upload
        --org "${SENTRY_ORG}"
        --project "${SENTRY_PROJECT}"
        ${FILES}
    RESULT_VARIABLE result
    OUTPUT_VARIABLE output
    ERROR_VARIABLE output
    ECHO_OUTPUT_VARIABLE
    ECHO_ERROR_VARIABLE
)

if(NOT result EQUAL 0)
    message(FATAL_ERROR "sentry-cli debug-files upload failed (exit ${result})")
endif()

if(STAGE STREQUAL "stable" AND output MATCHES "Found 0 debug information files")
    message(FATAL_ERROR "No debug information files found in: ${FILES}")
endif()

message(STATUS "Success: debug symbols uploaded")
