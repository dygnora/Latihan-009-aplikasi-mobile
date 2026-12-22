import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/theme_controller.dart';

/// Tombol aksi berbentuk pill membulat agar seluruh ikon AppBar seragam & rapi.
class AppBarActionButton extends StatelessWidget {
  final Widget icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const AppBarActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = backgroundColor ??
        (isDark
            ? Colors.amber.shade900.withAlpha(90)
            : Colors.amber.shade100.withAlpha(190));
    final fg = foregroundColor ??
        (isDark ? Colors.amber.shade200 : Colors.amber.shade900);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? Colors.amber.shade700.withAlpha(90)
                    : Colors.amber.shade300.withAlpha(150),
              ),
            ),
            child: IconTheme(
              data: IconThemeData(color: fg, size: 20),
              child: icon,
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol AppBar aksesibel berbentuk pill untuk beralih antara Mode Siang dan Malam.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        final isDark = themeMode == ThemeMode.dark;
        final label = isDark ? 'Mode Siang' : 'Mode Malam';
        return Semantics(
          label: 'Ubah ke $label',
          button: true,
          child: AppBarActionButton(
            tooltip: label,
            onPressed: ThemeController.toggle,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.72, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: Icon(
                isDark ? Icons.light_mode : Icons.dark_mode,
                key: ValueKey<bool>(isDark),
                size: 20,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// AppBar terpadu dengan tata letak seimbang, tombol aksi pill, dan garis bawah halus.
class AppHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final List<Widget> actions;
  final bool showThemeToggle;
  final bool centerTitle;

  const AppHeaderBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.actions = const [],
    this.showThemeToggle = true,
    this.centerTitle = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();

    Widget? leading;
    if (canPop) {
      leading = Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Center(
          child: AppBarActionButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      );
    } else if (leadingIcon != null) {
      leading = Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.amber.shade400, Colors.amber.shade700],
              ),
            ),
            child: Icon(leadingIcon, color: Colors.white, size: 20),
          ),
        ),
      );
    }

    final actionWidgets = <Widget>[
      if (showThemeToggle) const ThemeToggleButton(),
      ...actions,
    ];

    return AppBar(
      automaticallyImplyLeading: false,
      leading: leading,
      leadingWidth: leading != null ? 58 : null,
      centerTitle: centerTitle,
      titleSpacing: leading != null ? 8 : 16,
      title: subtitle == null
          ? Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            )
          : Column(
              crossAxisAlignment: centerTitle
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? Colors.amber.shade200.withAlpha(190)
                        : Colors.amber.shade900.withAlpha(180),
                  ),
                ),
              ],
            ),
      actions: [
        for (int i = 0; i < actionWidgets.length; i++) ...[
          Center(child: actionWidgets[i]),
          SizedBox(width: i == actionWidgets.length - 1 ? 14 : 8),
        ],
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: isDark
              ? Colors.amber.shade900.withAlpha(90)
              : Colors.amber.shade200.withAlpha(170),
        ),
      ),
    );
  }
}
