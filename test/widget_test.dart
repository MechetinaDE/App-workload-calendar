import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:app_workload_calendar/main.dart';

void main() {
  testWidgets('shows the workload calendar', (tester) async {
    await tester.pumpWidget(const WorkloadCalendarApp());
    await tester.pumpAndSettle();

    expect(find.text('Календарь'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Статистика'), findsOneWidget);
  });
}
