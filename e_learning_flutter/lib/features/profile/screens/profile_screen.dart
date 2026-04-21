import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/models/api_models.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/services/study_sync_service.dart';
import '../../../core/theme/learning_ui.dart';
import '../../auth/providers/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final StudyApiService _studyApiService = StudyApiService();
  final StudySyncService _studySyncService = StudySyncService.instance;

  _ProfileBundle? _profileData;
  String? _errorMessage;
  bool _isLoading = true;
  bool _isSavingProfile = false;
  _ProfileTab _tab = _ProfileTab.stats;
  String _notificationTime = '20:00';
  bool _darkMode = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _studySyncService.events.addListener(_handleSyncEvent);
  }

  @override
  void dispose() {
    _studySyncService.events.removeListener(_handleSyncEvent);
    super.dispose();
  }

  Future<_ProfileBundle> _fetchProfile() async {
    final user = await _studyApiService.getCurrentUser();
    final progress = await _studyApiService.getProgressSummary();
    final dashboard = await _studyApiService.getDashboard();

    try {
      final history = await _studyApiService.getStudyHistory();
      return _ProfileBundle(
        user: user,
        progress: progress,
        dashboard: dashboard,
        history: history,
      );
    } catch (_) {
      return _ProfileBundle(
        user: user,
        progress: progress,
        dashboard: dashboard,
        history: const [],
      );
    }
  }

  Future<bool> _loadProfile({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final bundle = await _fetchProfile();
      if (!mounted) {
        return false;
      }

      setState(() {
        _profileData = bundle;
        _errorMessage = null;
        _isLoading = false;
      });
      return true;
    } catch (error) {
      if (!mounted) {
        return false;
      }

      final message = _errorText(
        error,
        fallback: 'Ung dung chua the lay du lieu ho so tu API.',
      );
      if (_profileData != null) {
        setState(() => _isLoading = false);
        _showMessage(message);
        return false;
      }

      setState(() {
        _errorMessage = message;
        _isLoading = false;
      });
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LearningPalette.background,
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _profileData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_profileData == null) {
      return _buildErrorState(
        _errorMessage ?? 'Ung dung chua the lay du lieu ho so tu API.',
      );
    }

    final data = _profileData!;
    final accuracy = _accuracy(
      data.progress.totalCorrectCount,
      data.progress.totalIncorrectCount,
    );
    final studyDays = _studyDays(data.history);
    final streak = _streakCount(data.history);

    return RefreshIndicator(
      onRefresh: () => _loadProfile(showLoading: false),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildHeader(data, accuracy, studyDays, streak),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: _buildTabContent(data, accuracy, studyDays, streak),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    _ProfileBundle data,
    int accuracy,
    int studyDays,
    int streak,
  ) {
    final displayName = data.user.fullName?.trim().isNotEmpty == true
        ? data.user.fullName!.trim()
        : data.user.userName;
    final roleName = data.user.roles.isNotEmpty
        ? data.user.roles.first
        : 'Student';

    final stats = [
      _HeaderStat(value: '$studyDays', label: 'Ngay hoc'),
      _HeaderStat(value: '${data.dashboard.learnedWordCount}', label: 'Da hoc'),
      _HeaderStat(value: '$accuracy%', label: 'Chinh xac'),
      _HeaderStat(value: '$streak', label: 'Chuoi'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: LearningPalette.border)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ho so',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: LearningPalette.dark,
                    ),
                  ),
                ),
                if (_hasAdminRole(data.user))
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F2FF),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFC7CFFE)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.security_outlined,
                          size: 14,
                          color: LearningPalette.blue,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Admin',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: LearningPalette.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                _headerActionChip(
                  background: const Color(0xFFFFF2F2),
                  border: const Color(0xFFFECACA),
                  foreground: LearningPalette.danger,
                  icon: Icons.logout_rounded,
                  label: 'Dang xuat',
                  onTap: _logout,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: LearningPalette.blue,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initialsFor(displayName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _isSavingProfile
                            ? null
                            : () => _showEditProfileDialog(data.user),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: LearningPalette.border),
                          ),
                          child: _isSavingProfile
                              ? const Padding(
                                  padding: EdgeInsets.all(7),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.edit_outlined,
                                  size: 14,
                                  color: LearningPalette.blue,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: LearningPalette.dark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '@${data.user.userName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: LearningPalette.gray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          LearningUi.pill(
                            text: roleName,
                            background: const Color(0xFFEFFFF5),
                            foreground: LearningPalette.success,
                            icon: Icons.person_outline,
                          ),
                          LearningUi.pill(
                            text: '${data.user.targetDailyWords} tu/ngay',
                            background: const Color(0xFFF0F2FF),
                            foreground: LearningPalette.blue,
                            icon: Icons.track_changes_outlined,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: stats.asMap().entries.map((entry) {
              final index = entry.key;
              final stat = entry.value;
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      top: const BorderSide(color: LearningPalette.border),
                      right: BorderSide(
                        color: index == stats.length - 1
                            ? Colors.transparent
                            : LearningPalette.border,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        stat.value,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: LearningPalette.dark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stat.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10,
                          color: LearningPalette.gray,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          Row(
            children: _ProfileTab.values.map((tab) {
              final isSelected = _tab == tab;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _tab = tab),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        top: const BorderSide(color: LearningPalette.border),
                        bottom: BorderSide(
                          color: isSelected
                              ? LearningPalette.blue
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                    ),
                    child: Text(
                      tab.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: isSelected
                            ? LearningPalette.blue
                            : LearningPalette.gray,
                      ),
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

  Widget _buildTabContent(
    _ProfileBundle data,
    int accuracy,
    int studyDays,
    int streak,
  ) {
    switch (_tab) {
      case _ProfileTab.stats:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _quickLinkCard(
                    title: 'Tu yeu thich',
                    subtitle: '${data.dashboard.favoriteWordCount} tu da luu',
                    icon: Icons.favorite,
                    color: LearningPalette.danger,
                    background: const Color(0xFFFFF2F2),
                    border: const Color(0xFFFECACA),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.favorites),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _quickLinkCard(
                    title: 'Lich su',
                    subtitle: '${data.history.length} phien hoc',
                    icon: Icons.history,
                    color: LearningPalette.blue,
                    background: const Color(0xFFF0F2FF),
                    border: const Color(0xFFC7CFFE),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.history),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildStreakCard(data.history, streak),
            const SizedBox(height: 16),
            _buildWeeklyChart(data.history),
            const SizedBox(height: 16),
            _buildOverallProgressCard(data, accuracy),
            const SizedBox(height: 16),
            _buildGoalCard(data.dashboard),
          ],
        );
      case _ProfileTab.achievements:
        final achievements = _achievementItems(
          data,
          accuracy,
          studyDays,
          streak,
        );
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: achievements.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.9,
          ),
          itemBuilder: (context, index) {
            final achievement = achievements[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: achievement.achieved
                    ? Colors.white
                    : const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: achievement.achieved
                      ? LearningPalette.border
                      : const Color(0xFFF0F0F0),
                ),
                boxShadow: achievement.achieved
                    ? LearningDecorations.softShadow
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: achievement.achieved
                          ? const Color(0xFFF0F2FF)
                          : LearningPalette.background,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      achievement.icon,
                      size: 28,
                      color: achievement.achieved
                          ? LearningPalette.blue
                          : LearningPalette.gray,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    achievement.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: achievement.achieved
                          ? LearningPalette.dark
                          : LearningPalette.gray,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    achievement.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: LearningPalette.gray,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (achievement.achieved)
                    LearningUi.pill(
                      text: 'Da dat',
                      background: const Color(0xFFF0F2FF),
                      foreground: LearningPalette.blue,
                      icon: Icons.check_rounded,
                    )
                  else
                    const Text(
                      'Dang khoa',
                      style: TextStyle(
                        fontSize: 10,
                        color: LearningPalette.gray,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            );
          },
        );
      case _ProfileTab.settings:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAccountSection(data.user),
            const SizedBox(height: 16),
            _buildTargetSection(data.user),
            const SizedBox(height: 16),
            _buildAppSection(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _quickLinkCard(
                    title: 'Tu yeu thich',
                    subtitle: 'Mo danh sach da luu',
                    icon: Icons.favorite,
                    color: LearningPalette.danger,
                    background: const Color(0xFFFFF2F2),
                    border: const Color(0xFFFECACA),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.favorites),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _quickLinkCard(
                    title: 'Lich su hoc',
                    subtitle: 'Xem phien da hoc',
                    icon: Icons.history,
                    color: LearningPalette.blue,
                    background: const Color(0xFFF0F2FF),
                    border: const Color(0xFFC7CFFE),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.history),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _logout,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFFECACA), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  backgroundColor: Colors.white,
                  foregroundColor: LearningPalette.danger,
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text(
                  'Dang xuat',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'E-Learning v1.0.0',
                style: TextStyle(fontSize: 11, color: LearningPalette.gray),
              ),
            ),
          ],
        );
    }
  }

  Widget _quickLinkCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color background,
    required Color border,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: LearningPalette.dark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10,
                      color: LearningPalette.gray,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: LearningPalette.gray,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakCard(List<StudyHistoryItemData> history, int streak) {
    final activeDays = _sessionDays(history);
    final lastSevenDays = _lastSevenDays();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: LearningDecorations.card(radius: 24, showShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Chuoi ngay hoc',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: LearningPalette.dark,
                  ),
                ),
              ),
              LearningUi.pill(
                text: '$streak ngay',
                background: const Color(0xFFFFF6D8),
                foreground: LearningPalette.gold,
                icon: Icons.local_fire_department_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: lastSevenDays.map((day) {
              final active = activeDays.contains(day);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    children: [
                      Container(
                        height: 36,
                        decoration: BoxDecoration(
                          color: active
                              ? LearningPalette.blue
                              : LearningPalette.border,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          active ? Icons.bolt : Icons.circle_outlined,
                          size: active ? 16 : 12,
                          color: active ? Colors.white : LearningPalette.gray,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _shortDayLabel(day),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: _isSameDay(day, DateTime.now())
                              ? LearningPalette.dark
                              : LearningPalette.gray,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(List<StudyHistoryItemData> history) {
    final values = _weeklyWordCounts(history);
    final maxValue = math.max(1, values.reduce(math.max));
    final total = values.fold<int>(0, (sum, item) => sum + item);
    final weekDays = _currentWeekDays();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: LearningDecorations.card(radius: 24, showShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tu hoc theo tuan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: LearningPalette.dark,
                  ),
                ),
              ),
              Text(
                '$total tu',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: LearningPalette.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 86,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (index) {
                final value = values[index];
                final height = math.max(
                  value == 0 ? 6.0 : (value / maxValue) * 58,
                  6.0,
                );
                final date = weekDays[index];
                final isToday = _isSameDay(date, DateTime.now());

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == values.length - 1 ? 0 : 8,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: height,
                          decoration: BoxDecoration(
                            color: isToday
                                ? LearningPalette.blue
                                : value > 0
                                ? const Color(0xFFDCE1F4)
                                : LearningPalette.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _shortDayLabel(date),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: isToday
                                ? LearningPalette.dark
                                : LearningPalette.gray,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallProgressCard(_ProfileBundle data, int accuracy) {
    final completion = progressPercent(data.progress.completionRate);
    final items = [
      _MiniStat(
        label: 'Thanh thao',
        value: '${data.progress.learnedWords}',
        color: LearningPalette.success,
        icon: Icons.check_circle_outline,
      ),
      _MiniStat(
        label: 'Dang hoc',
        value: '${data.progress.notLearnedWords}',
        color: LearningPalette.blue,
        icon: Icons.menu_book_outlined,
      ),
      _MiniStat(
        label: 'Chua hoan tat',
        value:
            '${math.max(0, data.progress.totalWords - data.progress.learnedWords)}',
        color: LearningPalette.gray,
        icon: Icons.schedule_outlined,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: LearningDecorations.card(radius: 24, showShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tien do tong the',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: LearningPalette.dark,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == items.length - 1 ? 0 : 8,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: LearningPalette.background,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Icon(item.icon, color: item.color, size: 18),
                        const SizedBox(height: 8),
                        Text(
                          item.value,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: item.color,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10,
                            color: LearningPalette.gray,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ti le hoan thanh',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: LearningPalette.gray,
                  ),
                ),
              ),
              Text(
                '$completion%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: LearningPalette.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LearningUi.progressBar(
            value: normalizeProgress(data.progress.completionRate),
            color: LearningPalette.blue,
            height: 7,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Do chinh xac tong',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: LearningPalette.gray,
                  ),
                ),
              ),
              Text(
                '$accuracy%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: LearningPalette.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LearningUi.progressBar(
            value: accuracy / 100,
            color: LearningPalette.success,
            height: 7,
          ),
          const SizedBox(height: 8),
          Text(
            'Dung: ${data.progress.totalCorrectCount} lan · Sai: ${data.progress.totalIncorrectCount} lan',
            style: const TextStyle(fontSize: 11, color: LearningPalette.gray),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(DashboardData dashboard) {
    final ratio = dashboard.targetDailyWords == 0
        ? 0.0
        : (dashboard.todayStudiedWordCount / dashboard.targetDailyWords)
              .clamp(0.0, 1.0)
              .toDouble();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: LearningDecorations.card(radius: 24, showShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Muc tieu hoc',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: LearningPalette.dark,
                  ),
                ),
              ),
              Text(
                '${dashboard.todayStudiedWordCount}/${dashboard.targetDailyWords} tu',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: LearningPalette.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LearningUi.progressBar(
            value: ratio,
            color: LearningPalette.blue,
            height: 8,
          ),
          const SizedBox(height: 8),
          const Text(
            'Ban co the doi muc tieu nay trong tab Cai dat.',
            style: TextStyle(fontSize: 11, color: LearningPalette.gray),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection(CurrentUserData user) {
    return _settingsCard(
      title: 'Tai khoan',
      child: Column(
        children: [
          _accountRow(
            icon: Icons.person_outline,
            label: 'Ho va ten',
            value: user.fullName?.trim().isNotEmpty == true
                ? user.fullName!
                : 'Chua cap nhat',
          ),
          _divider(),
          _accountRow(
            icon: Icons.mail_outline,
            label: 'Email',
            value: user.email,
          ),
          _divider(),
          _accountRow(
            icon: Icons.badge_outlined,
            label: 'Vai tro',
            value: user.roles.isEmpty ? 'Student' : user.roles.join(', '),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _isSavingProfile
                  ? null
                  : () => _showEditProfileDialog(user),
              style: OutlinedButton.styleFrom(
                foregroundColor: LearningPalette.blue,
                side: const BorderSide(color: LearningPalette.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _isSavingProfile
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.edit_outlined, size: 18),
              label: Text(_isSavingProfile ? 'Dang luu' : 'Chinh sua'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetSection(CurrentUserData user) {
    return _settingsCard(
      title: 'Muc tieu hoc',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.track_changes_outlined,
                  size: 18,
                  color: LearningPalette.blue,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu moi moi ngay',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: LearningPalette.dark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Cap nhat UserProfiles.TargetDailyWords',
                      style: TextStyle(
                        fontSize: 11,
                        color: LearningPalette.gray,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${user.targetDailyWords} tu',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: LearningPalette.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [5, 10, 15, 20, 30, 50].map((option) {
              return SizedBox.shrink();
            }).toList(),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [5, 10, 15, 20, 30, 50].map((option) {
              final isSelected = user.targetDailyWords == option;
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _isSavingProfile
                    ? null
                    : () => _saveTargetDailyWords(option),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? LearningPalette.blue
                        : LearningPalette.background,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSelected
                          ? LearningPalette.blue
                          : LearningPalette.border,
                    ),
                  ),
                  child: Text(
                    '$option tu',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected ? Colors.white : LearningPalette.gray,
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

  Widget _buildAppSection() {
    return _settingsCard(
      title: 'Ung dung',
      child: Column(
        children: [
          _settingRow(
            icon: Icons.notifications_outlined,
            label: 'Nhac nho hoc',
            trailing: SizedBox(
              width: 84,
              child: TextField(
                controller: TextEditingController(text: _notificationTime),
                readOnly: true,
                textAlign: TextAlign.center,
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: int.parse(_notificationTime.split(':').first),
                      minute: int.parse(_notificationTime.split(':').last),
                    ),
                  );
                  if (picked == null) {
                    return;
                  }
                  setState(() {
                    _notificationTime =
                        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  });
                },
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: LearningPalette.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          _divider(),
          _settingRow(
            icon: Icons.dark_mode_outlined,
            label: 'Giao dien toi',
            trailing: Switch(
              value: _darkMode,
              activeThumbColor: LearningPalette.blue,
              onChanged: (value) => setState(() => _darkMode = value),
            ),
          ),
          _divider(),
          _settingRow(
            icon: Icons.language_outlined,
            label: 'Ngon ngu',
            trailing: const Text(
              'Tieng Viet',
              style: TextStyle(
                fontSize: 12,
                color: LearningPalette.gray,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: LearningDecorations.card(radius: 24, showShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: LearningPalette.dark,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _accountRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F2FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: LearningPalette.blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: LearningPalette.dark,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, color: LearningPalette.gray),
          ),
        ),
      ],
    );
  }

  Widget _settingRow({
    required IconData icon,
    required String label,
    required Widget trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F2FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: LearningPalette.blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: LearningPalette.dark,
            ),
          ),
        ),
        trailing,
      ],
    );
  }

  Widget _headerActionChip({
    required Color background,
    required Color border,
    required Color foreground,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 14),
    child: Divider(height: 1, color: LearningPalette.border),
  );

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: LearningPalette.blue,
            ),
            const SizedBox(height: 12),
            const Text(
              'Khong the tai ho so',
              style: TextStyle(
                fontSize: 22,
                color: LearningPalette.dark,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: LearningPalette.gray,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _loadProfile,
              style: ElevatedButton.styleFrom(
                backgroundColor: LearningPalette.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Thu lai',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveTargetDailyWords(int value) async {
    if (_isSavingProfile) {
      return;
    }

    setState(() => _isSavingProfile = true);
    try {
      final updatedUser = await _studyApiService.updateProfile(
        targetDailyWords: value,
      );
      _studySyncService.notifyProfileUpdated(updatedUser);
      final refreshed = await _loadProfile(showLoading: false);
      if (!mounted) {
        return;
      }
      _showMessage(
        refreshed
            ? 'Da cap nhat muc tieu hoc hang ngay.'
            : 'Da luu muc tieu, keo xuong de lam moi neu can.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(
        _errorText(error, fallback: 'Khong the cap nhat muc tieu luc nay.'),
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingProfile = false);
      }
    }
  }

  Future<void> _showEditProfileDialog(CurrentUserData user) async {
    final formKey = GlobalKey<FormState>();
    final fullNameController = TextEditingController(text: user.fullName ?? '');
    final targetController = TextEditingController(
      text: '${user.targetDailyWords}',
    );

    final result = await showDialog<_ProfileEditFormValue>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Chinh sua ho so'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: fullNameController,
                  decoration: const InputDecoration(
                    labelText: 'Ho va ten',
                    hintText: 'Nhap ho va ten',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui long nhap ho va ten.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: targetController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Muc tieu moi ngay',
                    hintText: 'So tu moi ngay',
                  ),
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Nhap so lon hon 0.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Huy'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  _ProfileEditFormValue(
                    fullName: fullNameController.text.trim(),
                    targetDailyWords: int.parse(targetController.text.trim()),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: LearningPalette.blue,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Luu'),
            ),
          ],
        );
      },
    );

    fullNameController.dispose();
    targetController.dispose();

    if (!mounted || result == null) {
      return;
    }

    setState(() => _isSavingProfile = true);
    try {
      final updatedUser = await _studyApiService.updateProfile(
        fullName: result.fullName,
        targetDailyWords: result.targetDailyWords,
      );
      _studySyncService.notifyProfileUpdated(updatedUser);
      final refreshed = await _loadProfile(showLoading: false);
      if (!mounted) {
        return;
      }
      _showMessage(
        refreshed
            ? 'Ho so da duoc cap nhat.'
            : 'Du lieu da luu. Keo xuong de lam moi neu can.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(
        _errorText(error, fallback: 'Khong the cap nhat ho so luc nay.'),
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingProfile = false);
      }
    }
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) {
      return;
    }
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorText(Object error, {required String fallback}) {
    if (error is ApiException && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return fallback;
  }

  void _handleSyncEvent() {
    final currentData = _profileData;
    if (!mounted || currentData == null) {
      return;
    }

    final event = _studySyncService.events.value;
    if (event.type == StudySyncEventType.favoriteChanged) {
      final nextCount = math.max(
        0,
        currentData.dashboard.favoriteWordCount + event.favoriteDelta,
      );
      setState(() {
        _profileData = currentData.copyWith(
          dashboard: currentData.dashboard.copyWith(
            favoriteWordCount: nextCount,
          ),
        );
      });
      return;
    }

    if (event.type == StudySyncEventType.profileUpdated && event.user != null) {
      setState(() {
        _profileData = currentData.copyWith(
          user: event.user!,
          dashboard: currentData.dashboard.copyWith(
            targetDailyWords: event.user!.targetDailyWords,
          ),
        );
      });
    }
  }

  bool _hasAdminRole(CurrentUserData user) {
    return user.roles.any((role) => role.toLowerCase() == 'admin');
  }

  int _accuracy(int correct, int incorrect) {
    final total = correct + incorrect;
    if (total == 0) {
      return 0;
    }
    return ((correct / total) * 100).round();
  }

  int _studyDays(List<StudyHistoryItemData> history) =>
      _sessionDays(history).length;

  int _streakCount(List<StudyHistoryItemData> history) {
    final days = _sessionDays(history);
    final today = _dayOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    var cursor = days.contains(today) ? today : yesterday;
    var streak = 0;

    while (days.contains(cursor)) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return streak;
  }

  Set<DateTime> _sessionDays(List<StudyHistoryItemData> history) {
    return history
        .map((item) => _dayOnly(item.endedAt ?? item.startedAt))
        .toSet();
  }

  List<DateTime> _lastSevenDays() {
    final today = _dayOnly(DateTime.now());
    return List.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
    );
  }

  List<DateTime> _currentWeekDays() {
    final today = _dayOnly(DateTime.now());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return List.generate(7, (index) => monday.add(Duration(days: index)));
  }

  List<int> _weeklyWordCounts(List<StudyHistoryItemData> history) {
    final weekDays = _currentWeekDays();
    final values = List<int>.filled(7, 0);

    for (final item in history) {
      final date = _dayOnly(item.endedAt ?? item.startedAt);
      final index = weekDays.indexWhere((day) => _isSameDay(day, date));
      if (index >= 0) {
        values[index] += _sessionWordCount(item);
      }
    }

    return values;
  }

  int _sessionWordCount(StudyHistoryItemData item) {
    if (item.reviewedCount > 0) {
      return item.reviewedCount;
    }
    if (item.totalWords > 0) {
      return item.totalWords;
    }
    return item.rememberedCount + item.notRememberedCount;
  }

  List<_AchievementItem> _achievementItems(
    _ProfileBundle data,
    int accuracy,
    int studyDays,
    int streak,
  ) {
    return [
      _AchievementItem(
        icon: Icons.eco_outlined,
        title: 'Nguoi moi',
        subtitle: 'Hoc 10 tu dau tien',
        achieved: data.dashboard.learnedWordCount >= 10,
      ),
      _AchievementItem(
        icon: Icons.local_fire_department_outlined,
        title: 'Kien tri 7 ngay',
        subtitle: 'Duy tri chuoi 7 ngay',
        achieved: streak >= 7,
      ),
      _AchievementItem(
        icon: Icons.menu_book_outlined,
        title: 'Tu dien nho',
        subtitle: 'Hoc du 100 tu',
        achieved: data.dashboard.learnedWordCount >= 100,
      ),
      _AchievementItem(
        icon: Icons.fact_check_outlined,
        title: 'Quiz Master',
        subtitle: 'Do chinh xac dat 90%',
        achieved: accuracy >= 90,
      ),
      _AchievementItem(
        icon: Icons.calendar_month_outlined,
        title: 'Deu dan',
        subtitle: 'Hoc tu 14 ngay tro len',
        achieved: studyDays >= 14,
      ),
      _AchievementItem(
        icon: Icons.stars_outlined,
        title: 'But pha',
        subtitle: 'Hoan thanh 50% tong tu',
        achieved: progressPercent(data.progress.completionRate) >= 50,
      ),
    ];
  }

  DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

  bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  String _shortDayLabel(DateTime date) {
    switch (date.weekday) {
      case DateTime.monday:
        return 'T2';
      case DateTime.tuesday:
        return 'T3';
      case DateTime.wednesday:
        return 'T4';
      case DateTime.thursday:
        return 'T5';
      case DateTime.friday:
        return 'T6';
      case DateTime.saturday:
        return 'T7';
      default:
        return 'CN';
    }
  }
}

class _ProfileBundle {
  const _ProfileBundle({
    required this.user,
    required this.progress,
    required this.dashboard,
    required this.history,
  });

  final CurrentUserData user;
  final ProgressSummaryData progress;
  final DashboardData dashboard;
  final List<StudyHistoryItemData> history;

  _ProfileBundle copyWith({
    CurrentUserData? user,
    ProgressSummaryData? progress,
    DashboardData? dashboard,
    List<StudyHistoryItemData>? history,
  }) {
    return _ProfileBundle(
      user: user ?? this.user,
      progress: progress ?? this.progress,
      dashboard: dashboard ?? this.dashboard,
      history: history ?? this.history,
    );
  }
}

class _ProfileEditFormValue {
  const _ProfileEditFormValue({
    required this.fullName,
    required this.targetDailyWords,
  });

  final String fullName;
  final int targetDailyWords;
}

enum _ProfileTab {
  stats('Thong ke'),
  achievements('Huy hieu'),
  settings('Cai dat');

  const _ProfileTab(this.label);

  final String label;
}

class _HeaderStat {
  const _HeaderStat({required this.value, required this.label});

  final String value;
  final String label;
}

class _MiniStat {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;
}

class _AchievementItem {
  const _AchievementItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.achieved,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool achieved;
}
