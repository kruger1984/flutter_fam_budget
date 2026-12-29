import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker/talker.dart';
import 'package:toastification/toastification.dart';

import '../utils/talker_pod.dart';

part 'notification_service.g.dart';

class NotificationService {
  NotificationService(this._talker);

  final Talker _talker;

  void showSuccess({required BuildContext context, required String title, String? description}) {
    _talker.info('🔔 Success Toast: $title');
    _showToast(
      context: context,
      type: ToastificationType.success,
      title: title,
      description: description,
      iconData: Icons.check_circle_outline_rounded,
      iconColor: (colors) => colors.inversePrimary,
    );
  }

  void showError({required BuildContext context, required String title, String? description}) {
    _talker.error('🚨 Error Toast: $title');
    _showToast(
      context: context,
      type: ToastificationType.error,
      title: title,
      description: description,
      iconData: Icons.error_outline_rounded,
      iconColor: (colors) => colors.errorContainer,
    );
  }


  void _showToast({
    required BuildContext context,
    required ToastificationType type,
    required String title,
    required IconData iconData,
    required Color Function(ColorScheme colors) iconColor,
    String? description,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    toastification.show(
      context: context,
      type: type,
      style: ToastificationStyle.flat,
      autoCloseDuration: const Duration(seconds: 3),
      title: Text(
        title,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleSmall?.copyWith(color: colors.onInverseSurface),
      ),
      description: description != null
          ? Text(description, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onInverseSurface))
          : null,
      alignment: Alignment.topCenter,
      icon: Icon(iconData, color: iconColor(colors), size: 28),
      primaryColor: iconColor(colors),
      backgroundColor: colors.inverseSurface,
      borderRadius: BorderRadius.circular(24),
      showProgressBar: false,
    );
  }
}

@Riverpod(keepAlive: true)
NotificationService notificationService(Ref ref) {
  return NotificationService(ref.watch(talkerProvider));
}