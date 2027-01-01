import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Undo instead of a confirmation dialog: the action happens, and the toast is
/// the way back for a few seconds.
void showUndoToast(BuildContext context, {required String message, required VoidCallback onUndo}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: AppText.bodyMd),
        backgroundColor: AppColors.glassHigh,
        behavior: SnackBarBehavior.floating,
        // Sit above the floating bottom nav so the undo action is reachable.
        margin: EdgeInsets.fromLTRB(16, 0, 16, 96),
        duration: Duration(seconds: 5),
        action: SnackBarAction(
          label: 'تراجع',
          textColor: AppColors.cyan,
          onPressed: onUndo,
        ),
      ),
    );
}
