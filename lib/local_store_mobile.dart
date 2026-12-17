import 'package:flutter/services.dart';

class LocalStore {
  static const _channel = MethodChannel('ru.ritm.calendar/local');

  Future<String?> read() => _channel.invokeMethod<String>('read');
  Future<void> write(String value) =>
      _channel.invokeMethod<void>('write', {'value': value});
  Future<bool> requestNotificationsPermission() async =>
      await _channel.invokeMethod<bool>('requestNotifications') ?? false;
  Future<bool> canScheduleExactAlarms() async =>
      await _channel.invokeMethod<bool>('canScheduleExactAlarms') ?? false;
  Future<void> requestExactAlarmPermission() =>
      _channel.invokeMethod<void>('requestExactAlarmPermission');
  Future<void> schedule(int id, DateTime at, String title, String body) =>
      _channel.invokeMethod<void>('schedule', {
        'id': id,
        'at': at.millisecondsSinceEpoch,
        'title': title,
        'body': body,
      });
  Future<void> cancel(int id) =>
      _channel.invokeMethod<void>('cancel', {'id': id});
}
