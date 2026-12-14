import 'package:flutter/material.dart';

import '../theme.dart';

/// Ab dieser Fensterbreite gilt die Desktop-Ansicht (Windows).
const desktopBreakpoint = 600.0;

/// Handy: Bottom-Sheet von unten. Breites Fenster (Windows): zentrierter
/// Dialog im gleichen Stil.
Future<T?> showAdaptiveSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final wide = MediaQuery.sizeOf(context).width > desktopBreakpoint;
  if (!wide) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: builder,
    );
  }
  return showDialog<T>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (context) => Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.only(top: 24),
          child: builder(context),
        ),
      ),
    ),
  );
}
