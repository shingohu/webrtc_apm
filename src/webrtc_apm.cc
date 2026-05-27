#include "webrtc_apm.h"
#include "webrtc_apm/webrtc/wrapper/webrtc_apm_wrapper.h"

extern "C" {
__attribute__((visibility("default"))) __attribute__((used))

void *create_apm() {
    return webrtc_apm_create();
}

void *create_apm_tuned(int aec3_tuning_level) {
    return webrtc_apm_create_tuned(aec3_tuning_level);
}

void destroy_apm(void *apm) {
    webrtc_apm_destroy(apm);
}

void ns_config(void *apm, bool enable, int level) {
    webrtc_apm_ns_config(apm, enable, level);
}

void
agc_config(void *apm, bool enable, int mode, int analog_level_minimum, int analog_level_maximum,
           int target_level_dbfs, int compression_gain_db) {
    webrtc_apm_agc_config(apm, enable, mode, analog_level_minimum, analog_level_maximum,
                          target_level_dbfs, compression_gain_db);
}

void agc2_config(void *apm, bool enable, float fixed_digital_gain_db) {
    webrtc_apm_agc2_config(apm, enable, fixed_digital_gain_db);
}

void vad_config(void *apm, bool enable) {
    webrtc_apm_vad_config(apm, enable);
}

int is_voice_detected(void *apm) {
    return webrtc_apm_voice_detected(apm);
}


void aec3_config(void *apm, bool enable, int delay_ms) {
    webrtc_apm_aec3_config(apm, enable, delay_ms);
}

void aecm_config(void *apm, bool enable, int delay_ms) {
    webrtc_apm_aecm_config(apm, enable, delay_ms);
}

void set_stream_delay(void *apm, int delay_ms) {
    webrtc_apm_set_stream_delay(apm, delay_ms);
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

