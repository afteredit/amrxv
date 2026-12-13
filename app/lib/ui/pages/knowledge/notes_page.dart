import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';
import '../editors.dart';

/// Knowledge hub: notes with folders, search, pinning and full CRUD.
class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  String _folder = 'all';
  String _query = '';
  final _searchCtrl = TextEditingController();

  static const _folders = [
    ('all', 'همه'),
    ('general', 'عمومی'),
    ('business', 'کسب‌وکار'),
    ('artist', 'هنری'),
    ('reference', 'مرجع'),
    ('journal', 'روزنامه'),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final all = scope.data.notes;
    final list = all.where((n) {
      if (_folder != 'all' && n.folder != _folder) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return n.title.toLowerCase().contains(q) ||
          n.body.toLowerCase().contains(q) ||
          n.tags.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('دانش',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'یادداشت جدید',
                icon: Icons.add,
                onPressed: () => openNoteEditor(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.md),
          AmosSearchField(
            controller: _searchCtrl,
            hint: 'جستجو در عنوان، متن و برچسب‌ها…',
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: AmosSpacing.md),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final (id, label) in _folders)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: InkWell(
                      onTap: () => setState(() => _folder = id),
                      borderRadius: BorderRadius.circular(AmosRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _folder == id
                              ? AmosColors.primarySoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AmosRadius.sm),
                          border: Border.all(
                            color: _folder == id
                                ? AmosColors.primary
                                : AmosColors.border,
                          ),
                        ),
                        child: Text(
                          label,
                          style: AmosType.caption.copyWith(
                            color: _folder == id
                                ? AmosColors.primary
                                : AmosColors.textSecondary,
                            fontWeight:
                                _folder == id ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AmosSpacing.lg),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.notes_outlined,
              title: 'یادداشتی نیست',
              message: 'با «یادداشت جدید» اولین یادداشت خود را بنویسید.',
              actionLabel: 'یادداشت جدید',
              onAction: () => openNoteEditor(context),
            )
          else
            GridView.count(
              crossAxisCount: isCompact(context) ? 1 : 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AmosSpacing.md,
              crossAxisSpacing: AmosSpacing.md,
              childAspectRatio: isCompact(context) ? 3.4 : 1.55,
              children: [
                for (final n in list) _NoteCard(note: n),
              ],
            ),
          const SizedBox(height: AmosSpacing.xl),
          PanelCard(
            title: 'فاز ۲ — دانش‌پایه و مقاله‌ها',
            icon: Icons.menu_book_outlined,
            trailing: Text('فاز ۲', style: AmosType.caption),
            child: Text(
              'بخش‌های «مقالات/ویدیوها»، «یادداشت‌های صوتی»، «پادکست/کتاب» و '
              '«جستجوی معنایی» در فاز ۲ اضافه می‌شوند. در حال حاضر فقط '
              'یادداشت‌های متنی با پوشه و برچسب به‌صورت کامل کار می‌کنند.',
              style: AmosType.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);
    final updated = DateTime.tryParse(note.updatedAt);

    return InkWell(
      onTap: () => openNoteEditor(context, note: note),
      borderRadius: BorderRadius.circular(AmosRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AmosSpacing.lg),
        decoration: BoxDecoration(
          color: AmosColors.surface,
          borderRadius: BorderRadius.circular(AmosRadius.md),
          border: Border.all(
            color: note.pinned
                ? AmosColors.primary.withOpacity(.6)
                : AmosColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (note.pinned)
                  const Icon(Icons.push_pin,
                      size: 13, color: AmosColors.primary),
                if (note.pinned) const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    note.title,
                    style: AmosType.h3.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'بیشتر',
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_horiz,
                      size: 17, color: AmosColors.textMuted),
                  onSelected: (v) async {
                    if (v == 'delete') {
                      final ok = await confirmDestructive(
                        context,
                        title: 'حذف یادداشت',
                        message: '«${note.title}» حذف شود؟',
                      );
                      if (ok && context.mounted) {
                        await scope.data.removeNote(note);
                      }
                    } else if (v == 'pin') {
                      await scope.data.saveNote(Note(
                        id: note.id,
                        title: note.title,
                        body: note.body,
                        folder: note.folder,
                        tags: note.tags,
                        pinned: !note.pinned,
                        createdAt: note.createdAt,
                        updatedAt: note.updatedAt,
                        version: note.version,
                        deleted: note.deleted,
                      ));
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'pin',
                      child: Text(note.pinned ? 'برداشتن سنجاق' : 'سنجاق‌زدن'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('حذف',
                          style: TextStyle(color: AmosColors.error)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 7),
            Expanded(
              child: Text(
                note.body.isEmpty ? 'بدون متن' : note.body,
                style: AmosType.bodySmall,
                maxLines: isCompact(context) ? 2 : 5,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                StatusPill(Fmt.folderFa(note.folder)),
                if (note.tags.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      note.tags,
                      style: AmosType.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                const Spacer(),
                if (updated != null)
                  Text(Fmt.relativeDay(updated.toIso8601String()),
                      style: AmosType.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
