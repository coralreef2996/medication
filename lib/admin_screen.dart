import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'login_screen.dart';
import 'main.dart';

// ==========================================
// 管理者用画面 (服薬管理)
// ==========================================

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  static const Color iconColor = Color(0xFF003D29);
  static const Color gradientBaseColor = Color(0xFFBFFFDF);

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final GlobalKey<_PersonalDataTabState> _personalDataTabKey =
      GlobalKey<_PersonalDataTabState>();
  final GlobalKey<_AnalysisTabState> _analysisTabKey =
      GlobalKey<_AnalysisTabState>();

  void _handleBack() {
    if (_personalDataTabKey.currentState?.handleBack() == true) {
      return;
    }
    if (_analysisTabKey.currentState?.handleBack() == true) {
      return;
    }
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: DefaultTabController(
        length: 4,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, AdminHomeScreen.gradientBaseColor],
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.white.withOpacity(0.9),
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: AdminHomeScreen.iconColor),
                tooltip: '戻る',
                onPressed: _handleBack,
              ),
              title: Text(
                '服薬管理',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AdminHomeScreen.iconColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              bottom: TabBar(
                labelColor: AdminHomeScreen.iconColor,
                unselectedLabelColor: Colors.black54,
                indicatorColor: AdminHomeScreen.iconColor,
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                height: 1.1,
              ),
              unselectedLabelStyle: TextStyle(
                fontSize: 11,
                height: 1.1,
              ),
              tabs: [
                Tab(
                  icon: Icon(Icons.people_alt_outlined),
                  child: Text(
                    '個人データ\n一覧',
                    textAlign: TextAlign.center,
                  ),
                ),
                Tab(
                  icon: Icon(Icons.analytics_outlined),
                  child: Text(
                    '分析\n職員用メモ',
                    textAlign: TextAlign.center,
                  ),
                ),
                Tab(
                  icon: Icon(Icons.app_settings_alt_outlined),
                  child: Text(
                    '機能編集\n管理',
                    textAlign: TextAlign.center,
                  ),
                ),
                Tab(
                  icon: Icon(Icons.import_export_outlined),
                  child: Text(
                    '外部出力\n連携',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _PersonalDataTab(key: _personalDataTabKey, iconColor: AdminHomeScreen.iconColor),
              _AnalysisTab(key: _analysisTabKey, iconColor: AdminHomeScreen.iconColor),
              const _AppEditTab(iconColor: AdminHomeScreen.iconColor),
              const _ExportTab(iconColor: AdminHomeScreen.iconColor),
            ],
          ),
        ),
      ),
    ),
  );
}
}

class _AdminSubHeader extends StatelessWidget {
  final Color iconColor;
  const _AdminSubHeader({required this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 左上：「設定」ボタン
          OutlinedButton.icon(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: iconColor,
              side: BorderSide(color: iconColor.withOpacity(0.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
            ),
            icon: const Icon(Icons.settings, size: 16),
            label: const Text('設定', style: TextStyle(fontSize: 12)),
          ),

          // 右上：「使い方」プルダウンメニューボタン
          PopupMenuButton<String>(
            color: Colors.white,
            surfaceTintColor: Colors.white,
            onSelected: (String value) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: iconColor,
                  content: Text(
                    '$value が選択されました',
                    style: const TextStyle(color: Colors.white),
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: '使い方１',
                child: Text('使い方１', style: TextStyle(color: iconColor)),
              ),
              PopupMenuItem<String>(
                value: '使い方２',
                child: Text('使い方２', style: TextStyle(color: iconColor)),
              ),
              PopupMenuItem<String>(
                value: '使い方３',
                child: Text('使い方３', style: TextStyle(color: iconColor)),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: iconColor.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.help_outline,
                    size: 16,
                    color: iconColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '使い方',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 16,
                    color: iconColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Mock User Data for Medication
class MedicationScheduleSlot {
  final String slotName; // 朝食後, 昼食後, 夕食後, 就寝前, 頓服
  final String scheduledTime; // "08:30", "12:30", "18:30", "21:30", "随時"
  final String? actualTime; // "08:25", "10:00 (遅延)", "14:15", null
  final String medicineName; // "ロキソニン (1錠)"
  final String status; // "服用完了", "遅延服用完了", "飲み忘れ", "次回予定", "頓服服用完了"
  final bool isTaken;
  final bool isMissed;

  const MedicationScheduleSlot({
    required this.slotName,
    required this.scheduledTime,
    this.actualTime,
    required this.medicineName,
    required this.status,
    required this.isTaken,
    this.isMissed = false,
  });
}

class MedicationUser {
  final String name;
  final String lastDeclaration;
  final String lastDeclarationTime;
  final bool isAlertActive;
  final List<String> currentMeds;
  final List<MedicationScheduleSlot> todaySchedule;
  final List<Map<String, dynamic>> pastHistory;
  final String medicationMemo;

  MedicationUser({
    required this.name,
    required this.lastDeclaration,
    required this.lastDeclarationTime,
    this.isAlertActive = false,
    required this.currentMeds,
    required this.todaySchedule,
    required this.pastHistory,
    required this.medicationMemo,
  });
}

// ==========================================
// 1. 個人データ一覧 タブ
// ==========================================
class _PersonalDataTab extends StatefulWidget {
  final Color iconColor;
  const _PersonalDataTab({super.key, required this.iconColor});

  @override
  State<_PersonalDataTab> createState() => _PersonalDataTabState();
}

class _PersonalDataTabState extends State<_PersonalDataTab> {
  MedicationUser? _selectedUser;
  bool _showGraph = false;

  final List<MedicationUser> _users = [
    MedicationUser(
      name: '田中 太郎',
      lastDeclarationTime: '14:15',
      lastDeclaration: '14:15 - 頓服薬（頭痛薬）を服用',
      currentMeds: [
        '朝食後 【設定 08:30】: ロキソニン (1錠)',
        '夕食後 【設定 18:30】: アレルギー薬 (1錠)',
        '頓服 【随時 (最小4時間隔)】: 頭痛薬 (1錠)',
      ],
      todaySchedule: const [
        MedicationScheduleSlot(
          slotName: '朝食後',
          scheduledTime: '08:30',
          actualTime: '08:25',
          medicineName: 'ロキソニン (1錠)',
          status: '服用完了',
          isTaken: true,
        ),
        MedicationScheduleSlot(
          slotName: '頓服',
          scheduledTime: '随時',
          actualTime: '14:15',
          medicineName: '頭痛薬 (1錠)',
          status: '頓服服用完了',
          isTaken: true,
        ),
        MedicationScheduleSlot(
          slotName: '夕食後',
          scheduledTime: '18:30',
          actualTime: null,
          medicineName: 'アレルギー薬 (1錠)',
          status: '次回予定',
          isTaken: false,
        ),
      ],
      pastHistory: [
        {'date': '昨日', 'time': '18:32', 'slot': '夕食後', 'medicine': 'アレルギー薬 (1錠)', 'status': '服用完了'},
        {'date': '昨日', 'time': '08:28', 'slot': '朝食後', 'medicine': 'ロキソニン (1錠)', 'status': '服用完了'},
        {'date': '一昨日', 'time': '18:30', 'slot': '夕食後', 'medicine': 'アレルギー薬 (1錠)', 'status': '服用完了'},
      ],
      medicationMemo: '朝の服薬は少し苦労して飲んでいる様子。お水多めが良い。',
    ),
    MedicationUser(
      name: '佐藤 花子',
      lastDeclarationTime: '10:05',
      lastDeclaration: '10:05 - 朝食後の薬を服用',
      currentMeds: [
        '朝食後 【設定 09:00】: カロナール (1錠)',
        '就寝前 【設定 21:30】: 睡眠導入剤 (1錠)',
      ],
      todaySchedule: const [
        MedicationScheduleSlot(
          slotName: '朝食後',
          scheduledTime: '09:00',
          actualTime: '10:05 (1時間遅れ)',
          medicineName: 'カロナール (1錠)',
          status: '服用完了',
          isTaken: true,
        ),
        MedicationScheduleSlot(
          slotName: '就寝前',
          scheduledTime: '21:30',
          actualTime: null,
          medicineName: '睡眠導入剤 (1錠)',
          status: '次回予定',
          isTaken: false,
        ),
      ],
      pastHistory: [
        {'date': '昨日', 'time': '21:35', 'slot': '就寝前', 'medicine': '睡眠導入剤 (1錠)', 'status': '服用完了'},
        {'date': '昨日', 'time': '09:10', 'slot': '朝食後', 'medicine': 'カロナール (1錠)', 'status': '服用完了'},
      ],
      medicationMemo: '服薬後の眠気に注意。',
    ),
    MedicationUser(
      name: '鈴木 一郎',
      lastDeclarationTime: '10:00',
      lastDeclaration: '10:00 - 朝の薬を遅延服用（30分遅れ）',
      isAlertActive: true,
      currentMeds: [
        '朝食後 【設定 08:30】: 胃薬 (1錠)',
        '昼食後 【設定 12:30】: ビタミン剤 (1錠)',
        '夕食後 【設定 18:30】: 胃薬 (1錠)',
      ],
      todaySchedule: const [
        MedicationScheduleSlot(
          slotName: '朝食後',
          scheduledTime: '08:30',
          actualTime: '10:00 (遅延+90分)',
          medicineName: '胃薬 (1錠)',
          status: '遅延服用完了',
          isTaken: true,
        ),
        MedicationScheduleSlot(
          slotName: '昼食後',
          scheduledTime: '12:30',
          actualTime: null,
          medicineName: 'ビタミン剤 (1錠)',
          status: '飲み忘れ (アラート)',
          isTaken: false,
          isMissed: true,
        ),
        MedicationScheduleSlot(
          slotName: '夕食後',
          scheduledTime: '18:30',
          actualTime: null,
          medicineName: '胃薬 (1錠)',
          status: '次回予定',
          isTaken: false,
        ),
      ],
      pastHistory: [
        {'date': '昨日', 'time': '18:30', 'slot': '夕食後', 'medicine': '胃薬 (1錠)', 'status': '飲み忘れ'},
        {'date': '昨日', 'time': '12:35', 'slot': '昼食後', 'medicine': 'ビタミン剤 (1錠)', 'status': '服用完了'},
        {'date': '昨日', 'time': '08:30', 'slot': '朝食後', 'medicine': '胃薬 (1錠)', 'status': '服用完了'},
      ],
      medicationMemo: '昼食後の飲み忘れが多いので、声かけを強化する。',
    ),
    MedicationUser(
      name: '髙橋 美咲',
      lastDeclarationTime: '10:00',
      lastDeclaration: '10:00 - 朝食後の薬を服用',
      currentMeds: [
        '朝食後 【設定 08:30】: サプリメント (2錠)',
      ],
      todaySchedule: const [
        MedicationScheduleSlot(
          slotName: '朝食後',
          scheduledTime: '08:30',
          actualTime: '10:00',
          medicineName: 'サプリメント (2錠)',
          status: '服用完了',
          isTaken: true,
        ),
      ],
      pastHistory: [
        {'date': '昨日', 'time': '08:35', 'slot': '朝食後', 'medicine': 'サプリメント (2錠)', 'status': '服用完了'},
      ],
      medicationMemo: '特に問題なく自立して服薬可能。',
    ),
  ];

  bool handleBack() {
    if (_showGraph) {
      setState(() {
        _showGraph = false;
      });
      return true;
    }
    if (_selectedUser != null) {
      setState(() {
        _selectedUser = null;
      });
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return _buildPersonalDataContent(context);
  }

  Widget _buildPersonalDataContent(BuildContext context) {
    if (_selectedUser != null) {
      if (_showGraph) {
        return GraphScreen(
          showAppBar: false,
          onBack: () {
            setState(() {
              _showGraph = false;
            });
          },
        );
      }
      return _buildUserDetailMode(_selectedUser!);
    }

    List<MedicationUser> alertUsers = _users.where((u) => u.isAlertActive).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _AdminSubHeader(iconColor: widget.iconColor),

        // 1. リアルタイムアラート通知
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.add_alert, color: Colors.redAccent),
                    const SizedBox(width: 8),
                    const Text(
                      'リアルタイムアラート通知',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (alertUsers.isEmpty)
                  const Text('現在、飲み忘れや服薬遅延のアラートはありません。', style: TextStyle(fontSize: 12, color: Colors.black87))
                else
                  ...alertUsers.map((u) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.warning, color: Colors.redAccent),
                      title: Text('${u.name}: 昼食後の薬の飲み忘れ検知', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text(
                        '⏰ 予定服薬時刻 12:30 (超過: 30分)',
                        style: TextStyle(fontSize: 11, color: Colors.redAccent, fontWeight: FontWeight.bold),
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        onPressed: () {
                          setState(() {
                            _selectedUser = u;
                          });
                        },
                        child: const Text('詳細対応', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. 服薬タイムライン
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.timeline, color: widget.iconColor),
                    const SizedBox(width: 8),
                    Text(
                      '本日の服薬タイムライン（時刻順）',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: widget.iconColor),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildTimelineItem('14:15', '田中 太郎: 頓服薬（頭痛薬）を服用完了'),
                _buildTimelineItem('13:00', '鈴木 一郎: 昼食後の薬 飲み忘れ発生 (予定 12:30)'),
                _buildTimelineItem('10:05', '佐藤 花子: 朝食後の薬 服用完了 (予定 09:00)'),
                _buildTimelineItem('10:00', '田中 太郎: 朝食後の薬 服用完了 (予定 08:30)'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3. 利用者一覧表示
        Row(
          children: [
            Icon(Icons.people, color: widget.iconColor, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '登録利用者一覧 (選択して服薬時刻・進捗を詳細確認)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: widget.iconColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        ..._users.map((u) {
          int taken = u.todaySchedule.where((s) => s.isTaken).length;
          int total = u.todaySchedule.length;
          return Card(
            color: Colors.white.withOpacity(0.95),
            margin: const EdgeInsets.symmetric(vertical: 4),
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: u.isAlertActive ? Colors.red.shade100 : widget.iconColor.withOpacity(0.1),
                child: Icon(
                  u.isAlertActive ? Icons.priority_high : Icons.person,
                  color: u.isAlertActive ? Colors.redAccent : widget.iconColor,
                ),
              ),
              title: Row(
                children: [
                  Text(u.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  if (u.isAlertActive)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('飲み忘れ', style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('服薬進捗: $taken / $total 完了', style: const TextStyle(fontSize: 12)),
                    Text(
                      '最終服薬時刻: ${u.lastDeclarationTime}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: widget.iconColor),
                    ),
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.grey),
              onTap: () {
                setState(() {
                  _selectedUser = u;
                });
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTimelineItem(String time, String detail) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: widget.iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              time,
              style: TextStyle(fontWeight: FontWeight.bold, color: widget.iconColor, fontSize: 11),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              detail,
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  // 個人メニュー読み取り (服薬時刻を視覚的に分かりやすく表示)
  Widget _buildUserDetailMode(MedicationUser user) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: widget.iconColor),
              onPressed: () {
                setState(() {
                  _selectedUser = null;
                  _showGraph = false;
                });
              },
            ),
            Expanded(
              child: Text(
                '${user.name} - 服薬個別メニュー (閲覧/編集)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: widget.iconColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (user.isAlertActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('要確認', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.teal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('順調', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // 直近の服薬実績バナー
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: widget.iconColor.withOpacity(0.3)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.access_time_filled, color: widget.iconColor, size: 22),
                      const SizedBox(height: 2),
                      Text(
                        user.lastDeclarationTime,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: widget.iconColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '最新の服薬申告時刻・実績',
                        style: TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.lastDeclaration,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 1. 本日の服薬時刻 & タイムスケジュール（予定時刻と実績時刻の対比）
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.schedule, color: widget.iconColor, size: 20),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        '■ 本日の服薬時刻 & スケジュール',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...user.todaySchedule.map((slot) => _buildScheduleSlotCard(slot)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 服薬グラフの確認タイル
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.insights_outlined, color: widget.iconColor, size: 20),
                    const SizedBox(width: 6),
                    const Text('■ 服薬グラフの確認', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    minimumSize: const Size(double.infinity, 44),
                  ),
                  icon: const Icon(Icons.bar_chart, color: Colors.white),
                  label: const Text(
                    '服用推移グラフを表示',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  onPressed: () {
                    setState(() {
                      _showGraph = true;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 2. 服薬管理 (登録処方薬一覧と設定時刻)
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.medication_liquid_outlined, color: widget.iconColor, size: 20),
                    const SizedBox(width: 6),
                    const Text('■ 登録処方薬一覧 & 設定時刻', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 12),
                ...user.currentMeds.map((med) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.medication, size: 18, color: widget.iconColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              med,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    )),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('直近一週間の遵守率: ', style: TextStyle(fontSize: 12)),
                    Text(
                      user.isAlertActive ? '83.3% (要注意)' : '100% (良好)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: user.isAlertActive ? Colors.redAccent : Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. 過去の服薬履歴（日時 & 服用時刻）
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, color: widget.iconColor, size: 20),
                    const SizedBox(width: 6),
                    const Text('■ 過去の服薬履歴（日時・服用時刻）', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 12),
                ...user.pastHistory.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blueGrey.shade50,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.blueGrey.shade200),
                            ),
                            child: Row(
                              children: [
                                Text('${item['date']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                const SizedBox(width: 4),
                                Icon(Icons.access_time, size: 11, color: Colors.blueGrey.shade700),
                                const SizedBox(width: 2),
                                Text('${item['time'] ?? '未記録'}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: widget.iconColor)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${item['slot']} (${item['medicine'] ?? '定時薬'})',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: item['status'] == '服用完了' ? Colors.green.shade50 : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${item['status']}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: item['status'] == '服用完了' ? Colors.green.shade800 : Colors.redAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4. 頓服薬の記録 / 過去の服薬編集 / 代理入力
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.edit_calendar, color: widget.iconColor, size: 20),
                    const SizedBox(width: 6),
                    const Text('■ 代理入力・履歴編集 (職員用操作)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00796B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        icon: const Icon(Icons.medical_services_outlined, size: 16),
                        label: const Text('頓服の代理入力', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        onPressed: () {
                          final now = TimeOfDay.now();
                          final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF00796B),
                              content: Text('${user.name} の頓服薬（頭痛薬）を代理記録しました（記録時刻: $timeStr）。'),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: widget.iconColor,
                          side: BorderSide(color: widget.iconColor),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                        label: const Text('過去履歴の修正', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) {
                              return AlertDialog(
                                title: const Text('過去の服薬時刻・履歴修正'),
                                content: const Text('対象：昨日 昼食後\nステータスを「服用完了（12:45）」に変更しますか？'),
                                actions: [
                                  TextButton(
                                    child: const Text('キャンセル'),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: widget.iconColor,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('変更する'),
                                    onPressed: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('昨日の服薬履歴を「服用完了（12:45）」に修正しました。')),
                                      );
                                      Navigator.pop(context);
                                    },
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 5. 服薬メモ
        Card(
          color: Colors.white.withOpacity(0.95),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.notes, color: widget.iconColor, size: 20),
                    const SizedBox(width: 6),
                    const Text('■ 職員用服薬メモ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Text(
                    user.medicationMemo,
                    style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // スケジュール枠ごとのカード（服薬予定時刻と実績時刻を際立たせる）
  Widget _buildScheduleSlotCard(MedicationScheduleSlot slot) {
    Color statusColor;
    Color statusBgColor;
    IconData statusIcon;

    if (slot.isTaken) {
      statusColor = Colors.green.shade800;
      statusBgColor = Colors.green.shade50;
      statusIcon = Icons.check_circle;
    } else if (slot.isMissed) {
      statusColor = Colors.red.shade800;
      statusBgColor = Colors.red.shade50;
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusColor = Colors.blue.shade800;
      statusBgColor = Colors.blue.shade50;
      statusIcon = Icons.schedule;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: slot.isMissed ? Colors.red.shade300 : Colors.grey.shade200,
          width: slot.isMissed ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 左側：予定時刻バッジ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: widget.iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(
                  slot.slotName,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: widget.iconColor,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time, size: 11, color: widget.iconColor),
                    const SizedBox(width: 2),
                    Text(
                      slot.scheduledTime,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: widget.iconColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // 中央：薬名と実績時刻
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.medicineName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                if (slot.actualTime != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '実績服薬時刻: ${slot.actualTime}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  )
                else if (slot.isMissed)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      '未服用 (予定時刻を超過)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                  )
                else
                  Text(
                    '次回予定時刻: ${slot.scheduledTime}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                    ),
                  ),
              ],
            ),
          ),

          // 右側：ステータスバッジ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: statusColor.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, size: 14, color: statusColor),
                const SizedBox(width: 4),
                Text(
                  slot.status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


}

// ==========================================
// 2. 分析・職員用メモ タブ
// ==========================================
class _AnalysisTab extends StatefulWidget {
  final Color iconColor;
  const _AnalysisTab({super.key, required this.iconColor});

  @override
  State<_AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends State<_AnalysisTab> {
  bool _showAdminMemos = false;

  bool handleBack() {
    if (_showAdminMemos) {
      setState(() {
        _showAdminMemos = false;
      });
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_showAdminMemos) {
      return AdminMemosScreen(
        showAppBar: false,
        onBack: () {
          setState(() {
            _showAdminMemos = false;
          });
        },
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _AdminSubHeader(iconColor: widget.iconColor),
        const SizedBox(height: 12),

        // 管理者用メモ（最優先・データ分析の要）
        Card(
          color: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: widget.iconColor.withValues(alpha: 0.35), width: 1.5),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  widget.iconColor.withValues(alpha: 0.08),
                  Colors.white,
                ],
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: widget.iconColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.analytics_outlined, color: widget.iconColor, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '管理者用メモ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: widget.iconColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade700,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  '分析の要',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'AI分析・個別支援データ蓄積と記録',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.iconColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 46),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _showAdminMemos = true;
                    });
                  },
                  icon: const Icon(Icons.note_alt_outlined, size: 20),
                  label: const Text(
                    '服薬メモ表示',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 「案内ひろば」AI統合分析のヒント
        _buildSupportHubPromptCard(
          context: context,
          iconColor: widget.iconColor,
          crossAppPrompts: [
            '服薬後に眠気やだるさが出た日の作業スピード・自立度スコアへの影響を教えて',
            '服薬が定時通り行われた日と遅れた日で、体調HPと連絡頻度がどう変わるか比較して',
            '主治医や看護師への定期報告用に、服薬状況と日中の様子（メモ）を要約レポートにして',
          ],
          singleAppPrompts: [
            '自発的に服用できている割合と、声かけが必要なタイミングを分析して',
            '特定の薬を服用した後の副作用（眠気・ふらつき等）の発生頻度と推移をまとめて',
            '服薬メモから拒薬傾向（拒否・吐き出し等）や要注意フラグの兆候がある利用者をリストアップして',
          ],
        ),
        const SizedBox(height: 12),

      ],
    );
  }

  Widget _buildSupportHubPromptCard({
    required BuildContext context,
    required Color iconColor,
    required List<String> crossAppPrompts,
    required List<String> singleAppPrompts,
  }) {
    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: iconColor.withValues(alpha: 0.25), width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.lightbulb_outline, color: Colors.amber.shade900, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '「案内ひろば」AI分析のヒント',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.blue.shade300),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.auto_awesome, size: 11, color: Colors.blue.shade800),
                            const SizedBox(width: 3),
                            Text(
                              'Gemini連携',
                              style: TextStyle(
                                color: Colors.blue.shade800,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'マスターアプリ「案内ひろば」のAIにこう聞いてみよう！（タップでコピー）',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.link, size: 15, color: iconColor),
                const SizedBox(width: 4),
                Text(
                  '他のデータと掛け合わせて分析',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...crossAppPrompts.map((prompt) => _buildPromptItem(context, prompt, iconColor)),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.search, size: 15, color: iconColor),
                const SizedBox(width: 4),
                Text(
                  'このアプリのデータを深掘り分析',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...singleAppPrompts.map((prompt) => _buildPromptItem(context, prompt, iconColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildPromptItem(BuildContext context, String prompt, Color iconColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Material(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            Clipboard.setData(ClipboardData(text: prompt));
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '質問文をコピーしました！「案内ひろば」で貼り付けて使えます',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFF1E293B),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1.0),
                  child: Icon(Icons.chat_bubble_outline, size: 14, color: iconColor),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    prompt,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.copy_rounded, size: 14, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 3. 機能編集・管理 タブ
// ==========================================
class _AppEditTab extends StatefulWidget {
  final Color iconColor;
  const _AppEditTab({required this.iconColor});

  @override
  State<_AppEditTab> createState() => _AppEditTabState();
}

class _AppEditTabState extends State<_AppEditTab> {
  final List<String> _drugSearchResults = [];
  final TextEditingController _searchController = TextEditingController();

  final List<String> _commonDrugsDatabase = [
    'ロキソニン (解熱鎮痛剤 / 1日3回まで)',
    'カロナール (穏やかな解熱鎮痛剤 / 1日4回まで)',
    'ムコスタ (胃粘膜保護薬 / 毎食後)',
    'アレグラ (抗アレルギー薬 / 朝・夕)',
    'マイスリー (睡眠導入剤 / 就寝前)',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _AdminSubHeader(iconColor: widget.iconColor),

        // 個人メニュー編集 (薬の追加登録)
        Card(
          color: Colors.white.withOpacity(0.9),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.add_box_outlined, color: widget.iconColor),
                    const SizedBox(width: 8),
                    const Text(
                      '新規処方薬の追加登録',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const TextField(
                  decoration: InputDecoration(
                    labelText: '薬の名前',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: '用法 (例: 朝食後、就寝前)',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: '数量 (例: 1錠)',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const TextField(
                  decoration: InputDecoration(
                    labelText: '服薬予定時刻 (例: 08:30, 18:30)',
                    prefixIcon: Icon(Icons.access_time),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00796B),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text(
                        '処方箋に薬を追加',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('新規薬を登録しました。')),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 処方期間の一括延長・一時停止
        Card(
          color: Colors.white.withOpacity(0.9),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.date_range_outlined, color: widget.iconColor),
                    const SizedBox(width: 8),
                    const Text(
                      '処方期間の一括延長・一時停止',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: '田中 太郎',
                  decoration: const InputDecoration(
                    labelText: '対象利用者を選択',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: const [
                    DropdownMenuItem(value: '田中 太郎', child: Text('田中 太郎')),
                    DropdownMenuItem(value: '佐藤 花子', child: Text('佐藤 花子')),
                    DropdownMenuItem(value: '鈴木 一郎', child: Text('鈴木 一郎')),
                  ],
                  onChanged: (val) {},
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.add_moderator, size: 16),
                        label: const Text('30日一括延長', style: TextStyle(fontSize: 11)),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('選択した利用者の全処方薬の期間を30日間一括延長しました。')),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                        ),
                        icon: const Icon(Icons.pause_circle_outline, size: 16),
                        label: const Text('服薬を一斉一時停止', style: TextStyle(fontSize: 11)),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('選択した利用者の全服薬スケジュールを一時停止しました。')),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 頓服薬の服用指示テンプレート設定
        Card(
          color: Colors.white.withOpacity(0.9),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.assignment_outlined, color: widget.iconColor),
                    const SizedBox(width: 8),
                    const Text(
                      '頓服薬「服用指示」テンプレート設定',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const TextField(
                  decoration: InputDecoration(
                    labelText: '新しいテンプレート指示 (例: 38.5℃以上の発熱時)',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const TextField(
                  decoration: InputDecoration(
                    labelText: '最低服用間隔 (例: 最低4時間あける)',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.iconColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('服用指示テンプレートを新規登録しました。')),
                        );
                      },
                      child: const Text('テンプレートを登録'),
                    ),
                  ],
                ),
                const Divider(),
                const Text('登録済みテンプレート:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('• 38.5℃以上の発熱時 (最低4時間あける)', style: TextStyle(fontSize: 12)),
                const Text('• 激しい頭痛・生理痛時 (1日3回まで)', style: TextStyle(fontSize: 12)),
                const Text('• 不眠・寝付けない時 (就寝前30分以内)', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 薬検索
        Card(
          color: Colors.white.withOpacity(0.9),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.search_outlined, color: widget.iconColor),
                    const SizedBox(width: 8),
                    const Text(
                      '標準薬データベース検索',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: '例：ロキソニン',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.iconColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _drugSearchResults.clear();
                          final query = _searchController.text.toLowerCase();
                          if (query.isNotEmpty) {
                            _drugSearchResults.addAll(_commonDrugsDatabase.where(
                                (d) => d.toLowerCase().contains(query)));
                          }
                        });
                      },
                      child: const Text('検索'),
                    ),
                  ],
                ),
                if (_drugSearchResults.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('【検索結果】', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  ..._drugSearchResults.map((res) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(res, style: const TextStyle(fontSize: 12, color: Colors.blueAccent)),
                      )),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 4. 外部出力・連携 タブ
// ==========================================
class _ExportTab extends StatefulWidget {
  final Color iconColor;
  const _ExportTab({required this.iconColor});

  @override
  State<_ExportTab> createState() => _ExportTabState();
}

class _ExportTabState extends State<_ExportTab> {
  bool _isChatNotificationActive = true;
  bool _isConditionSyncActive = true;
  String _selectedReportUser = '田中 太郎';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _AdminSubHeader(iconColor: widget.iconColor),

        // チャット連携、体調記録連携
        Card(
          color: Colors.white.withOpacity(0.9),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.sync_alt_outlined, color: widget.iconColor),
                    const SizedBox(width: 8),
                    const Text(
                      '外部アプリとのデータ連携',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('飲み忘れアラートを外部チャット(LINE)へ通知する', style: TextStyle(fontSize: 13)),
                  activeColor: widget.iconColor,
                  value: _isChatNotificationActive,
                  onChanged: (val) => setState(() => _isChatNotificationActive = val),
                ),
                SwitchListTile(
                  title: const Text('体調記録アプリ(energy_log)に服薬履歴を自動同期する', style: TextStyle(fontSize: 13)),
                  activeColor: widget.iconColor,
                  value: _isConditionSyncActive,
                  onChanged: (val) => setState(() => _isConditionSyncActive = val),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // データエクスポート (CSV, PDF)
        Card(
          color: Colors.white.withOpacity(0.9),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.download_for_offline_outlined, color: widget.iconColor),
                    const SizedBox(width: 8),
                    const Text(
                      '服薬データ & 報告書出力',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('出力対象者: ', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 12),
                    DropdownButton<String>(
                      value: _selectedReportUser,
                      dropdownColor: Colors.white,
                      style: TextStyle(color: widget.iconColor, fontWeight: FontWeight.bold),
                      items: <String>['田中 太郎', '佐藤 花子', '鈴木 一郎', '髙橋 美咲'].map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedReportUser = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: widget.iconColor,
                          side: BorderSide(color: widget.iconColor),
                        ),
                        icon: const Icon(Icons.file_present),
                        label: const Text('CSVで服薬データをエクスポート'),
                        onPressed: () => _showExportSuccess('CSV'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.iconColor,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text('服薬月次報告書 (PDF) を作成'),
                        onPressed: () => _showExportSuccess('PDF報告書'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showExportSuccess(String type) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: widget.iconColor,
        content: Text('$_selectedReportUser の服薬記録を $type 形式で出力しました。'),
      ),
    );
  }
}
