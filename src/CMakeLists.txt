cmake_minimum_required(VERSION 3.15)
project(webrtc_apm LANGUAGES C CXX)
set(CMAKE_SYSTEM_NAME Android)


add_subdirectory(webrtc_apm)

add_library(webrtc_apm SHARED
        "webrtc_apm.cc"
)

set_target_properties(webrtc_apm PROPERTIES
        PUBLIC_HEADER webrtc_apm.h
        OUTPUT_NAME "webrtc_apm"
)

target_compile_definitions(webrtc_apm PUBLIC DART_SHARED_LIB)


# 使用 --whole-archive 和 --no-whole-archive 链接静态库
if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.13)
  target_link_libraries(${PROJECT_NAME} PRIVATE -Wl,--whole-archive webrtc_apm_wrapper log -Wl,--no-whole-archive)
else()
  set_property(TARGET ${PROJECT_NAME} APPEND_STRING PROPERTY LINK_FLAGS " -Wl,--whole-archive")
  target_link_libraries(${PROJECT_NAME} PRIVATE webrtc_apm_wrapper log)
  set_property(TARGET ${PROJECT_NAME} APPEND_STRING PROPERTY LINK_FLAGS " -Wl,--no-whole-archive")
endif()



if (ANDROID)
  # Support Android 15 16k page size
  target_link_options(webrtc_apm PRIVATE "-Wl,-z,max-page-size=16384")
endif()