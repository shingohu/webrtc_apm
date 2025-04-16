#!/bin/bash

ARCHS_DEVICES_IPHONE="arm64;arm64e"
IOS_SDK_PATH=$(xcrun --sdk iphoneos --show-sdk-path)

BUILD_IOS="ON"

#模拟器是两种不同的架构,需要分开编译,然后合并
ARCHS_SIMULATOR_IPHONE=("x86_64" "arm64")
SIMULATOR_SDK_PATH=$(xcrun --sdk iphonesimulator --show-sdk-path)

BUILD_IOS_SIMULATOR="ON"


BUILD_IOS_XFRAMEWORK="ON"


ARCHS_DEVICES_MACOS=("x86_64" "arm64")
BUILD_MACOS="ON"




rm -rf apple-framework
mkdir -p apple-framework
cd apple-framework


if [ "$BUILD_IOS" = "ON" ]; then
  mkdir -p ios
  cd ios

  cmake -G "Xcode" \
            -DCMAKE_OSX_SYSROOT=$IOS_SDK_PATH \
            -DCMAKE_SYSTEM_NAME=iOS \
            -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 \
            -DCMAKE_OSX_ARCHITECTURES=$ARCHS_DEVICES_IPHONE \
            ../..

  cmake --build . --config Release
  cd ..

fi


if [ "$BUILD_IOS_SIMULATOR" = "ON" ]; then

  mkdir -p ios-simulator
  cd ios-simulator

  for arch in "${ARCHS_SIMULATOR_IPHONE[@]}"; do
    mkdir -p $arch
    cd $arch
    cmake -G "Xcode" \
                -DCMAKE_OSX_SYSROOT=$SIMULATOR_SDK_PATH \
                -DCMAKE_SYSTEM_NAME=iOS \
                -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 \
                -DCMAKE_OSX_ARCHITECTURES=$arch \
                ../../..
    cmake --build . --config Release
    cd ..
   done


  lipo -create arm64/Release-iphonesimulator/webrtc_apm.framework/webrtc_apm \
  x86_64/Release-iphonesimulator/webrtc_apm.framework/webrtc_apm \
  -output webrtc_apm
  cp -f webrtc_apm  arm64/Release-iphonesimulator/webrtc_apm.framework
  mkdir -p Release-iphonesimulator
  cp -r arm64/Release-iphonesimulator/webrtc_apm.framework Release-iphonesimulator

  cd ..
fi


if [ "$BUILD_IOS_XFRAMEWORK" = "ON" ]; then
  FRAMEWORK_DEVICE="ios/Release-iphoneos/webrtc_apm.framework"
  FRAMEWORK_SIMULATOR="ios-simulator/Release-iphonesimulator/webrtc_apm.framework"

  xcodebuild -create-xcframework \
  -framework "$FRAMEWORK_DEVICE" \
  -framework "$FRAMEWORK_SIMULATOR" \
  -output webrtc_apm.xcframework

  rm -rf ios ios-simulator
fi






if [ "$BUILD_MACOS" = "ON" ]; then
  mkdir -p macos
  cd macos

  for arch in "${ARCHS_DEVICES_MACOS[@]}"; do
    mkdir -p $arch
    cd $arch
    cmake -G "Xcode" \
                -DCMAKE_BUILD_TYPE=Release \
                -DCMAKE_SYSTEM_NAME=Darwin \
                -DCMAKE_OSX_DEPLOYMENT_TARGET=10.15 \
                -DCMAKE_OSX_ARCHITECTURES=$arch \
                ../../..
    cmake --build . --config Release
    cd ..
   done

  lipo -create arm64/Release/webrtc_apm.framework/webrtc_apm \
  x86_64/Release/webrtc_apm.framework/webrtc_apm \
  -output webrtc_apm
  cp -f webrtc_apm  arm64/Release/webrtc_apm.framework
  cp -f webrtc_apm  arm64/Release/webrtc_apm.framework/Versions/A/webrtc_apm
  cp -f webrtc_apm  arm64/Release/webrtc_apm.framework/Versions/Current/webrtc_apm
  mkdir -p Release
  cp -r arm64/Release/webrtc_apm.framework Release

  cd ..


fi

