import 'package:flutter/material.dart';

import '../../../core/models/api_models.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/theme/learning_ui.dart';

class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key});

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  final StudyApiService _studyApiService = StudyApiService();
  final TextEditingController _searchController = TextEditingController();

  late Future<List<TopicSummaryData>> _topicsFuture;
  _TopicsTab _tab = _TopicsTab.mine;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _topicsFuture = _studyApiService.getTopics(includeStats: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LearningPalette.background,
      body: SafeArea(
        child: FutureBuilder<List<TopicSummaryData>>(
          future: _topicsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return _buildErrorState();
            }

            final topics = snapshot.data!;
            final filtered = topics.where((topic) {
              final keyword = _search.trim().toLowerCase();
              if (keyword.isEmpty) {
                return true;
              }
              return topic.topicName.toLowerCase().contains(keyword) ||
                  (topic.description?.toLowerCase().contains(keyword) ?? false);
            }).toList();

            return RefreshIndicator(
              onRefresh: () async {
                final future = _studyApiService.getTopics(includeStats: true);
                setState(() => _topicsFuture = future);
                await future;
              },
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildHeader(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    child: _buildTabContent(filtered, topics),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: LearningPalette.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Thu vien',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: LearningPalette.dark,
                    ),
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: _showCreateSheet,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LearningPalette.blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Tao moi',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: LearningPalette.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: LearningPalette.border, width: 1.5),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _search = value),
                decoration: const InputDecoration(
                  icon: Icon(Icons.search, color: LearningPalette.gray),
                  hintText: 'Tim hoc phan...',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: _TopicsTab.values.map((tab) {
                final isSelected = _tab == tab;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _tab = tab),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.only(bottom: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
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
      ),
    );
  }

  Widget _buildTabContent(
    List<TopicSummaryData> filtered,
    List<TopicSummaryData> allTopics,
  ) {
    switch (_tab) {
      case _TopicsTab.mine:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${filtered.length} HOC PHAN',
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 0.5,
                fontWeight: FontWeight.w800,
                color: LearningPalette.gray,
              ),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              _buildEmptyCard(
                icon: Icons.menu_book_outlined,
                title: 'Khong tim thay topic phu hop',
                message:
                    'Thu doi tu khoa tim kiem hoac lam moi de tai lai danh sach tu API.',
              )
            else
              ...filtered.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildTopicCard(
                    topic: entry.value,
                    accent: _accentColor(entry.key),
                  ),
                ),
              ),
          ],
        );
      case _TopicsTab.classroom:
        return _buildEmptyCard(
          icon: Icons.groups_outlined,
          title: 'Chua co lop hoc nao',
          message:
              'Khu vuc nay san sang cho giao dien lop hoc, nhung backend hien tai moi tap trung vao topic tu vung.',
          buttonLabel: 'Quay lai topic',
          onPressed: () => setState(() => _tab = _TopicsTab.mine),
        );
      case _TopicsTab.discover:
        final suggested = [...allTopics]
          ..sort((a, b) => b.wordCount.compareTo(a.wordCount));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'GOI Y CHO BAN',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 0.5,
                fontWeight: FontWeight.w800,
                color: LearningPalette.gray,
              ),
            ),
            const SizedBox(height: 12),
            if (suggested.isEmpty)
              _buildEmptyCard(
                icon: Icons.explore_outlined,
                title: 'Khong co du lieu de kham pha',
                message: 'Hay thu lai sau khi API tra ve danh sach topic.',
              )
            else
              ...suggested.take(4).toList().asMap().entries.map((entry) {
                final topic = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/topics/${topic.topicId}',
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: LearningDecorations.card(
                        radius: 22,
                        showShadow: true,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: _accentColor(
                                entry.key,
                              ).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.auto_stories_outlined,
                              color: _accentColor(entry.key),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topic.topicName,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: LearningPalette.dark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${topic.wordCount} thuat ngu · ${topic.learnedWords} da hoc',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: LearningPalette.gray,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                LearningUi.pill(
                                  text:
                                      '${progressPercent(topic.completionRate)}% hoan thanh',
                                  background: const Color(0xFFF0F2FF),
                                  foreground: LearningPalette.blue,
                                  icon: Icons.trending_up_outlined,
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
                  ),
                );
              }),
          ],
        );
    }
  }

  Widget _buildTopicCard({
    required TopicSummaryData topic,
    required Color accent,
  }) {
    final progress = normalizeProgress(topic.completionRate);

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.pushNamed(context, '/topics/${topic.topicId}'),
      child: Container(
        decoration: LearningDecorations.card(radius: 22, showShadow: true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (topic.imageUrl?.trim().isNotEmpty == true)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                child: Stack(
                  children: [
                    SizedBox(
                      height: 84,
                      width: double.infinity,
                      child: Image.network(
                        topic.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Container(color: accent.withValues(alpha: 0.16)),
                      ),
                    ),
                    Container(
                      height: 84,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.88),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 14,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Tu API',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Text(
                        topic.topicName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (topic.imageUrl?.trim().isEmpty ?? true) ...[
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.menu_book_outlined, color: accent),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (topic.imageUrl?.trim().isEmpty ?? true)
                          Text(
                            topic.topicName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: LearningPalette.dark,
                            ),
                          ),
                        if (topic.imageUrl?.trim().isEmpty ?? true)
                          const SizedBox(height: 4),
                        Text(
                          topic.description?.trim().isNotEmpty == true
                              ? topic.description!
                              : 'Topic nay dang duoc tai dong tu vocabulary API.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: LearningPalette.gray,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              '${topic.wordCount} thuat ngu',
                              style: const TextStyle(
                                fontSize: 11,
                                color: LearningPalette.gray,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${topic.learnedWords} da hoc',
                              style: TextStyle(
                                fontSize: 11,
                                color: accent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: LearningUi.progressBar(
                                value: progress,
                                color: accent,
                                height: 5,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${progressPercent(topic.completionRate)}%',
                              style: const TextStyle(
                                fontSize: 11,
                                color: LearningPalette.gray,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: topic.wordCount == 0
                        ? null
                        : () => Navigator.pushNamed(
                            context,
                            '/flashcard/${topic.topicId}',
                          ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: LearningPalette.border,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Hoc',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard({
    required IconData icon,
    required String title,
    required String message,
    String? buttonLabel,
    VoidCallback? onPressed,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: LearningDecorations.card(radius: 24, showShadow: true),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2FF),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 34, color: LearningPalette.blue),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: LearningPalette.dark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: LearningPalette.gray,
            ),
          ),
          if (buttonLabel != null && onPressed != null) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: LearningPalette.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                buttonLabel,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState() {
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
              'Khong the tai danh sach topic',
              style: TextStyle(
                fontSize: 22,
                color: LearningPalette.dark,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ung dung khong the lay topic tu API vao luc nay. Hay thu lai sau it phut.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: LearningPalette.gray,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _topicsFuture = _studyApiService.getTopics(
                    includeStats: true,
                  );
                });
              },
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

  Future<void> _showCreateSheet() async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    var selectedIcon = _TopicIconOption.values.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final canCreate = titleController.text.trim().isNotEmpty;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Tao hoc phan moi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: LearningPalette.dark,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Backend hien chua mo API tao topic, nhung sheet nay da san de gan vao logic sau.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: LearningPalette.gray,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'BIEU TUONG',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: LearningPalette.gray,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _TopicIconOption.values.map((option) {
                        final isSelected = option == selectedIcon;
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            setModalState(() => selectedIcon = option);
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFF0F2FF)
                                  : LearningPalette.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? LearningPalette.blue
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              option.icon,
                              color: isSelected
                                  ? LearningPalette.blue
                                  : LearningPalette.dark,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'TEN HOC PHAN *',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: LearningPalette.gray,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      autofocus: true,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Vi du: Tu vung IELTS',
                        filled: true,
                        fillColor: LearningPalette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: LearningPalette.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: canCreate
                                ? LearningPalette.blue
                                : LearningPalette.border,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: LearningPalette.blue,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'MO TA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: LearningPalette.gray,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Mo ta ngan ve hoc phan nay...',
                        filled: true,
                        fillColor: LearningPalette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: LearningPalette.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: LearningPalette.border,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: LearningPalette.blue,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: canCreate
                            ? () {
                                Navigator.pop(sheetContext);
                                _showMessage(
                                  'Giao dien tao moi da san sang, nhung backend hien chua mo endpoint tao topic.',
                                );
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: canCreate
                              ? LearningPalette.blue
                              : LearningPalette.border,
                          foregroundColor: canCreate
                              ? Colors.white
                              : LearningPalette.gray,
                          disabledForegroundColor: LearningPalette.gray,
                          disabledBackgroundColor: LearningPalette.border,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text(
                          'Tao hoc phan',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
  }

  Color _accentColor(int index) {
    const colors = [
      LearningPalette.blue,
      LearningPalette.danger,
      LearningPalette.cyan,
      LearningPalette.success,
      LearningPalette.gold,
    ];
    return colors[index % colors.length];
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

enum _TopicsTab {
  mine('Cua toi'),
  classroom('Lop hoc'),
  discover('Kham pha');

  const _TopicsTab(this.label);

  final String label;
}

enum _TopicIconOption {
  book(Icons.menu_book_outlined),
  work(Icons.work_outline),
  code(Icons.computer_outlined),
  travel(Icons.flight_takeoff_outlined),
  food(Icons.restaurant_outlined),
  sports(Icons.sports_soccer_outlined),
  health(Icons.local_hospital_outlined),
  music(Icons.music_note_outlined),
  science(Icons.science_outlined),
  language(Icons.public_outlined);

  const _TopicIconOption(this.icon);

  final IconData icon;
}
