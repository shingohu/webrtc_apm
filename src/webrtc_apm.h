#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>

#if _WIN32
#include <windows.h>
#else

#include <pthread.h>
#include <unistd.h>

#endif

#if _WIN32
#define FFI_PLUGIN_EXPORT __declspec(dllexport)
#else
#define FFI_PLUGIN_EXPORT
#endif


#ifdef __cplusplus
extern "C" {
#endif
FFI_PLUGIN_EXPORT void *create_apm();

FFI_PLUGIN_EXPORT void *create_apm_tuned(int aec3_tuning_level);

FFI_PLUGIN_EXPORT void destroy_apm(void *apm);

FFI_PLUGIN_EXPORT void set_stream_format(void *apm, int sample_rate, int channels);

FFI_PLUGIN_EXPORT void process_near_end_stream(void *apm, const int16_t *const src,
                                               int16_t *const dest);

FFI_PLUGIN_EXPORT void process_far_end_stream(void *apm, const int16_t *const src,
                                              int16_t *const dest);

FFI_PLUGIN_EXPORT void ns_config(void *apm, bool enable, int level);

FFI_PLUGIN_EXPORT void agc_config(void *apm, bool enable, int mode, int analog_level_minimum, int analog_level_maximum,
           int target_level_dbfs, int compression_gain_db);

FFI_PLUGIN_EXPORT void agc2_config(void *apm, bool enable, float fixed_digital_gain_db);

FFI_PLUGIN_EXPORT void vad_config(void *apm, bool enable);

FFI_PLUGIN_EXPORT int is_voice_detected(void *apm);

FFI_PLUGIN_EXPORT void aec3_config(void *apm, bool enable, int delay_ms);

FFI_PLUGIN_EXPORT void aecm_config(void *apm, bool enable, int delay_ms);

FFI_PLUGIN_EXPORT void set_stream_delay(void *apm, int delay_ms);


#ifdef __cplusplus
}
#endif



