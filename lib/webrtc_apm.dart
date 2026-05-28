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

/// Releases native APM resources when the Dart object is garbage collected.
final _apmFinalizer = NativeFinalizer(
  _dylib.lookup<NativeFunction<Void Function(Pointer<Void>)>>('destroy_apm'),
);

enum NSLevel { Low, Moderate, High, VeryHigh }

enum AGCMode {
  AdaptiveAnalog,
  AdaptiveDigital,
  FixedDigital,
}

///webrtc audio processing module
class WebRTCAPM implements Finalizable {
  final Pointer<Void> _nullptr = Pointer.fromAddress(0);
  final int sampleRate;
  final int channels;
  Pointer<Void>? _handle;

  /// Pre-allocated native buffers sized to one 10ms frame. Allocated once
  /// and reused on every process call to avoid per-frame native allocation.
  Pointer<Int16>? _nativeInBuf;
  Pointer<Int16>? _nativeOutBuf;

  /// Reusable Dart buffer for byte-to-short conversion.
  Int16List? _shortsBuf;

  /// Reusable byte buffer for short-to-byte conversion.
  ByteData? _bytesBuf;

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
    _apmFinalizer.attach(this, _handle!, detach: this);
  }

  void _ensureNativeBuffers() {
    if (_nativeInBuf != null) return;
    final frameSize = _frame_size_10ms;
    _nativeInBuf = ffi.malloc.allocate<Int16>(frameSize * sizeOf<Int16>());
    _nativeOutBuf = ffi.malloc.allocate<Int16>(frameSize * sizeOf<Int16>());
  }

  ///释放内存
  void freeBuffer() {
    if (_nativeInBuf != null) {
      ffi.malloc.free(_nativeInBuf!);
      ffi.malloc.free(_nativeOutBuf!);
      _nativeInBuf = null;
      _nativeOutBuf = null;
    }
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
      _bindings.agc_config(
          _handle!, enable, mode.index, analogLevelMinimum, analogLevelMaximum, targetLevelDbfs, compressionGaindB);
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
    if (!_hasInit) return src;
    _ensureNativeBuffers();
    final processFrameSize = _frame_size_10ms;
    final nativeIn = _nativeInBuf!.asTypedList(processFrameSize);
    final nativeOut = _nativeOutBuf!.asTypedList(processFrameSize);

    final List<int> processList = [];
    int processedLength = 0;
    final Int16List shorts = _bytesToShort(src);

    for (int i = 0; i < shorts.length; i += processFrameSize) {
      if (i + processFrameSize <= shorts.length) {
        processedLength += processFrameSize;
        final Int16List input = shorts.sublist(i, i + processFrameSize);
        nativeIn.setAll(0, input);
        nativeOut.setAll(0, input);
        _bindings.process_near_end_stream(_handle!, _nativeInBuf!, _nativeOutBuf!);
        processList.addAll(_shortToBytes(nativeOut));
      }
    }
    processList.addAll(_shortToBytes(shorts.sublist(processedLength)));
    return Uint8List.fromList(processList);
  }

  ///process far end stream
  Uint8List processFarEndStream(Uint8List src) {
    if (!_hasInit) return src;
    _ensureNativeBuffers();
    final processFrameSize = _frame_size_10ms;
    final nativeIn = _nativeInBuf!.asTypedList(processFrameSize);
    final nativeOut = _nativeOutBuf!.asTypedList(processFrameSize);

    final List<int> processList = [];
    int processedLength = 0;
    final Int16List shorts = _bytesToShort(src);

    for (int i = 0; i < shorts.length; i += processFrameSize) {
      if (i + processFrameSize <= shorts.length) {
        processedLength += processFrameSize;
        final Int16List input = shorts.sublist(i, i + processFrameSize);
        nativeIn.setAll(0, input);
        nativeOut.setAll(0, input);
        _bindings.process_far_end_stream(_handle!, _nativeInBuf!, _nativeOutBuf!);
        processList.addAll(_shortToBytes(nativeOut));
      }
    }
    processList.addAll(_shortToBytes(shorts.sublist(processedLength)));
    return Uint8List.fromList(processList);
  }

  ///release apm
  void release() {
    if (_hasInit) {
      _apmFinalizer.detach(this);
      _bindings.destroy_apm(_handle!);
      _handle = null;
    }
    freeBuffer();
  }

  Int16List _bytesToShort(Uint8List bytes) {
    final count = bytes.length ~/ 2;
    if (_shortsBuf == null || _shortsBuf!.length != count) {
      _shortsBuf = Int16List(count);
    }
    final s = _shortsBuf!;
    final bd = ByteData.sublistView(bytes);
    for (int i = 0; i < count; i++) {
      s[i] = bd.getInt16(i * 2, Endian.little);
    }
    return s;
  }

  Uint8List _shortToBytes(Int16List shorts) {
    final byteCount = shorts.length * 2;
    if (_bytesBuf == null || _bytesBuf!.lengthInBytes != byteCount) {
      _bytesBuf = ByteData(byteCount);
    }
    final bd = _bytesBuf!;
    for (int i = 0; i < shorts.length; i++) {
      bd.setInt16(i * 2, shorts[i], Endian.little);
    }
    return Uint8List.view(bd.buffer, 0, byteCount);
  }
}
