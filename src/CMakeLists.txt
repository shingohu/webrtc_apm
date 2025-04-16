cmake_minimum_required(VERSION 3.15)
project(webrtc_apm LANGUAGES C CXX)

add_subdirectory(webrtc_apm)

add_library(webrtc_apm SHARED
        "webrtc_apm.cc"
        "webrtc_apm.h"
)


if (CMAKE_SYSTEM_NAME MATCHES "(Darwin)|(iOS)")
    if (CMAKE_SYSTEM_NAME MATCHES "(iOS)")
        set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED "NO")
    endif ()
    set_target_properties(webrtc_apm PROPERTIES
            FRAMEWORK TRUE
            MACOSX_FRAMEWORK_IDENTIFIER com.shingo.webrtc_apm
            MACOSX_FRAMEWORK_SHORT_VERSION_STRING "1.0.0"
            MACOSX_FRAMEWORK_BUNDLE_VERSION "1.0.0"
            XCODE_ATTRIBUTE_INSTALL_PATH "@rpath"
            PUBLIC_HEADER webrtc_apm.h
            OUTPUT_NAME webrtc_apm
    )
    target_link_libraries(${PROJECT_NAME} PRIVATE webrtc_apm_wrapper)
elseif ()
    set_target_properties(webrtc_apm PROPERTIES
            PUBLIC_HEADER webrtc_apm.h
            OUTPUT_NAME webrtc_apm
    )
endif ()

target_compile_definitions(webrtc_apm PUBLIC DART_SHARED_LIB)


if (ANDROID)
    # 使用 --whole-archive 和 --no-whole-archive 链接静态库
    if (CMAKE_VERSION VERSION_GREATER_EQUAL 3.13)
        target_link_libraries(${PROJECT_NAME} PRIVATE -Wl,--whole-archive webrtc_apm_wrapper log -Wl,--no-whole-archive)
    else ()
        set_property(TARGET ${PROJECT_NAME} APPEND_STRING PROPERTY LINK_FLAGS " -Wl,--whole-archive")
        target_link_libraries(${PROJECT_NAME} PRIVATE webrtc_apm_wrapper log)
        set_property(TARGET ${PROJECT_NAME} APPEND_STRING PROPERTY LINK_FLAGS " -Wl,--no-whole-archive")
    endif ()
endif ()

if (ANDROID)
    # Support Android 15 16k page size
    target_link_options(webrtc_apm PRIVATE "-Wl,-z,max-page-size=16384")
endif ()