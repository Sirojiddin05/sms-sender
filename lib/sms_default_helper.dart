import 'package:flutter/services.dart';

class SmsDefaultHelper {
  static const _channel = MethodChannel('com.example.sms/sender');

  static Future<void> requestDefaultSmsApp() async {
    try {
      final result = await _channel.invokeMethod('requestDefaultSmsApp');
      print('Default SMS prompt result: $result');
    } on PlatformException catch (e) {
      print('Error requesting SMS default: ${e.message}');
    }
  }

  static Future<bool> isDefaultSmsApp() async {
    try {
      final result = await _channel.invokeMethod<bool>('isDefaultSmsApp');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}