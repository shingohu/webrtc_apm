import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pcm/pcm.dart';
import 'package:webrtc_apm/webrtc_apm.dart';

import 'talk.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    PCMRecorder.requestRecordPermission();
    super.initState();
  }

  Talk talk = Talk();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Native Packages'),
        ),
        body: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                TextButton(
                    onPressed: () async {
                      Stopwatch stopwatch = Stopwatch();
                      stopwatch.start();
                      WebRTCAPM apm = WebRTCAPM(sampleRate: 16000);
                      apm.enableNs(true, level: NSLevel.VeryHigh);

                      ByteData byteData =
                          await rootBundle.load("assets/test.pcm");
                      Uint8List bytes = byteData.buffer.asUint8List();
                      bytes = apm.processNearEndStream(bytes);
                      File? file = await _createCacheAudioFile("ns");
                      if (file != null) {
                        file.writeAsBytes(bytes);
                        print(file.path);
                      }
                      apm.destroy();
                      stopwatch.stop();
                      print("耗时：${stopwatch.elapsedMilliseconds}ms");
                    },
                    child: Text("降噪处理")),
                TextButton(
                    onPressed: () async {
                      Stopwatch stopwatch = Stopwatch();
                      stopwatch.start();
                      WebRTCAPM apm = WebRTCAPM(sampleRate: 16000);
                      apm.enableAgc(true);

                      ByteData byteData =
                          await rootBundle.load("assets/test.pcm");
                      Uint8List bytes = byteData.buffer.asUint8List();
                      bytes = apm.processNearEndStream(bytes);
                      File? file = await _createCacheAudioFile("agc");
                      if (file != null) {
                        file.writeAsBytes(bytes);
                        print(file.path);
                      }
                      apm.destroy();
                      stopwatch.stop();
                      print("耗时：${stopwatch.elapsedMilliseconds}ms");
                    },
                    child: Text("自动增益")),
                TextButton(
                    onPressed: () async {
                      Stopwatch stopwatch = Stopwatch();
                      stopwatch.start();
                      WebRTCAPM apm = WebRTCAPM(sampleRate: 16000);
                      apm.enableAgc2(true);

                      ByteData byteData =
                          await rootBundle.load("assets/test.pcm");
                      Uint8List bytes = byteData.buffer.asUint8List();
                      bytes = apm.processNearEndStream(bytes);
                      File? file = await _createCacheAudioFile("agc2");
                      if (file != null) {
                        file.writeAsBytes(bytes);
                        print(file.path);
                      }
                      apm.destroy();
                      stopwatch.stop();
                      print("耗时：${stopwatch.elapsedMilliseconds}ms");
                    },
                    child: Text("自动增益2")),
                TextButton(
                    onPressed: () {
                      talk.start();
                    },
                    child: Text("开始回音消除测试")),
                TextButton(
                    onPressed: () {
                      talk.stop();
                    },
                    child: Text("结束回声消除测试")),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ///创建PCM缓存
  Future<File?> _createCacheAudioFile(String prefix) async {
    DateTime time = DateTime.now();
    String fileName =
        prefix + "_" + time.millisecondsSinceEpoch.toString() + ".pcm";
    String? path = (await getApplicationDocumentsDirectory()).path + '/audio';

    File file = File(path + "/" + fileName);
    if (!file.existsSync()) {
      file.createSync(recursive: true);
    }
    return file;
  }
}
