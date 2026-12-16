import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/theme_style.dart';
import 'search/global_search_page.dart';
import 'notifications/notifications_page.dart';

/// True when the window is narrow (phone / compact desktop).
bool isCompact(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 700;

/// Opens the full-screen global search.
void openGlobalSearch(BuildContext context) {
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const GlobalSearchPage(),
    ),
  );
}

/// Opens the notification center.
void openNotifications(BuildContext context) {
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => const NotificationsPage(),
    ),
  );
}

/// Standard page scaffold with a title and optional actions.
class AmosPage extends StatelessWidget {
  const AmosPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.floatingActionButton,
    this.showBack = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;
  final Widget? floatingActionButton;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        automaticallyImplyLeading: showBack,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: AmosType.h3.copyWith(fontSize: 16)),
            if (subtitle != null)
              Text(subtitle!, style: AmosType.caption, maxLines: 1),
          ],
        ),
        actions: actions,
      ),
      floatingActionButton: floatingActionButton,
      body: child,
    );
  }
}

/// Scrollable page body with AMIR OS gutters.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    // The style owns the page gutter: Brutalism packs to 12, Liquid Glass
    // breathes at 20. This is what makes a style change the *rhythm* of the
    // app and not only its surfaces.
    final g = AmosStyleScope.tokens.gutter;
    return SingleChildScrollView(
      padding: padding ??
          EdgeInsets.fromLTRB(
            g,
            AmosSpacing.sm,
            g,
            AmosSpacing.xxl,
          ),
      child: child,
    );
  }
}
