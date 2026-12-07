import 'dart:ui_web' as ui_web;

Uri soundscapeAssetUri(String path) =>
    Uri.parse(ui_web.assetManager.getAssetUrl(path));
