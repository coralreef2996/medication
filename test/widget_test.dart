// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:medication/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class MockFlutterLocalNotificationsPlatform extends FlutterLocalNotificationsPlatform {
  @override
  Future<void> cancelAll() async {}
}

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // 日本語ロケールの初期化
    await initializeDateFormatting('ja_JP', null);
    
    // タイムゾーンの初期化
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));
    
    // SharedPreferencesのモック初期化
    SharedPreferences.setMockInitialValues({});

    // 通知プラグインのモック初期化
    FlutterLocalNotificationsPlatform.instance = MockFlutterLocalNotificationsPlatform();
    
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (context) => AppState()..initialize(),
        child: const MyApp(),
      ),
    );

    // Verify that the app loads correctly.
    expect(find.text('服薬管理'), findsOneWidget);
  });
}
