//
// Created by user on 3/14/25.
//

#ifndef WEBRTC_APM_WRAPPER_H
#define WEBRTC_APM_WRAPPER_H

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#if _WIN32
#include <windows.h>
#else

#include <pthread.h>
#include <unistd.h>

#endif

#ifdef __cplusplus
extern "C" {
#endif

///create the apm instance with default config
void *webrtc_apm_create();

///create the apm instance with tuned AEC3.
///aec3_tuning_level: 0=default, 1=conservative, 2=very conservative
void *webrtc_apm_create_tuned(int aec3_tuning_level);

///prepare the apm instance
void webrtc_apm_prepare(void *apm, int sample_rate, int channels);

///destroy the apm instance
void webrtc_apm_destroy(void *apm);

///process far-end audio stream
void webrtc_apm_process_reverse_stream(void *apm, const int16_t *const src,
                                       int16_t *const dest);

///process near-end audio stream
void webrtc_apm_process_stream(void *apm, const int16_t *const src,
                               int16_t *const dest);

///noise suppression config
void webrtc_apm_ns_config(void *apm, bool enable, int leve);


///agc config
void
webrtc_apm_agc_config(void *apm, bool enable, int mode, int analog_level_minimum,
                      int analog_level_maximum,
                      int target_level_dbfs, int compression_gain_db);

///agc2 config
void webrtc_apm_agc2_config(void *apm, bool enable, float fixed_digital_gain_db);

///vad config
void webrtc_apm_vad_config(void *apm, bool enable);

///check is voice detected
///@return 1 if voice detected
///@return 0 if no voice detected
///@return -1 if error or maybe not enable vad
int webrtc_apm_voice_detected(void *apm);

void webrtc_apm_aec3_config(void *apm, bool enable, int delay_ms);

void webrtc_apm_aecm_config(void *apm, bool enable, int delay_ms);

///set stream delay between ProcessReverseStream and ProcessStream
void webrtc_apm_set_stream_delay(void *apm, int delay_ms);

#ifdef __cplusplus
}
#endif

#endif // WEBRTC_APM_WRAPPER_H
