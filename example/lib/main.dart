import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pcm/pcm.dart';
import 'package:webrtc_apm/webrtc_apm.dart';

import 'aec_demo.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AecDemo _aec = AecDemo(systemDelayMs: 100);
  String _aecStatus = '';

  @override
  void initState() {
    PCMRecorder.requestRecordPermission();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('WebRTC APM Demo'),
        ),
        body: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                _buildSection('Noise Suppression'),
                TextButton(
                    onPressed: () async {
                      final apm = WebRTCAPM(sampleRate: 16000);
                      apm.enableNs(true, level: NSLevel.VeryHigh);
                      final bytes = await _loadTestAudio();
                      final result = apm.processNearEndStream(bytes);
                      await _saveResult('ns', result);
                      apm.destroy();
                    },
                    child: const Text('Run NS')),
                _buildSection('Auto Gain Control'),
                TextButton(
                    onPressed: () async {
                      final apm = WebRTCAPM(sampleRate: 16000);
                      apm.enableAgc(true);
                      final bytes = await _loadTestAudio();
                      final result = apm.processNearEndStream(bytes);
                      await _saveResult('agc', result);
                      apm.destroy();
                    },
                    child: const Text('Run AGC')),
                TextButton(
                    onPressed: () async {
                      final apm = WebRTCAPM(sampleRate: 16000);
                      apm.enableAgc2(true);
                      final bytes = await _loadTestAudio();
                      final result = apm.processNearEndStream(bytes);
                      await _saveResult('agc2', result);
                      apm.destroy();
                    },
                    child: const Text('Run AGC2')),
                _buildSection('Echo Cancellation'),
                Text(
                  '1. Place test.pcm in assets\n'
                  '2. Tap Start, hold device near speaker\n'
                  '3. Tap Stop to process\n'
                  '4. Compare raw_mic.pcm vs aec_output.pcm in Audacity\n'
                  '   Format: 16kHz, 16-bit, mono PCM',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _aec.isRunning
                          ? null
                          : () async {
                              setState(() => _aecStatus = 'recording...');
                              await _aec.start();
                              setState(() => _aecStatus = 'recording');
                            },
                      child: const Text('Start'),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: _aec.isRunning
                          ? () async {
                              setState(() => _aecStatus = 'processing...');
                              await _aec.stop();
                              setState(() => _aecStatus = 'done');
                            }
                          : null,
                      child: const Text('Stop'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(_aecStatus),
                if (_aec.aecOutputPath != null) ...[
                  const SizedBox(height: 8),
                  Text('raw: ${_aec.rawMicPath}',
                      style: const TextStyle(fontSize: 11)),
                  Text('aec: ${_aec.aecOutputPath}',
                      style: const TextStyle(fontSize: 11)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }

  Future<Uint8List> _loadTestAudio() async {
    final byteData = await rootBundle.load('assets/test.pcm');
    return byteData.buffer.asUint8List();
  }

  Future<void> _saveResult(String prefix, Uint8List data) async {
    final dir = (await getApplicationDocumentsDirectory()).path;
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = '$dir/${prefix}_$ts.pcm';
    await File(path).writeAsBytes(data);
    print('saved: $path');
  }
}
