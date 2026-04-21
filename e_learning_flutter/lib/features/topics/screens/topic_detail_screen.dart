import 'package:flutter/material.dart';

import '../../../core/models/api_models.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/services/study_sync_service.dart';
import '../../../core/theme/learning_ui.dart';

class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({super.key, required this.setId});

  final String setId;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  final StudyApiService _studyApiService = StudyApiService();

  _TopicDetailBundle? _detailData;
  String? _errorMessage;
  bool _isLoading = true;
  final Set<String> _favoriteWordIds = <String>{};
  final Set<String> _favoriteLoadingIds = <String>{};

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final topic = await _studyApiService.getTopic(widget.setId);
      final words = await _studyApiService.getWordsByTopic(widget.setId);
      final progress = await _studyApiService.getTopicProgress(widget.setId);
      final quizzes = await _studyApiService.getQuizzesByTopic(widget.setId);

      Set<String> favoriteWordIds = <String>{};
      try {
        final favorites = await _studyApiService.getFavorites();
        favoriteWordIds = favorites.map((item) => item.wordId).toSet();
      } catch (_) {
        favoriteWordIds = <String>{};
      }

      final bundle = _TopicDetailBundle(
        topic: topic,
        words: words,
        progress: progress,
        quizzes: quizzes,
        favoriteWordIds: favoriteWordIds,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _detailData = bundle;
        _favoriteWordIds
          ..clear()
          ..addAll(bundle.favoriteWordIds);
        _errorMessage = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      final message = _errorText(
        error,
        fallback:
            'Ung dung chua the lay chi tiet topic, danh sach tu va tien do tu API.',
      );
      if (_detailData != null) {
        setState(() => _isLoading = false);
        _showMessage(message);
        return;
      }

      setState(() {
        _errorMessage = message;
        _isLoading = false;
      });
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
    if (_isLoading && _detailData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_detailData == null) {
      return _buildErrorState(
        _errorMessage ??
            'Ung dung chua the lay chi tiet topic, danh sach tu va tien do tu API.',
      );
    }

    final data = _detailData!;

    return RefreshIndicator(
      onRefresh: () => _loadDetail(showLoading: false),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(height: 4, color: _accentColor(data.topic.topicId)),
          _buildHero(data),
          _buildOverviewCards(data.progress),
          _buildWordSection(data),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildHero(_TopicDetailBundle data) {
    final progress = normalizeProgress(data.progress.completionRate);
    final accent = _accentColor(data.topic.topicId);
    final accuracy = _accuracy(
      data.progress.totalCorrectCount,
      data.progress.totalIncorrectCount,
    );
    final activeQuiz = data.quizzes.cast<QuizSummaryData?>().firstWhere(
      (quiz) => quiz?.isActive == true,
      orElse: () => null,
    );

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _circleButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
              const Spacer(),
              _circleButton(
                icon: Icons.share_outlined,
                onTap: () {
                  _showMessage('Tinh nang chia se se duoc bo sung sau.');
                },
              ),
              const SizedBox(width: 8),
              _circleButton(
                icon: Icons.more_horiz_rounded,
                onTap: () {
                  _showMessage('Menu nhanh cho topic se duoc them sau.');
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (data.topic.imageUrl?.trim().isNotEmpty == true)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 92,
                width: double.infinity,
                child: Image.network(
                  data.topic.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      Container(color: accent.withValues(alpha: 0.18)),
                ),
              ),
            )
          else
            Container(
              height: 92,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [accent, accent.withValues(alpha: 0.68)],
                ),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.menu_book_outlined,
                color: Colors.white,
                size: 32,
              ),
            ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.auto_stories_outlined,
                  color: accent,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.topic.topicName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: LearningPalette.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${data.progress.totalWords} thuat ngu · ${data.progress.learnedWords} da hoc',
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
                          text:
                              '${progressPercent(data.progress.completionRate)}% hoan thanh',
                          background: const Color(0xFFF0F2FF),
                          foreground: LearningPalette.blue,
                          icon: Icons.trending_up_outlined,
                        ),
                        LearningUi.pill(
                          text: '$accuracy% chinh xac',
                          background: const Color(0xFFEFFFF5),
                          foreground: LearningPalette.success,
                          icon: Icons.check_circle_outline,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            data.topic.description?.trim().isNotEmpty == true
                ? data.topic.description!
                : 'Topic nay duoc tai dong tu vocabulary API va san sang cho flashcard, quiz, match va write.',
            style: const TextStyle(
              fontSize: 13,
              height: 1.55,
              color: LearningPalette.gray,
            ),
          ),
          const SizedBox(height: 14),
          LearningUi.progressBar(value: progress, color: accent, height: 8),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${data.progress.learnedWords}/${data.progress.totalWords} tu da nam vung',
                  style: const TextStyle(
                    fontSize: 11,
                    color: LearningPalette.gray,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${data.progress.notLearnedWords} con lai',
                style: const TextStyle(
                  fontSize: 11,
                  color: LearningPalette.gray,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: data.words.isEmpty
                  ? null
                  : () => Navigator.pushNamed(
                      context,
                      '/flashcard/${data.topic.topicId}',
                    ),
              style: ElevatedButton.styleFrom(
                backgroundColor: LearningPalette.blue,
                foregroundColor: Colors.white,
                disabledBackgroundColor: LearningPalette.border,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'Hoc bang the flashcard',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.9,
            children: [
              _modeButton(
                title: 'The hoc',
                icon: Icons.style_outlined,
                color: LearningPalette.blue,
                background: const Color(0xFFF0F2FF),
                onTap: data.words.isEmpty
                    ? null
                    : () => Navigator.pushNamed(
                        context,
                        '/flashcard/${data.topic.topicId}',
                      ),
              ),
              _modeButton(
                title: 'Quiz',
                icon: Icons.fact_check_outlined,
                color: LearningPalette.gold,
                background: const Color(0xFFFFF6D8),
                onTap: activeQuiz == null
                    ? null
                    : () => Navigator.pushNamed(
                        context,
                        '/quiz/${data.topic.topicId}',
                      ),
              ),
              _modeButton(
                title: 'Match',
                icon: Icons.grid_view_rounded,
                color: LearningPalette.success,
                background: const Color(0xFFEFFFF5),
                onTap: data.words.isEmpty
                    ? null
                    : () => Navigator.pushNamed(
                        context,
                        '/match/${data.topic.topicId}',
                      ),
              ),
              _modeButton(
                title: 'Write',
                icon: Icons.edit_note_outlined,
                color: LearningPalette.danger,
                background: const Color(0xFFFFF2F2),
                onTap: data.words.isEmpty
                    ? null
                    : () => Navigator.pushNamed(
                        context,
                        '/write/${data.topic.topicId}',
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCards(TopicProgressData progress) {
    final accuracy = _accuracy(
      progress.totalCorrectCount,
      progress.totalIncorrectCount,
    );

    final items = [
      _OverviewCardData(
        title: 'Thanh thao',
        value: '${progress.learnedWords}',
        subtitle: 'Tu da hoc',
        background: const Color(0xFFEFFFF5),
        color: LearningPalette.success,
        icon: Icons.check_circle_outline,
      ),
      _OverviewCardData(
        title: 'Dang hoc',
        value: '${progress.notLearnedWords}',
        subtitle: 'Tu can on',
        background: const Color(0xFFF0F2FF),
        color: LearningPalette.blue,
        icon: Icons.menu_book_outlined,
      ),
      _OverviewCardData(
        title: 'Do chinh xac',
        value: '$accuracy%',
        subtitle: '${progress.totalCorrectCount} lan dung',
        background: const Color(0xFFFFF6D8),
        color: LearningPalette.gold,
        icon: Icons.bar_chart_outlined,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: items.map((item) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: item == items.last ? 0 : 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: item.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: item.color.withValues(alpha: 0.16)),
                ),
                child: Column(
                  children: [
                    Icon(item.icon, color: item.color, size: 18),
                    const SizedBox(height: 8),
                    Text(
                      item.value,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: item.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: LearningPalette.dark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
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
    );
  }

  Widget _buildWordSection(_TopicDetailBundle data) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LearningUi.sectionHeader(
            title: 'Tat ca thuat ngu (${data.words.length})',
            actionLabel: 'Lam moi',
            onAction: () => _loadDetail(showLoading: false),
          ),
          const SizedBox(height: 12),
          if (data.words.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: LearningDecorations.card(
                radius: 22,
                showShadow: true,
              ),
              child: const Text(
                'Topic nay chua co tu vung tu API. Hay thu lai sau hoac kiem tra backend.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: LearningPalette.gray,
                ),
              ),
            )
          else
            ...data.words.map(_buildWordCard),
        ],
      ),
    );
  }

  Widget _buildWordCard(WordItemData word) {
    final isFavorite = _favoriteWordIds.contains(word.wordId);
    final isUpdating = _favoriteLoadingIds.contains(word.wordId);
    final accent = _difficultyColor(word.difficultyLevel);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: LearningDecorations.softShadow,
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      word.wordText,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: LearningPalette.dark,
                      ),
                    ),
                    if (word.difficultyLevel?.trim().isNotEmpty == true)
                      LearningUi.pill(
                        text: word.difficultyLevel!,
                        background: accent.withValues(alpha: 0.12),
                        foreground: accent,
                      ),
                    if (word.partOfSpeech?.trim().isNotEmpty == true)
                      LearningUi.pill(
                        text: word.partOfSpeech!,
                        background: const Color(0xFFF6F7FB),
                        foreground: LearningPalette.gray,
                      ),
                  ],
                ),
                if (word.phonetic?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(
                    word.phonetic!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: LearningPalette.gray,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  word.meaning,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LearningPalette.dark,
                  ),
                ),
                if (word.exampleSentence?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(
                    '"${word.exampleSentence!}"',
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      height: 1.5,
                      color: LearningPalette.gray,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              _circleActionButton(
                icon: Icons.volume_up_outlined,
                color: LearningPalette.gray,
                background: LearningPalette.background,
                onTap: () {
                  _showMessage('Phat am se duoc ket noi o ban tiep theo.');
                },
              ),
              const SizedBox(height: 8),
              _circleActionButton(
                icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite
                    ? LearningPalette.danger
                    : LearningPalette.gray,
                background: isFavorite
                    ? const Color(0xFFFFF2F2)
                    : LearningPalette.background,
                isLoading: isUpdating,
                onTap: () => _toggleFavorite(word),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeButton({
    required String title,
    required IconData icon,
    required Color color,
    required Color background,
    required VoidCallback? onTap,
  }) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: LearningPalette.background,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(icon, color: LearningPalette.dark, size: 18),
      ),
    );
  }

  Widget _circleActionButton({
    required IconData icon,
    required Color color,
    required Color background,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: isLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon, color: color, size: 18),
      ),
    );
  }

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
              'Khong the tai chi tiet topic',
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
                height: 1.5,
                color: LearningPalette.gray,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _loadDetail,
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

  Future<void> _toggleFavorite(WordItemData word) async {
    if (_favoriteLoadingIds.contains(word.wordId)) {
      return;
    }

    final wasFavorite = _favoriteWordIds.contains(word.wordId);
    setState(() {
      _favoriteLoadingIds.add(word.wordId);
      if (wasFavorite) {
        _favoriteWordIds.remove(word.wordId);
      } else {
        _favoriteWordIds.add(word.wordId);
      }
    });

    try {
      if (wasFavorite) {
        await _studyApiService.removeFavorite(word.wordId);
      } else {
        await _studyApiService.addFavorite(word.wordId);
      }

      if (!mounted) {
        return;
      }

      StudySyncService.instance.notifyFavoriteChanged(
        wordId: word.wordId,
        isFavorite: !wasFavorite,
      );
      _showMessage(
        wasFavorite
            ? '"${word.wordText}" da duoc bo khoi muc yeu thich.'
            : '"${word.wordText}" da duoc them vao muc yeu thich.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        if (wasFavorite) {
          _favoriteWordIds.add(word.wordId);
        } else {
          _favoriteWordIds.remove(word.wordId);
        }
      });
      _showMessage(
        _errorText(error, fallback: 'Khong the cap nhat yeu thich luc nay.'),
      );
    } finally {
      if (mounted) {
        setState(() => _favoriteLoadingIds.remove(word.wordId));
      }
    }
  }

  int _accuracy(int correct, int incorrect) {
    final total = correct + incorrect;
    if (total == 0) {
      return 0;
    }
    return ((correct / total) * 100).round();
  }

  Color _accentColor(String seed) {
    const colors = [
      LearningPalette.blue,
      LearningPalette.danger,
      LearningPalette.cyan,
      LearningPalette.success,
      LearningPalette.gold,
    ];
    return colors[seed.hashCode.abs() % colors.length];
  }

  Color _difficultyColor(String? level) {
    switch (level?.toUpperCase()) {
      case 'A1':
      case 'A2':
        return LearningPalette.success;
      case 'B1':
      case 'B2':
        return LearningPalette.blue;
      case 'C1':
      case 'C2':
        return LearningPalette.gold;
      default:
        return LearningPalette.gray;
    }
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
}

class _TopicDetailBundle {
  const _TopicDetailBundle({
    required this.topic,
    required this.words,
    required this.progress,
    required this.quizzes,
    required this.favoriteWordIds,
  });

  final TopicSummaryData topic;
  final List<WordItemData> words;
  final TopicProgressData progress;
  final List<QuizSummaryData> quizzes;
  final Set<String> favoriteWordIds;
}

class _OverviewCardData {
  const _OverviewCardData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.background,
    required this.color,
    required this.icon,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color background;
  final Color color;
  final IconData icon;
}
