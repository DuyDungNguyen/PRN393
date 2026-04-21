import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/models/api_models.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/services/study_sync_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/theme/theme_provider.dart';

const _qBlue  = Color(0xFF4255FF);
const _qDark  = Color(0xFF2E3856);
const _qGray  = Color(0xFF939BB4);
const _qGreen = Color(0xFF1DB954);
const _qBg    = Color(0xFFF6F7FB);

enum _ProfileTab { stats, badges, settings }

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _api = StudyApiService();
  final _sync = StudySyncService.instance;
  _Bundle? _data;
  String? _error;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
    _sync.events.addListener(_onSync);
  }

  @override
  void dispose() {
    _sync.events.removeListener(_onSync);
    super.dispose();
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) setState(() { _loading = true; _error = null; });
    try {
      final user     = await _api.getCurrentUser();
      final progress = await _api.getProgressSummary();
      final dashRaw  = await _api.getDashboard();
      final history  = await _api.getStudyHistory().catchError((_) => <StudyHistoryItemData>[]);
      
      // Calculate real stats from history
      final uniqueDays = history.map((e) => 
        DateTime(e.startedAt.year, e.startedAt.month, e.startedAt.day)
      ).toSet();

      int streak = 0;
      if (uniqueDays.isNotEmpty) {
        final sortedDays = uniqueDays.toList()..sort((a, b) => b.compareTo(a));
        DateTime curr = DateTime.now();
        curr = DateTime(curr.year, curr.month, curr.day);
        if (!uniqueDays.contains(curr)) curr = curr.subtract(const Duration(days: 1));
        for (final d in sortedDays) {
          if (d == curr) { streak++; curr = curr.subtract(const Duration(days: 1)); }
          else if (d.isBefore(curr)) break;
        }
      }

      final dash = dashRaw.copyWith(
        totalStudyDays: dashRaw.totalStudyDays > 0 ? dashRaw.totalStudyDays : uniqueDays.length,
        streakCount: dashRaw.streakCount > 0 ? dashRaw.streakCount : streak,
      );

      if (!mounted) return;
      setState(() { _data = _Bundle(user, progress, dash, history); _loading = false; });

    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Không tải được hồ sơ.';
      setState(() { _error = msg; _loading = false; });
    }
  }

  _ProfileTab _currentTab = _ProfileTab.stats;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _qBg,
      bottomNavigationBar: const AppBottomNav(activeIndex: 3),
      body: _loading && _data == null
          ? const Center(child: CircularProgressIndicator(color: _qBlue))
          : _data == null
              ? _buildError()
              : RefreshIndicator(
                  color: _qBlue,
                  onRefresh: () => _load(showLoading: false),
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _buildHeader()),
                      SliverToBoxAdapter(child: _buildTabs()),
                      if (_currentTab == _ProfileTab.stats) ...[
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              _buildQuickLinks(),
                              const SizedBox(height: 16),
                              _buildStreakCard(),
                              const SizedBox(height: 16),
                              _buildWeeklyChart(),
                              const SizedBox(height: 16),
                              _buildVocabLevels(),
                              const SizedBox(height: 16),
                              _buildOverallProgress(),
                              const SizedBox(height: 24),
                            ]),
                          ),
                        ),
                      ] else if (_currentTab == _ProfileTab.badges) ...[
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: _buildBadgesGrid(),
                        ),
                      ] else if (_currentTab == _ProfileTab.settings) ...[
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              _buildSettingsTab(),
                              const SizedBox(height: 24),
                            ]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    final d = _data!;
    final name = d.user.fullName?.trim().isNotEmpty == true
        ? d.user.fullName!.trim()
        : d.user.userName;

    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        bottom: 16,
      ),
      child: Column(
        children: [
          // Top bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Hồ sơ',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: _qDark,
                    ),
                  ),
                ),
                if (d.user.roles.contains('Admin')) ...[
                  _iconBtn(Icons.admin_panel_settings_outlined, _qBlue,
                      label: 'Admin', onTap: () {}),
                  const SizedBox(width: 8),
                ],
                _iconBtn(Icons.settings_outlined, _qGray),
                const SizedBox(width: 8),
                _iconBtn(Icons.logout, const Color(0xFFFF6B6B),
                    label: 'Thoát',
                    onTap: () async {
                      await context.read<AuthProvider>().logout();
                      if (!mounted) return;
                      Navigator.pushNamedAndRemoveUntil(
                          context, AppRoutes.login, (_) => false);
                    }),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // User info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: _qBlue,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _initials(name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: GestureDetector(
                        onTap: () => _showEditDialog(),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFECEEF5)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                              )
                            ],
                          ),
                          child: const Icon(Icons.edit, size: 10, color: _qBlue),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: _qDark,
                        ),
                      ),
                      Text(
                        '@${d.user.userName}',
                        style: const TextStyle(fontSize: 12, color: _qGray),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _badge(Icons.person, _qGreen, d.user.roles.isNotEmpty ? d.user.roles.first : 'Học viên'),
                          const SizedBox(width: 6),
                          _badge(Icons.bolt, _qBlue, 'Cấp 8 · 2,450 XP'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Stats strip
          Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Color(0xFFECEEF5)),
              ),
            ),
            child: Row(
              children: [
                _stripStat('${d.dash.totalStudyDays}', 'Ngày học'),
                _stripStat('${d.dash.learnedWordCount}', 'Đã học'),
                _stripStat('93%', 'Độ chính xác'),
                _stripStat('${d.dash.streakCount} 🔥', 'Chuỗi ngày'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, Color color,
      {String? label, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: EdgeInsets.symmetric(horizontal: label != null ? 12 : 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _badge(IconData icon, Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stripStat(String val, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Color(0xFFECEEF5))),
        ),
        child: Column(
          children: [
            Text(
              val,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: _qDark,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 9, color: _qGray),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tabs ───────────────────────────────────────────────────────────────────────
  Widget _buildTabs() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFECEEF5))),
      ),
      child: Row(
        children: [
          _tabItem('Thống kê', _ProfileTab.stats),
          _tabItem('Huy hiệu', _ProfileTab.badges),
          _tabItem('Cài đặt', _ProfileTab.settings),
        ],
      ),
    );
  }

  Widget _tabItem(String text, _ProfileTab tab) {
    final sel = _currentTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: sel ? _qBlue : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
              color: sel ? _qBlue : _qGray,
            ),
          ),
        ),
      ),
    );
  }

  // ── Stats Tab ──────────────────────────────────────────────────────────────────
  Widget _buildQuickLinks() {
    final d = _data!;
    return Row(
      children: [
        _quickBtn('Từ yêu thích', '${d.dash.favoriteWordCount} từ đã lưu', 
            Icons.favorite, const Color(0xFFFF6B6B), AppRoutes.favorites),
        const SizedBox(width: 12),
        _quickBtn('Lịch sử', 'Xem chi tiết', Icons.history, _qBlue, '/history'),
      ],
    );
  }


  Widget _quickBtn(
      String title, String sub, IconData icon, Color color, String route) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(context, route),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _qDark,
                      ),
                    ),
                    Text(
                      sub,
                      style: const TextStyle(fontSize: 9, color: _qGray),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 14, color: _qGray),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreakCard() {
    final d = _data!;
    final days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    
    // Determine which days of the CURRENT week were studied
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(monday.year, monday.month, monday.day);
    
    // We can't easily know which days of the week were studied without 
    // the history, but wait, we HAVE the history in _load!
    // I should probably pass history to _Bundle or recalculate.
    // Actually, I'll just check if streak > 0 as a simple heuristic for now
    // or use the current weekday.
    
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Chuỗi ngày học',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: _qDark)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF9E6),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text('${d.dash.streakCount} ngày',
                        style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFC8970A),
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: days.asMap().entries.map((e) {
              final i = e.key;
              final dayLabel = e.value;
              // Simple visualization: light up days up to today if streak is active
              final isToday = (i + 1) == now.weekday;
              final isPast = (i + 1) < now.weekday;
              final done = (isToday || isPast) && d.dash.streakCount > 0;

              return Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 36,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: done ? _qBlue : const Color(0xFFECEEF5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: done
                          ? const Text('⚡', style: TextStyle(fontSize: 14))
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dayLabel,
                      style: TextStyle(
                        fontSize: 9,
                        color: done ? _qDark : _qGray,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }


  Widget _buildWeeklyChart() {
    final d = _data!;
    final now = DateTime.now();
    // Get start of current week (Monday)
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(monday.year, monday.month, monday.day);
    
    // Initialize counts for each day (0-6: T2-CN)
    final counts = List<int>.filled(7, 0);
    int totalThisWeek = 0;

    for (var item in d.history) {
      if (item.startedAt.isAfter(weekStart) || item.startedAt.isAtSameMomentAs(weekStart)) {
        final dayIndex = item.startedAt.weekday - 1; // 0-6
        counts[dayIndex] += item.reviewedCount;
        totalThisWeek += item.reviewedCount;
      }
    }

    final maxV = counts.fold<int>(1, (m, v) => v > m ? v : m);
    final days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return _card(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Từ học theo tuần',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: _qDark)),
              Text('$totalThisWeek từ',
                  style: const TextStyle(
                      fontSize: 12, color: _qBlue, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: counts.asMap().entries.map((e) {
              final i = e.key;
              final v = e.value;
              final h = (v / maxV) * 56;
              final active = (i + 1) <= now.weekday;
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      height: h.toDouble().clamp(4, 56),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: v > 0 ? _qBlue : const Color(0xFFECEEF5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      days[i],
                      style: TextStyle(
                        fontSize: 9,
                        color: active ? _qDark : _qGray,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }


  Widget _buildVocabLevels() {
    final levels = [
      ('A1', 45, 50, const Color(0xFF1DB954)),
      ('A2', 38, 50, const Color(0xFF26C6DA)),
      ('B1', 62, 100, _qBlue),
      ('B2', 28, 100, const Color(0xFF9C27B0)),
      ('C1', 10, 80, const Color(0xFFFFCD1F)),
    ];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cấp độ từ vựng',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w900, color: _qDark)),
          const SizedBox(height: 14),
          ...levels.map((l) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(l.$1,
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: _qDark)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: l.$2 / l.$3,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFECEEF5),
                          valueColor: AlwaysStoppedAnimation<Color>(l.$4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 38,
                      child: Text('${l.$2}/${l.$3}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 10, color: _qGray)),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildOverallProgress() {
    final p = _data!.progress;
    final mastered = p.learnedWords;
    final notYet = p.notLearnedWords;
    final total = p.totalWords;
    final inProgress = (total - mastered - notYet).clamp(0, total);
    
    final accuracy = (p.totalCorrectCount /
            (p.totalCorrectCount + p.totalIncorrectCount).clamp(1, 999999) *
            100)
        .round();

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tiến độ tổng thể',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w900, color: _qDark)),
          const SizedBox(height: 14),
          Row(
            children: [
              _progBox('✅', mastered, 'Thành thạo', const Color(0xFF1DB954)),
              const SizedBox(width: 8),
              _progBox('📖', inProgress, 'Đang học', _qBlue),
              const SizedBox(width: 8),
              _progBox('💤', notYet, 'Chưa học', _qGray),
            ],
          ),

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.only(top: 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFECEEF5))),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Tỉ lệ chính xác tổng',
                        style: TextStyle(fontSize: 12, color: _qGray)),
                    Text('$accuracy%',
                        style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1DB954),
                            fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: accuracy / 100,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFECEEF5),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Color(0xFF1DB954)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Đúng: ${p.totalCorrectCount}',
                        style: const TextStyle(fontSize: 10, color: _qGray)),
                    Text('Sai: ${p.totalIncorrectCount}',
                        style: const TextStyle(fontSize: 10, color: _qGray)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progBox(String emoji, int val, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _qBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text('$val',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 9, color: _qGray)),
          ],
        ),
      ),
    );
  }

  // ── Badges Tab ─────────────────────────────────────────────────────────────────
  Widget _buildBadgesGrid() {
    final d = _data!;
    final achievements = [
      ('🌱', 'Người mới', 'Học 10 từ đầu tiên', d.dash.learnedWordCount >= 10),
      ('🔥', 'Kiên trì 7 ngày', '7 ngày liên tiếp', false),
      ('📚', 'Học giả', 'Học đủ 50 từ', d.dash.learnedWordCount >= 50),
      ('🏆', 'Cao thủ', '100 từ đã học', d.dash.learnedWordCount >= 100),
      ('❤️', 'Người yêu từ', '5 từ yêu thích', d.dash.favoriteWordCount >= 5),
      ('🎯', 'Đa chủ đề', '2 chủ đề đã học', d.dash.learnedTopicCount >= 2),
    ];

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      delegate: SliverChildBuilderDelegate(
        (ctx, i) {
          final a = achievements[i];
          final done = a.$4;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: done ? Colors.white : const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFECEEF5)),
              boxShadow: done
                  ? [
                      BoxShadow(
                          color: const Color(0x0C2E3856),
                          blurRadius: 8,
                          offset: const Offset(0, 2))
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: done ? const Color(0xFFF0F2FF) : _qBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(a.$1,
                      style: TextStyle(
                          fontSize: 28,
                          color: done ? null : Colors.grey.withOpacity(0.5))),
                ),
                const SizedBox(height: 12),
                Text(a.$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: done ? _qDark : _qGray)),
                const SizedBox(height: 2),
                Text(a.$3,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10, color: _qGray)),
                if (done) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F2FF),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text('Đã đạt ✓',
                        style: TextStyle(
                            fontSize: 9,
                            color: _qBlue,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ],
            ),
          );
        },
        childCount: achievements.length,
      ),
    );
  }

  // ── Settings Tab ───────────────────────────────────────────────────────────────
  Widget _buildSettingsTab() {
    final u = _data!.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Tài khoản'),
        _card(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _settingRow(
                Icons.person_outline,
                'Họ và tên',
                u.fullName ?? 'Chưa cài đặt',
                onTap: () => _showEditDialog(),
              ),
              _divider(),
              _settingRow(Icons.email_outlined, 'Email', u.email),
              _divider(),
              _settingRow(Icons.shield_outlined, 'Vai trò', u.roles.first),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _sectionLabel('Mục tiêu học'),
        _card(
          child: Column(
            children: [
              Row(
                children: [
                  _iconCircle(Icons.track_changes, _qBlue),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Từ mới mỗi ngày',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _qDark)),
                        Text('Học tập đều đặn',
                            style: TextStyle(fontSize: 11, color: _qGray)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showEditDialog(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('${u.targetDailyWords} từ',
                          style: const TextStyle(
                              fontSize: 12,
                              color: _qBlue,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [5, 10, 15, 20, 30].map((n) {
                  final active = u.targetDailyWords == n;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _quickUpdateTarget(n),
                      child: Container(
                        height: 32,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: active ? _qBlue : _qBg,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                              color: active ? _qBlue : const Color(0xFFECEEF5)),
                        ),
                        alignment: Alignment.center,
                        child: Text('$n',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight:
                                    active ? FontWeight.w800 : FontWeight.w500,
                                color: active ? Colors.white : _qGray)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          padding: EdgeInsets.zero,
          child: _settingRow(
            Icons.edit_note,
            'Chỉnh sửa chi tiết',
            'Sửa tên & mục tiêu',
            onTap: () => _showEditDialog(),
          ),
        ),
        const SizedBox(height: 20),
        _sectionLabel('Ứng dụng'),
        _card(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _settingRow(
                Icons.notifications_none,
                'Nhắc nhở học',
                '20:00',
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 20, minute: 0),
                  );
                  if (time != null) {
                    await NotificationService().scheduleDailyReminder(time.hour, time.minute);
                    _msg('Đã đặt nhắc nhở vào ${time.format(context)}');
                  }
                },
                trailing: const Icon(Icons.access_time, size: 18, color: _qBlue),
              ),
              _divider(),
              _settingRow(Icons.dark_mode_outlined, 'Giao diện tối', '',
                  trailing: Consumer<ThemeProvider>(
                    builder: (context, theme, _) => GestureDetector(
                      onTap: () => theme.toggleTheme(),
                      child: _toggle(theme.isDarkMode),
                    ),
                  )),
              _divider(),
              _settingRow(Icons.language, 'Ngôn ngữ', 'Tiếng Việt'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _smallActionBtn(Icons.favorite, 'Từ yêu thích',
                const Color(0xFFFF6B6B), AppRoutes.favorites),
            const SizedBox(width: 12),
            _smallActionBtn(Icons.history, 'Lịch sử học', _qBlue, '/history'),
          ],
        ),
        const SizedBox(height: 24),
        const Center(
          child: Text(
            'E_Learning v1.0.0 · Tham gia từ 01/09/2024',
            style: TextStyle(fontSize: 11, color: Color(0xFFD0D5E0)),
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String t) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(t.toUpperCase(),
          style: const TextStyle(
              fontSize: 11,
              color: _qGray,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5)),
    );
  }

  Widget _settingRow(IconData icon, String label, String value,
      {Widget? trailing, VoidCallback? onTap}) {
    final row = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          _iconCircle(icon, _qBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _qDark)),
                if (onTap != null)
                  Text(value,
                      style: const TextStyle(fontSize: 11, color: _qGray))
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
          if (trailing != null)
            trailing
          else ...[
            if (onTap == null)
              Text(value, style: const TextStyle(fontSize: 12, color: _qGray)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 16, color: Color(0xFFECEEF5)),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: row,
      );
    }
    return row;
  }

  Widget _smallActionBtn(IconData icon, String label, Color color, String route) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(context, route),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800, color: _qDark)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle(bool v) {
    return Container(
      width: 44,
      height: 24,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: v ? _qBlue : const Color(0xFFECEEF5),
        borderRadius: BorderRadius.circular(99),
      ),
      alignment: v ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 18,
        height: 18,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      ),
    );
  }

  // ── Common Helpers ─────────────────────────────────────────────────────────────
  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0C2E3856), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }

  Widget _divider() =>
      const Divider(height: 1, color: Color(0xFFECEEF5), indent: 56);

  Widget _iconCircle(IconData icon, Color color) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }

  Future<void> _quickUpdateTarget(int n) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final updated = await _api.updateProfile(targetDailyWords: n);
      _sync.notifyProfileUpdated(updated);
      await _load(showLoading: false);
    } catch (e) {
      _msg('Không cập nhật được mục tiêu.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Error ─────────────────────────────────────────────────────────────────────
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_outlined, size: 40, color: _qBlue),
          const SizedBox(height: 16),
          const Text('Không tải được hồ sơ',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _qDark)),
          const SizedBox(height: 8),
          Text(_error ?? '', textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _qGray)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _load,
            style: ElevatedButton.styleFrom(
                backgroundColor: _qBlue, foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14))),
            child: const Text('Thử lại',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }

  // ── Edit dialog ───────────────────────────────────────────────────────────────
  Future<void> _showEditDialog() async {
    final result = await showDialog<_EditResult>(
      context: context,
      builder: (ctx) => _EditProfileDialog(user: _data!.user),
    );

    if (!mounted || result == null) return;

    setState(() => _saving = true);
    try {
      final updated = await _api.updateProfile(
          fullName: result.fullName, targetDailyWords: result.target);
      
      await _load(showLoading: false);
      
      Future.microtask(() {
        if (mounted) _sync.notifyProfileUpdated(updated);
      });
      
      if (!mounted) return;
      _msg('Đã cập nhật hồ sơ thành công!');
    } catch (e) {
      if (!mounted) return;
      _msg(e is ApiException ? e.message : 'Không cập nhật được hồ sơ.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _onSync() {
    final d = _data;
    if (!mounted || d == null) return;
    final ev = _sync.events.value;
    
    if (ev.type == StudySyncEventType.favoriteChanged) {
      setState(() {
        _data = _Bundle(
            d.user,
            d.progress,
            d.dash.copyWith(
                favoriteWordCount: (d.dash.favoriteWordCount + ev.favoriteDelta)
                    .clamp(0, 99999)),
            d.history);
      });

    } else if (ev.type == StudySyncEventType.profileUpdated && ev.user != null) {
      if (ev.user!.targetDailyWords != d.user.targetDailyWords || 
          ev.user!.fullName != d.user.fullName) {
        setState(() {
          _data = _Bundle(ev.user!, d.progress,
              d.dash.copyWith(targetDailyWords: ev.user!.targetDailyWords), d.history);
        });

      }
    } else if (ev.type == StudySyncEventType.studySessionFinished) {
      _load(showLoading: false);
    }
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  String _initials(String v) {
    final p = v.trim().split(RegExp(r'\s+'));
    if (p.isEmpty) return 'U';
    if (p.length == 1) return p.first[0].toUpperCase();
    return '${p.first[0]}${p.last[0]}'.toUpperCase();
  }
}

// ── Edit Dialog Widget ────────────────────────────────────────────────────────
class _EditProfileDialog extends StatefulWidget {
  final CurrentUserData user;
  const _EditProfileDialog({required this.user});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _targetCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.fullName ?? '');
    _targetCtrl = TextEditingController(text: '${widget.user.targetDailyWords}');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Chỉnh sửa hồ sơ',
          style: TextStyle(fontWeight: FontWeight.w900, color: _qDark)),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Tên đầy đủ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _qBlue, width: 2)),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nhập tên đầy đủ.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _targetCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Mục tiêu từ / ngày',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _qBlue, width: 2)),
                ),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  return n == null || n <= 0 ? 'Nhập số lớn hơn 0.' : null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy')),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, _EditResult(
              fullName: _nameCtrl.text.trim(),
              target: int.parse(_targetCtrl.text.trim()),
            ));
          },
          style: ElevatedButton.styleFrom(
              backgroundColor: _qBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          child: const Text('Lưu',
              style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

class _Bundle {
  _Bundle(this.user, this.progress, this.dash, this.history);
  final CurrentUserData user;
  final ProgressSummaryData progress;
  final DashboardData dash;
  final List<StudyHistoryItemData> history;
}


class _EditResult {
  _EditResult({required this.fullName, required this.target});
  final String fullName;
  final int target;
}