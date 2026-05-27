//
// Created by user on 3/14/25.
//
#include "webrtc_apm_wrapper.h"

#include <modules/audio_processing/include/audio_processing.h>
#include <api/audio/echo_canceller3_config.h>
#include <api/audio/echo_control.h>
#include <modules/audio_processing/aec3/echo_canceller3.h>

using namespace webrtc;

#if defined(WEBRTC_ANDROID)
#include <android/log.h>
#define TAG "APM"
#define LOGV(...) __android_log_print(ANDROID_LOG_VERBOSE, TAG, __VA_ARGS__)
#else
#define LOGV(...) printf(__VA_ARGS__)
#endif


class WebRTCAPM {
public:
    ~WebRTCAPM() {
        delete apm;
    }

    AudioProcessing::Config config;
    AudioProcessing *apm{nullptr};
    StreamConfig input_stream_config;
    StreamConfig output_stream_config;

};

namespace {

EchoCanceller3Config BuildTunedAec3Config(int level) {
    EchoCanceller3Config c;
    if (level <= 0) return c;

    if (level >= 1) {
        // Conservative: easier near-end detection, less suppression
        c.suppressor.dominant_nearend_detection.enr_threshold = 0.1f;
        c.suppressor.dominant_nearend_detection.hold_duration = 60;
        c.suppressor.dominant_nearend_detection.trigger_threshold = 9;
        c.suppressor.nearend_tuning.mask_lf.enr_transparent = 0.5f;
        c.suppressor.nearend_tuning.mask_hf.enr_transparent = 0.05f;
        c.suppressor.nearend_tuning.mask_hf.enr_suppress = 0.1f;
        c.ep_strength.default_gain = 0.8f;
        c.ep_strength.default_len = 0.7f;
    }
    if (level >= 2) {
        // Very conservative: minimal suppression, mostly linear AEC
        c.suppressor.dominant_nearend_detection.enr_threshold = 0.05f;
        c.suppressor.dominant_nearend_detection.hold_duration = 80;
        c.suppressor.dominant_nearend_detection.trigger_threshold = 6;
        c.suppressor.nearend_tuning.mask_lf.enr_transparent = 0.3f;
        c.suppressor.nearend_tuning.mask_hf.enr_transparent = 0.03f;
        c.suppressor.nearend_tuning.mask_hf.enr_suppress = 0.05f;
        c.ep_strength.default_gain = 0.5f;
        c.ep_strength.default_len = 0.5f;
        c.echo_audibility.low_render_limit = 4 * 128.f;
        c.echo_audibility.normal_render_limit = 128.f;
        c.echo_audibility.floor_power = 2 * 128.f;
    }
    return c;
}

class TunedAec3Factory : public EchoControlFactory {
public:
    explicit TunedAec3Factory(EchoCanceller3Config config)
        : config_(std::move(config)) {}

    std::unique_ptr<EchoControl> Create(int sample_rate_hz,
                                        int num_render_channels,
                                        int num_capture_channels) override {
        return std::make_unique<EchoCanceller3>(
            config_, sample_rate_hz,
            static_cast<size_t>(num_render_channels),
            static_cast<size_t>(num_capture_channels));
    }

private:
    EchoCanceller3Config config_;
};

}  // namespace

void *webrtc_apm_create() {
    auto *handle = new WebRTCAPM();
    handle->apm = AudioProcessingBuilder().Create();
    handle->config = AudioProcessing::Config();
    LOGV("webrtc_apm_create");
    return handle;
}

void *webrtc_apm_create_tuned(int aec3_tuning_level) {
    auto *handle = new WebRTCAPM();

    EchoCanceller3Config aec3_config = BuildTunedAec3Config(aec3_tuning_level);
    auto factory = std::make_unique<TunedAec3Factory>(std::move(aec3_config));

    handle->apm = AudioProcessingBuilder()
        .SetEchoControlFactory(std::move(factory))
        .Create();
    handle->config = AudioProcessing::Config();
    // AEC3 is active by default when factory is set; caller disables via config if needed
    LOGV("webrtc_apm_create_tuned level:%d", aec3_tuning_level);
    return handle;
}

void webrtc_apm_destroy(void *apm) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        LOGV("webrtc_apm_destroy");
        delete handle;
    }
}


void webrtc_apm_prepare(void *apm, int sample_rate, int channels) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        LOGV("webrtc_apm_prepare sample_rate:%d channels:%d", sample_rate, channels);
        handle->input_stream_config = StreamConfig(sample_rate, channels);
        handle->output_stream_config = StreamConfig(sample_rate, channels);
    }
}

void webrtc_apm_process_reverse_stream(void *apm, const int16_t *const src,
                                       int16_t *const dest) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        handle->apm->ProcessReverseStream(src, handle->input_stream_config,
                                          handle->output_stream_config, dest);
    }
}

void webrtc_apm_process_stream(void *apm, const int16_t *const src,
                               int16_t *const dest) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        handle->apm->ProcessStream(src, handle->input_stream_config, handle->output_stream_config,
                                   dest);
    }
}

void webrtc_apm_ns_config(void *apm, bool enable, int level) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        LOGV("webrtc_apm_ns_config enable:%d level:%d", enable, level);
        handle->config.noise_suppression.enabled = enable;
        handle->config.noise_suppression.level = AudioProcessing::Config::NoiseSuppression::Level(
                level);
        handle->apm->ApplyConfig(handle->config);
    }
}


void
webrtc_apm_agc_config(void *apm, bool enable, int mode, int analog_level_minimum,
                      int analog_level_maximum,
                      int target_level_dbfs, int compression_gain_db) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {

        //[0,65535]
        if (analog_level_minimum < 0) {
            analog_level_minimum = 0;
        } else if (analog_level_minimum > 65535) {
            analog_level_minimum = 65535;
        }

        if (analog_level_maximum < 0) {
            analog_level_maximum = 0;
        } else if (analog_level_maximum > 65535) {
            analog_level_maximum = 65535;
        }
        if (analog_level_minimum > analog_level_maximum) {
            int temp = analog_level_minimum;
            analog_level_minimum = analog_level_maximum;
            analog_level_maximum = temp;
        }

        //[0,31]
        if (target_level_dbfs < 0) {
            target_level_dbfs = 0;
        } else if (target_level_dbfs > 31) {
            target_level_dbfs = 31;
        }

        //[0,90]
        if (compression_gain_db < 0) {
            compression_gain_db = 0;
        } else if (compression_gain_db > 90) {
            compression_gain_db = 90;
        }

        LOGV("webrtc_apm_agc_config enable:%d mode:%d analog_level_minimum:%d analog_level_maximum:%d target_level_dbfs:%d compression_gain_db:%d",
             enable, mode, analog_level_minimum, analog_level_maximum, target_level_dbfs,
             compression_gain_db);
        handle->config.gain_controller1.enabled = enable;
        handle->config.gain_controller1.analog_level_minimum = analog_level_minimum;
        handle->config.gain_controller1.analog_level_maximum = analog_level_maximum;
        handle->config.gain_controller1.target_level_dbfs = target_level_dbfs;
        handle->config.gain_controller1.compression_gain_db = compression_gain_db;
        handle->config.gain_controller1.mode = AudioProcessing::Config::GainController1::Mode(
                mode);
        handle->apm->ApplyConfig(handle->config);
    }
}

void webrtc_apm_agc2_config(void *apm, bool enable, float fixed_digital_gain_db) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        LOGV("webrtc_apm_agc2_config enable:%d fixed_digital_gain_db:%f", enable,
             fixed_digital_gain_db);
        handle->config.gain_controller2.enabled = enable;
        handle->config.gain_controller2.adaptive_digital.enabled = enable;
        handle->config.gain_controller2.fixed_digital.gain_db = fixed_digital_gain_db;
        handle->apm->ApplyConfig(handle->config);
    }
}


void webrtc_apm_vad_config(void *apm, bool enable) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        LOGV("webrtc_apm_vad_config enable:%d", enable);
        handle->config.voice_detection.enabled = enable;
        handle->apm->ApplyConfig(handle->config);
    }
}

int webrtc_apm_voice_detected(void *apm) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        absl::optional<bool> result = handle->apm->GetStatistics().voice_detected;
        if (result.has_value()) {
            if (result.value()) {
                return 1;
            }
            return 0;
        }
    }
    return -1;
}

void webrtc_apm_aec3_config(void *apm, bool enable, int delay_ms) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        handle->config.echo_canceller.enabled = enable;
        handle->config.echo_canceller.mobile_mode = false;
        handle->apm->ApplyConfig(handle->config);
        if (delay_ms > 0) {
            LOGV("webrtc_apm_aec3_config enable:%d delay:%d", enable, delay_ms);
            handle->apm->set_stream_delay_ms(delay_ms);
        } else {
            LOGV("webrtc_apm_aec3_config enable:%d", enable);
        }
    }
}

void webrtc_apm_set_stream_delay(void *apm, int delay_ms) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        LOGV("webrtc_apm_set_stream_delay delay_ms:%d", delay_ms);
        handle->apm->set_stream_delay_ms(delay_ms);
    }
}

void webrtc_apm_aecm_config(void *apm, bool enable, int delay_ms) {
    auto *handle = static_cast<WebRTCAPM *>(apm);
    if (handle) {
        LOGV("webrtc_apm_aecm_config enable:%d delay:%d", enable, delay_ms);
        handle->config.echo_canceller.enabled = enable;
        handle->config.echo_canceller.mobile_mode = enable;
        handle->apm->ApplyConfig(handle->config);
        handle->apm->set_stream_delay_ms(delay_ms);
    }
}



