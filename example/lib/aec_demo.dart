import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pcm/pcm.dart';
import 'package:webrtc_apm/webrtc_apm.dart';

/// Echo cancellation demo.
///
/// Two-phase approach:
///   1. Record: play test audio through speaker, record mic.
///   2. Process: run recorded audio through AEC offline,
///      save both raw and AEC-processed PCM files for comparison.
///
/// To verify AEC works: compare raw_mic.pcm vs aec_output.pcm in Audacity
/// (16kHz, 16-bit, mono PCM). The test audio played through the speaker
/// should be reduced/removed in the AEC output.
class AecDemo {
  static const int sampleRate = 16000;
  static const int channels = 1;
  static const int frameMs = 10;

  /// Speaker-to-mic latency in milliseconds. Tune this for your device.
  /// Typical values: 50-200ms. If AEC isn't working, try different values.
  int systemDelayMs;

  final PCMPlayer _player = PCMPlayer(sampleRateInHz: 16000);
  final List<Uint8List> _farEndFrames = [];
  final List<Uint8List> _nearEndFrames = [];

  bool _isRunning = false;
  Timer? _playTimer;

  String? _rawMicPath;
  String? _aecOutputPath;

  AecDemo({this.systemDelayMs = 100});

  int get _frameSamples => sampleRate * channels * frameMs ~/ 1000;
  int get _frameBytes => _frameSamples * 2; // 16-bit PCM

  bool get isRunning => _isRunning;
  String? get rawMicPath => _rawMicPath;
  String? get aecOutputPath => _aecOutputPath;

  Future<void> start() async {
    _isRunning = true;
    _rawMicPath = null;
    _aecOutputPath = null;

    // Load test audio and split into 10ms frames
    _farEndFrames.clear();
    final ByteData byteData = await rootBundle.load('assets/test.pcm');
    final Uint8List bytes = byteData.buffer.asUint8List();
    for (int i = 0; i + _frameBytes <= bytes.length; i += _frameBytes) {
      _farEndFrames.add(bytes.sublist(i, i + _frameBytes));
    }

    if (_farEndFrames.isEmpty) {
      _isRunning = false;
      return;
    }

    _nearEndFrames.clear();

    // Start recording mic
    await PCMRecorder.start(
        sampleRateInHz: sampleRate,
        preFrameSize: _frameBytes,
        onData: (data) {
          if (data != null && _isRunning) {
            _nearEndFrames.add(data);
          }
        });

    // Start playing test audio in a loop
    await _player.play();
    int idx = 0;
    _playTimer = Timer.periodic(Duration(milliseconds: frameMs), (timer) {
      if (!_isRunning) {
        timer.cancel();
        return;
      }
      _player.feed(_farEndFrames[idx % _farEndFrames.length]);
      idx++;
    });
  }

  Future<void> stop() async {
    _isRunning = false;
    _playTimer?.cancel();
    _playTimer = null;
    _player.stop();
    PCMRecorder.stop();

    // Wait for final audio frames to settle
    await Future<void>.delayed(const Duration(milliseconds: 300));

    if (_nearEndFrames.isEmpty) return;

    // --- Offline AEC processing ---
    // Feed far-end and near-end frames in interleaved chronological order.
    // The APM uses systemDelayMs to look back in its internal far-end buffer
    // and find the echo reference for each near-end frame.

    // aec3TuningLevel 2 = very conservative:
    //   - sensitive near-end detection (won't mistake speech for echo)
    //   - minimal post-filter suppression during double-talk
    //   - reduced echo path strength estimation
    final apm = WebRTCAPM(sampleRate: sampleRate, channels: channels, aec3TuningLevel: 1);
    systemDelayMs - 0;
    apm.enableAec3(true, delayMs: systemDelayMs);

    final List<int> aecOutput = [];

    for (int i = 0; i < _nearEndFrames.length; i++) {
      final int farIdx = i % _farEndFrames.length;
      apm.processFarEndStream(_farEndFrames[farIdx]);

      apm.setStreamDelay(systemDelayMs);
      final Uint8List result = apm.processNearEndStream(_nearEndFrames[i]);
      aecOutput.addAll(result);
    }

    apm.destroy();

    // Save raw mic (concatenate all near-end frames)
    final List<int> rawMic = [];
    for (final frame in _nearEndFrames) {
      rawMic.addAll(frame);
    }

    _rawMicPath = await _savePcm('raw_mic.pcm', Uint8List.fromList(rawMic));
    _aecOutputPath = await _savePcm('aec_output.pcm', Uint8List.fromList(aecOutput));
  }

  Future<String?> _savePcm(String fileName, Uint8List data) async {
    try {
      final String? dir = (await getApplicationDocumentsDirectory()).path;
      final String path = '$dir/$fileName';
      await File(path).writeAsBytes(data);
      return path;
    } catch (_) {
      return null;
    }
  }
}
