import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/theme_style.dart';

/// Section header used across every page.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.icon});

  final String title;
  final Widget? action;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AmosSpacing.xl,
        bottom: AmosSpacing.sm,
        left: AmosSpacing.lg,
        right: AmosSpacing.lg,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: AmosColors.primary),
            const SizedBox(width: 7),
          ],
          Expanded(
            child: Text(
              title,
              style: AmosType.h2.copyWith(fontSize: 15.5),
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Smoked-glass container — the standard BLACKRIDGE card.
///
/// Translucent fill over the Jet Black canvas with a hairline edge. [sheen]
/// adds the faint cherry reflection; keep it to hero panels only, so red stays
/// the signature rather than the dominant colour.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.sheen = false,
    this.strong = false,
    this.radius = AmosRadius.lg,
    this.padding = const EdgeInsets.all(AmosSpacing.lg),
    this.onTap,
  });

  final Widget child;
  final bool sheen;
  final bool strong;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      decoration: AmosGlass.box(
        radius: radius,
        sheen: sheen,
        strong: strong,
      ),
      padding: padding,
      child: child,
    );
    if (onTap == null) return box;
    final t = AmosStyleScope.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(
          radius == AmosRadius.lg ? t.radiusLg : radius),
      child: box,
    );
  }
}

/// True glass: a live blur of whatever sits behind it.
///
/// Reserved for surfaces that genuinely float above content — the navigation
/// bars, sheets, dialogs and the FAB. Blurring every card would cost more than
/// it buys, so ordinary cards use [GlassCard] instead.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius,
    this.sheen = false,
    this.sigma,
    this.color,
    this.border,
  });

  final Widget child;

  /// `null` means "use the active style's radius". Navigation bars pass the
  /// style's own [AmosStyleTokens.navRadius] so they follow it exactly.
  final double? radius;
  final bool sheen;

  /// Backdrop blur. `null` means "ask the active style" — flat styles get no
  /// blur at all, which is both the correct look and the correct cost.
  final double? sigma;

  /// Override the wash — bars use a near-opaque graphite so the blur behind
  /// them reads as frosted glass rather than as a window.
  final Color? color;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final t = AmosStyleScope.tokens;
    final effectiveSigma = sigma ?? t.blurSigma;
    final r = BorderRadius.circular(radius ?? t.radiusLg);

    Widget surface = DecoratedBox(
      decoration: color == null && border == null
          ? AmosGlass.box(radius: radius ?? t.radiusLg, sheen: sheen, strong: true)
          : BoxDecoration(
              color: color ?? t.fill,
              borderRadius: r,
              border: border ?? (t.borderWidth > 0 ? t.border : const Border()),
              boxShadow: t.shadow,
              gradient: sheen || t.sheen
                  ? const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      stops: [0, .45, 1],
                      colors: [
                        AmosGlass.sheen,
                        Colors.transparent,
                        Colors.transparent,
                      ],
                    )
                  : null,
            ),
      child: child,
    );

    // No blur, no clip: flat styles render straight onto the canvas.
    if (effectiveSigma <= 0) return surface;

    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: effectiveSigma, sigmaY: effectiveSigma),
        child: surface,
      ),
    );
  }
}

/// Flat metric tile used by dashboards.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.accent = AmosColors.primary,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AmosSpacing.lg),
      decoration: AmosGlass.box(radius: AmosRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: AmosType.caption.copyWith(
                    color: AmosColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: AmosType.numberLarge),
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(
              caption!,
              style: AmosType.caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AmosRadius.lg),
      child: content,
    );
  }
}

/// Card with a title bar and a body — the workhorse container.
class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(AmosSpacing.lg),
    this.onTap,
  });

  final String title;
  final IconData? icon;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AmosGlass.box(radius: AmosRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AmosSpacing.lg,
                AmosSpacing.lg,
                AmosSpacing.lg,
                AmosSpacing.sm,
              ),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 15, color: AmosColors.primary),
                    const SizedBox(width: 7),
                  ],
                  Expanded(
                    child: Text(title,
                        style: AmosType.h3.copyWith(fontSize: 14)),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Status pill — small, rectangular, never candy-colored.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.color, this.filled = false});

  final String label;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AmosColors.info;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: filled ? c.withOpacity(.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(AmosRadius.sm),
        border: Border.all(color: c.withOpacity(filled ? .5 : .7), width: 1),
      ),
      child: Text(
        label,
        style: AmosType.caption.copyWith(
          color: filled ? c : c.withOpacity(.9),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Empty / placeholder state — always explicit, never a fake feature.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AmosSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AmosColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AmosRadius.md),
                border: Border.all(color: AmosColors.border),
              ),
              child: Icon(icon, color: AmosColors.textMuted, size: 24),
            ),
            const SizedBox(height: AmosSpacing.lg),
            Text(title, style: AmosType.h3, textAlign: TextAlign.center),
            const SizedBox(height: AmosSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                message,
                style: AmosType.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AmosSpacing.lg),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Primary button with a busy state.
class AmosButton extends StatelessWidget {
  const AmosButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.busy = false,
    this.expanded = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool expanded;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = AmosStyleScope.tokens;

    final child = busy
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16),
                const SizedBox(width: 7),
              ],
              Text(label),
            ],
          );

    // The style owns the shape and the fill. A style that also defines a
    // gradient (Skeuomorphism, Maximalism) renders a transparent button over
    // that gradient, so the gradient is actually visible.
    final ButtonStyle base = danger
        ? ElevatedButton.styleFrom(
            backgroundColor: AmosColors.surfaceRaised,
            foregroundColor: AmosColors.error,
            side: const BorderSide(color: AmosColors.error),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(t.buttonRadius),
            ),
            textStyle: AmosType.button,
          )
        : ElevatedButton.styleFrom(
            backgroundColor: t.buttonGradient == null
                ? t.buttonFill
                : Colors.transparent,
            foregroundColor: AmosColors.textOnPrimary,
            disabledBackgroundColor: AmosColors.surfaceRaised,
            disabledForegroundColor: AmosColors.textMuted,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(t.buttonRadius),
            ),
            textStyle: AmosType.button,
          ).copyWith(
            overlayColor: MaterialStateProperty.resolveWith<Color?>((states) {
              if (states.contains(MaterialState.pressed)) {
                return Colors.white.withOpacity(.22);
              }
              if (states.contains(MaterialState.hovered)) {
                return Colors.white.withOpacity(.12);
              }
              return null;
            }),
          );

    Widget btn = ElevatedButton(
      onPressed: busy ? null : onPressed,
      style: base,
      child: child,
    );

    // Custom depth: Flutter's `elevation` cannot express a hard offset
    // shadow (Brutalism) or a dual opposed shadow (Neumorphism), so the
    // style's own BoxShadows are drawn directly around the button.
    btn = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(t.buttonRadius),
        gradient: danger ? null : t.buttonGradient,
        color: danger || t.buttonGradient != null ? null : t.buttonFill,
        boxShadow: danger ? const [] : t.buttonShadow,
      ),
      child: btn,
    );

    if (!expanded) return btn;
    return SizedBox(width: double.infinity, child: btn);
  }
}

/// Search field with a leading icon.
class AmosSearchField extends StatelessWidget {
  const AmosSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: AmosType.body,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, size: 18),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 16),
                onPressed: () {
                  controller.clear();
                  onChanged?.call('');
                },
              ),
      ),
    );
  }
}

/// Horizontal chip filter row.
class ChipBar<T> extends StatelessWidget {
  const ChipBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.labelOf,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelect;
  final String Function(T) labelOf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AmosSpacing.lg),
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, i) {
          final o = options[i];
          final isSel = o == selected;
          return InkWell(
            onTap: () => onSelect(o),
            borderRadius: BorderRadius.circular(AmosRadius.sm),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSel ? AmosColors.primarySoft : AmosColors.surface,
                borderRadius: BorderRadius.circular(AmosRadius.sm),
                border: Border.all(
                  color: isSel ? AmosColors.primary : AmosColors.border,
                ),
              ),
              child: Text(
                labelOf(o),
                style: AmosType.caption.copyWith(
                  color: isSel ? AmosColors.primary : AmosColors.textSecondary,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shows a compact snackbar with the AMIR OS styling.
void showAmosSnack(BuildContext context, String message,
    {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              size: 16,
              color: error ? AmosColors.error : AmosColors.success,
            ),
            const SizedBox(width: 9),
            Expanded(child: Text(message, style: AmosType.bodySmall)),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
}

/// Confirmation dialog — returns true when the user confirms.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'حذف',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: AmosType.h3),
      content: Text(message, style: AmosType.bodySmall),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('انصراف'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AmosColors.error),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Money text that switches style for negative values.
class MoneyText extends StatelessWidget {
  const MoneyText(this.amount,
      {super.key, this.currency = 'IRR', this.style});

  final double amount;
  final String currency;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final negative = amount < 0;
    final color = negative
        ? AmosColors.error
        : (amount > 0 ? AmosColors.success : AmosColors.textPrimary);
    return Text(
      Fmt.money(amount, currency: currency),
      style: (style ?? AmosType.body)
          .copyWith(color: color, fontWeight: FontWeight.w600),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.start,
    );
  }
}

/// Simple labeled text row for detail sheets.
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key, this.icon});

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AmosColors.textMuted),
            const SizedBox(width: 7),
          ],
          SizedBox(
            width: 96,
            child: Text(label, style: AmosType.caption),
          ),
          Expanded(
            child: Text(value, style: AmosType.bodySmall.copyWith(
              color: AmosColors.textPrimary,
            )),
          ),
        ],
      ),
    );
  }
}
