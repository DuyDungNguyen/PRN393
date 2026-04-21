import 'package:flutter/material.dart';
import '../../app/routes.dart';

class AppBottomNav extends StatelessWidget {
  final int activeIndex;
  
  const AppBottomNav({
    super.key,
    required this.activeIndex,
  });

  static const Color qBlue = Color(0xFF4255FF);
  static const Color qGray = Color(0xFF939BB4);

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_rounded, 'Trang chủ', AppRoutes.home),
      (Icons.menu_book_outlined, 'Chủ đề', AppRoutes.topics),
      (Icons.favorite_border, 'Yêu thích', AppRoutes.favorites),
      (Icons.person_outline, 'Hồ sơ', AppRoutes.profile),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFECEEF5))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: items.asMap().entries.map((e) {
              final i = e.key;
              final item = e.value;
              final selected = i == activeIndex;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!selected) {
                      Navigator.pushReplacementNamed(context, item.$3);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? _filledIcon(item.$1) : item.$1,
                        size: 22,
                        color: selected ? qBlue : qGray,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          color: selected ? qBlue : qGray,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (selected)
                        Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: qBlue,
                            shape: BoxShape.circle,
                          ),
                        )
                      else
                        const SizedBox(height: 4),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  IconData _filledIcon(IconData outline) {
    if (outline == Icons.home_rounded) return Icons.home_rounded;
    if (outline == Icons.menu_book_outlined) return Icons.menu_book;
    if (outline == Icons.favorite_border) return Icons.favorite;
    if (outline == Icons.person_outline) return Icons.person;
    return outline;
  }
}
