import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

const kPad = 16.0;
const kRadius = 12.0;
const kNavHeight = 64.0;

void tick() => HapticFeedback.selectionClick();
void thud() => HapticFeedback.mediumImpact();

/// Katta sarlavhali sahifa.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.children,
    this.bottomInset = true,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;
  final bool bottomInset;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(kPad + 4, top + 14, kPad, 18),
          sliver: SliverToBoxAdapter(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            subtitle!,
                            style: T.subhead.copyWith(
                              color: context.c.secondary,
                            ),
                          ),
                        ),
                      Text(
                        title,
                        style: T.largeTitle.copyWith(color: context.c.label),
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
        SliverList.list(children: children),
        SliverToBoxAdapter(
          child: SizedBox(height: (bottomInset ? kNavHeight : 0) + bottom + 24),
        ),
      ],
    );
  }
}

/// Oddiy ichki sahifa (orqaga strelkasi bilan).
class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    required this.title,
    required this.children,
    this.actions,
  });
  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: const BackBtn(),
        titleSpacing: 0,
        actions: [...?actions, const SizedBox(width: 8)],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.only(
          top: 8,
          bottom: MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: children,
      ),
    );
  }
}

class BackBtn extends StatelessWidget {
  const BackBtn({super.key});
  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => Navigator.of(context).maybePop(),
      child: Icon(Icons.arrow_back_rounded, color: context.c.label, size: 24),
    );
  }
}

/// Kichik dumaloq ikonka tugmasi.
class IconBtn extends StatelessWidget {
  const IconBtn(
    this.icon, {
    super.key,
    this.onTap,
    this.color,
    this.filled = true,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: filled ? c.fill : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 22, color: color ?? c.label),
      ),
    );
  }
}

/// Bosilganda xiralashadigan o'rab oluvchi.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
  });
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: _down ? 0.45 : 1,
        child: widget.child,
      ),
    );
  }
}

/// Guruhlangan bo'lim: sarlavha, oq karta, ichida ingichka chiziq bilan ajratilgan qatorlar.
class Section extends StatelessWidget {
  const Section({
    super.key,
    this.header,
    this.headerTrailing,
    this.footer,
    required this.children,
    this.dividerIndent = kPad,
  });

  final String? header;
  final Widget? headerTrailing;
  final String? footer;
  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(Hairline(indent: dividerIndent));
      items.add(children[i]);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      header!,
                      style: T.sectionHeader.copyWith(color: c.secondary),
                    ),
                  ),
                  ?headerTrailing,
                ],
              ),
            ),
          ClipRRect(
            borderRadius: BorderRadius.circular(kRadius),
            child: ColoredBox(
              color: c.surface,
              child: Column(children: items),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                footer!,
                style: T.footnote.copyWith(color: c.secondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bo'lim ichidagi tayyor karta (qator emas, erkin kontent).
class Card0 extends StatelessWidget {
  const Card0({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(kPad),
    this.margin,
  });
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? const EdgeInsets.fromLTRB(kPad, 0, kPad, 26),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: context.c.surface,
          borderRadius: BorderRadius.circular(kRadius),
        ),
        child: child,
      ),
    );
  }
}

class Hairline extends StatelessWidget {
  const Hairline({super.key, this.indent = 0});
  final double indent;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Container(height: 0.5, color: context.c.separator),
    );
  }
}

/// Ro'yxat qatori.
class Cell extends StatelessWidget {
  const Cell({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.value,
    this.onTap,
    this.onLongPress,
    this.chevron = false,
    this.titleColor,
    this.strike = false,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final String? value;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool chevron;
  final Color? titleColor;
  final bool strike;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kPad, vertical: 11),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    style: T.body.copyWith(
                      color: strike ? c.secondary : (titleColor ?? c.label),
                      decoration: strike ? TextDecoration.lineThrough : null,
                      decorationColor: c.secondary,
                    ),
                    child: Text(title),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        style: T.footnote.copyWith(color: c.secondary),
                      ),
                    ),
                ],
              ),
            ),
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(value!, style: T.body.copyWith(color: c.secondary)),
              ),
            if (trailing != null)
              Padding(padding: const EdgeInsets.only(left: 8), child: trailing),
            if (chevron)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: c.tertiary,
                ),
              ),
          ],
        ),
      ),
    );
    if (onTap == null && onLongPress == null) return row;
    return _HighlightTap(onTap: onTap, onLongPress: onLongPress, child: row);
  }
}

class _HighlightTap extends StatefulWidget {
  const _HighlightTap({required this.child, this.onTap, this.onLongPress});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  @override
  State<_HighlightTap> createState() => _HighlightTapState();
}

class _HighlightTapState extends State<_HighlightTap> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        color: _down ? context.c.fill : Colors.transparent,
        child: widget.child,
      ),
    );
  }
}

/// Belgilash doirasi.
class CheckDot extends StatelessWidget {
  const CheckDot({
    super.key,
    required this.checked,
    this.size = 24,
    this.disabled = false,
    this.color,
  });
  final bool checked;
  final double size;
  final bool disabled;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final on = color ?? c.accent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? on : Colors.transparent,
        border: Border.all(
          color: checked ? on : (disabled ? c.fill : c.tertiary),
          width: 1.6,
        ),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: checked
            ? Icon(
                Icons.check_rounded,
                key: const ValueKey(1),
                size: size * 0.66,
                color: c.onAccent,
              )
            : const SizedBox.shrink(key: ValueKey(0)),
      ),
    );
  }
}

/// Kichik ikonka (rangsiz, tinch).
class Glyph extends StatelessWidget {
  const Glyph(this.icon, {super.key, this.color, this.size = 20});
  final IconData icon;
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 26,
      child: Icon(icon, size: size, color: color ?? context.c.accent),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.danger = false,
    this.tonal = false,
  });
  final String label;
  final VoidCallback? onTap;
  final bool danger;
  final bool tonal;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bg = tonal
        ? (danger ? c.dangerSoft : c.fill)
        : (danger ? c.danger : c.accent);
    final fg = tonal ? (danger ? c.danger : c.label) : c.onAccent;
    return Pressable(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(kRadius),
          ),
          child: Text(label, style: T.headline.copyWith(color: fg)),
        ),
      ),
    );
  }
}

/// Kapsula ko'rinishidagi kichik tugma.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.onTap,
    this.selected = false,
    this.color,
    this.icon,
  });
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final Color? color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = selected ? c.onAccent : (color ?? c.label);
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.accent : c.fill,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 5),
            ],
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.subhead.copyWith(color: fg))),
          ],
        ),
      ),
    );
  }
}

/// Segmentli tanlagich.
class Segmented<V> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });
  final Map<V, String> items;
  final V value;
  final ValueChanged<V> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 36,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.fill,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: items.entries.map((e) {
          final sel = e.key == value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (!sel) {
                  tick();
                  onChanged(e.key);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel
                      ? (context.isDark ? const Color(0xFF636366) : c.surface)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  e.value,
                  style: T.footnote.copyWith(
                    color: c.label,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine({
    super.key,
    required this.value,
    this.color,
    this.height = 4,
  });
  final double value;
  final Color? color;
  final double height;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: c.fill)),
            LayoutBuilder(
              builder: (context, box) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                width: box.maxWidth * value.clamp(0, 1),
                color: color ?? c.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bo'lim ichida chegarasiz matn maydoni.
class FieldCell extends StatelessWidget {
  const FieldCell({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.autofocus = false,
    this.keyboardType,
    this.onSubmitted,
    this.textInputAction,
    this.style,
  });
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final bool autofocus;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPad, vertical: 4),
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        minLines: 1,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        textCapitalization: TextCapitalization.sentences,
        style: style ?? T.body.copyWith(color: c.label),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: (style ?? T.body).copyWith(color: c.tertiary),
          border: InputBorder.none,
          isDense: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}

/// Pastdan chiquvchi oyna. Klaviatura chiqqanda yuqoriga suriladi.
Future<R?> showSheet<R>(
  BuildContext context,
  Widget child, {
  bool full = false,
}) {
  return showModalBottomSheet<R>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final inset = MediaQuery.viewInsetsOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * (full ? 0.94 : 0.9),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 6),
              Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: ctx.c.tertiary,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Flexible(child: child),
            ],
          ),
        ),
      );
    },
  );
}

/// Oyna sarlavhasi: chapda nom, o'ngda "Saqlash" va yopish.
class SheetBar extends StatelessWidget {
  const SheetBar({
    super.key,
    required this.title,
    this.onDone,
    this.doneLabel = 'Saqlash',
    this.showDone = true,
  });
  final String title;
  final VoidCallback? onDone;
  final String doneLabel;
  final bool showDone;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPad + 4, 10, kPad, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.title.copyWith(color: c.label),
            ),
          ),
          if (showDone) ...[
            Pressable(
              onTap: onDone,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: onDone == null ? c.fill : c.accent,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  doneLabel,
                  style: T.subhead.copyWith(
                    color: onDone == null ? c.tertiary : c.onAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          IconBtn(
            Icons.close_rounded,
            onTap: () => Navigator.of(context).pop(),
            color: c.secondary,
          ),
        ],
      ),
    );
  }
}

/// Tasdiqlash oynasi.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String? message,
  required String action,
  bool danger = true,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final c = ctx.c;
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: T.headline.copyWith(color: c.label)),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(
                  message,
                  style: T.callout.copyWith(color: c.secondary, height: 1.4),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: 'Bekor qilish',
                      tonal: true,
                      onTap: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: action,
                      danger: danger,
                      onTap: () => Navigator.pop(ctx, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return r ?? false;
}

/// Bir nechta amaldan birini tanlash. Tanlangan indeks yoki null.
Future<int?> showActions(
  BuildContext context, {
  String? title,
  required List<(String, bool)> actions,
}) {
  return showSheet<int>(
    context,
    Builder(
      builder: (ctx) {
        final c = ctx.c;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            0,
            4,
            0,
            MediaQuery.paddingOf(ctx).bottom + 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    kPad + 4,
                    10,
                    kPad + 4,
                    12,
                  ),
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: T.footnote.copyWith(color: c.secondary),
                  ),
                ),
              Section(
                children: [
                  for (var i = 0; i < actions.length; i++)
                    Cell(
                      title: actions[i].$1,
                      titleColor: actions[i].$2 ? c.danger : c.label,
                      onTap: () => Navigator.pop(ctx, i),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Bitta matn kiritish oynasi.
Future<String?> askText(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
}) {
  return showSheet<String>(
    context,
    _TextSheet(title: title, initial: initial, hint: hint),
  );
}

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.initial,
    required this.hint,
  });
  final String title;
  final String initial;
  final String hint;
  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _ctrl = TextEditingController(text: widget.initial)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _done() {
    final v = _ctrl.text.trim();
    if (v.isNotEmpty) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetBar(
            title: widget.title,
            onDone: _ctrl.text.trim().isEmpty ? null : _done,
          ),
          const SizedBox(height: 8),
          Section(
            children: [
              FieldCell(
                controller: _ctrl,
                hint: widget.hint,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _done(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPad, vertical: 18),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: T.callout.copyWith(color: context.c.secondary),
      ),
    );
  }
}
