#!/bin/bash

ARCHS_DEVICES_IPHONE="arm64;arm64e"
IOS_SDK_PATH=$(xcrun --sdk iphoneos --show-sdk-path)

BUILD_IOS="ON"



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


