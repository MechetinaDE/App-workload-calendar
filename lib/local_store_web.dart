// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

class LocalStore {
  static const _key = 'ritm.planner.state.v1';
  Future<String?> read() async => html.window.localStorage[_key];
  Future<void> write(String value) async {
    html.window.localStorage[_key] = value;
  }

  Future<bool> requestNotificationsPermission() async => false;
  Future<bool> canScheduleExactAlarms() async => true;
  Future<void> requestExactAlarmPermission() async {}
  Future<void> schedule(int id, DateTime at, String title, String body) async {}
  Future<void> cancel(int id) async {}
}
