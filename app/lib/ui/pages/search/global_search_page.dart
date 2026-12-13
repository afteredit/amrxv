import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../state/app_scope.dart';
import '../../../state/data_store.dart';
import '../editors.dart';
import '../../widgets/common.dart';

/// Global search across tasks, projects, notes, events, finance and contacts.
class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key});

  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  final _ctrl = TextEditingController();
  String _query = '';
  List<SearchHit> _hits = const [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      final q = _ctrl.text;
      if (q != _query) {
        _query = q;
        _run();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _run() {
    final q = _query.trim();
    if (q.isEmpty) {
      setState(() {
        _hits = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    // Defer so the field paints before the (fast) local query runs.
    Future<void>.delayed(Duration.zero, () {
      if (!mounted) return;
      final scope = AppScope.read(context);
      setState(() {
        _hits = scope.data.search(q);
        _searching = false;
      });
    });
  }

  IconData _iconFor(String type) => switch (type) {
        'task' => Icons.check_circle_outline,
        'project' => Icons.workspaces_outlined,
        'note' => Icons.notes_outlined,
        'event' => Icons.event_outlined,
        'transaction' => Icons.receipt_long_outlined,
        'contact' => Icons.person_outline,
        _ => Icons.search,
      };

  Color _colorFor(String type) => switch (type) {
        'task' => AmosColors.info,
        'project' => AmosColors.primary,
        'note' => AmosColors.boneWhite,
        'event' => AmosColors.warning,
        'transaction' => AmosColors.success,
        'contact' => AmosColors.textSecondary,
        _ => AmosColors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AmosColors.background,
      appBar: AppBar(
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          style: AmosType.body,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'جستجوی سراسری…',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              tooltip: 'پاک‌کردن',
              onPressed: () {
                _ctrl.clear();
                _query = '';
                setState(() => _hits = const []);
              },
              icon: const Icon(Icons.close, size: 20),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: _query.trim().isEmpty
          ? const EmptyState(
              icon: Icons.search,
              title: 'جستجوی سراسری',
              message:
                  'کارها، پروژه‌ها، یادداشت‌ها، رویدادها، تراکنش‌ها و مخاطبین '
                  'در یک جستجو پیدا می‌شوند.',
            )
          : _searching
              ? const Center(child: CircularProgressIndicator())
              : _hits.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      title: 'نتیجه‌ای یافت نشد',
                      message: 'برای «$_query» موردی پیدا نشد.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AmosSpacing.lg),
                      itemCount: _hits.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 7),
                      itemBuilder: (context, i) {
                        final h = _hits[i];
                        return InkWell(
                          borderRadius:
                              BorderRadius.circular(AmosRadius.md),
                          onTap: () => _open(h),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: AmosColors.surface,
                              borderRadius:
                                  BorderRadius.circular(AmosRadius.md),
                              border:
                                  Border.all(color: AmosColors.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _colorFor(h.type)
                                        .withOpacity(.13),
                                    borderRadius: BorderRadius.circular(
                                        AmosRadius.sm),
                                    border: Border.all(
                                        color: _colorFor(h.type)
                                            .withOpacity(.5)),
                                  ),
                                  child: Icon(_iconFor(h.type),
                                      size: 16,
                                      color: _colorFor(h.type)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(h.title,
                                          style: AmosType.bodySmall
                                              .copyWith(
                                              color: AmosColors
                                                  .textPrimary,
                                              fontWeight:
                                                  FontWeight.w600),
                                          maxLines: 1,
                                          overflow:
                                              TextOverflow.ellipsis),
                                      Text(h.subtitle,
                                          style: AmosType.caption),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_left,
                                    size: 18,
                                    color: AmosColors.textMuted),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }

  /// Opens the actual record behind a search hit (never a dead end).
  void _open(SearchHit hit) {
    final scope = AppScope.read(context);
    final ctx = context;

    if (hit.type == 'task') {
      final t = scope.repos.task(hit.id);
      if (t != null) openTaskEditor(ctx, task: t);
    } else if (hit.type == 'note') {
      final n = scope.repos.note(hit.id);
      if (n != null) openNoteEditor(ctx, note: n);
    } else if (hit.type == 'event') {
      final e = scope.repos.event(hit.id);
      if (e != null) openEventEditor(ctx, event: e);
    } else if (hit.type == 'transaction') {
      final t = scope.repos.transactionById(hit.id);
      if (t != null) openTransactionEditor(ctx, tx: t);
    } else if (hit.type == 'project') {
      final p = scope.repos.project(hit.id);
      if (p != null) openProjectEditor(ctx, project: p);
    } else if (hit.type == 'contact') {
      final c = scope.repos.contact(hit.id);
      if (c != null) openContactEditor(ctx, contact: c);
    } else {
      showAmosSnack(ctx, 'برای «${hit.title}» مقصدی وجود ندارد');
    }
  }
}
