// You have generated a new plugin project without specifying the `--platforms`
// flag. An FFI plugin project that supports no platforms is generated.
// To add platforms, run `flutter create -t plugin_ffi --platforms <platforms> .`
// in this directory. You can also find a detailed instruction on how to
// add platforms in the `pubspec.yaml` at
// https://flutter.dev/to/pubspec-plugin-platforms.
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart' as ffi;

import 'webrtc_apm_bindings_generated.dart';

const String _libName = 'webrtc_apm';

/// The dynamic library in which the symbols for [WebrtcApmBindings] can be found.
final DynamicLibrary _dylib = () {
  if (Platform.isMacOS || Platform.isIOS) {
    return DynamicLibrary.open('$_libName.framework/$_libName');
  }
  if (Platform.isAndroid || Platform.isLinux) {
    return DynamicLibrary.open('lib$_libName.so');
  }
  if (Platform.isWindows) {
    return DynamicLibrary.open('$_libName.dll');
  }
  throw UnsupportedError('Unknown platform: ${Platform.operatingSystem}');
}();

/// The bindings to the native functions in [_dylib].
final WebrtcApmBindings _bindings = WebrtcApmBindings(_dylib);

enum NSLevel { Low, Moderate, High, VeryHigh }

enum AGCMode {
  // Adaptive mode intended for use if an analog volume control is available
  // on the capture device. It will require the user to provide coupling
  // between the OS mixer controls and AGC through the |stream_analog_level()|
  // functions.
  //
  // It consists of an analog gain prescription for the audio device and a
  // digital compression stage.
  AdaptiveAnalog,

  // Adaptive mode intended for situations in which an analog volume control
  // is unavailable. It operates in a similar fashion to the adaptive analog
  // mode, but with scaling instead applied in the digital domain. As with
  // the analog mode, it additionally uses a digital compression stage.
  AdaptiveDigital,

  // Fixed mode which enables only the digital compression stage also used by
  // the two adaptive modes.
  //
  // It is distinguished from the adaptive modes by considering only a
  // short time-window of the input signal. It applies a fixed gain through
  // most of the input level range, and compresses (gradually reduces gain
  // with increasing level) the input signal at higher levels. This mode is
  // preferred on embedded devices where the capture signal level is
  // predictable, so that a known gain can be applied.
  FixedDigital,
}

///webrtc audio processing module
class WebRTCAPM {
  final Pointer<Void> _nullptr = Pointer.fromAddress(0);
  final int sampleRate;
  final int channels;
  Pointer<Void>? _handle;

  bool get _hasInit => _handle != null && _handle != _nullptr;

  ///every frame process samples only support 10ms(16bit pcm)
  ///8k 16bit pcm 10ms 160bytes
  int get _frame_size_10ms => sampleRate * channels ~/ 100;

  ///create apm.
  ///[aec3TuningLevel]: 0=default, 1=conservative suppression,
  ///2=very conservative (near-end speech maximally protected).
  WebRTCAPM({this.sampleRate = 8000, this.channels = 1, int aec3TuningLevel = 0}) {
    if (aec3TuningLevel > 0) {
      _handle = _bindings.create_apm_tuned(aec3TuningLevel);
    } else {
      _handle = _bindings.create_apm();
    }
    _bindings.set_stream_format(_handle!, sampleRate, channels);
  }

  ///enable or disable ns
  void enableNs(bool enable, {NSLevel level = NSLevel.VeryHigh}) {
    if (_hasInit) {
      _bindings.ns_config(_handle!, enable, level.index);
    }
  }

  ///enable or disable agc
  void enableAgc(
    bool enable, {
    AGCMode mode = AGCMode.AdaptiveAnalog,
    int targetLevelDbfs = 3,
    int compressionGaindB = 9,
    int analogLevelMinimum = 0,
    int analogLevelMaximum = 255,
  }) {
    if (_hasInit) {
      _bindings.agc_config(_handle!, enable, mode.index, analogLevelMinimum,
          analogLevelMaximum, targetLevelDbfs, compressionGaindB);
    }
  }

  ///enable or disable agc2
  void enableAgc2(bool enable, {double fixedDigitalGainDB = 0}) {
    if (_hasInit) {
      _bindings.agc2_config(_handle!, enable, fixedDigitalGainDB);
    }
  }

  ///set stream delay between far-end and near-end in ms.
  ///should be called before processNearEndStream when delay changes.
  void setStreamDelay(int delayMs) {
    if (_hasInit) {
      _bindings.set_stream_delay(_handle!, delayMs);
    }
  }

  ///enable or disable aec3
  void enableAec3(bool enable, {int delayMs = 0}) {
    if (_hasInit) {
      _bindings.aec3_config(_handle!, enable, delayMs);
    }
  }

  ///enable or disable aecm
  void enableAecm(bool enable, {int delayMs = 0}) {
    if (_hasInit) {
      _bindings.aecm_config(_handle!, enable, delayMs);
    }
  }

  ///enable or disable vad detected
  void enableVad(bool enable) {
    if (_hasInit) {
      _bindings.vad_config(_handle!, enable);
    }
  }

  ///check is voice detected
  ///should enable vad
  ///if not enable vad return null
  bool? isVoiceDetected() {
    if (_hasInit) {
      int result = _bindings.is_voice_detected(_handle!);
      if (result == 1) {
        return true;
      }
      if (result == 0) {
        return false;
      }
    }
    return null;
  }

  ///process near end stream
  Uint8List processNearEndStream(Uint8List src) {
    if (_hasInit) {
      return ffi.using((arena) {
        List<int> processList = [];
        int processedLength = 0;
        Int16List shorts = _bytesToShort(src);
        int processFrameSize = _frame_size_10ms;

        for (int i = 0; i < shorts.length; i += processFrameSize) {
          if (i + processFrameSize <= shorts.length) {
            processedLength += processFrameSize;
            Int16List input = shorts.sublist(i, i + processFrameSize);
            final inputPtr = arena<Int16>(input.length);
            inputPtr.asTypedList(input.length).setAll(0, input);
            final outPtr = arena<Int16>(input.length);
            outPtr.asTypedList(input.length).setAll(0, input);
            _bindings.process_near_end_stream(_handle!, inputPtr, outPtr);
            processList.addAll(_shortToBytes(outPtr.asTypedList(input.length)));
          }
        }
        processList.addAll(_shortToBytes(shorts.sublist(processedLength)));
        return Uint8List.fromList(processList);
      });
    }
    return src;
  }

  ///process far end stream
  Uint8List processFarEndStream(Uint8List src) {
    if (_hasInit) {
      return ffi.using((arena) {
        List<int> processList = [];
        int processedLength = 0;
        Int16List shorts = _bytesToShort(src);
        int processFrameSize = _frame_size_10ms;
        for (int i = 0; i < shorts.length; i += processFrameSize) {
          if (i + processFrameSize <= shorts.length) {
            processedLength += processFrameSize;
            Int16List input = shorts.sublist(i, i + processFrameSize);
            final inputPtr = arena<Int16>(input.length);
            inputPtr.asTypedList(input.length).setAll(0, input);
            final outPtr = arena<Int16>(input.length);
            outPtr.asTypedList(input.length).setAll(0, input);
            _bindings.process_far_end_stream(_handle!, inputPtr, outPtr);
            processList.addAll(_shortToBytes(outPtr.asTypedList(input.length)));
          }
        }
        processList.addAll(_shortToBytes(shorts.sublist(processedLength)));
        return Uint8List.fromList(processList);
      });
    }
    return src;
  }

  ///destroy apm
  void destroy() {
    if (_hasInit) {
      _bindings.destroy_apm(_handle!);
      _handle = null;
    }
  }

  Int16List _bytesToShort(Uint8List bytes) {
    Int16List shorts = Int16List(bytes.length ~/ 2);
    for (int i = 0; i < shorts.length; i++) {
      shorts[i] = (bytes[i * 2] & 0xff | ((bytes[i * 2 + 1] & 0xff) << 8));
    }
    return shorts;
  }

  Uint8List _shortToBytes(Int16List shorts) {
    Uint8List bytes = Uint8List(shorts.length * 2);
    for (int i = 0; i < shorts.length; i++) {
      bytes[i * 2] = (shorts[i] & 0xff);
      bytes[i * 2 + 1] = (shorts[i] >> 8 & 0xff);
    }
    return bytes;
  }
}
