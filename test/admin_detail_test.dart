import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:medication/main.dart';
import 'package:medication/admin_screen.dart';

void main() {
  testWidgets('Test HomeScreen buttons and Admin individual medication menu', (WidgetTester tester) async {
    await initializeDateFormatting('ja_JP', null);
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 1. Test HomeScreen buttons (薬を追加, グラフ)
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (context) => AppState(),
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('薬を追加'), findsOneWidget);
    expect(find.text('グラフ'), findsOneWidget);

    // 2. Test AdminHomeScreen individual user detail mode
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (context) => AppState(),
        child: const MaterialApp(
          home: AdminHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify user list contains 田中 太郎
    final tanakaFinder = find.text('田中 太郎');
    expect(tanakaFinder, findsOneWidget);

    // Tap on 田中 太郎 to open individual medication menu
    await tester.tap(tanakaFinder);
    await tester.pumpAndSettle();

    // Verify individual menu components and times
    expect(find.text('田中 太郎 - 服薬個別メニュー (閲覧/編集)'), findsOneWidget);
    expect(find.text('■ 本日の服薬時刻 & スケジュール'), findsOneWidget);
    expect(find.text('08:30'), findsWidgets);
    expect(find.text('実績服薬時刻: 08:25'), findsOneWidget);
    expect(find.text('服用推移グラフを表示'), findsOneWidget);

    // Test back button in individual menu
    final backBtn = find.byIcon(Icons.arrow_back);
    expect(backBtn, findsWidgets);
    await tester.tap(backBtn.first);
    await tester.pumpAndSettle();

    // Verify returned to user list
    expect(find.text('登録利用者一覧 (選択して服薬時刻・進捗を詳細確認)'), findsOneWidget);
  });
}
