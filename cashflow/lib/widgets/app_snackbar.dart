import 'package:material_ui/material_ui.dart';

/// Shows a short floating message, optionally with one action such as Undo.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
  bool rootNavigator = false,
}) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final foreground = isError
      ? scheme.onError
      : theme.snackBarTheme.contentTextStyle?.color ?? scheme.onInverseSurface;
  final hasAction = actionLabel != null && onAction != null;
  final messenger = rootNavigator
      ? context.findRootAncestorStateOfType<ScaffoldMessengerState>() ??
            ScaffoldMessenger.of(context)
      : ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: isError ? scheme.error : null,
      duration:
          duration ??
          (hasAction ? const Duration(seconds: 6) : const Duration(seconds: 4)),
      content: Row(
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 20,
            color: foreground,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: TextStyle(color: foreground)),
          ),
        ],
      ),
      action: hasAction
          ? SnackBarAction(
              label: actionLabel,
              textColor: isError
                  ? scheme.onError
                  : theme.snackBarTheme.actionTextColor,
              onPressed: onAction,
            )
          : null,
    ),
  );
}
