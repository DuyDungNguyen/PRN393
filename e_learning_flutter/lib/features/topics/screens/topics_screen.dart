import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../core/models/api_models.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/widgets/app_bottom_nav.dart';

const _qBlue   = Color(0xFF4255FF);
const _qDark   = Color(0xFF2E3856);
const _qGray   = Color(0xFF939BB4);
const _qYellow = Color(0xFFFFCD1F);
const _qBg     = Color(0xFFF6F7FB);

class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key});
  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  final _api = StudyApiService();
  final _searchCtrl = TextEditingController();
  late Future<List<TopicSummaryData>> _future;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _future = _api.getTopics(includeStats: true);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _qBg,
      bottomNavigationBar: const AppBottomNav(activeIndex: 1),
      body: FutureBuilder<List<TopicSummaryData>>(
        future: _future,
        builder: (context, snap) {
          return CustomScrollView(
            slivers: [
              // ── Header ────────────────────────────────────────────────
              SliverToBoxAdapter(child: _buildHeader()),
              // ── Search ────────────────────────────────────────────────
              SliverToBoxAdapter(child: _buildSearch()),
              // ── Body ──────────────────────────────────────────────────
              if (snap.connectionState != ConnectionState.done)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: _qBlue)),
                )
              else if (snap.hasError || !snap.hasData)
                SliverFillRemaining(child: _buildError())
              else ...[
                SliverToBoxAdapter(child: _buildSummaryBar(snap.data!)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) {
                        final filtered = snap.data!
                            .where((t) => t.topicName
                                .toLowerCase()
                                .contains(_search.toLowerCase()))
                            .toList();
                        if (i >= filtered.length) return null;
                        return _buildCard(filtered[i]);
                      },
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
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
          const Expanded(
            child: Text(
              'Chủ đề',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: _qDark,
              ),
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: _qBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.tune, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  // ── Search ──────────────────────────────────────────────────────────────────
  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECEEF5)),
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _search = v),
          style: const TextStyle(fontSize: 14, color: _qDark),
          decoration: InputDecoration(
            hintText: 'Tìm chủ đề...',
            hintStyle: const TextStyle(color: _qGray, fontSize: 14),
            prefixIcon: const Icon(Icons.search, color: _qGray, size: 20),
            suffixIcon: _search.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() => _search = '');
                    },
                    child: const Icon(Icons.close, color: _qGray, size: 18),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  // ── Summary bar ─────────────────────────────────────────────────────────────
  Widget _buildSummaryBar(List<TopicSummaryData> all) {
    final filtered = all
        .where((t) =>
            t.topicName.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          const Icon(Icons.menu_book_outlined, size: 14, color: _qGray),
          const SizedBox(width: 6),
          Text(
            '${filtered.length} chủ đề',
            style: const TextStyle(
              fontSize: 12,
              color: _qGray,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ── Topic card ──────────────────────────────────────────────────────────────
  Widget _buildCard(TopicSummaryData topic) {
    final pct = (topic.completionRate / 100).clamp(0.0, 1.0).toDouble();
    final colors = [_qBlue, const Color(0xFFFF6B6B), const Color(0xFF26C6DA),
        const Color(0xFF1DB954), _qYellow];
    final accent = colors[topic.topicId.hashCode % colors.length];

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/topics/${topic.topicId}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0C2E3856), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          children: [
            // Accent top bar
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Icon
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.menu_book_outlined,
                        color: accent, size: 24),
                  ),
                  const SizedBox(width: 14),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          topic.topicName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: _qDark,
                          ),
                        ),
                        if (topic.description?.trim().isNotEmpty == true) ...[
                          const SizedBox(height: 3),
                          Text(
                            topic.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: _qGray),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _chip('${topic.wordCount} từ', _qBlue),
                            const SizedBox(width: 6),
                            _chip('${topic.learnedWords} đã học',
                                const Color(0xFF1DB954)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  minHeight: 5,
                                  backgroundColor: const Color(0xFFECEEF5),
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(accent),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${(pct * 100).round()}%',
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _qGray),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Play button
                  GestureDetector(
                    onTap: topic.wordCount == 0
                        ? null
                        : () => Navigator.pushNamed(
                            context, '/flashcard/${topic.topicId}'),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: topic.wordCount == 0
                            ? const Color(0xFFECEEF5)
                            : _qBlue,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.play_arrow,
                          size: 20,
                          color: topic.wordCount == 0
                              ? _qGray
                              : Colors.white),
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

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  // ── Error ────────────────────────────────────────────────────────────────────
  Widget _buildError() {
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
            const Text(
              'Không tải được chủ đề',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _qDark),
            ),
            const SizedBox(height: 8),
            const Text(
              'Kiểm tra kết nối và thử lại.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _qGray),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(
                  () => _future = _api.getTopics(includeStats: true)),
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
