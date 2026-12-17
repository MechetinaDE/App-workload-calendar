class LocalStore {
  Future<String?> read() async => null;
  Future<void> write(String value) async {}
  Future<bool> requestNotificationsPermission() async => false;
  Future<bool> canScheduleExactAlarms() async => true;
  Future<void> requestExactAlarmPermission() async {}
  Future<void> schedule(int id, DateTime at, String title, String body) async {}
  Future<void> cancel(int id) async {}
}
