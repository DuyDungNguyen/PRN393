
// lib/features/home/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/models/api_models.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/services/study_sync_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/widgets/app_bottom_nav.dart';

// ── Design tokens ──────────────────────────────────────────────────────────────
const _qBlue   = Color(0xFF4255FF);
const _qDark   = Color(0xFF2E3856);
const _qGray   = Color(0xFF939BB4);
const _qYellow = Color(0xFFFFCD1F);
const _qBg     = Color(0xFFF6F7FB);
const _qRed    = Color(0xFFFF6B6B);
const _qGreen  = Color(0xFF1DB954);

// ── HomeScreen ─────────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _studyApiService  = StudyApiService();
  final _studySyncService = StudySyncService.instance;

  late Future<HomeOverviewData> _homeFuture;
  HomeOverviewData? _homeData;
  bool _notifOpen = false;

  // Chế độ học — dùng topicId của topic đầu tiên trong danh sách
  static const _studyModes = [
    _ModeItem('📇', 'Thẻ học',   'Flashcard', 'flashcard'),
    _ModeItem('📝', 'Làm Test',  'Kiểm tra',  'quiz'),
    _ModeItem('🧩', 'Ghép đôi',  'Match',     'match'),
    _ModeItem('✏️', 'Gõ đáp án', 'Write',     'write'),
  ];

  static const _modeBg = [
    Color(0xFFF0F2FF),
    Color(0xFFFFF9E6),
    Color(0xFFF0FFF4),
    Color(0xFFFFF0F0),
  ];

  static const _modeColor = [_qBlue, Color(0xFFC8970A), _qGreen, _qRed];

  @override
  void initState() {
    super.initState();
    _homeFuture = _studyApiService.fetchHomeOverview();
    _studySyncService.events.addListener(_handleSyncEvent);
  }

  @override
  void dispose() {
    _studySyncService.events.removeListener(_handleSyncEvent);
    super.dispose();
  }

  void _handleSyncEvent() {
    final ev = _studySyncService.events.value;
    final d  = _homeData;
    if (!mounted || d == null) return;

    if (ev.type == StudySyncEventType.favoriteChanged) {
      setState(() {
        _homeData = d.copyWith(
          dashboard: d.dashboard.copyWith(
            favoriteWordCount: (d.dashboard.favoriteWordCount + ev.favoriteDelta).clamp(0, 999999),
          ),
        );
      });
    } else if (ev.type == StudySyncEventType.profileUpdated && ev.user != null) {
      setState(() {
        _homeData = d.copyWith(currentUser: ev.user!);
      });
    } else if (ev.type == StudySyncEventType.studySessionFinished) {
      final future = _studyApiService.fetchHomeOverview();
      setState(() => _homeFuture = future);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _qBg,
      bottomNavigationBar: const AppBottomNav(activeIndex: 0),
      body: FutureBuilder<HomeOverviewData>(
        future: _homeFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done && _homeData == null) {
            return const Center(
              child: CircularProgressIndicator(color: _qBlue),
            );
          }
          if (snap.hasError && _homeData == null) {
            return _buildErrorState(snap.error);
          }

          final data = snap.data ?? _homeData!;
          _homeData = data;

          return RefreshIndicator(
            color: _qBlue,
            onRefresh: () async {
              final f = _studyApiService.fetchHomeOverview();
              setState(() => _homeFuture = f);
              await f;
            },
            child: Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    // ── Sticky header ──────────────────────────────────────
                    SliverToBoxAdapter(child: _buildHeader(data.currentUser)),

                    // ── Notification panel ─────────────────────────────────
                    if (_notifOpen)
                      SliverToBoxAdapter(child: _buildNotifPanel()),

                    // ── Streak banner ──────────────────────────────────────
                    SliverToBoxAdapter(
                        child: _buildStreakBanner(data.dashboard)),

                    // ── Daily goal ─────────────────────────────────────────
                    SliverToBoxAdapter(
                        child: _buildDailyGoal(data.dashboard)),

                    // ── Vocabulary progress ────────────────────────────────
                    SliverToBoxAdapter(
                        child: _buildVocabProgress(data.progressSummary)),

                    // ── Quick actions ──────────────────────────────────────
                    SliverToBoxAdapter(
                        child: _buildQuickActions(data.dashboard)),

                    // ── Study modes ────────────────────────────────────────
                    SliverToBoxAdapter(
                        child: _buildStudyModes(data.topics)),

                    // ── Recent topics ──────────────────────────────────────
                    SliverToBoxAdapter(
                        child: _buildRecentTopics(data.topics)),

                    // ── Latest quiz ────────────────────────────────────────
                    if (data.dashboard.latestQuiz != null)
                      SliverToBoxAdapter(
                          child:
                              _buildLatestQuiz(data.dashboard.latestQuiz!)),

                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader(CurrentUserData user) {
    final isLoggedIn = context.read<AuthProvider>().isLoggedIn;

    if (!isLoggedIn) {
      return Container(
        color: Colors.white,
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 12,
          left: 20,
          right: 20,
          bottom: 16,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chào mừng đến với E-Learning 👋',
                    style: TextStyle(fontSize: 12, color: _qGray),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Bắt đầu học ngay!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: _qDark,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
                  style: TextButton.styleFrom(
                    foregroundColor: _qBlue,
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  child: const Text('Đăng nhập'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _qBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Đăng ký', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final name = user.fullName?.trim().isNotEmpty == true
        ? user.fullName!.trim()
        : user.userName;
    final first = name.split(' ').first;

    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 20,
        right: 20,
        bottom: 16,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chào mừng trở lại 👋',
                  style: TextStyle(fontSize: 12, color: _qGray),
                ),
                const SizedBox(height: 2),
                Text(
                  'Xin chào, $first!',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _qDark,
                  ),
                ),
              ],
            ),
          ),
          // Bell
          GestureDetector(
            onTap: () => setState(() => _notifOpen = !_notifOpen),
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _notifOpen
                      ? const Color(0xFFF0F2FF)
                      : _qBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _notifOpen
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                  size: 20,
                  color: _notifOpen ? _qBlue : _qDark,
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: _qRed,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          // Plus → Topics
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.topics),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _qBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Notification panel ─────────────────────────────────────────────────────
  Widget _buildNotifPanel() {
    const items = [
      _NotifItem('🔥', 'Bạn có chuỗi học liên tiếp!',         'Vừa xong',    true),
      _NotifItem('🎯', 'Đã đạt mục tiêu hôm qua!',            '1 giờ trước', true),
      _NotifItem('📚', 'Chủ đề mới vừa được thêm vào hệ thống','Hôm qua',     false),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A2E3856),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Title row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                const Text(
                  '🔔 Thông báo',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _qDark,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _notifOpen = false),
                  child: const Text(
                    'Đánh dấu đã đọc',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _qBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFECEEF5)),
          ...items.asMap().entries.map((e) {
            final i = e.key;
            final n = e.value;
            return Container(
              decoration: BoxDecoration(
                color: n.unread
                    ? const Color(0xFFFAFBFF)
                    : Colors.white,
                border: i < items.length - 1
                    ? const Border(
                        bottom: BorderSide(color: Color(0xFFF6F7FB)))
                    : null,
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.emoji,
                      style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.text,
                          style: TextStyle(
                            fontSize: 12,
                            color: _qDark,
                            fontWeight: n.unread
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          n.time,
                          style: const TextStyle(
                              fontSize: 10, color: _qGray),
                        ),
                      ],
                    ),
                  ),
                  if (n.unread)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 4, left: 8),
                      decoration: const BoxDecoration(
                        color: _qBlue,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Streak banner ──────────────────────────────────────────────────────────
  Widget _buildStreakBanner(DashboardData dashboard) {
    final now = DateTime.now();
    final days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final streakDays = dashboard.streakCount;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: _qDark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _qYellow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🔥', style: TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        streakDays > 0 ? '$streakDays ngày liên tiếp!' : 'Bắt đầu chuỗi học!',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        streakDays > 0 ? 'Tuyệt vời! Hãy duy trì phong độ nhé' : 'Học hôm nay để bắt đầu chuỗi lửa nhé',
                        style: const TextStyle(
                          color: Color(0x8CFFFFFF),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    if (context.read<AuthProvider>().isLoggedIn) {
                      final topics = _homeData?.topics ?? [];
                      final id = topics.isNotEmpty ? topics.first.topicId : '1';
                      Navigator.pushNamed(context, '/flashcard/$id');
                    } else {
                      Navigator.pushNamed(context, AppRoutes.login);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: _qYellow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Học ngay',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _qDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Day dots
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: days.asMap().entries.map((e) {
                final i = e.key;
                final isToday = (i + 1) == now.weekday;
                final isPast = (i + 1) < now.weekday;
                final done = (isToday || isPast) && streakDays > 0;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: done ? _qYellow : Colors.white.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          done ? '⚡' : '?',
                          style: TextStyle(
                            fontSize: done ? 13 : 10,
                            color: done ? null : const Color(0xFF666666),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: done ? _qYellow : const Color(0xFF666666),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }


  // ── Daily goal ─────────────────────────────────────────────────────────────
  Widget _buildDailyGoal(DashboardData dashboard) {
    final target  = dashboard.targetDailyWords;
    final done    = dashboard.todayStudiedWordCount;
    final percent = target == 0
        ? 0.0
        : (done / target).clamp(0.0, 1.0).toDouble();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.track_changes,
                  size: 16, color: _qBlue),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Mục tiêu hôm nay',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _qDark,
                  ),
                ),
              ),
              Text(
                '$done / $target từ',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _qBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 8,
              backgroundColor: const Color(0xFFECEEF5),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(_qBlue),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Còn ${target - done} từ nữa để đạt mục tiêu hôm nay',
              style: const TextStyle(fontSize: 11, color: _qGray),
            ),
          ),
        ],
      ),
    );
  }

  // ── Vocabulary progress ────────────────────────────────────────────────────
  Widget _buildVocabProgress(ProgressSummaryData progress) {
    final total   = progress.totalWords;
    final learned = progress.learnedWords;
    final notYet  = progress.notLearnedWords;
    final inProg  = (total - learned - notYet).clamp(0, total);

    final attempts =
        progress.totalCorrectCount + progress.totalIncorrectCount;
    final accuracy = attempts == 0
        ? 0
        : ((progress.totalCorrectCount / attempts) * 100).round();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.trending_up,
                  size: 16, color: _qBlue),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Tiến độ từ vựng',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _qDark,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.profile),
                child: const Text(
                  'Chi tiết →',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _qBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Stacked bar
          if (total > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    Flexible(
                      flex: learned,
                      child: Container(color: _qGreen),
                    ),
                    Flexible(
                      flex: inProg,
                      child: Container(color: _qBlue),
                    ),
                    Flexible(
                      flex: notYet,
                      child: Container(
                          color: const Color(0xFFECEEF5)),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          // Legend
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _legendItem('Thành thạo', learned, _qGreen),
              _legendItem('Đang học',   inProg,  _qBlue),
              _legendItem('Chưa học',   notYet,  _qGray),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFECEEF5)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tỉ lệ chính xác',
                style: TextStyle(fontSize: 11, color: _qGray),
              ),
              Text(
                '$accuracy%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _qGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(String label, int value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 4),
        Text('$label: ',
            style: const TextStyle(fontSize: 11, color: _qGray)),
        Text('$value',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            )),
      ],
    );
  }

  // ── Quick actions ──────────────────────────────────────────────────────────
  Widget _buildQuickActions(DashboardData dashboard) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _quickCard(
              icon: Icons.favorite,
              iconColor: _qRed,
              label: 'Yêu thích',
              sub: '${dashboard.favoriteWordCount} từ',
              bg: const Color(0xFFFFF0F0),
              border: const Color(0xFFFECACA),
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.favorites),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _quickCard(
              icon: Icons.history,
              iconColor: _qBlue,
              label: 'Lịch sử',
              sub: 'Phiên gần đây',
              bg: const Color(0xFFF0F2FF),
              border: const Color(0xFFC7CFFE),
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.history),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String sub,
    required Color bg,
    required Color border,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        if (context.read<AuthProvider>().isLoggedIn) {
          onTap();
        } else {
          Navigator.pushNamed(context, AppRoutes.login);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _qDark,
              ),
            ),
            const Spacer(),
            Text(sub,
                style: const TextStyle(
                    fontSize: 10, color: _qGray)),
          ],
        ),
      ),
    );
  }

  // ── Study modes ────────────────────────────────────────────────────────────
  Widget _buildStudyModes(List<TopicSummaryData> topics) {
    final topicId =
        topics.isNotEmpty ? topics.first.topicId.toString() : '1';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chế độ học',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: _qDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: _studyModes.asMap().entries.map((e) {
              final i = e.key;
              final m = e.value;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (context.read<AuthProvider>().isLoggedIn) {
                      Navigator.pushNamed(context, '/${m.route}/$topicId');
                    } else {
                      Navigator.pushNamed(context, AppRoutes.login);
                    }
                  },
                  child: Container(
                    margin: EdgeInsets.only(
                        right: i < _studyModes.length - 1 ? 6 : 0),
                    padding:
                        const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _modeBg[i],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(m.emoji,
                            style: const TextStyle(fontSize: 22)),
                        const SizedBox(height: 6),
                        Text(
                          m.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _modeColor[i],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          m.sub,
                          style: const TextStyle(
                              fontSize: 9, color: _qGray),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Recent topics ──────────────────────────────────────────────────────────
  Widget _buildRecentTopics(List<TopicSummaryData> topics) {
    final shown = topics.take(3).toList();
    if (shown.isEmpty) return const SizedBox.shrink();

    final topicColors = [_qBlue, _qRed, const Color(0xFF26C6DA)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Học gần đây',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _qDark,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.topics),
                child: const Row(
                  children: [
                    Text(
                      'Xem tất cả',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _qBlue,
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        size: 14, color: _qBlue),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...shown.asMap().entries.map((e) {
            final i     = e.key;
            final topic = e.value;
            final color = topicColors[i % topicColors.length];
            final pct   = (topic.completionRate / 100)
                .clamp(0.0, 1.0)
                .toDouble();

            return GestureDetector(
              onTap: () {
                if (context.read<AuthProvider>().isLoggedIn) {
                  Navigator.pushNamed(context, '/topics/${topic.topicId}');
                } else {
                  Navigator.pushNamed(context, AppRoutes.login);
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x102E3856),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Color top bar
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(18)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      topic.topicName,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: _qDark,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${topic.wordCount} thuật ngữ · ${topic.learnedWords} đã học',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _qGray,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Play button
                              GestureDetector(
                                onTap: () {
                                  if (context.read<AuthProvider>().isLoggedIn) {
                                    Navigator.pushNamed(context, '/flashcard/${topic.topicId}');
                                  } else {
                                    Navigator.pushNamed(context, AppRoutes.login);
                                  }
                                },
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.play_arrow,
                                      size: 18, color: color),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: pct,
                                    minHeight: 5,
                                    backgroundColor:
                                        const Color(0xFFECEEF5),
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                            color),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(pct * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _qGray,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Latest quiz ────────────────────────────────────────────────────────────
  Widget _buildLatestQuiz(LatestQuizResultData quiz) {
    final score = quiz.score?.toStringAsFixed(1) ?? '--';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bài kiểm tra gần nhất',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: _qDark,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FE),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6D8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.fact_check_outlined,
                      color: _qYellow),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quiz.quizTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _qDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${quiz.correctAnswers}/${quiz.totalQuestions} đúng · điểm $score',
                        style: const TextStyle(
                            fontSize: 12, color: _qGray),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Error state ────────────────────────────────────────────────────────────
  Widget _buildErrorState(Object? error) {
    final apiError       = error is ApiException ? error : null;
    final isUnauthorized = apiError?.isUnauthorized ?? false;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2FF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.cloud_off_outlined,
                  size: 36, color: _qBlue),
            ),
            const SizedBox(height: 16),
            Text(
              isUnauthorized
                  ? 'Phiên đăng nhập hết hạn'
                  : 'Không tải được dữ liệu',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _qDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isUnauthorized
                  ? 'Vui lòng đăng nhập lại để tiếp tục.'
                  : 'Kiểm tra kết nối mạng và thử lại.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _qGray),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                final f = _studyApiService.fetchHomeOverview();
                setState(() {
                  _homeFuture = f;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _qBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Thử lại',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Profile Bundle ─────────────────────────────────────────────────────────────
class _ModeItem {
  final String emoji;
  final String title;
  final String label;
  final String sub;
  final String route;
  const _ModeItem(this.emoji, this.title, this.label, this.route, {this.sub = 'Bắt đầu'});
}

class _NotifItem {
  final String emoji;
  final String text;
  final String time;
  final bool unread;
  const _NotifItem(this.emoji, this.text, this.time, this.unread);
}