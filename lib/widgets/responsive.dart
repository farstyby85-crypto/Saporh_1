import 'package:flutter/material.dart';

/// Phone / tablet breakpoints tuned for iPhone SE → Pro Max and Android.
bool isCompactPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 380;

bool isTablet(BuildContext context) => MediaQuery.sizeOf(context).width >= 600;

/// Shared horizontal page padding that adapts to phones and tablets.
EdgeInsets pagePadding(
  BuildContext context, {
  double top = 12,
  double bottom = 0,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final horizontal = width >= 900
      ? 48.0
      : width >= 600
          ? 28.0
          : width < 360
              ? 14.0
              : 20.0;
  return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
}

double contentMaxWidth(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 1100) return 900;
  if (width >= 800) return 720;
  if (width >= 600) return 560;
  return width;
}

Widget constrainContent({
  required BuildContext context,
  required Widget child,
}) {
  return Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: contentMaxWidth(context)),
      child: child,
    ),
  );
}

/// Wraps content so notches and home indicators are respected on both OS.
class PhoneSafeArea extends StatelessWidget {
  const PhoneSafeArea({
    super.key,
    required this.child,
    this.top = true,
    this.bottom = true,
    this.minimum = EdgeInsets.zero,
  });

  final Widget child;
  final bool top;
  final bool bottom;
  final EdgeInsets minimum;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: top,
      bottom: bottom,
      minimum: minimum,
      child: child,
    );
  }
}
