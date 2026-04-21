import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../core/models/api_models.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/services/study_sync_service.dart';
import '../../../core/widgets/app_bottom_nav.dart';

const _qBlue  = Color(0xFF4255FF);
const _qDark  = Color(0xFF2E3856);
const _qGray  = Color(0xFF939BB4);
const _qRed   = Color(0xFFFF6B6B);
const _qBg    = Color(0xFFF6F7FB);

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _api = StudyApiService();
  List<FavoriteWordData> _favs = const [];
  bool _isLoading = true;
  String? _error;
  final Set<String> _pending = {};
  String _search = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    StudySyncService.instance.events.addListener(_onSync);
  }


  @override
  void dispose() {
    StudySyncService.instance.events.removeListener(_onSync);
    _searchCtrl.dispose();
    super.dispose();
  }


  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) setState(() { _isLoading = true; _error = null; });
    try {
      final data = await _api.getFavorites();
      if (!mounted) return;
      setState(() { _favs = data; _isLoading = false; _error = null; });
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Không thể tải danh sách yêu thích.';
      if (_favs.isNotEmpty) {
        setState(() => _isLoading = false);
        _msg(msg);
      } else {
        setState(() { _error = msg; _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _qBg,
      bottomNavigationBar: const AppBottomNav(activeIndex: 2),
      body: Column(
        children: [
          _buildHeader(),
          if (_favs.isNotEmpty || _search.isNotEmpty) _buildSearch(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 20, right: 20, bottom: 16,
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Yêu thích ❤️',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: _qDark)),
              ],
            ),
          ),
          if (_favs.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F0),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${_favs.length} từ',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _qRed),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFECEEF5)),
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _search = v),
          style: const TextStyle(fontSize: 14, color: _qDark),
          decoration: InputDecoration(
            hintText: 'Tìm trong yêu thích...',
            hintStyle: const TextStyle(color: _qGray, fontSize: 14),
            prefixIcon: const Icon(Icons.search, color: _qGray, size: 20),
            suffixIcon: _search.isNotEmpty
                ? GestureDetector(
                    onTap: () { _searchCtrl.clear(); setState(() => _search = ''); },
                    child: const Icon(Icons.close, color: _qGray, size: 18),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _favs.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _qBlue));
    }
    if (_favs.isEmpty && _error != null) return _buildError(_error!);
    if (_favs.isEmpty) return _buildEmpty();

    final filtered = _search.isEmpty
        ? _favs
        : _favs
            .where((f) =>
                f.wordText.toLowerCase().contains(_search.toLowerCase()) ||
                f.meaning.toLowerCase().contains(_search.toLowerCase()))
            .toList();

    return RefreshIndicator(
      color: _qBlue,
      onRefresh: () => _load(showLoading: false),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: filtered.isEmpty ? 1 : filtered.length,
        itemBuilder: (ctx, i) {
          if (filtered.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Column(
                  children: [
                    const Icon(Icons.search_off, size: 40, color: _qGray),
                    const SizedBox(height: 12),
                    Text('Không tìm thấy "$_search"',
                        style: const TextStyle(color: _qGray, fontSize: 14)),
                  ],
                ),
              ),
            );
          }
          return _buildCard(filtered[i]);
        },
      ),
    );
  }

  Widget _buildCard(FavoriteWordData item) {
    final isRemoving = _pending.contains(item.wordId);
    final topicRoute = item.topicId != null ? '/topics/${item.topicId}' : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x0C2E3856), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          // Red top bar
          Container(
            height: 3,
            decoration: const BoxDecoration(
              color: _qRed,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F0),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.favorite, color: _qRed, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.wordText,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: _qDark)),
                      const SizedBox(height: 3),
                      Text(item.meaning,
                          style: const TextStyle(
                              fontSize: 13, color: _qDark, height: 1.5)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        if (item.partOfSpeech?.trim().isNotEmpty == true)
                          _tag(item.partOfSpeech!),
                        if (item.phonetic?.trim().isNotEmpty == true)
                          _tag(item.phonetic!, icon: Icons.volume_up),
                        if (item.topicName?.trim().isNotEmpty == true &&
                            topicRoute != null)
                          GestureDetector(
                            onTap: () =>
                                Navigator.pushNamed(context, topicRoute),
                            child: _tag(item.topicName!, color: _qBlue),
                          ),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: isRemoving ? null : () => _remove(item),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: isRemoving
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _qRed))
                        : const Icon(Icons.favorite, color: _qRed, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(String text,
      {Color color = _qGray, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(text,
              style: TextStyle(
                  fontSize: 10, color: color, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F0),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.favorite_border, size: 36, color: _qRed),
            ),
            const SizedBox(height: 16),
            const Text('Chưa có từ yêu thích',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _qDark)),
            const SizedBox(height: 8),
            const Text(
              'Khi học, nhấn ❤️ để lưu từ vào đây.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _qGray, height: 1.5),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.topics),
              style: ElevatedButton.styleFrom(
                backgroundColor: _qBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Học ngay',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_outlined, size: 40, color: _qBlue),
          const SizedBox(height: 16),
          const Text('Không tải được',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _qDark)),
          const SizedBox(height: 8),
          Text(msg, textAlign: TextAlign.center,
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

  Future<void> _remove(FavoriteWordData item) async {
    if (_pending.contains(item.wordId)) return;
    final prev = List<FavoriteWordData>.from(_favs);
    setState(() {
      _pending.add(item.wordId);
      _favs = _favs.where((f) => f.wordId != item.wordId).toList();
    });
    try {
      await _api.removeFavorite(item.wordId);
      if (!mounted) return;
      StudySyncService.instance
          .notifyFavoriteChanged(wordId: item.wordId, isFavorite: false);
      _msg('"${item.wordText}" đã xóa khỏi yêu thích.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _favs = prev);
      _msg(e is ApiException ? e.message : 'Không xóa được từ này.');
    } finally {
      if (mounted) setState(() => _pending.remove(item.wordId));
    }
  }

  void _msg(String m) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  void _onSync() {
    if (!mounted) return;
    final ev = StudySyncService.instance.events.value;
    if (ev.type == StudySyncEventType.favoriteChanged || 
        ev.type == StudySyncEventType.studySessionFinished) {
      _load(showLoading: false);
    }
  }
}

