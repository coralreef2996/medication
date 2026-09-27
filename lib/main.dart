import 'dart:convert';
import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz; // タイムゾーンを扱うためのライブラリ

// ==========================================
// メイン処理の開始点 (エントリーポイント)
// Flutterアプリはこの main() 関数からスタートします。
// ==========================================
void main() async {
  // Flutterの初期設定が完了するまで待機します。
  WidgetsFlutterBinding.ensureInitialized();

  try {
    print("DEBUG_LOG: Starting initializeDateFormatting");
    // 日付や時刻を日本語形式（yyyy/MM/ddなど）で扱えるように初期化します。
    await initializeDateFormatting('ja_JP', null);
    print("DEBUG_LOG: Finished initializeDateFormatting");
  } catch (e, stack) {
    print("DEBUG_LOG: Error in initializeDateFormatting: $e\n$stack");
  }

  try {
    print("DEBUG_LOG: Starting NotificationService.initialize");
    // 通知機能（プッシュ通知）の初期設定を行います。
    await NotificationService.initialize();
    print("DEBUG_LOG: Finished NotificationService.initialize");
  } catch (e, stack) {
    print("DEBUG_LOG: Error in NotificationService.initialize: $e\n$stack");
  }

  try {
    print("DEBUG_LOG: Starting runApp");
    // アプリを画面に表示します。
    runApp(
      // AppState（アプリ全体のデータ管理）をアプリ内のどこからでも使えるようにします。
      ChangeNotifierProvider(
        create: (context) => AppState()..initialize(),
        child: const MyApp(),
      ),
    );
    print("DEBUG_LOG: Finished runApp");
  } catch (e, stack) {
    print("DEBUG_LOG: Error in runApp: $e\n$stack");
  }
}

// ==========================================
// アプリ全体のルート（基本設定）
// アプリの名前やテーマ（メインカラーなど）を決めます。
// ==========================================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '服薬管理', // アプリの名前
      debugShowCheckedModeBanner: false, // 画面右上の「DEBUG」ラベルを消します
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF003D29),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: Color(0xFF1A1A1A),
          elevation: 0,
          toolbarHeight: 56.0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            elevation: 2,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
          ),
        ),
      ),
      home: const LoginScreen(
        appName: '服薬管理',
        originalHome: HomeScreen(),
      ), // 最初に表示する画面（ホーム画面）
    );
  }
}

// ==========================================
// データモデル (データの定義)
// どのようなデータ（薬の名前、服薬した時間など）を扱うかを定義します。
// ==========================================

/// 薬の種類を区別するための「ラベル」
enum MedicineType {
  scheduled, // 決まった時間に飲む薬（定時薬）
  asNeeded, // 症状が出た時に飲む薬（頓服薬）
}

/// 薬をいつまで飲むかの「期間」を管理します（期間の延長にも対応するため）
class MedicationSegment {
  final DateTime startDate; // 服薬を開始した日
  final int days; // 何日間分（または何パック分）か

  MedicationSegment({required this.startDate, required this.days});

  // 保存したデータ（JSON形式）を読み込む時に使います
  factory MedicationSegment.fromJson(Map<String, dynamic> json) =>
      MedicationSegment(
        startDate: DateTime.parse(json['startDate']),
        days: json['days'],
      );

  // データを保存するために、JSON形式（辞書型）に変換します
  Map<String, dynamic> toJson() => {
    'startDate': startDate.toIso8601String(),
    'days': days,
  };
}

/// １つの「薬」そのものを表すクラス
class Medicine {
  final String id; // 薬を識別するための固有番号
  final String name; // 薬の名前
  final String dosage; // 用法・服用量（例：1回2錠）
  final MedicineType type; // 種類（定時薬か頓服薬か）
  final List<TimeOfDay> scheduledTimes; // 定時薬の場合、何時に飲むか（例：08:00, 20:00）
  final List<MedicationSegment> segments; // 服薬期間（いつから何日間か）
  final Color color; // グラフなどで表示する時のイメージカラー
  final String userName; // 誰の薬か

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.type,
    List<TimeOfDay>? scheduledTimes,
    required this.segments,
    required this.color,
    this.userName = 'ユーザー',
  }) : scheduledTimes = scheduledTimes ?? [];

  /// 服薬開始日（最初に登録した期間の開始日）
  DateTime get startDate => segments.first.startDate;

  /// 総日数または総個数（すべての期間を合計したもの）
  int get totalDays => segments.fold(0, (sum, s) => sum + s.days);

  /// 服薬終了日（最後の予定がある日。開始日 + 総日数 - 1日）
  DateTime get endDate => startDate.add(Duration(days: totalDays - 1));

  /// 最後に登録・延長された服薬期間
  MedicationSegment get latestSegment => segments.last;

  /// 入力された「用法（1回2錠など）」から、数字部分だけを抽出して計算しやすくします。
  /// 全角の数字が含まれていても半角に直して読み取ります。
  double get amountPerDose {
    String normalized = dosage
        .replaceAll('０', '0')
        .replaceAll('１', '1')
        .replaceAll('２', '2')
        .replaceAll('３', '3')
        .replaceAll('４', '4')
        .replaceAll('５', '5')
        .replaceAll('６', '6')
        .replaceAll('７', '7')
        .replaceAll('８', '8')
        .replaceAll('９', '9')
        .replaceAll('．', '.');

    final match = RegExp(r'([0-9]*\.[0-9]+|[0-9]+)').firstMatch(normalized);
    if (match != null) {
      return double.tryParse(match.group(0)!) ?? 1.0;
    }
    return 1.0;
  }

  // 保存されたデータから復元します
  factory Medicine.fromJson(Map<String, dynamic> json) {
    // 昔のデータ形式から新しい形式への変換処理が含まれています
    List<MedicationSegment> segmentsList;
    if (json.containsKey('totalDays')) {
      segmentsList = [
        MedicationSegment(
          startDate: DateTime.parse(
            json['startDate'] ?? DateTime.now().toIso8601String(),
          ),
          days: json['totalDays'],
        ),
      ];
    } else {
      segmentsList =
          (json['segments'] as List)
              .map((s) => MedicationSegment.fromJson(s))
              .toList();
    }

    return Medicine(
      id: json['id'],
      name: json['name'],
      dosage: json['dosage'],
      type: MedicineType.values.firstWhere((e) => e.toString() == json['type']),
      scheduledTimes:
          (json['scheduledTimes'] as List)
              .map((t) => TimeOfDay(hour: t['hour'], minute: t['minute']))
              .toList(),
      segments: segmentsList,
      color: Color(json['color']),
      userName: json['userName'] ?? 'ユーザー',
    );
  }

  // データを保存できる形式に変換します
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dosage': dosage,
    'type': type.toString(),
    'scheduledTimes':
        scheduledTimes
            .map((t) => {'hour': t.hour, 'minute': t.minute})
            .toList(),
    'segments': segments.map((s) => s.toJson()).toList(),
    'color': color.value,
    'userName': userName,
  };

  // 薬の情報の一部（名前や服用量など）だけを書き換えた新しい薬のデータを作ります
  Medicine copyWith({
    String? id,
    String? name,
    String? dosage,
    MedicineType? type,
    List<TimeOfDay>? scheduledTimes,
    List<MedicationSegment>? segments,
    Color? color,
    String? userName,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      type: type ?? this.type,
      scheduledTimes: scheduledTimes ?? this.scheduledTimes,
      segments: segments ?? this.segments,
      color: color ?? this.color,
      userName: userName ?? this.userName,
    );
  }
}

/// 実際に「薬をいつ飲んだか」という「服薬の記録」１回分を表すクラス
class MedicationRecord {
  final String id; // 記録の固有番号
  final String medicineId; // 飲んだ薬のID
  final DateTime date; // 予定されている日（または飲んだ日）
  final TimeOfDay? scheduledTime; // 予定されていた時間
  final bool isCompleted; // 服薬したかどうか（完了したか）
  final DateTime? actualTime; // 実際にチェックボタンを押した正確な時間
  final double quantity; // 実際に飲んだ量（例：2.0）

  MedicationRecord({
    required this.id,
    required this.medicineId,
    required this.date,
    this.scheduledTime,
    this.isCompleted = false,
    this.actualTime,
    required this.quantity,
  });

  // 保存データから記録を復元します
  factory MedicationRecord.fromJson(Map<String, dynamic> json) =>
      MedicationRecord(
        id: json['id'],
        medicineId: json['medicineId'],
        date: DateTime.parse(json['date']),
        scheduledTime:
            json['scheduledTime'] != null
                ? TimeOfDay(
                  hour: json['scheduledTime']['hour'],
                  minute: json['scheduledTime']['minute'],
                )
                : null,
        isCompleted: json['isCompleted'],
        actualTime:
            json['actualTime'] != null
                ? DateTime.parse(json['actualTime'])
                : null,
        quantity: (json['quantity'] ?? 1.0).toDouble(),
      );

  // 記録を保存できる形式に変換します
  Map<String, dynamic> toJson() => {
    'id': id,
    'medicineId': medicineId,
    'date': date.toIso8601String(),
    'scheduledTime':
        scheduledTime != null
            ? {'hour': scheduledTime!.hour, 'minute': scheduledTime!.minute}
            : null,
    'isCompleted': isCompleted,
    'actualTime': actualTime?.toIso8601String(),
    'quantity': quantity,
  };

  // 記録の一部を書き換えた新しい記録を作ります
  MedicationRecord copyWith({
    String? id,
    String? medicineId,
    DateTime? date,
    TimeOfDay? scheduledTime,
    bool? isCompleted,
    DateTime? actualTime,
    double? quantity,
  }) {
    return MedicationRecord(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      date: date ?? this.date,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      isCompleted: isCompleted ?? this.isCompleted,
      actualTime: actualTime ?? this.actualTime,
      quantity: quantity ?? this.quantity,
    );
  }

  /// 画面に表示するための時刻を決定します。
  /// 実際に飲んだ時間があればそれを、なければ予定時間を返します。
  String getDisplayTime() {
    if (actualTime != null) {
      return "${actualTime!.hour.toString().padLeft(2, '0')}:${actualTime!.minute.toString().padLeft(2, '0')}";
    } else if (scheduledTime != null) {
      return "${scheduledTime!.hour.toString().padLeft(2, '0')}:${scheduledTime!.minute.toString().padLeft(2, '0')}";
    }
    return "";
  }
}

/// 薬を飲んだ時の「体調や感想」を記録するメモ用のクラス
class MedicationMemo {
  final String id; // メモの固有番号
  final String medicineId; // メモを付けた薬のID
  final DateTime dateTime; // メモを書いた日時
  final bool wasEffective; // 効果があったかどうか（はい／いいえ）
  final String memo; // 自由なテキスト（「眠くなった」など）
  final String? sideEffect; // 服用後の副作用
  final String? efficacy; // 薬は効いたか
  final String? takingStatus; // 服用時の様子

  MedicationMemo({
    required this.id,
    required this.medicineId,
    required this.dateTime,
    required this.wasEffective,
    required this.memo,
    this.sideEffect,
    this.efficacy,
    this.takingStatus,
  });

  // 保存データからメモを復元します
  factory MedicationMemo.fromJson(Map<String, dynamic> json) => MedicationMemo(
    id: json['id'],
    medicineId: json['medicineId'],
    dateTime: DateTime.parse(json['dateTime']),
    wasEffective: json['wasEffective'] ?? true,
    memo: json['memo'] ?? '',
    sideEffect: json['sideEffect'],
    efficacy: json['efficacy'],
    takingStatus: json['takingStatus'],
  );

  // メモを保存できる形式に変換します
  Map<String, dynamic> toJson() => {
    'id': id,
    'medicineId': medicineId,
    'dateTime': dateTime.toIso8601String(),
    'wasEffective': wasEffective,
    'memo': memo,
    'sideEffect': sideEffect,
    'efficacy': efficacy,
    'takingStatus': takingStatus,
  };

  // メモの一部を変えた新しいメモを作ります
  MedicationMemo copyWith({
    String? id,
    String? medicineId,
    DateTime? dateTime,
    bool? wasEffective,
    String? memo,
    String? sideEffect,
    String? efficacy,
    String? takingStatus,
  }) {
    return MedicationMemo(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      dateTime: dateTime ?? this.dateTime,
      wasEffective: wasEffective ?? this.wasEffective,
      memo: memo ?? this.memo,
      sideEffect: sideEffect ?? this.sideEffect,
      efficacy: efficacy ?? this.efficacy,
      takingStatus: takingStatus ?? this.takingStatus,
    );
  }
}

// ==========================================
// 状態管理 (AppState)
// アプリ全体の「データ」と「動き」をコントロールします。
// データの変更があったら、画面（UI）に「新しくなったよ！」と伝えます (notifyListeners)。
// ==========================================
class AppState extends ChangeNotifier {
  List<Medicine> _medicines = []; // 登録されている薬のリスト
  List<MedicationRecord> _records = []; // 服薬した記録のリスト
  List<MedicationMemo> _memos = []; // 体調などのメモのリスト

  // 外部からデータを見られるようにするための窓口（ゲッター）
  List<Medicine> get medicines => _medicines;
  List<MedicationRecord> get records => _records;
  List<MedicationMemo> get memos => _memos;

  static const String _medicinesKey = 'medicines';
  static const String _recordsKey = 'medication_records';
  static const String _memosKey = 'medication_memos';

  /// アプリ起動時にデータを準備します。
  Future<void> initialize() async {
    try {
      print("DEBUG_LOG: AppState.initialize started");
      await _loadData(); // スマホに保存されているデータを読み込みます
      print("DEBUG_LOG: AppState._loadData finished");
      _generateScheduledRecords(); // 今日飲むべき薬の枠を新しく作ります
      print("DEBUG_LOG: AppState._generateScheduledRecords finished");
      await NotificationService.scheduleAllNotifications(this); // 通知をスケジュール
      print("DEBUG_LOG: AppState.scheduleAllNotifications finished");
    } catch (e, stack) {
      print("DEBUG_LOG: Error in AppState.initialize: $e\n$stack");
    }
  }

  /// 手動でデータを更新します。
  Future<void> refresh() async {
    await _loadData();
    _generateScheduledRecords();
    await NotificationService.scheduleAllNotifications(this); // 通知をスケジュール
    notifyListeners();
  }

  /// スマホの保存領域 (SharedPreferences) からデータを読み込みます。
  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();

    // 保存されている「薬リスト」を読み込んでクラスの形に戻します
    final medicinesJson = prefs.getString(_medicinesKey);
    if (medicinesJson != null) {
      final List<dynamic> decoded = jsonDecode(medicinesJson);
      _medicines = decoded.map((m) => Medicine.fromJson(m)).toList();
    }

    // 保存されている「服薬記録」を読み込みます
    final recordsJson = prefs.getString(_recordsKey);
    if (recordsJson != null) {
      final List<dynamic> decoded = jsonDecode(recordsJson);
      _records = decoded.map((r) => MedicationRecord.fromJson(r)).toList();
    }

    // 保存されている「メモ」を読み込みます
    final memosJson = prefs.getString(_memosKey);
    if (memosJson != null) {
      final List<dynamic> decoded = jsonDecode(memosJson);
      _memos = decoded.map((m) => MedicationMemo.fromJson(m)).toList();
    }

    notifyListeners(); // 画面を更新します
  }

  /// データをスマホに保存します。
  /// 変更のたびに呼び出し、通知（リマインダー）も最新の状態にセットし直します。
  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _medicinesKey,
      jsonEncode(_medicines.map((m) => m.toJson()).toList()),
    );
    await prefs.setString(
      _recordsKey,
      jsonEncode(_records.map((r) => r.toJson()).toList()),
    );
    await prefs.setString(
      _memosKey,
      jsonEncode(_memos.map((m) => m.toJson()).toList()),
    );

    // 定時薬を飲む時間になったら通知が届くように予約を更新します
    await NotificationService.scheduleAllNotifications(this);
  }

  /// 新しい薬を追加します。
  Future<void> addMedicine(Medicine medicine) async {
    _medicines.add(medicine);
    _generateScheduledRecords(); // 追加された薬の服用枠を作ります
    await _saveData();
    notifyListeners();
  }

  /// 薬の情報を更新します（名前、色、用法など）。
  Future<void> updateMedicine(Medicine medicine) async {
    final index = _medicines.indexWhere((m) => m.id == medicine.id);
    if (index != -1) {
      _medicines[index] = medicine;
      await _saveData();
      notifyListeners();
    }
  }

  /// 薬を削除します。
  Future<void> deleteMedicine(String medicineId) async {
    _medicines.removeWhere((m) => m.id == medicineId);
    // 紐付いている記録やメモも一緒に消します（お掃除）
    _records.removeWhere((r) => r.medicineId == medicineId);
    _memos.removeWhere((m) => m.medicineId == medicineId);
    await _saveData();
    notifyListeners();
  }

  /// IDから特定の薬１つを取得します。
  Medicine? getMedicineById(String medicineId) {
    try {
      return _medicines.firstWhere((m) => m.id == medicineId);
    } catch (_) {
      return null;
    }
  }

  /// 定時薬の「飲むべき予定（枠）」を自動生成します。
  /// 服薬期間内（例えば28日間など）の毎日分を作ります。
  void _generateScheduledRecords() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final medicine in _medicines) {
      if (medicine.type == MedicineType.scheduled) {
        // 全期間の各日付について調べます
        for (final segment in medicine.segments) {
          for (int i = 0; i < segment.days; i++) {
            final date = segment.startDate.add(Duration(days: i));
            final dateOnly = DateTime(date.year, date.month, date.day);

            // 各服用時刻ごとに記録を生成
            for (final time in medicine.scheduledTimes) {
              final recordId =
                  '${medicine.id}_${dateOnly.toIso8601String()}_${time.hour}${time.minute}';

              // まだ枠（記録）が作られていなければ新しく追加します
              if (!_records.any((r) => r.id == recordId)) {
                _records.add(
                  MedicationRecord(
                    id: recordId,
                    medicineId: medicine.id,
                    date: dateOnly,
                    scheduledTime: time,
                    quantity: medicine.amountPerDose, // 初期値は登録された用法に合わせます
                  ),
                );
              }
            }
          }
        }
      }
    }
  }

  /// 指定したIDの記録を「完了（服薬済み）」にします。
  Future<void> completeRecord(String recordId) async {
    final index = _records.indexWhere((r) => r.id == recordId);
    if (index != -1) {
      final medicine = getMedicineById(_records[index].medicineId);
      _records[index] = _records[index].copyWith(
        isCompleted: true,
        actualTime: DateTime.now(), // 今飲んだ時刻を記録
        // 最新の用法の数値に更新しておきます
        quantity: medicine?.amountPerDose ?? _records[index].quantity,
      );
      await _saveData();
      notifyListeners();
    }
  }

  /// 指定したIDの記録の「完了」を取り消します（間違えて押しちゃった時用）。
  Future<void> uncompleteRecord(String recordId) async {
    final index = _records.indexWhere((r) => r.id == recordId);
    if (index != -1) {
      final record = _records[index];
      final medicine = getMedicineById(record.medicineId);

      if (medicine == null) return;

      // 最初に登録した「飲むべき時間（予定）」にピッタリ合う記録かどうか判定します
      bool isNaturallyScheduled = false;
      if (medicine.type == MedicineType.scheduled) {
        for (final time in medicine.scheduledTimes) {
          if (record.scheduledTime?.hour == time.hour &&
              record.scheduledTime?.minute == time.minute) {
            isNaturallyScheduled = true;
            break;
          }
        }
      }

      // 定時薬で、もともと予定されていた枠なら「未完了」に戻すだけ
      // 頓服薬や、後から追加した予備の記録なら記録ごと消去します
      if (medicine.type == MedicineType.scheduled && isNaturallyScheduled) {
        _records[index] = record.copyWith(isCompleted: false, actualTime: null);
      } else {
        _records.removeAt(index);
      }
      await _saveData();
      notifyListeners();
    }
  }

  /// 服薬記録の完了状態を切り替える
  Future<void> toggleRecordStatus(
    String recordId,
    bool isCompleted,
    DateTime actualTime,
  ) async {
    if (isCompleted) {
      await completeRecord(recordId);
    } else {
      await uncompleteRecord(recordId);
    }
  }

  /// 頓服薬（症状が出た時用の薬）を今飲んだとして記録を追加します。
  Future<void> addAsNeededRecord(
    String medicineId,
    double quantity, {
    DateTime? date,
  }) async {
    final now = DateTime.now();
    final targetDate = date ?? now;
    // 頓服薬のIDはユニークにするため、medicineIdと現在時刻を組み合わせる
    final recordId =
        '${medicineId}_${targetDate.toIso8601String()}_${now.microsecondsSinceEpoch}';

    _records.add(
      MedicationRecord(
        id: recordId,
        medicineId: medicineId,
        date: targetDate,
        isCompleted: true,
        actualTime: targetDate, // 過去の場合、その日時を実際の服用時間とする
        quantity: quantity,
      ),
    );

    await _saveData();
    notifyListeners();
  }

  /// 指定した日付、指定した時間に服薬記録を「完了済み」として追加します。
  /// 過去の分を付け忘れた時などに使います。
  Future<void> addScheduledRecordWithTime(
    String medicineId,
    DateTime date,
    TimeOfDay scheduledTime, {
    double? quantity,
  }) async {
    // IDに時間を含めてユニークにする
    final recordId =
        '${medicineId}_${date.toIso8601String()}_${scheduledTime.hour}${scheduledTime.minute}';
    final medicine = getMedicineById(medicineId);
    if (medicine == null) return;

    final actualDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      scheduledTime.hour,
      scheduledTime.minute,
    );

    _records.add(
      MedicationRecord(
        id: recordId,
        medicineId: medicineId,
        date: actualDateTime,
        scheduledTime: scheduledTime,
        isCompleted: true,
        actualTime: actualDateTime,
        quantity: quantity ?? medicine.amountPerDose, // 指定がなければ用法に合わせる
      ),
    );

    await _saveData();
    notifyListeners();
  }

  /// 記録の内容（分量や時間など）を直接書き換えます。
  Future<void> updateRecord(MedicationRecord record) async {
    final index = _records.indexWhere((r) => r.id == record.id);
    if (index != -1) {
      _records[index] = record;
      await _saveData();
      notifyListeners();
    }
  }

  /// 指定した日の記録をすべて取得します。
  List<MedicationRecord> getRecordsForDate(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return _records.where((r) {
      final recordDate = DateTime(r.date.year, r.date.month, r.date.day);
      return recordDate == dateOnly;
    }).toList();
  }

  /// 今日の服薬記録を取得（時間順にソート）
  List<MedicationRecord> getTodayRecords() {
    final today = DateTime.now();
    final records = getRecordsForDate(today);

    // 時間順にソート
    records.sort((a, b) {
      final timeA = a.getDisplayTime();
      final timeB = b.getDisplayTime();
      return timeA.compareTo(timeB);
    });

    return records;
  }

  /// 頓服薬のリストを取得
  List<Medicine> getAsNeededMedicines() {
    return _medicines.where((m) => m.type == MedicineType.asNeeded).toList();
  }

  /// 指定期間の服薬記録を取得
  List<MedicationRecord> getRecordsInRange(DateTime start, DateTime end) {
    return _records.where((r) {
      final recordDate = DateTime(r.date.year, r.date.month, r.date.day);
      final startDate = DateTime(start.year, start.month, start.day);
      final endDate = DateTime(end.year, end.month, end.day);
      return recordDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
          recordDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();
  }

  /// 指定した日の「現在時刻以降」に予定されている未完了の薬があるか判定します。
  bool hasRemainingScheduledDoses(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);

    return _records.any((r) {
      // 削除された薬の記録は無視
      if (r.medicineId == 'deleted') return false;
      final med = getMedicineById(r.medicineId);
      // 薬が見つからないか、定時薬でなければ無視
      if (med == null || med.type != MedicineType.scheduled) return false;

      // 記録の日付が指定された日付と一致するか確認
      final recordDateOnly = DateTime(r.date.year, r.date.month, r.date.day);
      if (recordDateOnly != dateOnly) return false;

      if (dateOnly == today) {
        // 今日なら、今より後の時間のものをチェック
        if (r.scheduledTime == null) return false;
        final scheduledDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          r.scheduledTime!.hour,
          r.scheduledTime!.minute,
        );
        return !r.isCompleted && scheduledDateTime.isAfter(now);
      } else {
        // 今日以外なら、未完了が１つでもあればOK
        return !r.isCompleted;
      }
    });
  }

  /// 指定した薬の「現在の残り回数（回分）」を計算します。
  double getRemainingDoses(String medicineId) {
    final medicine = getMedicineById(medicineId);
    if (medicine == null) return 0;

    if (medicine.type == MedicineType.scheduled) {
      // 定時薬の場合：全予定数 - (これまでに飲んだ合計量 / 1回あたりの規定量)
      final totalDoses = medicine.totalDays * medicine.scheduledTimes.length;

      final usedQuantity = _records
          .where((r) => r.medicineId == medicineId && r.isCompleted)
          .fold(0.0, (sum, record) => sum + record.quantity);

      // 服用量を用法で割って「回分」を出す
      final usedDoses = usedQuantity / medicine.amountPerDose;
      return (totalDoses - usedDoses).toDouble();
    } else {
      // 頓服薬の場合：(総個数 - これまでに飲んだ合計量) / 1回あたりの規定量
      final usedQuantity = _records
          .where((r) => r.medicineId == medicineId && r.isCompleted)
          .fold(0.0, (sum, record) => sum + record.quantity);

      final totalUnits = medicine.totalDays; // 頓服薬の場合、ここが「総量」を表します
      return ((totalUnits - usedQuantity) / medicine.amountPerDose).toDouble();
    }
  }

  /// メモを追加します。
  Future<void> addMemo(MedicationMemo memo) async {
    _memos.add(memo);
    await _saveData();
    notifyListeners();
  }

  Future<void> deleteMemo(String id) async {
    _memos.removeWhere((m) => m.id == id);
    await _saveData();
    notifyListeners();
  }

  /// すべてのメモを日付の新しい順に取得します。
  List<MedicationMemo> getAllMemos() {
    final sortedMemos = List<MedicationMemo>.from(_memos);
    sortedMemos.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return sortedMemos;
  }

  /// 特定の薬についてのメモをすべて取得します。
  List<MedicationMemo> getMemosByMedicine(String medicineId) {
    return _memos.where((m) => m.medicineId == medicineId).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  /// 指定した日に書かれたメモを取得します。
  List<MedicationMemo> getMemosByDate(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return _memos.where((m) {
        final memoDate = DateTime(
          m.dateTime.year,
          m.dateTime.month,
          m.dateTime.day,
        );
        return memoDate == dateOnly;
      }).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }
}

// ==========================================
// ウィジェット (Widgets)
// アプリ内で何度も使い回す「部品」たちです。
// ==========================================

/// 薬１つ分をアプリのリストに表示するための「カード」です。
/// ホーム画面や履歴画面で使われます。
class MedicationTile extends StatelessWidget {
  final String medicineId; // 薬のID
  final String medicineName; // 薬の名前
  final String dosage; // 飲む量（例：2錠）
  final double remainingDoses; // 残り何回分あるか
  final String? time; // 何時に飲む予定か（または飲んだか）
  final bool? isCompleted; // 既に飲んだかどうかのチェック。nullならチェックなし
  final bool isAsNeeded; // 頓服薬（症状出た時用）かどうか
  final Function(bool?)? onCheckChanged; // チェックボックスを押した時の動き
  final VoidCallback? onTap; // タイル全体をタップした時の動き

  const MedicationTile({
    super.key,
    required this.medicineId,
    required this.medicineName,
    required this.dosage,
    required this.remainingDoses,
    this.time,
    this.isCompleted,
    this.isAsNeeded = false,
    this.onCheckChanged,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 残り回数を「残り2回分」のように表示する準備をします。
    // 小数点以下が0なら（1.0 -> 1）のようにスマートに表示します。
    final remainingText = remainingDoses.toString().replaceAll(
      RegExp(r'\.0$'),
      '',
    );

    // 画面の左端に表示する「時間」の部分を作ります。
    Widget? leadingWidget;
    if (time != null) {
      leadingWidget = Text(
        time!,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      );
    }

    // カード型の見た目 (Card + ListTile) を作ります。
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2, // 影の強さを設定します
      child: ListTile(
        leading: leadingWidget, // 左端に時間を表示
        onTap: onTap, // タップされた時の処理
        title: Text(
          medicineName,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            // 既に飲んでいたら文字に横線を引き、色を薄くします。
            decoration:
                (isCompleted == true) ? TextDecoration.lineThrough : null,
            color: (isCompleted == true) ? Colors.grey : Colors.black,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('服用量: $dosage'),
            Text(
              '残り$remainingText回分',
              style: TextStyle(
                // 残り0回なら赤文字にして警告します。
                color: remainingDoses <= 0 ? Colors.red : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        // 右端にチェックボックスを置きます。
        trailing:
            onCheckChanged != null
                ? Transform.scale(
                  scale: 1.5, // チェックボックスを少し大きくします
                  child: Checkbox(
                    value: isCompleted ?? false,
                    onChanged: onCheckChanged,
                    // 定時薬は紫、頓服薬は赤のように色を変えます。
                    activeColor: isAsNeeded ? Colors.red : Colors.purple,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                )
                : null,
      ),
    );
  }
}

/// 頓服薬（症状が出た時用の薬）を記録するための入力ダイアログです。
class RecordPrnDialog extends StatefulWidget {
  const RecordPrnDialog({super.key});

  @override
  State<RecordPrnDialog> createState() => _RecordPrnDialogState();
}

class _RecordPrnDialogState extends State<RecordPrnDialog> {
  String? selectedMedicineId; // どの薬を選んだか
  double quantity = 1.0; // 何個飲むか
  late TextEditingController _quantityController; // 数字を入力する部分のコントローラー
  TimeOfDay selectedTime = TimeOfDay.now(); // 服用時刻（デフォルトは現在時刻）

  @override
  void initState() {
    super.initState();
    // 入力欄に最初「1」と入れておきます。
    _quantityController = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    // 使い終わったらメモリを解放します。
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    // 頓服薬（MedicineType.asNeeded）かつ、まだ残量がある薬だけをリストアップします。
    final asNeededMedicines =
        appState.medicines.where((m) {
          if (m.type != MedicineType.asNeeded) return false;
          return appState.getRemainingDoses(m.id) > 0;
        }).toList();

    return AlertDialog(
      title: Text('頓服薬を記録 (${selectedTime.format(context)})'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 薬を選ぶプルダウンメニュー
            DropdownButtonFormField<String>(
              value: selectedMedicineId,
              hint: const Text('薬を選択してください'),
              items:
                  asNeededMedicines.map((med) {
                    final remaining = appState
                        .getRemainingDoses(med.id)
                        .toString()
                        .replaceAll(RegExp(r'\.0$'), '');
                    return DropdownMenuItem(
                      value: med.id,
                      child: Text('${med.name} (残り$remaining回分)'),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedMedicineId = value;
                  // 薬を選んだら、その用法に合わせて初期数量（例：2）を自動セットします。
                  if (value != null) {
                    final med = appState.getMedicineById(value);
                    if (med != null) {
                      quantity = med.amountPerDose;
                      _quantityController.text = quantity.toString().replaceAll(
                        RegExp(r'\.0$'),
                        '',
                      );
                    }
                  }
                });
              },
              decoration: const InputDecoration(labelText: '薬を選択'),
            ),
            const SizedBox(height: 16),
            // 数量入力
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (quantity > 1.0) {
                      setState(() {
                        quantity -= 1.0;
                        _quantityController.text = quantity
                            .toString()
                            .replaceAll(RegExp(r'\.0$'), '');
                      });
                    }
                  },
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: TextField(
                    controller: _quantityController,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      labelText: '数量',
                      isDense: true,
                      suffixText:
                          selectedMedicineId != null
                              ? appState
                                  .getMedicineById(selectedMedicineId!)
                                  ?.dosage
                                  .replaceAll(RegExp(r'[0-9\.]'), '')
                              : '',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) {
                      final val = double.tryParse(value);
                      if (val != null) {
                        setState(() {
                          quantity = val;
                        });
                      }
                    },
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      quantity += 1.0;
                      _quantityController.text = quantity.toString().replaceAll(
                        RegExp(r'\.0$'),
                        '',
                      );
                    });
                  },
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '※小数は直接入力できます',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 16),
            // 時刻選択
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('服薬時刻'),
              trailing: Text(
                selectedTime.format(context),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: () async {
                final pickedTime = await showTimePicker(
                  context: context,
                  initialTime: selectedTime,
                );
                if (pickedTime != null) {
                  setState(() {
                    selectedTime = pickedTime;
                  });
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('キャンセル'),
        ),
        ElevatedButton(
          onPressed:
              selectedMedicineId == null
                  ? null
                  : () {
                    // 保存日時の作成（日付は今日、時刻は選択されたもの）
                    final now = DateTime.now();
                    final recordDateTime = DateTime(
                      now.year,
                      now.month,
                      now.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );
                    // 保存してダイアログを閉じます。
                    appState.addAsNeededRecord(
                      selectedMedicineId!,
                      quantity,
                      date: recordDateTime,
                    );
                    Navigator.pop(context);
                  },
          child: const Text('追加'),
        ),
      ],
    );
  }
}

// ==========================================
// 画面 (Screens)
// アプリの各ページ
// ==========================================

// ==========================================
// 通知サービス (NotificationService)
// スマホのプッシュ通知機能（リマインダー）を制御します。
// ==========================================
class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// 通知機能を使うための準備（アプリ起動時に１度だけ実行）
  static Future<void> initialize() async {
    // タイムゾーン（地域）のデータを準備します。
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tokyo')); // 日本時間に設定

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(initSettings);

    // Android用の追加設定（権限要求など）
    final androidPlugin =
        _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    if (androidPlugin != null) {
      // Android 13以降で通知を表示するためのパーミッションを要求します
      await androidPlugin.requestNotificationsPermission();
      // Android 12以降で正確な時間にアラーム（通知）をスケジュールするためのパーミッションを要求します
      await androidPlugin.requestExactAlarmsPermission();
    }
  }

  /// アプリに登録されているすべての定時薬について、今後7日間の通知を予約します。
  static Future<void> scheduleAllNotifications(AppState appState) async {
    // 一度予約をすべて消してから作り直します（重複防止）
    await _notificationsPlugin.cancelAll();

    int notificationId = 0; // 通知ごとに変える必要があるID
    final now = tz.TZDateTime.now(tz.local);

    for (final medicine in appState.medicines) {
      if (medicine.type != MedicineType.scheduled)
        continue; // 定時薬以外（頓服薬）は通知しません

      // 今日から7日間分の通知を各服用時間ごとに予約します
      for (final time in medicine.scheduledTimes) {
        for (int day = 0; day < 7; day++) {
          var scheduledDate = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day + day,
            time.hour,
            time.minute,
          );

          // すでに過ぎた時間はスキップします
          if (scheduledDate.isBefore(now)) continue;

          final timeStr =
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

          await _notificationsPlugin.zonedSchedule(
            notificationId++,
            'お薬の時間です',
            '（$timeStr）（${medicine.name}）を服用する時間です',
            scheduledDate,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'medication_reminder_channel',
                '服薬リマインダー',
                channelDescription: '薬を飲む時間をお知らせします',
                importance: Importance.max,
                priority: Priority.high,
              ),
              iOS: DarwinNotificationDetails(),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );

          // iOSでは一度に予約できる通知数に上限があるため、最大60個程度に抑えます
          if (notificationId >= 60) return;
        }
      }
    }
  }
}

// --- 利用者画面用共通ヘッダー（設定・使い方） ---
Widget buildMedicationUserHeader(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.only(top: 12.0, left: 16.0, right: 16.0, bottom: 12.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        OutlinedButton.icon(
          onPressed: () {},
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF003D29),
            side: BorderSide(color: const Color(0xFF003D29).withValues(alpha: 0.5)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          icon: const Icon(Icons.settings, size: 18),
          label: const Text('設定'),
        ),
        PopupMenuButton<String>(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          onSelected: (String value) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: const Color(0xFF003D29),
                content: Text('$value が選択されました', style: const TextStyle(color: Colors.white)),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            const PopupMenuItem<String>(
              value: '使い方１',
              child: Text('使い方１', style: TextStyle(color: Color(0xFF003D29))),
            ),
            const PopupMenuItem<String>(
              value: '使い方２',
              child: Text('使い方２', style: TextStyle(color: Color(0xFF003D29))),
            ),
            const PopupMenuItem<String>(
              value: '使い方３',
              child: Text('使い方３', style: TextStyle(color: Color(0xFF003D29))),
            ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFF003D29).withValues(alpha: 0.5)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.help_outline, size: 18, color: Color(0xFF003D29)),
                SizedBox(width: 6),
                Text('使い方', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF003D29))),
                SizedBox(width: 4),
                Icon(Icons.arrow_drop_down, size: 18, color: Color(0xFF003D29)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// アプリを開いて最初に表示される「服薬管理」画面です。
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // データの管理役（AppState）を呼び出します。
    final appState = Provider.of<AppState>(context);
    // 今日の予定されている服薬リストを取得します。
    final todayRecords = appState.getTodayRecords();

    final now = DateTime.now();
    // 日付を「2024年12月1日」のような日本語形式に変換する準備です。
    final dateFormatter = DateFormat('yyyy年M月d日', 'ja_JP');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const LoginScreen(
                appName: '服薬管理',
                originalHome: HomeScreen(),
              ),
            ),
          );
        }
      },
      child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          '服薬管理',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildMedicationUserHeader(context),
              Padding(
                padding: const EdgeInsets.only(top: 0.0, right: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddMedicineScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle, size: 18, color: Colors.white),
                      label: const Text(
                        '薬を追加',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00796B),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: Colors.black26,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const GraphScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.bar_chart, size: 18, color: Colors.white),
                      label: const Text(
                        'グラフ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: Colors.black26,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => appState.refresh(),
                      icon: const Icon(Icons.refresh, size: 20),
                      tooltip: 'データを更新',
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
                Padding(
                  padding: const EdgeInsets.only(
                    top: 8.0,
                    left: 16.0,
                    right: 16.0,
                  ),
                  child: Center(
                    child: Text(
                      dateFormatter.format(now),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                // 服薬タイルリスト
                Builder(
                  builder: (context) {
                    // 表示対象のアイテムを整理
                    final displayItems = <_HomeDisplayItem>[];
                    final today = DateTime(now.year, now.month, now.day);
                    final yesterday = today.subtract(const Duration(days: 1));

                    // 1. 今日の予定レコードを追加
                    for (final record in todayRecords) {
                      final medicine = appState.getMedicineById(
                        record.medicineId,
                      );
                      if (medicine != null) {
                        displayItems.add(
                          _HomeDisplayItem(record: record, medicine: medicine),
                        );
                      }
                    }

                    // 2. 今日予定がないが、最近（当日または昨日）終了した薬を追加
                    for (final medicine in appState.medicines) {
                      // 既に追加済み（今日の予定がある）ならスキップ
                      if (displayItems.any(
                        (item) => item.medicine.id == medicine.id,
                      ))
                        continue;

                      final remainingDoses = appState.getRemainingDoses(
                        medicine.id,
                      );
                      if (remainingDoses <= 0) {
                        // 最後の記録日を確認
                        final medicineRecords =
                            appState.records
                                .where(
                                  (r) =>
                                      r.medicineId == medicine.id &&
                                      r.isCompleted,
                                )
                                .toList();
                        if (medicineRecords.isNotEmpty) {
                          medicineRecords.sort(
                            (a, b) => b.date.compareTo(a.date),
                          );
                          final lastRecordDateOnly = DateTime(
                            medicineRecords.first.date.year,
                            medicineRecords.first.date.month,
                            medicineRecords.first.date.day,
                          );

                          // 当日または昨日なら表示対象に含める
                          if (lastRecordDateOnly == today ||
                              lastRecordDateOnly == yesterday) {
                            displayItems.add(
                              _HomeDisplayItem(medicine: medicine),
                            );
                          }
                        }
                      }
                    }

                    // 時間順（レコード優先）に並べ替え
                    displayItems.sort((a, b) {
                      if (a.record != null && b.record != null) {
                        final timeA = a.record!.getDisplayTime();
                        final timeB = b.record!.getDisplayTime();
                        return timeA.compareTo(timeB);
                      }
                      if (a.record != null) return -1;
                      if (b.record != null) return 1;
                      return a.medicine.name.compareTo(b.medicine.name);
                    });

                    if (displayItems.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Center(
                          child: Text(
                            '今日の服薬記録はありません',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayItems.length,
                      itemBuilder: (context, index) {
                        final item = displayItems[index];
                        final medicine = item.medicine;
                        final record = item.record;
                        final remainingDoses = appState.getRemainingDoses(
                          medicine.id,
                        );

                        final displayTime =
                            record != null
                                ? (record.actualTime != null
                                    ? TimeOfDay.fromDateTime(record.actualTime!)
                                    : record.scheduledTime ??
                                        TimeOfDay.fromDateTime(record.date))
                                : null;

                        final unit =
                            medicine.dosage
                                .replaceAll(RegExp(r'[0-9０-９\.]'), '')
                                .trim();
                        final quantity =
                            record?.isCompleted == true
                                ? record!.quantity
                                : medicine.amountPerDose;
                        final qtyStr = quantity.toString().replaceAll(
                          RegExp(r'\.0$'),
                          '',
                        );
                        final displayDosage = '$qtyStr$unit';

                        return MedicationTile(
                          medicineId: medicine.id,
                          medicineName: medicine.name,
                          dosage: displayDosage,
                          remainingDoses: remainingDoses,
                          time: displayTime?.format(context),
                          isCompleted:
                              record?.isCompleted ?? (remainingDoses <= 0),
                          isAsNeeded: medicine.type == MedicineType.asNeeded,
                          onCheckChanged:
                              record != null
                                  ? (value) {
                                    if (record.isCompleted) {
                                      appState.uncompleteRecord(record.id);
                                    } else {
                                      appState.completeRecord(record.id);
                                    }
                                  }
                                  : null,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) =>
                                        EditMedicineScreen(medicine: medicine),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),

                // 下部ボタン群
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => const RecordPrnDialog(),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyan[100], // 背景を水色にします
                          foregroundColor: Colors.black, // 文字を黒にします
                        ),
                        child: const Text('頓服薬を記録'),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) =>
                                      const RegisteredMedicinesScreen(),
                            ),
                          );
                        },
                        child: const Text('登録している薬'),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => const EditPastRecordsScreen(),
                            ),
                          );
                        },
                        child: const Text('過去の服薬編集'),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PastMemosScreen(),
                            ),
                          );
                        },
                        child: const Text('服薬メモ'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 薬を追加する画面
/// 新しい薬を登録するためのフォーム画面
/// 新しい薬を登録するための画面です。
class AddMedicineScreen extends StatefulWidget {
  const AddMedicineScreen({super.key});

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  // 入力された文字を管理するためのコントローラーたちです。
  final _formKey = GlobalKey<FormState>(); // フォーム全体の状態を管理するためのキー
  final _nameController = TextEditingController(); // 薬の名前
  final _dosageController = TextEditingController(); // 1回の服用量
  final _daysController = TextEditingController(text: '28'); // 服用期間（日数）
  final _userNameController =
      TextEditingController(); // 使う人の名前。最初は空にしてヒントで見せます。

  // 画面で選ばれている現在の設定値です。
  MedicineType _type = MedicineType.scheduled; // 最初は「定時薬」が選ばれています。
  List<TimeOfDay> _scheduledTimes = []; // 服用時刻のリスト
  DateTime _startDate = DateTime.now(); // 服用開始日は今日。
  Color _selectedColor = Colors.blue; // イメージカラーは青。

  // アプリが使う標準的な薬の色のリスト。
  static const List<Color> _availableColors = [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.amber,
  ];

  @override
  void dispose() {
    // 画面が閉じられたら、コントローラーたちを片付けてメモリを節約します。
    _nameController.dispose();
    _dosageController.dispose();
    _daysController.dispose();
    _userNameController.dispose();
    super.dispose();
  }

  /// 服用時間を追加する処理です（例：朝に加えて夜も飲む場合）。
  Future<void> _addTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null) {
      setState(() {
        _scheduledTimes.add(time);
      });
    }
  }

  Future<void> _selectStartDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (date != null) {
      setState(() {
        _startDate = date;
      });
    }
  }

  /// 保存ボタンが押された時の処理です。
  Future<void> _saveMedicine() async {
    // フォームの入力内容が正しいかチェックします。
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // 定時薬なのに服用時刻が設定されていない場合は警告を出します。
    if (_type == MedicineType.scheduled && _scheduledTimes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('定時薬は少なくとも1つの服用時刻を設定してください')),
      );
      return;
    }

    // AppState（アプリ全体のデータ管理）にアクセスします。
    final appState = Provider.of<AppState>(context, listen: false);

    // 入力された情報を元に、新しい Medicine オブジェクト（薬のデータ）を作ります。
    final medicine = Medicine(
      id:
          DateTime.now().millisecondsSinceEpoch
              .toString(), // 今の時刻をIDにして重複を防ぎます。
      name: _nameController.text,
      dosage: _dosageController.text,
      type: _type,
      scheduledTimes:
          _type == MedicineType.scheduled
              ? _scheduledTimes
              : null, // 定時薬でなければ時刻は不要
      segments: [
        MedicationSegment(
          startDate: _startDate,
          days:
              int.tryParse(_daysController.text) ??
              28, // 日数が入力されていなければデフォルトで28日
        ),
      ],
      color: _selectedColor,
      userName:
          _userNameController.text.trim().isEmpty
              ? '私'
              : _userNameController.text.trim(), // 名前がなければ「私」
    );

    // AppStateに「新しい薬を保存して！」と頼みます。
    await appState.addMedicine(medicine);

    // 画面がまだ開いていれば、元の画面（ホーム画面）に戻ります。
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('薬を追加しました')), // 保存完了のメッセージを表示
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '薬を追加',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                buildMedicationUserHeader(context),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              // 服用者名を入力するフィールド
              TextFormField(
                controller: _userNameController,
                decoration: const InputDecoration(
                  labelText: '服用者名',
                  border: OutlineInputBorder(),
                  hintText: '例：私',
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // 薬の名前を入力するフィールド
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '薬の名前',
                  border: OutlineInputBorder(),
                  hintText: '例：アスピリン',
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '薬の名前を入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 服薬量（例：1錠、1包）を入力するフィールド
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: '服薬量（例：1錠、1包、1個など）',
                  border: OutlineInputBorder(),
                  hintText: '例：1錠',
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '服薬量を入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 薬の種類（定時薬か頓服薬か）を選択するドロップダウン
              const Text(
                '薬の種類',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<MedicineType>(
                value: _type, // 現在選択されている種類
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: const [
                  DropdownMenuItem(
                    value: MedicineType.scheduled,
                    child: Text('定時薬'),
                  ),
                  DropdownMenuItem(
                    value: MedicineType.asNeeded,
                    child: Text('頓服薬'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _type = value!; // 選択された種類を更新
                  });
                },
              ),
              const SizedBox(height: 16),

              // 服用時刻を設定するセクション（定時薬の場合のみ表示）
              if (_type == MedicineType.scheduled) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '服用時刻',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _addTime, // 時刻追加ボタン
                      icon: const Icon(Icons.add),
                      label: const Text('時刻を追加'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // 設定された服用時刻を一覧表示
                ..._scheduledTimes.map((time) {
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () {
                          setState(() {
                            _scheduledTimes.remove(time); // 時刻削除ボタン
                          });
                        },
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
              ],

              // 服薬開始日を選択するセクション
              const Text(
                '服薬開始日',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _selectStartDate, // 日付選択ダイアログを表示
                child: InputDecorator(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  child: Text(
                    '${_startDate.year}/${_startDate.month}/${_startDate.day}',
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 総服薬日数または総個数を入力するフィールド
              TextFormField(
                controller: _daysController,
                decoration: InputDecoration(
                  labelText:
                      _type == MedicineType.scheduled
                          ? '総服薬日数（例：28日分）'
                          : '総個数（例：30個）',
                  border: const OutlineInputBorder(),
                  suffixText: _type == MedicineType.scheduled ? '日分' : '個',
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.number, // 数字のみ入力可能
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return _type == MedicineType.scheduled
                        ? '総服薬日数を入力してください'
                        : '総個数を入力してください';
                  }
                  if (int.tryParse(value) == null) {
                    return '数値を入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // グラフ表示色を選択するセクション
              const Text(
                'グラフ表示色',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children:
                    _availableColors.map((color) {
                      // 利用可能な色をチップで表示
                      return ChoiceChip(
                        label: const SizedBox(width: 40, height: 20),
                        selected: _selectedColor == color, // 現在選択されている色
                        selectedColor: color,
                        backgroundColor: color,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedColor = color; // 選択された色を更新
                            });
                          }
                        },
                      );
                    }).toList(),
              ),
              const SizedBox(height: 32),

              // 保存ボタン
              ElevatedButton(
                onPressed: _saveMedicine, // 保存処理を実行
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('保存', style: TextStyle(fontSize: 18)),
              ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 薬の情報を編集するためのフォーム画面
/// 既に登録してある薬の情報を変更（編集）するための画面です。
class EditMedicineScreen extends StatefulWidget {
  final Medicine medicine; // 編集対象の薬データ

  const EditMedicineScreen({super.key, required this.medicine});

  @override
  State<EditMedicineScreen> createState() => _EditMedicineScreenState();
}

class _EditMedicineScreenState extends State<EditMedicineScreen> {
  final _formKey = GlobalKey<FormState>(); // フォーム全体の状態を管理するためのキー
  // 編集用のコントローラーたち。初期値として現在の薬情報をセットします。
  late TextEditingController _nameController;
  late TextEditingController _dosageController;
  late TextEditingController _daysController;
  late TextEditingController _userNameController;

  late MedicineType _type;
  late List<TimeOfDay> _scheduledTimes;
  late DateTime _startDate;
  late Color _selectedColor;

  // 延長用フィールド
  DateTime? _extensionStartDate;
  late TextEditingController _extensionDaysController;

  // 調整用フィールド
  late TextEditingController _adjustmentController;

  // アプリが使う標準的な薬の色のリスト。
  static const List<Color> _availableColors = [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.amber,
  ];

  @override
  void initState() {
    super.initState();
    // 画面が開いた瞬間に、編集対象の薬のデータを入力欄に流し込みます。
    _nameController = TextEditingController(text: widget.medicine.name);
    _dosageController = TextEditingController(text: widget.medicine.dosage);
    _userNameController = TextEditingController(text: widget.medicine.userName);
    _type = widget.medicine.type;
    _scheduledTimes = List.from(widget.medicine.scheduledTimes);

    // 最新のセグメントを表示
    final latest = widget.medicine.latestSegment;
    _startDate = latest.startDate;
    _daysController = TextEditingController(text: latest.days.toString());

    _extensionDaysController = TextEditingController();
    _adjustmentController = TextEditingController();
    _selectedColor = widget.medicine.color;
  }

  @override
  void dispose() {
    // 画面が閉じられたら、コントローラーたちを片付けてメモリを節約します。
    _nameController.dispose();
    _dosageController.dispose();
    _daysController.dispose();
    _userNameController.dispose();
    _extensionDaysController.dispose();
    _adjustmentController.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null) {
      setState(() {
        _scheduledTimes.add(time);
      });
    }
  }

  Future<void> _selectStartDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (date != null) {
      setState(() {
        _startDate = date;
      });
    }
  }

  Future<void> _selectExtensionStartDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (date != null) {
      setState(() {
        _extensionStartDate = date;
      });
    }
  }

  Future<void> _saveMedicine() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_type == MedicineType.scheduled && _scheduledTimes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('定時薬は少なくとも1つの服用時刻を設定してください')),
      );
      return;
    }

    final appState = Provider.of<AppState>(context, listen: false);

    // セグメントリストの構築
    List<MedicationSegment> updatedSegments = List.from(
      widget.medicine.segments,
    );

    // 1. 最新のセグメントを現在の表示内容で更新
    int currentDays = int.tryParse(_daysController.text) ?? 28;

    // 調整（減算）の適用
    final adjustValue = int.tryParse(_adjustmentController.text) ?? 0;
    currentDays -= adjustValue;
    if (currentDays < 0) currentDays = 0;

    updatedSegments[updatedSegments.length - 1] = MedicationSegment(
      startDate: _startDate,
      days: currentDays,
    );

    // 2. 延長が入力されていれば新規セグメントを追加
    if (_extensionStartDate != null &&
        _extensionDaysController.text.isNotEmpty) {
      final extDays = int.tryParse(_extensionDaysController.text);
      if (extDays != null) {
        updatedSegments.add(
          MedicationSegment(startDate: _extensionStartDate!, days: extDays),
        );
      }
    }

    final updatedMedicine = widget.medicine.copyWith(
      name: _nameController.text,
      dosage: _dosageController.text,
      type: _type,
      scheduledTimes: _type == MedicineType.scheduled ? _scheduledTimes : null,
      segments: updatedSegments,
      color: _selectedColor,
      userName:
          _userNameController.text.trim().isEmpty
              ? '私'
              : _userNameController.text.trim(),
    );

    await appState.updateMedicine(updatedMedicine);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('薬の情報を更新しました')));
    }
  }

  Future<void> _deleteMedicine() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('薬を削除'),
            content: const Text('この薬と関連するすべての記録を削除しますか？\nこの操作は取り消せません。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('キャンセル'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('削除'),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      final appState = Provider.of<AppState>(context, listen: false);
      await appState.deleteMedicine(widget.medicine.id);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('薬を削除しました')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '薬を編集',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _deleteMedicine,
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                buildMedicationUserHeader(context),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              // 服用者名
              TextFormField(
                controller: _userNameController,
                decoration: const InputDecoration(
                  labelText: '服用者名',
                  border: OutlineInputBorder(),
                  hintText: '例：私',
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // 薬の名前
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '薬の名前',
                  border: OutlineInputBorder(),
                  hintText: '例：アスピリン',
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '薬の名前を入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 服薬量
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: '服薬量（例：1錠、1包、1個など）',
                  border: OutlineInputBorder(),
                  hintText: '例：1錠',
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '服薬量を入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 薬の種類
              const Text(
                '薬の種類',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<MedicineType>(
                value: _type,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: const [
                  DropdownMenuItem(
                    value: MedicineType.scheduled,
                    child: Text('定時薬'),
                  ),
                  DropdownMenuItem(
                    value: MedicineType.asNeeded,
                    child: Text('頓服薬'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _type = value!;
                  });
                },
              ),
              const SizedBox(height: 16),

              // 服用時刻（定時薬の場合のみ）
              if (_type == MedicineType.scheduled) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '服用時刻',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _addTime,
                      icon: const Icon(Icons.add),
                      label: const Text('時刻を追加'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ..._scheduledTimes.map((time) {
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () {
                          setState(() {
                            _scheduledTimes.remove(time);
                          });
                        },
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
              ],

              // 服薬開始日
              const Text(
                '服薬開始日',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _selectStartDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  child: Text(
                    '${_startDate.year}/${_startDate.month}/${_startDate.day}',
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 総服薬日数 or 総個数
              TextFormField(
                controller: _daysController,
                decoration: InputDecoration(
                  labelText:
                      _type == MedicineType.scheduled
                          ? '総服薬日数（例：28日分）'
                          : '総個数（例：30個）',
                  border: const OutlineInputBorder(),
                  suffixText: _type == MedicineType.scheduled ? '日分' : '個',
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return _type == MedicineType.scheduled
                        ? '総服薬日数を入力してください'
                        : '総個数を入力してください';
                  }
                  if (int.tryParse(value) == null) {
                    return '数値を入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              const Divider(thickness: 2),
              const SizedBox(height: 8),
              const Text(
                '服薬の延長',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                '延長服薬開始日',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _selectExtensionStartDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                    hintText: 'タップして開始日を選択',
                  ),
                  child: Text(
                    _extensionStartDate == null
                        ? '未選択'
                        : '${_extensionStartDate!.year}/${_extensionStartDate!.month}/${_extensionStartDate!.day}',
                  ),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _extensionDaysController,
                decoration: InputDecoration(
                  labelText:
                      _type == MedicineType.scheduled
                          ? '加算服薬日数（例：28日分）'
                          : '加算服薬数量（例：30個）',
                  border: const OutlineInputBorder(),
                  suffixText: _type == MedicineType.scheduled ? '日分' : '個',
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 32),

              const Divider(thickness: 2),
              const SizedBox(height: 8),
              const Text(
                '薬の回数調整',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '※薬を紛失した際などに、残りの回数から差し引きます。',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _adjustmentController,
                decoration: InputDecoration(
                  labelText:
                      _type == MedicineType.scheduled
                          ? '減算服薬日数（例：3日分減らす）'
                          : '減算服薬数量（例：5個減らす）',
                  border: const OutlineInputBorder(),
                  suffixText: _type == MedicineType.scheduled ? '日分' : '個',
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 32),

              // グラフ表示色
              const Text(
                'グラフ表示色',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children:
                    _availableColors.map((color) {
                      return ChoiceChip(
                        label: const SizedBox(width: 40, height: 20),
                        selected: _selectedColor.value == color.value,
                        selectedColor: color,
                        backgroundColor: color.withOpacity(0.3),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedColor = color;
                            });
                          }
                        },
                      );
                    }).toList(),
              ),
              const SizedBox(height: 32),

              // 保存ボタン
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveMedicine,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('更新する', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(height: 24),

              // 削除ボタン
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _deleteMedicine,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('この薬を削除', style: TextStyle(fontSize: 16)),
                ),
              ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// グラフ表示画面
/// 服用実績をグラフで可視化する画面
/// 服薬の推移を「グラフ」で確認するための画面です。
class GraphScreen extends StatefulWidget {
  final bool showAppBar;
  final VoidCallback? onBack;
  const GraphScreen({super.key, this.showAppBar = true, this.onBack});

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  // グラフに表示する期間（現在は直近7日間固定です）。
  final int _rangeDays = 7;
  // どの薬を表示するか選ぶためのリスト。
  final Set<String> _selectedMedicineIds = {};
  // 集計されたグラフ用のデータ。
  Map<String, List<FlSpot>> _medicineSpots = {};
  double _maxY = 5; // Y軸（縦軸）の最大値（服用回数）。

  @override
  void initState() {
    super.initState();
    // 画面が開いた時に、データを集計してグラフの形に整えます。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateGraphData();
    });
  }

  /// 薬の記録リストから、グラフに描画するための「グラフ上の点 (Spot)」を作ります。
  void _updateGraphData() {
    final appState = Provider.of<AppState>(context, listen: false);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // グラフの開始日（今日から7日前）。
    final startDate = today.subtract(Duration(days: _rangeDays - 1));

    Map<String, List<FlSpot>> newSpots = {};
    double maxY = 5;

    for (final medicine in appState.medicines) {
      // 表示対象として選ばれている薬だけを集計します。
      if (_selectedMedicineIds.isNotEmpty &&
          !_selectedMedicineIds.contains(medicine.id)) {
        continue;
      }

      List<FlSpot> spots = [];
      // 過去7日間の各日について、何回飲んだかを数えます。
      for (int i = 0; i < _rangeDays; i++) {
        final date = startDate.add(Duration(days: i));
        final records = appState
            .getRecordsForDate(date)
            .where((r) => r.medicineId == medicine.id && r.isCompleted);

        // 1日あたりの合計服用回数を計算します（分量ではなく「回数」として数えます）。
        final count = records.length.toDouble();
        spots.add(FlSpot(i.toDouble(), count));

        // Y軸が突き抜けないように、最大値を更新し続けます。
        if (count > maxY) maxY = count;
      }
      newSpots[medicine.id] = spots;
    }

    setState(() {
      _medicineSpots = newSpots;
      _maxY = maxY + 1; // グラフのてっぺんに少し余裕を持たせます。
    });
  }

  String _selectedPeriod = '1週間';

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final now = DateTime.now();
    final endDate = DateTime(now.year, now.month, now.day);

    int days;
    switch (_selectedPeriod) {
      case '1ヶ月':
        days = 30;
        break;
      case '3ヶ月':
        days = 90;
        break;
      default:
        days = 7;
    }

    final startDate = endDate.subtract(Duration(days: days - 1));
    final records = appState.getRecordsInRange(startDate, endDate);

    final bodyContent = Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
        ),
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (widget.showAppBar) buildMedicationUserHeader(context),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.showAppBar) ...[
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Color(0xFF003D29)),
                        onPressed: widget.onBack,
                      ),
                      const Text(
                        '服用グラフ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF003D29),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                // 期間選択
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _PeriodButton(
                      label: '1週間',
                      isSelected: _selectedPeriod == '1週間',
                      onTap: () => setState(() => _selectedPeriod = '1週間'),
                    ),
                    const SizedBox(width: 8),
                    _PeriodButton(
                      label: '1ヶ月',
                      isSelected: _selectedPeriod == '1ヶ月',
                      onTap: () => setState(() => _selectedPeriod = '1ヶ月'),
                    ),
                    const SizedBox(width: 8),
                    _PeriodButton(
                      label: '3ヶ月',
                      isSelected: _selectedPeriod == '3ヶ月',
                      onTap: () => setState(() => _selectedPeriod = '3ヶ月'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // 定時薬の服用時間グラフ
                const Divider(thickness: 1),
                const Center(
                  child: Text(
                    '定時薬の服用時間',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
                _buildScheduledMedicineChart(appState, records, startDate, days),
                const SizedBox(height: 32),

                // 頓服薬の服用量グラフ
                const Divider(thickness: 1),
                const Center(
                  child: Text(
                    '頓服薬の服用量',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
                _buildAsNeededMedicineChart(appState, records, startDate, days),
              ],
            ),
          ),
        ],
      ),
    );

    if (!widget.showAppBar) {
      return bodyContent;
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '服用グラフ',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: bodyContent,
    );
  }

  /// 同名の薬をグルーピングして取得
  Map<String, List<Medicine>> _groupMedicinesByName(List<Medicine> medicines) {
    final grouped = <String, List<Medicine>>{};
    for (final medicine in medicines) {
      if (!grouped.containsKey(medicine.name)) {
        grouped[medicine.name] = [];
      }
      grouped[medicine.name]!.add(medicine);
    }
    // 開始日順にソート
    for (final list in grouped.values) {
      list.sort((a, b) => a.startDate.compareTo(b.startDate));
    }
    return grouped;
  }

  /// グラデーションカラーを作成
  List<Color> _createGradientColors(
    List<Medicine> medicines,
    int days,
    DateTime startDate,
  ) {
    if (medicines.isEmpty) return [Colors.grey];
    if (medicines.length == 1)
      return [medicines.first.color, medicines.first.color];

    final colors = <Color>[];

    // 日付ごとにどの薬が有効か（最新か）を判定して色を決定
    for (int i = 0; i < days; i++) {
      final currentDate = startDate.add(Duration(days: i));

      // その日時点で既に開始している薬の中で、最も新しいものを取得
      Medicine? activeMedicine;
      for (final medicine in medicines) {
        if (medicine.startDate.isBefore(
          currentDate.add(const Duration(days: 1)),
        )) {
          activeMedicine = medicine;
        }
      }
      // まだ開始していない期間は、最も古い薬の色にしておく（あるいは透明）
      activeMedicine ??= medicines.first;

      colors.add(activeMedicine.color);
    }

    // fl_chartのgradientは少なくとも2色必要
    if (colors.isEmpty) return [Colors.grey, Colors.grey];
    if (colors.length == 1) return [colors.first, colors.first];

    return colors;
  }

  Widget _buildScheduledMedicineChart(
    AppState appState,
    List<MedicationRecord> records,
    DateTime startDate,
    int days,
  ) {
    // 定時薬のみをフィルタリング
    final scheduledMedicines =
        appState.medicines
            .where((m) => m.type == MedicineType.scheduled)
            .toList();

    if (scheduledMedicines.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('定時薬の記録がありません')),
      );
    }

    // 名前でグルーピング
    final groupedMedicines = _groupMedicinesByName(scheduledMedicines);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SizedBox(
        height: 300,
        child: Column(
          children: [
            Expanded(
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 24,
                  minX: 0,
                  maxX: days.toDouble() - 1,
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (List<LineBarSpot> touchedSpots) {
                        return touchedSpots.map((LineBarSpot touchedSpot) {
                          final hourValue = touchedSpot.y;
                          final hour = hourValue.floor();
                          final minute = ((hourValue - hour) * 60).round();

                          return LineTooltipItem(
                            '$hour時$minute分',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        interval: 4,
                        getTitlesWidget: (value, meta) {
                          return Text('${value.toInt()}時');
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          final date = startDate.add(
                            Duration(days: value.toInt()),
                          );
                          return Text('${date.month}/${date.day}');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval:
                        4, // 4時間ごとに線を引く (0, 4, 8, 12, 16, 20, 24)
                    getDrawingHorizontalLine: (value) {
                      // 0時と24時は枠線と重なると考えられるため実線、それ以外は点線にする
                      if (value == 0 || value == 24) {
                        return const FlLine(
                          color: Colors.black12,
                          strokeWidth: 1,
                        );
                      }
                      return const FlLine(
                        color: Colors.black12,
                        strokeWidth: 1,
                        dashArray: [5, 5],
                      );
                    },
                  ),
                  lineBarsData:
                      groupedMedicines.entries.map((entry) {
                        final groupMedicines = entry.value;
                        final medicineIds =
                            groupMedicines.map((m) => m.id).toSet();

                        // グループ内の全薬のレコードを取得
                        final medicineRecords =
                            records
                                .where(
                                  (r) =>
                                      medicineIds.contains(r.medicineId) &&
                                      r.isCompleted &&
                                      r.actualTime != null,
                                )
                                .toList();

                        final spots = <FlSpot>[];
                        for (final record in medicineRecords) {
                          final dayIndex =
                              record.date
                                  .difference(startDate)
                                  .inDays
                                  .toDouble();
                          final hour =
                              record.actualTime!.hour +
                              record.actualTime!.minute / 60.0;
                          spots.add(FlSpot(dayIndex, hour));
                        }

                        // スポットをX軸順にソート（線をつなぐため）
                        spots.sort((a, b) => a.x.compareTo(b.x));

                        // グラデーション色を作成
                        final gradientColors = _createGradientColors(
                          groupMedicines,
                          days,
                          startDate,
                        );

                        return LineChartBarData(
                          spots: spots,
                          isCurved: false,
                          // gradientを使って色を変える
                          gradient: LinearGradient(
                            colors: gradientColors,
                            // X軸方向（左から右）へ変化させる
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            // 均等に分割するためにstopsは自動もしくは計算が必要だが
                            // colorsの数が多い場合は自動で均等配置される
                          ),
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              // このスポットに対応するレコードの日付を特定
                              // 簡易的にX値から日付を計算
                              final dateIndex = spot.x.toInt();
                              final date = startDate.add(
                                Duration(days: dateIndex),
                              );

                              // その日有効な薬の色を探す
                              Medicine activeMedicine = groupMedicines.first;
                              for (final medicine in groupMedicines) {
                                if (medicine.startDate.isBefore(
                                  date.add(const Duration(days: 1)),
                                )) {
                                  activeMedicine = medicine;
                                }
                              }

                              return FlDotCirclePainter(
                                radius: 4,
                                color: activeMedicine.color,
                                strokeColor: Colors.white,
                                strokeWidth: 1,
                              );
                            },
                          ),
                          belowBarData: BarAreaData(show: false),
                        );
                      }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildLegend(groupedMedicines),
          ],
        ),
      ),
    );
  }

  Widget _buildAsNeededMedicineChart(
    AppState appState,
    List<MedicationRecord> records,
    DateTime startDate,
    int days,
  ) {
    final asNeededMedicines =
        appState.medicines
            .where((m) => m.type == MedicineType.asNeeded)
            .toList();

    if (asNeededMedicines.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('頓服薬の記録がありません')),
      );
    }

    final groupedMedicines = _groupMedicinesByName(asNeededMedicines);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SizedBox(
        height: 300,
        child: Column(
          children: [
            Expanded(
              child: LineChart(
                LineChartData(
                  minY: 0,
                  // 最大値はデータに合わせて動的にしてもいいがとりあえず10
                  maxY: 10,
                  minX: 0,
                  maxX: days.toDouble() - 1,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        interval: 2,
                        getTitlesWidget: (value, meta) {
                          return Text('${value.toInt()}');
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          final date = startDate.add(
                            Duration(days: value.toInt()),
                          );
                          return Text('${date.month}/${date.day}');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  gridData: const FlGridData(show: true),
                  lineBarsData:
                      groupedMedicines.entries.map((entry) {
                        final groupMedicines = entry.value;
                        final medicineIds =
                            groupMedicines.map((m) => m.id).toSet();

                        // 日ごとの服用量を集計（合算）
                        final dailyQuantities = <int, double>{};

                        // グループ内の全薬のレコードを集計
                        final groupRecords = records.where(
                          (r) =>
                              medicineIds.contains(r.medicineId) &&
                              r.isCompleted,
                        );

                        for (final record in groupRecords) {
                          final dayIndex =
                              record.date.difference(startDate).inDays;
                          if (dayIndex >= 0 && dayIndex < days) {
                            dailyQuantities[dayIndex] =
                                (dailyQuantities[dayIndex] ?? 0) +
                                record.quantity;
                          }
                        }

                        final spots =
                            dailyQuantities.entries
                                .map(
                                  (e) => FlSpot(
                                    e.key.toDouble(),
                                    e.value.toDouble(),
                                  ),
                                )
                                .toList()
                              ..sort((a, b) => a.x.compareTo(b.x));

                        final gradientColors = _createGradientColors(
                          groupMedicines,
                          days,
                          startDate,
                        );

                        return LineChartBarData(
                          spots: spots,
                          isCurved: false,
                          gradient: LinearGradient(
                            colors: gradientColors,
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              final dateIndex = spot.x.toInt();
                              final date = startDate.add(
                                Duration(days: dateIndex),
                              );
                              Medicine activeMedicine = groupMedicines.first;
                              for (final medicine in groupMedicines) {
                                if (medicine.startDate.isBefore(
                                  date.add(const Duration(days: 1)),
                                )) {
                                  activeMedicine = medicine;
                                }
                              }

                              return FlDotCirclePainter(
                                radius: 4,
                                color: activeMedicine.color,
                                strokeColor: Colors.white,
                                strokeWidth: 1,
                              );
                            },
                          ),
                          belowBarData: BarAreaData(show: false),
                        );
                      }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildLegend(groupedMedicines),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(Map<String, List<Medicine>> groupedMedicines) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children:
          groupedMedicines.entries.map((entry) {
            final medicines = entry.value;
            final name = entry.key;

            // 色のリストを作成（重複排除）
            final colors = <Color>[];
            for (final m in medicines) {
              if (!colors.contains(m.color)) {
                colors.add(m.color);
              }
            }

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 色のドットを表示
                ...colors.map(
                  (color) => Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(name),
              ],
            );
          }).toList(),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PeriodButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// 過去の服薬記録編集画面
/// 過去の記録を修正するための画面
/// 過去の服薬記録を修正したり、付け忘れた記録を追加したりするための画面です。
class EditPastRecordsScreen extends StatefulWidget {
  const EditPastRecordsScreen({super.key});

  @override
  State<EditPastRecordsScreen> createState() => _EditPastRecordsScreenState();
}

class _EditPastRecordsScreenState extends State<EditPastRecordsScreen> {
  final dateFormatter = DateFormat('M月d日（E）', 'ja_JP');

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final now = DateTime.now();

    // 過去30日間の日付リストを作成
    final dates = List.generate(30, (index) {
      return now.subtract(Duration(days: index));
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '過去の服薬編集',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: ListView.builder(
          itemCount: dates.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return buildMedicationUserHeader(context);
            }
            final date = dates[index - 1];
            final dateOnly = DateTime(date.year, date.month, date.day);

            // その日の服薬記録を取得
            final records = appState.getRecordsForDate(date);

            // その日の服薬記録を取得し、服用済みのもののみを抽出して時刻順にソート
            final dailyRecords = records.where((r) => r.isCompleted).toList();
            dailyRecords.sort((a, b) {
              final timeA = a.actualTime ?? a.date;
              final timeB = b.actualTime ?? b.date;
              return timeA.compareTo(timeB);
            });

            final tileWidgets = <Widget>[];

            for (final record in dailyRecords) {
              final medicine = appState.medicines.firstWhere(
                (m) => m.id == record.medicineId,
                orElse:
                    () => Medicine(
                      id: 'deleted',
                      name: '削除された薬',
                      dosage: '',
                      type: MedicineType.scheduled,
                      segments: [],
                      color: Colors.grey,
                    ),
              );

              final isAsNeeded = medicine.type == MedicineType.asNeeded;
              final displayTime =
                  record.actualTime != null
                      ? DateFormat('HH:mm').format(record.actualTime!)
                      : (record.scheduledTime?.format(context) ?? '');

              tileWidgets.add(
                MedicationTile(
                  medicineId: record.medicineId,
                  medicineName: medicine.name,
                  dosage:
                      '${record.quantity.toString().replaceAll(RegExp(r'\.0$'), '')}${medicine.dosage.replaceAll(RegExp(r'[0-9０-９\.]'), '')}',
                  remainingDoses: appState.getRemainingDoses(record.medicineId),
                  time: displayTime,
                  isCompleted: true,
                  isAsNeeded: isAsNeeded,
                  onCheckChanged: (value) async {
                    // チェックを外したらレコードを削除（非表示化）
                    await appState.uncompleteRecord(record.id);
                  },
                  onTap: () => _editRecordTime(context, appState, record),
                ),
              );
            }

            // その日に有効な薬のリスト（「薬を記録に追加」ダイアログ用）
            final validMedicines =
                appState.medicines.where((m) {
                  final startOnly = DateTime(
                    m.startDate.year,
                    m.startDate.month,
                    m.startDate.day,
                  );
                  return !startOnly.isAfter(dateOnly);
                }).toList();

            final completedCount = records.where((r) => r.isCompleted).length;

            return ExpansionTile(
              title: Text(
                dateFormatter.format(date),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text('$completedCount件 服薬済み'),
              children: [
                if (tileWidgets.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('この日に有効な薬はありません'),
                  ),
                ...tileWidgets,
                // 薬を追加ボタン
                ListTile(
                  leading: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.blue,
                    size: 32,
                  ),
                  title: const Text(
                    '薬を記録に追加',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTap:
                      () => _showAddRecordDialog(
                        context,
                        appState,
                        date,
                        validMedicines,
                      ),
                ),
                const SizedBox(height: 8),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 服薬時刻を編集するダイアログを表示
  Future<void> _editRecordTime(
    BuildContext context,
    AppState appState,
    MedicationRecord record,
  ) async {
    final currentTime = TimeOfDay.fromDateTime(
      record.actualTime ?? record.date,
    );
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: currentTime,
    );

    if (pickedTime != null) {
      final newActualTime = DateTime(
        record.date.year,
        record.date.month,
        record.date.day,
        pickedTime.hour,
        pickedTime.minute,
      );

      final updatedRecord = record.copyWith(actualTime: newActualTime);

      await appState.updateRecord(updatedRecord);
    }
  }

  /// 薬の記録を新規追加するダイアログを表示
  Future<void> _showAddRecordDialog(
    BuildContext context,
    AppState appState,
    DateTime date,
    List<Medicine> validMedicines,
  ) async {
    if (validMedicines.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('追加できる薬がありません')));
      return;
    }

    Medicine selectedMedicine = validMedicines.first;
    final quantityController = TextEditingController(
      text: selectedMedicine.amountPerDose.toString().replaceAll(
        RegExp(r'\.0$'),
        '',
      ),
    );
    TimeOfDay selectedTime = TimeOfDay.now();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('薬の記録を追加 (${selectedTime.format(context)})'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<Medicine>(
                      value: selectedMedicine,
                      items:
                          validMedicines.map((m) {
                            return DropdownMenuItem(
                              value: m,
                              child: Text(m.name),
                            );
                          }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedMedicine = value;
                            // 薬の切り替え時に数量もその用法に合わせる
                            quantityController.text = value.amountPerDose
                                .toString()
                                .replaceAll(RegExp(r'\.0$'), '');
                          });
                        }
                      },
                      decoration: const InputDecoration(labelText: '薬を選択'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            final current =
                                double.tryParse(quantityController.text) ?? 1.0;
                            if (current > 1.0) {
                              setDialogState(() {
                                quantityController.text = (current - 1.0)
                                    .toString()
                                    .replaceAll(RegExp(r'\.0$'), '');
                              });
                            }
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Expanded(
                          child: TextField(
                            controller: quantityController,
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              labelText: '数量',
                              isDense: true,
                              suffixText: selectedMedicine.dosage.replaceAll(
                                RegExp(r'[0-9\.]'),
                                '',
                              ),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            final current =
                                double.tryParse(quantityController.text) ?? 0.0;
                            setDialogState(() {
                              quantityController.text = (current + 1.0)
                                  .toString()
                                  .replaceAll(RegExp(r'\.0$'), '');
                            });
                          },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '※小数は直接入力できます',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('服薬時刻'),
                      trailing: Text(
                        selectedTime.format(context),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onTap: () async {
                        final pickedTime = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (pickedTime != null) {
                          setDialogState(() {
                            selectedTime = pickedTime;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('キャンセル'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final quantity =
                        double.tryParse(quantityController.text) ?? 1.0;
                    final recordDateTime = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );

                    if (selectedMedicine.type == MedicineType.asNeeded) {
                      await appState.addAsNeededRecord(
                        selectedMedicine.id,
                        quantity,
                        date: recordDateTime,
                      );
                    } else {
                      await appState.addScheduledRecordWithTime(
                        selectedMedicine.id,
                        date,
                        selectedTime,
                        quantity: quantity,
                      );
                    }

                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('追加'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}


/// 服薬メモ画面
/// 服薬に関するメモを記録する画面
/// 薬を飲んだ時の体調やメモを記録するための画面です。
class MedicationMemoScreen extends StatefulWidget {
  final MedicationRecord record; // どの回の服薬についてのメモか

  const MedicationMemoScreen({super.key, required this.record});

  @override
  State<MedicationMemoScreen> createState() => _MedicationMemoScreenState();
}

class _MedicationMemoScreenState extends State<MedicationMemoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _memoController = TextEditingController();

  String? _selectedMedicineId;
  bool? _wasEffective;

  @override
  void dispose() {
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _saveMemo() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedMedicineId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('薬を選択してください')));
      return;
    }

    if (_wasEffective == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('効果を選択してください')));
      return;
    }

    final appState = Provider.of<AppState>(context, listen: false);
    final memo = MedicationMemo(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      medicineId: _selectedMedicineId!,
      dateTime: DateTime.now(),
      wasEffective: _wasEffective!,
      memo: _memoController.text,
    );

    await appState.addMemo(memo);

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('メモを保存しました')));
      // フォームをクリア
      setState(() {
        _selectedMedicineId = null;
        _wasEffective = null;
        _memoController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final medicines = appState.medicines;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '服薬メモ',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PastMemosScreen(),
                ),
              );
            },
            child: const Text('過去のメモ'),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                buildMedicationUserHeader(context),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 薬の選択
                      const Text(
                        'どの薬についてですか',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _selectedMedicineId,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: '薬を選択してください',
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items:
                            medicines.map((medicine) {
                              return DropdownMenuItem(
                                value: medicine.id,
                                child: Text(medicine.name),
                              );
                            }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedMedicineId = value;
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // 効果の選択
                      const Text(
                        '効果',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: RadioListTile<bool>(
                              title: const Text('効いた'),
                              value: true,
                              groupValue: _wasEffective,
                              onChanged: (value) {
                                setState(() {
                                  _wasEffective = value;
                                });
                              },
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          Expanded(
                            child: RadioListTile<bool>(
                              title: const Text('効かなかった'),
                              value: false,
                              groupValue: _wasEffective,
                              onChanged: (value) {
                                setState(() {
                                  _wasEffective = value;
                                });
                              },
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 自由入力欄
                      const Text(
                        'メモ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _memoController,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: '自由に記入してください',
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        maxLines: 5,
                        // バリデーションを削除して任意入力にする
                      ),
                      const SizedBox(height: 32),

                      // 保存ボタン
                      ElevatedButton(
                        onPressed: _saveMemo,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('保存', style: TextStyle(fontSize: 18)),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 過去のメモ画面
/// 記録された服薬メモを一覧表示する画面
/// これまでに書いたすべての「体調メモ」を一覧で確認する画面です。
class PastMemosScreen extends StatefulWidget {
  const PastMemosScreen({super.key});

  @override
  State<PastMemosScreen> createState() => _PastMemosScreenState();
}

class _PastMemosScreenState extends State<PastMemosScreen> {
  String _filterType = '薬の種類から選択'; // デフォルトを「薬の種類から選択」に変更
  String? _selectedMedicineId; // 選択された薬ID（フィルタ用）

  // 新規メモ入力用の状態
  String? _inputMedicineId;
  final TextEditingController _memoController = TextEditingController();
  DateTime _inputDateTime = DateTime.now();
  bool _wasEffective = true;

  final dateFormatter = DateFormat('yyyy年M月d日 HH:mm', 'ja_JP');

  @override
  void dispose() {
    _memoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final medicines = appState.medicines;

    // フィルタリングされたメモを取得
    List<MedicationMemo> filteredMemos;
    if (_filterType == '薬の種類から選択' && _selectedMedicineId != null) {
      filteredMemos = appState.getMemosByMedicine(_selectedMedicineId!);
    } else {
      filteredMemos = appState.getAllMemos();
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '過去のメモ',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            buildMedicationUserHeader(context),
            // 新規メモ入力エリア
            Card(
              margin: const EdgeInsets.all(16),
              color: Colors.white,
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '新しくメモを書く',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 薬の選択
                    DropdownButtonFormField<String>(
                      value: _inputMedicineId,
                      decoration: const InputDecoration(
                        labelText: '薬を選択',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items:
                          medicines
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(m.name),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (val) => setState(() => _inputMedicineId = val),
                    ),
                    const SizedBox(height: 12),
                    // メモ本文
                    TextField(
                      controller: _memoController,
                      decoration: const InputDecoration(
                        labelText: '体調や感想',
                        border: OutlineInputBorder(),
                        hintText: '例：飲んだら楽になった',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    // 日時編集
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: _inputDateTime,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );
                              if (pickedDate != null) {
                                if (!context.mounted) return;
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: TimeOfDay.fromDateTime(
                                    _inputDateTime,
                                  ),
                                );
                                if (pickedTime != null) {
                                  setState(() {
                                    _inputDateTime = DateTime(
                                      pickedDate.year,
                                      pickedDate.month,
                                      pickedDate.day,
                                      pickedTime.hour,
                                      pickedTime.minute,
                                    );
                                  });
                                }
                              }
                            },
                            icon: const Icon(Icons.calendar_month, size: 18),
                            label: Text(dateFormatter.format(_inputDateTime)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 効き目のトグル
                        ChoiceChip(
                          label: Text(_wasEffective ? '効いた' : '未確認'),
                          selected: _wasEffective,
                          onSelected:
                              (val) => setState(() => _wasEffective = val),
                          selectedColor: Colors.green[100],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        if (_inputMedicineId == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('薬を選択してください')),
                          );
                          return;
                        }
                        if (_memoController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('メモを入力してください')),
                          );
                          return;
                        }
                        final newMemo = MedicationMemo(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          medicineId: _inputMedicineId!,
                          dateTime: _inputDateTime,
                          wasEffective: _wasEffective,
                          memo: _memoController.text,
                        );
                        appState.addMemo(newMemo);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('メモを保存しました')),
                        );
                        setState(() {
                          _memoController.clear();
                          _inputDateTime = DateTime.now();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[100],
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('保存する'),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedMedicineId,
                      decoration: const InputDecoration(
                        labelText: '薬名で絞り込む',
                        isDense: true,
                        fillColor: Colors.white,
                        filled: true,
                        border: OutlineInputBorder(),
                      ),
                      items:
                          medicines
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(m.name),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedMedicineId = value;
                          _filterType = '薬の種類から選択';
                        });
                      },
                    ),
                  ),
                  if (_selectedMedicineId != null) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedMedicineId = null;
                          _filterType = 'すべて';
                        });
                      },
                      icon: const Icon(Icons.clear, size: 18),
                      label: const Text('解除'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // メモリスト
            if (filteredMemos.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'メモがありません',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
              )
            else
              ...filteredMemos.map((memo) {
                final medicine = appState.getMedicineById(memo.medicineId);
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                dateFormatter.format(memo.dateTime),
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      memo.wasEffective
                                          ? Colors.green[100]
                                          : Colors.red[100],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  memo.wasEffective ? '効いた' : '効かなかった',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        memo.wasEffective
                                            ? Colors.green[900]
                                            : Colors.red[900],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            medicine?.name ?? '不明な薬',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(memo.memo, style: const TextStyle(fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

/// 管理者用の服薬メモ管理画面
/// 利用者ごとにメモを記録・確認できます。
class AdminMemosScreen extends StatefulWidget {
  final bool showAppBar;
  final VoidCallback? onBack;
  const AdminMemosScreen({super.key, this.showAppBar = true, this.onBack});

  @override
  State<AdminMemosScreen> createState() => _AdminMemosScreenState();
}

class _AdminMemosScreenState extends State<AdminMemosScreen> {
  // フィルター用
  String? _selectedUserName;
  String? _selectedMedicineId;

  // 入力用
  String? _inputUserName;
  String? _inputMedicineId;
  String _selectedEfficacy = '◎ しっかり効いた';
  String _selectedSideEffect = '副作用なし（安定）';
  String _selectedTakingStatus = '自発的に定時服用';
  final TextEditingController _memoController = TextEditingController();
  DateTime _inputDateTime = DateTime.now();

  static const List<String> _efficacies = [
    '◎ しっかり効いた',
    '◯ 効果あり',
    '△ 効果が薄い',
    '？ 様子見/未確認',
  ];

  static const List<String> _sideEffects = [
    '副作用なし（安定）',
    '強い眠気・傾眠',
    'ふらつき・立ちくらみ',
    '胃部不快・吐き気',
    '口渇・手の震え',
    '落ち着きのなさ（アカシジア等）',
  ];

  static const List<String> _takingStatuses = [
    '自発的に定時服用',
    '声かけで服用',
    '飲み渋り・拒否あり',
  ];

  final dateFormatter = DateFormat('yyyy年M月d日 HH:mm', 'ja_JP');

  @override
  void dispose() {
    _memoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final medicines = appState.medicines;

    // ユニークな利用者名のリストを取得
    final allUserNames = medicines.map((m) => m.userName).toSet().toList();
    if (allUserNames.isEmpty) {
      allUserNames.addAll(['田中 太郎', '佐藤 花子', '鈴木 一郎', '髙橋 美咲']);
    }

    // フィルタリングされたメモを取得
    List<MedicationMemo> filteredMemos = appState.getAllMemos();
    if (_selectedUserName != null) {
      final userMedicineIds = medicines
          .where((m) => m.userName == _selectedUserName)
          .map((m) => m.id)
          .toSet();
      filteredMemos = filteredMemos
          .where((memo) => userMedicineIds.contains(memo.medicineId))
          .toList();

      if (_selectedMedicineId != null) {
        filteredMemos = filteredMemos
            .where((memo) => memo.medicineId == _selectedMedicineId)
            .toList();
      }
    } else if (_selectedMedicineId != null) {
      filteredMemos = filteredMemos
          .where((memo) => memo.medicineId == _selectedMedicineId)
          .toList();
    }

    // 日付の新しい順にソート
    filteredMemos.sort((a, b) => b.dateTime.compareTo(a.dateTime));

    // 入力エリア用の薬リスト（選択された利用者に絞り込む）
    final inputMedicines = _inputUserName == null
        ? <Medicine>[]
        : medicines.where((m) => m.userName == _inputUserName).toList();

    // フィルターエリア用の薬リスト
    final filterMedicines = _selectedUserName == null
        ? medicines
        : medicines.where((m) => m.userName == _selectedUserName).toList();

    final bodyContent = ListView(
      padding: EdgeInsets.zero,
      children: [
        if (widget.showAppBar)
          buildMedicationUserHeader(context)
        else
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 8, right: 16, bottom: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF003D29)),
                  onPressed: widget.onBack ?? () => Navigator.pop(context),
                ),
                const Text(
                  '【管理】服薬メモ (閲覧/代理記録)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF003D29),
                  ),
                ),
              ],
            ),
          ),
        // 新規メモ入力エリア（管理者用）
        Card(
          margin: const EdgeInsets.all(16),
          color: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: const [
                    Icon(Icons.edit_note, color: Color(0xFF003D29)),
                    SizedBox(width: 8),
                    Text(
                      '服薬メモを記録する',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF003D29),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 利用者の選択
                DropdownButtonFormField<String>(
                  value: _inputUserName,
                  decoration: const InputDecoration(
                    labelText: 'メモ対象者',
                    border: OutlineInputBorder(),
                    isDense: true,
                    prefixIcon: Icon(Icons.person),
                  ),
                  items: allUserNames
                      .map(
                        (name) => DropdownMenuItem(
                          value: name,
                          child: Text(name),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      _inputUserName = val;
                      _inputMedicineId = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                // 薬の選択
                DropdownButtonFormField<String>(
                  value: _inputMedicineId,
                  decoration: const InputDecoration(
                    labelText: '対象のお薬',
                    border: OutlineInputBorder(),
                    isDense: true,
                    prefixIcon: Icon(Icons.medication),
                  ),
                  items: inputMedicines.isEmpty
                      ? [
                          const DropdownMenuItem(
                            value: 'default_med',
                            child: Text('定期処方薬 / 頓服薬'),
                          ),
                        ]
                      : inputMedicines
                          .map(
                            (m) => DropdownMenuItem(
                              value: m.id,
                              child: Text(m.name),
                            ),
                          )
                          .toList(),
                  onChanged: (val) => setState(() => _inputMedicineId = val),
                ),
                const SizedBox(height: 16),

                // 薬は効いたか
                const Text(
                  '薬は効いたか（効果の判定）',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: _efficacies.map((e) {
                    final isSelected = _selectedEfficacy == e;
                    return ChoiceChip(
                      label: Text(
                        e,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: const Color(0xFF003D29),
                      onSelected: (val) {
                        if (val) setState(() => _selectedEfficacy = e);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // 服用後の副作用
                DropdownButtonFormField<String>(
                  value: _selectedSideEffect,
                  decoration: const InputDecoration(
                    labelText: '服用後の副作用',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _sideEffects
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s, style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedSideEffect = val);
                  },
                ),
                const SizedBox(height: 16),

                // 服用時の様子
                const Text(
                  '服用時の様子',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: _takingStatuses.map((t) {
                    final isSelected = _selectedTakingStatus == t;
                    return ChoiceChip(
                      label: Text(
                        t,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: const Color(0xFF003D29),
                      onSelected: (val) {
                        if (val) setState(() => _selectedTakingStatus = t);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // メモ本文
                TextField(
                  controller: _memoController,
                  decoration: const InputDecoration(
                    labelText: '補足メモ（任意）',
                    border: OutlineInputBorder(),
                    hintText: '例：医師・家族への連絡事項など',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),

                // 日時編集 ＆ 保存ボタン
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final pickedDate = await showDatePicker(
                            context: context,
                            initialDate: _inputDateTime,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (pickedDate != null) {
                            if (!context.mounted) return;
                            final pickedTime = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(
                                _inputDateTime,
                              ),
                            );
                            if (pickedTime != null) {
                              setState(() {
                                _inputDateTime = DateTime(
                                  pickedDate.year,
                                  pickedDate.month,
                                  pickedDate.day,
                                  pickedTime.hour,
                                  pickedTime.minute,
                                );
                              });
                            }
                          }
                        },
                        icon: const Icon(Icons.calendar_month, size: 18),
                        label: Text(
                          dateFormatter.format(_inputDateTime),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (_inputUserName == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('服用した人を選択してください')),
                          );
                          return;
                        }
                        final targetMedicineId = _inputMedicineId ??
                            (inputMedicines.isNotEmpty
                                ? inputMedicines.first.id
                                : 'default_med');
                        final newMemo = MedicationMemo(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          medicineId: targetMedicineId,
                          dateTime: _inputDateTime,
                          wasEffective: _selectedEfficacy.contains('効いた') ||
                              _selectedEfficacy.contains('効果あり'),
                          memo: _memoController.text,
                          sideEffect: _selectedSideEffect,
                          efficacy: _selectedEfficacy,
                          takingStatus: _selectedTakingStatus,
                        );
                        appState.addMemo(newMemo);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF003D29),
                            content: Text('$_inputUserName の服薬メモを保存しました'),
                          ),
                        );
                        setState(() {
                          _memoController.clear();
                          _inputDateTime = DateTime.now();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF003D29),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.save, size: 18),
                      label: const Text('保存する'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),

        // 絞り込み表示セクション
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedUserName,
                  decoration: const InputDecoration(
                    labelText: '利用者で絞り込む',
                    isDense: true,
                    fillColor: Colors.white,
                    filled: true,
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.filter_list),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('すべての利用者'),
                    ),
                    ...allUserNames.map(
                      (name) => DropdownMenuItem(
                        value: name,
                        child: Text(name),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedUserName = val;
                      _selectedMedicineId = null;
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // メモリスト
        if (filteredMemos.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                '記録されたメモはありません',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ),
          )
        else
          ...filteredMemos.map((memo) {
            final medicine = appState.getMedicineById(memo.medicineId);
            final userName = medicine?.userName ?? _selectedUserName ?? '登録利用者';
            final medName = medicine?.name ?? '処方薬';

            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              child: Card(
                margin: EdgeInsets.zero,
                color: Colors.white.withValues(alpha: 0.95),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.person, size: 18, color: Colors.blueGrey),
                              const SizedBox(width: 4),
                              Text(
                                '$userName（$medName）',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                            onPressed: () {
                              appState.deleteMemo(memo.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('メモを削除しました')),
                              );
                            },
                            tooltip: '削除',
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF003D29).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0xFF003D29).withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              memo.efficacy ?? (memo.wasEffective ? '効果あり' : '未確認'),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF003D29),
                              ),
                            ),
                          ),
                          if (memo.sideEffect != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                memo.sideEffect!,
                                style: const TextStyle(fontSize: 11, color: Colors.deepOrange),
                              ),
                            ),
                          if (memo.takingStatus != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                memo.takingStatus!,
                                style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
                              ),
                            ),
                        ],
                      ),
                      if (memo.memo.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          memo.memo,
                          style: const TextStyle(fontSize: 13, color: Colors.black87),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        dateFormatter.format(memo.dateTime),
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );

    if (!widget.showAppBar) {
      return bodyContent;
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '【管理】服用メモ',
          style: TextStyle(
            color: Color(0xFF003D29),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF003D29)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: bodyContent,
      ),
    );
  }
}

/// 管理者メニュー画面
/// 今後の服薬予定を確認・管理する画面
/// 設定やデータの書き出しなどを行う「管理メニュー」画面です。
class AdminMenuScreen extends StatelessWidget {
  const AdminMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final now = DateTime.now();
    final dateFormatter = DateFormat('M/d(E) HH:mm', 'ja_JP');

    // 表示する予定を抽出するための準備
    final candidateGroups = <String, List<MedicationRecord>>{};
    final dailyCompletedQuantity = <String, double>{};
    final threeDaysAgo = now.subtract(const Duration(days: 3));
    final threeDaysAgoOnly = DateTime(
      threeDaysAgo.year,
      threeDaysAgo.month,
      threeDaysAgo.day,
    );

    for (final record in appState.records) {
      final medicine = appState.getMedicineById(record.medicineId);
      if (medicine == null) continue;

      final dateKey =
          "${record.date.year}-${record.date.month}-${record.date.day}";
      final groupKey = "${dateKey}_${record.medicineId}";

      // 完了済みの数量を集計（その日に飲んだ総量）
      if (record.isCompleted) {
        dailyCompletedQuantity[groupKey] =
            (dailyCompletedQuantity[groupKey] ?? 0.0) + record.quantity;
      }

      // 表示候補の判定
      if (medicine.type == MedicineType.scheduled) {
        if (record.scheduledTime == null) continue;
        final scheduledDateTime = DateTime(
          record.date.year,
          record.date.month,
          record.date.day,
          record.scheduledTime!.hour,
          record.scheduledTime!.minute,
        );

        // 今日の予定か、過去3日以内の未完了予定かチェック
        final isToday =
            scheduledDateTime.year == now.year &&
            scheduledDateTime.month == now.month &&
            scheduledDateTime.day == now.day;
        final isOverdueCandidate =
            !record.isCompleted &&
            scheduledDateTime.isBefore(now) &&
            scheduledDateTime.isAfter(threeDaysAgoOnly);

        if (isToday || isOverdueCandidate) {
          candidateGroups.putIfAbsent(groupKey, () => []).add(record);
        }
      } else {
        // 頓服薬は当日分または最近の分（過去3日分程度）を表示
        if (record.isCompleted) {
          final recordDateTime = record.actualTime ?? record.date;
          if (recordDateTime.isAfter(threeDaysAgoOnly)) {
            candidateGroups.putIfAbsent(groupKey, () => []).add(record);
          }
        }
      }
    }

    // 各グループ内で「未完了枠」が「完了済み数量」でカバーされているか判定して抽出
    final displayRecords = <_FutureRecord>[];

    candidateGroups.forEach((groupKey, records) {
      // 時刻順にソート
      records.sort((a, b) {
        final timeA =
            a.scheduledTime != null
                ? a.date.add(
                  Duration(
                    hours: a.scheduledTime!.hour,
                    minutes: a.scheduledTime!.minute,
                  ),
                )
                : (a.actualTime ?? a.date);
        final timeB =
            b.scheduledTime != null
                ? b.date.add(
                  Duration(
                    hours: b.scheduledTime!.hour,
                    minutes: b.scheduledTime!.minute,
                  ),
                )
                : (b.actualTime ?? b.date);
        return timeA.compareTo(timeB);
      });

      double remainingCompleted = dailyCompletedQuantity[groupKey] ?? 0.0;

      for (final record in records) {
        final medicine = appState.getMedicineById(record.medicineId)!;
        final scheduledDateTime =
            record.scheduledTime != null
                ? DateTime(
                  record.date.year,
                  record.date.month,
                  record.date.day,
                  record.scheduledTime!.hour,
                  record.scheduledTime!.minute,
                )
                : (record.actualTime ?? record.date);

        if (record.isCompleted) {
          // 完了済みのものはバケットから引くだけで、表示リストには追加しない（完了済みは表示しない）
          remainingCompleted -= record.quantity;
        } else {
          // 未完了の予定枠。バケットに残量があれば（手動記録などでカバーされていれば）表示しない
          if (remainingCompleted >= record.quantity) {
            remainingCompleted -= record.quantity;
            // 表示をスキップ
          } else {
            displayRecords.add(
              _FutureRecord(
                record: record,
                medicine: medicine,
                dateTime: scheduledDateTime,
              ),
            );
          }
        }
      }
    });

    // 最終的な表示順を整える
    displayRecords.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Scaffold(
      appBar: AppBar(
        title: const Text('管理者メニュー'),
        backgroundColor: Colors.white,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: Column(
          children: [
            // 服用メモ管理者表示へ遷移するボタン
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AdminMemosScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.note_alt_outlined),
                label: const Text('服用メモ管理者表示'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.lightBlue,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child:
                  displayRecords.isEmpty
                      ? const Center(child: Text('現在、表示できる未服用の予定はありません'))
                      : ListView.builder(
                        itemCount: displayRecords.length,
                        itemBuilder: (context, index) {
                          final item = displayRecords[index];
                          // 予定時刻を過ぎているかどうかの判定（ここでは全て未完了）
                          final isOverdue = item.dateTime.isBefore(now);
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: item.medicine.color.withValues(
                                  alpha: 0.2,
                                ),
                                child: Icon(
                                  Icons.person,
                                  color: item.medicine.color,
                                ),
                              ),
                              title: Text(
                                '${item.medicine.userName}  ${dateFormatter.format(item.dateTime)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isOverdue ? Colors.red : Colors.black,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.medicine.name}  ${item.medicine.dosage}',
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.search, size: 20),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () async {
                                      final url = Uri.parse(
                                        'https://www.google.com/search?q=${Uri.encodeComponent(item.medicine.name)}',
                                      );
                                      if (await canLaunchUrl(url)) {
                                        await launchUrl(
                                          url,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      } else {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text('ブラウザを開けませんでした'),
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                              trailing: Checkbox(
                                value: item.record.isCompleted,
                                onChanged: (value) {
                                  if (value != null) {
                                    appState.toggleRecordStatus(
                                      item.record.id,
                                      value,
                                      DateTime.now(), // 完了時刻は現在時刻
                                    );
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 表示用のヘルパークラス
class _FutureRecord {
  final MedicationRecord record;
  final Medicine medicine;
  final DateTime dateTime;

  _FutureRecord({
    required this.record,
    required this.medicine,
    required this.dateTime,
  });
}

/// ホーム画面表示用のヘルパークラス
class _HomeDisplayItem {
  final MedicationRecord? record;
  final Medicine medicine;

  _HomeDisplayItem({this.record, required this.medicine});
}

// ==========================================
// 登録されている薬 画面
// ==========================================
/// 現在アプリに登録されている「薬の名前」を一覧で確認・管理する画面です。
class RegisteredMedicinesScreen extends StatelessWidget {
  const RegisteredMedicinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final now = DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);

    // 薬を「現在」と「過去」に分類
    final currentMedicines = <Medicine>[];
    final pastMedicines = <Medicine>[];

    for (final medicine in appState.medicines) {
      // 服薬終了日を計算（開始日 + 総日数）
      final endDate = medicine.startDate.add(
        Duration(days: medicine.totalDays),
      );
      final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);

      // 今日が終了日以内であれば「現在」、過ぎていれば「過去」
      // ※終了日当日はまだ「現在」に含める
      if (todayOnly.isBefore(endDateOnly) || todayOnly == endDateOnly) {
        currentMedicines.add(medicine);
      } else {
        pastMedicines.add(medicine);
      }
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '登録されている薬',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        toolbarHeight: 56.0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFBFFFDF)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildMedicationUserHeader(context),
              _buildSectionHeader('現在服用の薬'),
              if (currentMedicines.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    '現在服用の薬はありません',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ...currentMedicines.map(
                (m) => _buildMedicineTile(context, appState, m),
              ),
              const SizedBox(height: 24),
              _buildSectionHeader('過去服用していた薬'),
              if (pastMedicines.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    '過去服用していた薬はありません',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ...pastMedicines.map(
                (m) => _buildMedicineTile(context, appState, m),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey,
        ),
      ),
    );
  }

  Widget _buildMedicineTile(
    BuildContext context,
    AppState appState,
    Medicine medicine,
  ) {
    final remainingDoses = appState.getRemainingDoses(medicine.id);
    final remainingText = remainingDoses.toString().replaceAll(
      RegExp(r'\.0$'),
      '',
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text(
          medicine.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('用法: ${medicine.dosage}'),
            Text('残り$remainingText回分'),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.grey),
          onPressed: () => _confirmDelete(context, appState, medicine),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EditMedicineScreen(medicine: medicine),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState appState,
    Medicine medicine,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('薬の削除'),
            content: const Text(
              'データを削除するとグラフからも削除されます。これは元に復元できないのでよく確認してください',
              style: TextStyle(color: Colors.red),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('キャンセル'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('削除する', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      await appState.deleteMedicine(medicine.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${medicine.name}を削除しました')));
      }
    }
  }
}
