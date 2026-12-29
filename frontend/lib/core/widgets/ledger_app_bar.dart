import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_theme.dart';

/// Shared friendly AppBar matching KasirKu Simple clarity + Light/Dark theme switcher.
class LedgerAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LedgerAppBar({
    super.key,
    required this.title,
    required this.isDark,
    required this.onToggleTheme,
    this.extraActions = const [],
  });

  final String title;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final List<Widget> extraActions;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 59,
      backgroundColor: p.surfaceLow,
      elevation: 0,
      titleSpacing: 16,
      title: Row(
        children: [
          Image.asset(
            'assets/branding/app_icon_stitch.png',
            width: 38,
            height: 38,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.monoStyle(
                color: p.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                useGoogleFonts: useFonts,
              ),
            ),
          ),
        ],
      ),
      actions: [
        ...extraActions,
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            key: const ValueKey('theme_toggle_button'),
            tooltip: isDark ? 'Tema Terang' : 'Tema Gelap',
            onPressed: onToggleTheme,
            style: IconButton.styleFrom(
              backgroundColor: p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: p.outline),
              ),
            ),
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDark ? const Color(0xFFFBBF24) : p.textPrimary,
              size: 20,
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: p.outline),
      ),
    );
  }
}
