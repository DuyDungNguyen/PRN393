// lib/widgets/mobile_frame.dart

import 'package:e_learning_flutter/features/home/screens/home_screen.dart';
import 'package:flutter/material.dart';

const Color qBlue = Color(0xFF4255FF);
const Color qDark = Color(0xFF2E3856);
const Color qGray = Color(0xFF939BB4);

// ── Nav items model ────────────────────────────────────────────────────────────
class _NavItem {
  final IconData icon;
  final String label, path;
  final bool Function(String) match;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.path,
    required this.match,
  });
}

const _navItems = [
  _NavItem(icon: Icons.home_outlined,       label: 'Trang chủ', path: '/home',
      match: _matchHome),
  _NavItem(icon: Icons.search,              label: 'Khám phá',  path: '/topics',
      match: _matchTopics),
  _NavItem(icon: Icons.menu_book_outlined,  label: 'Thư viện',  path: '/library',
      match: _matchLibrary),
  _NavItem(icon: Icons.person_outline,      label: 'Hồ sơ',     path: '/profile',
      match: _matchProfile),
];

// top-level matchers (vì const không nhận lambda closure)
bool _matchHome(String p)    => p == '/home';
bool _matchTopics(String p)  => p.startsWith('/topics');
bool _matchLibrary(String p) => p == '/library';
bool _matchProfile(String p) => p == '/profile';

// ── MobileFrame ────────────────────────────────────────────────────────────────
class MobileFrame extends StatelessWidget {
  final Widget child;
  final bool isAuth;   // login / register → no bottom nav, white status
  final bool isAdmin;  // admin → no main bottom nav

  const MobileFrame({
    super.key,
    required this.child,
    this.isAuth  = false,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    final noNav       = isAuth || isAdmin;
    final statusColor = isAuth ? Colors.white : qDark;

    return Center(
      child: Container(
        width: 375,
        height: 812,
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(54),
          boxShadow: [
            const BoxShadow(color: Color(0x662E3856), blurRadius: 120, offset: Offset(0, 60)),
            const BoxShadow(color: Color(0x1F4255FF), blurRadius: 40,  offset: Offset(0, 20)),
          ],
        ),
        padding: const EdgeInsets.all(10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(44),
          child: Stack(
            children: [
              // ── Background ──────────────────────────────────────────────
              Container(color: const Color(0xFFF6F7FB)),

              // ── Content ─────────────────────────────────────────────────
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: noNav ? 0 : 72,
                child: ClipRect(child: child),
              ),

              // ── Status Bar ──────────────────────────────────────────────
              Positioned(
                top: 0, left: 0, right: 0,
                child: _StatusBar(color: statusColor),
              ),

              // ── Bottom Nav (hidden for auth & admin) ────────────────────
              if (!noNav)
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: _BottomNav(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Status Bar ─────────────────────────────────────────────────────────────────
class _StatusBar extends StatelessWidget {
  final Color color;
  const _StatusBar({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 4),
      child: Row(
        children: [
          // Time
          Text('9:41',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              )),
          // Notch
          const Spacer(),
          Container(
            width: 112, height: 22,
            decoration: const BoxDecoration(
              color: Color(0xFF111111),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
          ),
          const Spacer(),
          // Icons
          Row(
            children: [
              _SignalIcon(color: color),
              const SizedBox(width: 6),
              Icon(Icons.wifi, size: 14, color: color),
              const SizedBox(width: 6),
              _BatteryIcon(color: color),
            ],
          ),
        ],
      ),
    );
  }
}

class _SignalIcon extends StatelessWidget {
  final Color color;
  const _SignalIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (i) {
        return Container(
          width: 3,
          height: 4.0 + i * 2.5,
          margin: const EdgeInsets.only(right: 1),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(1),
          ),
        );
      }),
    );
  }
}

class _BatteryIcon extends StatelessWidget {
  final Color color;
  const _BatteryIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22, height: 11,
          decoration: BoxDecoration(
            border: Border.all(color: color.withOpacity(0.4), width: 1),
            borderRadius: BorderRadius.circular(3),
          ),
          padding: const EdgeInsets.all(1.5),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
        ),
        Container(
          width: 2, height: 5,
          decoration: BoxDecoration(
            color: color.withOpacity(0.4),
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(1)),
          ),
        ),
      ],
    );
  }
}

// ── Bottom Navigation Bar ──────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  _BottomNav();

  @override
  Widget build(BuildContext context) {
    // Lấy route hiện tại — dùng GoRouter: GoRouterState.of(context).uri.path
    // Dùng Navigator đơn giản thì hardcode active tab qua ModalRoute:
    final currentPath = ModalRoute.of(context)?.settings.name ?? '/home';

    return Container(
      height: 72,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFECEEF5), width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: _navItems.map((item) {
            final active = item.match(currentPath);
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  // Dùng GoRouter: context.go(item.path)
                  Navigator.pushReplacementNamed(context, item.path);
                },
                behavior: HitTestBehavior.opaque,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      active ? _filledIcon(item.icon) : item.icon,
                      size: 22,
                      color: active ? qBlue : qGray,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? qBlue : qGray,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Chuyển outline → filled khi active
  IconData _filledIcon(IconData icon) {
    if (icon == Icons.home_outlined)      return Icons.home;
    if (icon == Icons.menu_book_outlined) return Icons.menu_book;
    if (icon == Icons.person_outline)     return Icons.person;
    return icon; // search không có filled variant
  }
}
