import 'dart:async';

import 'package:pcm/pcm.dart';
import 'package:webrtc_apm/webrtc_apm.dart';

class Talk {
  //20ms数据
  int frameSize = 160;

  Timer? _playTimer;

  ///mic录制的数据
  List<Uint8List> inputList = [];
  List<Uint8List> outputList = [];

  ///模拟接收到的数据
  List<Uint8List> receiveList = [];

  PCMPlayer _pcmPlayer = PCMPlayer();

  Talk() {}

  void start() async {
    apm = WebRTCAPM();
    apm.enableNs(true);
    apm.enableAec3(true);
    inoutFrmPocs();
    await startRecord();
    startPlay();
  }

  void stop() {
    stopPlay();
    stopRecord();
    apm.destroy();
    inputList.clear();
    outputList.clear();
    receiveList.clear();
  }

  ///开始录音
  Future<bool> startRecord() async {
    return PCMRecorder.start(
        preFrameSize: frameSize * 2,
        onData: (data) {
          if (data != null) {
            inputList.add(data);
            if (isHandle == false) {
              inoutFrmPocs();
            }
          }
        });
  }

  ///开始播放
  void startPlay() async {
    await _pcmPlayer.play();
    while (_pcmPlayer.isPlayingNow) {
      int remainFrames = await _pcmPlayer.remainingFrames();
      if (remainFrames > 160) {
        await Future.delayed(Duration(milliseconds: 20));
      } else {
        Uint8List playingData = Uint8List(frameSize * 2);
        if (receiveList.isNotEmpty) {
          ///如果接收的列表里面有数据,就从里面取数据
          playingData = receiveList.removeAt(0);
        }
        _pcmPlayer.feed(playingData);
        outputList.add(playingData);
      }
    }

    ///启动播放线程
    // if (_playTimer == null) {
    //   _playTimer = Timer.periodic(Duration(milliseconds: 5), (timer) async {
    //     Uint8List playingData = Uint8List(frameSize * 2);
    //     if (receiveList.isNotEmpty) {
    //       ///如果接收的列表里面有数据,就从里面取数据
    //       playingData = receiveList.removeAt(0);
    //     }
    //     _pcmPlayer.feed(playingData);
    //     outputList.add(playingData);
    //   });
    // }
  }

  bool get useAEC => true;
  WebRTCAPM apm = WebRTCAPM();

  bool isHandle = false;

  ///输入输出处理
  void inoutFrmPocs() async {
    int inputSize = inputList.length;
    int outputSize = outputList.length;
    if (inputSize > 0 && outputSize > 0) {
      print("outputSize:$outputSize,inputSize:$inputSize");
      isHandle = true;
      Uint8List inputData = inputList.removeAt(0);
      Uint8List outputData = outputList.removeAt(0);
      if (useAEC) {
        apm.processFarEndStream(outputData);
        Uint8List result = apm.processNearEndStream(inputData);
        receiveList.add(result);
      } else {
        receiveList.add(inputData);
      }
    }
    if (inputList.isNotEmpty && outputList.isNotEmpty) {
      inoutFrmPocs();
    } else {
      isHandle = false;
    }
  }

  void stopPlay() {
    _playTimer?.cancel();
    _playTimer = null;
    _pcmPlayer.stop();
  }

  void stopRecord() {
    PCMRecorder.stop();
  }
}
