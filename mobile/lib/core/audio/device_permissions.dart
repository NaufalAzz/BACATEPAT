import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class DevicePermissions {
  static const _channel = MethodChannel('bacatepat/device_permissions');

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<String> microphoneStatus() async {
    if (!isAndroid) return 'unsupported';
    try {
      return await _channel.invokeMethod<String>('microphoneStatus') ??
          'unsupported';
    } on PlatformException {
      return 'unsupported';
    } on MissingPluginException {
      return 'unsupported';
    }
  }

  static Future<void> markMicrophoneRequested() async {
    if (isAndroid) await _channel.invokeMethod<void>('markMicrophoneRequested');
  }

  static Future<void> openSettings() async {
    if (isAndroid) await _channel.invokeMethod<void>('openAppSettings');
  }
}
