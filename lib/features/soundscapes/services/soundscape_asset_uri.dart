import 'package:flutter/foundation.dart';

Uri soundscapeAssetUri(String path) {
  if (defaultTargetPlatform == TargetPlatform.android) {
    // Media3 can open APK assets directly through Android's AssetManager.
    return Uri(scheme: 'file', path: '/android_asset/flutter_assets/$path');
  }
  return Uri(scheme: 'asset', path: '/$path');
}
