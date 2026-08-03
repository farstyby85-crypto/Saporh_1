import 'package:flutter/material.dart';

/// Shared horizontal page padding that adapts to wider screens.
EdgeInsets pagePadding(BuildContext context, {double top = 12, double bottom = 0}) {
  final width = MediaQuery.sizeOf(context).width;
  final horizontal = width >= 900
      ? 48.0
      : width >= 600
          ? 28.0
          : 20.0;
  return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
}

double contentMaxWidth(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 1100) return 900;
  if (width >= 800) return 720;
  return width;
}

Widget constrainContent({required BuildContext context, required Widget child}) {
  return Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: contentMaxWidth(context)),
      child: child,
    ),
  );
}
