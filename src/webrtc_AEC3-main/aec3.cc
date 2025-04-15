#include "api/echo_canceller3_config.h"
#include "aec3.h"
#include <android/log.h>
#define TAG "APM"
#define LOGV(...) __android_log_print(ANDROID_LOG_VERBOSE, TAG, __VA_ARGS__)
using namespace webrtc;
extern "C" {
    __attribute__((visibility("default"))) __attribute__((used))
    void create_aec3(){
        EchoCanceller3Config aec_config;
    }
}

