import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../core/theme_style.dart';
import '../../../state/app_scope.dart';
import '../../widgets/common.dart';

/// In-app notification center (read/unread, mark all read, clear).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final list = scope.data.notifications;
    final unread = scope.data.unreadNotifications;

    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        title: Text('اعلان‌ها', style: AmosType.h3.copyWith(fontSize: 16)),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () => scope.data.readAllNotifications(),
              child: Text('خواندن همه',
                  style: AmosType.caption.copyWith(
                      color: AmosColors.primary, fontSize: 12)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none,
              title: 'اعلانی ندارید',
              message:
                  'یادآورهای کارها و رویدادها و رویدادهای سیستمی اینجا نمایش داده می‌شوند.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AmosSpacing.lg),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = list[i];
                final kindColor = switch (n.kind) {
                  'reminder' => AmosColors.warning,
                  'report' => AmosColors.info,
                  _ => AmosColors.primary,
                };
                return InkWell(
                  onTap: () => scope.data.readNotification(n.id),
                  borderRadius: BorderRadius.circular(AmosRadius.md),
                  child: Container(
                    padding: const EdgeInsets.all(AmosSpacing.lg),
                    decoration: BoxDecoration(
                      color: n.isRead
                          ? AmosColors.surface
                          : AmosColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(AmosRadius.md),
                      border: Border.all(
                        color: n.isRead
                            ? AmosColors.border
                            : kindColor.withOpacity(.5),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: kindColor.withOpacity(.14),
                            borderRadius:
                                BorderRadius.circular(AmosRadius.sm),
                            border:
                                Border.all(color: kindColor.withOpacity(.5)),
                          ),
                          child: Icon(
                            switch (n.kind) {
                              'reminder' => Icons.alarm_outlined,
                              'report' => Icons.insights_outlined,
                              _ => Icons.info_outline,
                            },
                            size: 16,
                            color: kindColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      n.title,
                                      style: AmosType.bodySmall.copyWith(
                                        color: AmosColors.textPrimary,
                                        fontWeight: n.isRead
                                            ? FontWeight.w400
                                            : FontWeight.w700,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (!n.isRead)
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(
                                        color: AmosColors.primary,
                                        borderRadius:
                                            BorderRadius.all(
                                                Radius.circular(1)),
                                      ),
                                    ),
                                ],
                              ),
                              if (n.body.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(n.body,
                                    style: AmosType.bodySmall
                                        .copyWith(fontSize: 12)),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                Fmt.dateTime(
                                    DateTime.tryParse(n.createdAt) ??
                                        DateTime.now()),
                                style: AmosType.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
