#include "webrtc_apm.h"
#include "webrtc_apm/webrtc/wrapper/webrtc_apm_wrapper.h"

extern "C" {
__attribute__((visibility("default"))) __attribute__((used))

void *create_apm() {
    return webrtc_apm_create();
}

void destroy_apm(void *apm) {
    webrtc_apm_destroy(apm);
}

void enable_ns(void *apm, bool enable) {
    webrtc_apm_enable_ns(apm, enable);
}

void ns_level(void *apm, int level) {
    webrtc_apm_ns_level(apm, level);
}

void set_stream_format(void *apm, int sample_rate, int channels) {
    webrtc_apm_prepare(apm, sample_rate, channels);
}
void process_near_end_stream(void *apm, const int16_t *const src,
                             int16_t *const dest) {
    webrtc_apm_process_stream(apm, src, dest);
}

void process_far_end_stream(void *apm, const int16_t *const src,
                            int16_t *const dest) {
    webrtc_apm_process_reverse_stream(apm, src, dest);
}

}

