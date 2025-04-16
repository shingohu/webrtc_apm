#!/bin/bash



cd apple-framework
cd macos
  lipo -create arm64/Release/webrtc_apm.framework/webrtc_apm \
  x86_64/Release/webrtc_apm.framework/webrtc_apm \
  -output webrtc_apm
  cp -f webrtc_apm  arm64/Release/webrtc_apm.framework
  cp -f webrtc_apm  arm64/Release/webrtc_apm.framework/Versions/A/webrtc_apm
  cp -f webrtc_apm  arm64/Release/webrtc_apm.framework/Versions/Current/webrtc_apm
  mkdir -p Release
  cp -r arm64/Release/webrtc_apm.framework Release

  cd ..
