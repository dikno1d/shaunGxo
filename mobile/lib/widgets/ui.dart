import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.border,
    this.onTap,
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? border;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: border ?? theme.dividerColor.withValues(alpha: 0.7),
        ),
        boxShadow: color == null && theme.brightness == Brightness.light
            ? [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.035),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: card,
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.padding,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(2, 0, 2, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                action!,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    this.color,
    this.textColor,
    this.icon,
    this.dense = false,
    this.border,
  });

  final String label;
  final Color? color;
  final Color? textColor;
  final IconData? icon;
  final bool dense;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = color ?? theme.colorScheme.surface;
    final fg = textColor ?? theme.colorScheme.onSurface;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 10 : 12,
        vertical: dense ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 13 : 15, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: dense ? 11 : 12,
            ),
          ),
        ],
      ),
    );
  }
}

class TrustPill extends StatelessWidget {
  const TrustPill(this.score, {super.key, this.dark = false});

  final int score;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Pill(
      'Trust $score · ${trustTier(score)}',
      icon: Icons.verified_user_outlined,
      color: dark ? AppColors.mint.withValues(alpha: 0.14) : AppColors.mintSoft,
      textColor: dark ? AppColors.mint : AppColors.mintInk,
      border: dark
          ? AppColors.mint.withValues(alpha: 0.32)
          : Colors.transparent,
    );
  }
}

class AvatarCircle extends StatelessWidget {
  const AvatarCircle(
    this.name, {
    super.key,
    this.size = 48,
    this.dark = false,
    this.background,
  });

  final String name;
  final double size;
  final bool dark;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final palette = [
      AppColors.mintSoft,
      AppColors.amberSoft,
      AppColors.purpleSoft,
      AppColors.blueSoft,
      const Color(0xFFE8E4FF),
    ];
    final fgPalette = [
      AppColors.mintInk,
      const Color(0xFF95601F),
      const Color(0xFF5547B8),
      const Color(0xFF2E5FA8),
      const Color(0xFF4338CA),
    ];
    final idx = name.isEmpty
        ? 0
        : name.codeUnits.fold(0, (a, b) => a + b) % palette.length;
    final bg = background ?? (dark ? AppColors.mint : palette[idx]);
    final fg = background != null || dark ? AppColors.darkBg : fgPalette[idx];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        initials(name),
        style: TextStyle(
          color: fg,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge(
    this.icon, {
    super.key,
    this.background,
    this.color,
    this.size = 44,
  });

  final IconData icon;
  final Color? background;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? AppColors.mintSoft,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: color ?? AppColors.mintInk, size: size * 0.5),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.color,
    this.textColor,
    this.height = 54,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Color? color;
  final Color? textColor;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: textColor ?? Colors.white,
            ),
          )
        else if (icon != null)
          Icon(icon, size: 19, color: textColor ?? Colors.white),
        if (loading || icon != null) const SizedBox(width: 9),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: textColor ?? Colors.white,
            ),
          ),
        ),
      ],
    );
    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color ?? AppColors.primary,
          disabledBackgroundColor: (color ?? AppColors.primary).withValues(
            alpha: 0.55,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        child: child,
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.color,
    this.height = 48,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.primary;
    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          side: BorderSide(color: fg.withValues(alpha: 0.55), width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine(
    this.value, {
    super.key,
    this.height = 8,
    this.color,
    this.background,
  });

  final double value;
  final double height;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor:
            background ?? theme.dividerColor.withValues(alpha: 0.5),
        valueColor: AlwaysStoppedAnimation(color ?? AppColors.primary),
      ),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  const KeyValueRow(
    this.label,
    this.value, {
    super.key,
    this.mono = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool mono;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor,
                fontFeatures: mono
                    ? const [FontFeature.tabularFigures()]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      child: Column(
        children: [
          IconBadge(icon, size: 54),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (action != null && onAction != null) ...[
            const SizedBox(height: 16),
            TextButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key, this.onClose});

  final String message;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.red, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF9B2C2C),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onClose != null)
            GestureDetector(
              onTap: onClose,
              child: const Icon(
                Icons.close,
                color: Color(0xFF9B2C2C),
                size: 16,
              ),
            ),
        ],
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Loading'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          const SizedBox(height: 12),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class TagChip extends StatelessWidget {
  const TagChip(this.tag, {super.key, this.selected = false, this.onTap});

  final String tag;
  final bool selected;
  final VoidCallback? onTap;

  static final Map<String, Color> _colors = {
    'commute': AppColors.purple,
    'refill': AppColors.blue,
    'repair': AppColors.amber,
    'recycle': AppColors.mintInk,
    'food': const Color(0xFF8B5CF6),
    'energy': AppColors.amber,
    'hazard': AppColors.red,
    'restoration': AppColors.primary,
    'market': AppColors.purple,
    'general': AppColors.muted,
  };

  @override
  Widget build(BuildContext context) {
    final accent = _colors[tag] ?? AppColors.muted;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : Theme.of(context).dividerColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!selected) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              tagLabel(tag),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MiniBars extends StatelessWidget {
  const MiniBars({
    super.key,
    required this.values,
    this.labels,
    this.height = 74,
    this.color,
    this.background,
    this.highlightIndex,
    this.showGrid = false,
  });

  final List<double> values;
  final List<String>? labels;
  final double height;
  final Color? color;
  final Color? background;
  final int? highlightIndex;
  final bool showGrid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = values.isEmpty
        ? 1.0
        : values.reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        if (showGrid)
          Container(
            height: 1,
            color: theme.dividerColor.withValues(alpha: 0.5),
          ),
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < values.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          height: math.max(
                            3.0,
                            (values[i] / (maxValue == 0 ? 1 : maxValue)) *
                                (height - 4),
                          ),
                          decoration: BoxDecoration(
                            color: highlightIndex == i
                                ? (color ?? AppColors.mint)
                                : (values[i] > 0
                                      ? (color ?? AppColors.primary).withValues(
                                          alpha: 0.38,
                                        )
                                      : (background ??
                                            theme.dividerColor.withValues(
                                              alpha: 0.4,
                                            ))),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (labels != null) ...[
          const SizedBox(height: 7),
          Row(
            children: [
              for (var i = 0; i < labels!.length; i++)
                Expanded(
                  child: Text(
                    labels![i],
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: highlightIndex == i
                          ? (color ?? AppColors.primary)
                          : null,
                      fontWeight: highlightIndex == i
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class QrPattern extends StatelessWidget {
  const QrPattern({super.key, required this.seed, this.size = 120, this.color});

  final String seed;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: CustomPaint(painter: _QrPainter(seed, color ?? AppColors.ink)),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.seed, this.color);

  final String seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 25;
    final cell = size.width / grid;
    final rand = math.Random(
      seed.codeUnits.fold<int>(17, (a, b) => a * 31 + b),
    );
    final paint = Paint()..color = color;

    void finder(int x, int y) {
      paint.style = PaintingStyle.fill;
      canvas.drawRect(
        Rect.fromLTWH(x * cell, y * cell, cell * 7, cell * 7),
        paint,
      );
      paint.color = Colors.white;
      canvas.drawRect(
        Rect.fromLTWH((x + 1) * cell, (y + 1) * cell, cell * 5, cell * 5),
        paint,
      );
      paint.color = color;
      canvas.drawRect(
        Rect.fromLTWH((x + 2) * cell, (y + 2) * cell, cell * 3, cell * 3),
        paint,
      );
    }

    for (var y = 0; y < grid; y++) {
      for (var x = 0; x < grid; x++) {
        final inFinder =
            (x < 8 && y < 8) ||
            (x > grid - 9 && y < 8) ||
            (x < 8 && y > grid - 9);
        if (inFinder) continue;
        if (rand.nextBool()) {
          final inset = cell * (rand.nextDouble() * 0.16);
          canvas.drawRect(
            Rect.fromLTWH(
              x * cell + inset,
              y * cell + inset,
              cell - inset * 2,
              cell - inset * 2,
            ),
            paint,
          );
        }
      }
    }
    finder(0, 0);
    finder(grid - 7, 0);
    finder(0, grid - 7);
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.color != color;
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color,
    this.background,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? color;
  final Color? background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            IconBadge(icon!, size: 36, background: background, color: color),
            const SizedBox(height: 12),
          ],
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 22),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: theme.textTheme.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.index,
    required this.onChanged,
    this.dark = false,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final bool dark;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.add_circle_outline, Icons.add_circle_rounded, 'Earn'),
    (
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet_rounded,
      'Wallet',
    ),
    (Icons.storefront_outlined, Icons.storefront_rounded, 'Market'),
    (Icons.person_outline, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: dark ? AppColors.darkBg : theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.7)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: i == index
                                ? (dark
                                      ? AppColors.mint.withValues(alpha: 0.14)
                                      : AppColors.mintSoft)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(
                            i == index ? _items[i].$2 : _items[i].$1,
                            size: 23,
                            color: i == index
                                ? (dark ? AppColors.mint : AppColors.primary)
                                : (dark
                                      ? const Color(0xFF9AA3C0)
                                      : AppColors.muted),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _items[i].$3,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: i == index
                                ? (dark ? AppColors.mint : AppColors.primary)
                                : (dark
                                      ? const Color(0xFF9AA3C0)
                                      : AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showAppSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.muted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      );
    },
  );
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              color: error ? AppColors.red : AppColors.mint,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

String stateError(AppState state) =>
    state.error ?? 'Something went wrong. Please try again.';
