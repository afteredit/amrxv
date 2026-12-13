import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:amir_os/core/formatters.dart';
import 'package:amir_os/data/models.dart';

void main() {
  group('newId', () {
    test('produces unique RFC4122-shaped ids', () {
      final ids = {for (var i = 0; i < 500; i++) newId()};
      expect(ids, hasLength(500));
      final sample = ids.first;
      expect(sample.length, 36);
      expect(sample[8], '-');
      expect(sample[13], '-');
      expect(sample[18], '-');
      expect(sample[23], '-');
      // version 4 nibble
      expect(sample[14], '4');
    });
  });

  group('parseIso', () {
    test('parses valid ISO and falls back otherwise', () {
      final d = parseIso('2026-12-12T10:00:00.000Z');
      expect(d.toUtc().year, 2026);
      expect(parseIso('nonsense').year, greaterThan(2000));
      expect(parseIso(null).year, greaterThan(2000));
    });
  });

  group('Task', () {
    Task sample({String status = 'todo', String? dueDate}) => Task(
          id: 't1',
          title: 'Write report',
          notes: 'body',
          projectId: 'p1',
          priority: 2,
          status: status,
          dueDate: dueDate,
          startDate: '2026-12-12',
          createdAt: '2026-12-01T00:00:00.000Z',
          updatedAt: '2026-12-02T00:00:00.000Z',
          version: 3,
        );

    test('round-trips through a row map', () {
      final t = sample(status: 'doing', dueDate: '2026-12-20');
      final back = Task.fromRow(t.toRow());
      expect(back.id, t.id);
      expect(back.title, t.title);
      expect(back.notes, t.notes);
      expect(back.projectId, t.projectId);
      expect(back.priority, 2);
      expect(back.status, 'doing');
      expect(back.dueDate, '2026-12-20');
      expect(back.version, 3);
      expect(back.deleted, isFalse);
      expect(back.updatedAt, t.updatedAt);
    });

    test('isDone follows status', () {
      expect(sample().isDone, isFalse);
      expect(sample(status: 'done').isDone, isTrue);
    });

    test('isOverdue only when past due and not done', () {
      final past = Fmt.isoDate(DateTime.now().subtract(const Duration(days: 2)));
      final future = Fmt.isoDate(DateTime.now().add(const Duration(days: 2)));

      expect(sample(dueDate: past).isOverdue, isTrue);
      expect(sample(dueDate: past, status: 'done').isOverdue, isFalse);
      expect(sample(dueDate: future).isOverdue, isFalse);
      expect(sample(dueDate: null).isOverdue, isFalse);
      expect(sample(dueDate: 'garbage').isOverdue, isFalse);
    });

    test('serializes deleted as an integer for SQLite', () {
      final t = sample()..deleted = true;
      expect(t.toRow()['deleted'], 1);
      expect(Task.fromRow(t.toRow()).deleted, isTrue);
    });
  });

  group('Project', () {
    test('round-trips and parses budget as double', () {
      final p = Project(
        id: 'p1',
        name: 'AFTER EDIT',
        budget: 2500000,
        progress: 45,
        status: 'active',
        color: '#5C7A6B',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-02T00:00:00.000Z',
      );
      final back = Project.fromRow(p.toRow());
      expect(back.budget, 2500000);
      expect(back.progress, 45);
      expect(back.color, '#5C7A6B');
      expect(back.deleted, isFalse);
    });

    test('tolerates a missing optional field', () {
      final p = Project.fromRow({
        'id': 'x',
        'name': 'n',
        'created_at': '2026-01-01T00:00:00.000Z',
        'updated_at': '2026-01-01T00:00:00.000Z',
      });
      expect(p.progress, 0);
      expect(p.budget, 0.0);
      expect(p.status, 'active');
      expect(p.version, 1);
    });
  });

  group('CalEvent', () {
    test('round-trips', () {
      final e = CalEvent(
        id: 'e1',
        title: 'Standup',
        startAt: '2026-12-12T09:00:00.000Z',
        endAt: '2026-12-12T09:30:00.000Z',
        location: 'Studio',
        allDay: false,
        createdAt: '2026-12-01T00:00:00.000Z',
        updatedAt: '2026-12-01T00:00:00.000Z',
      );
      final back = CalEvent.fromRow(e.toRow());
      expect(back.title, 'Standup');
      expect(back.location, 'Studio');
      expect(back.startAt, e.startAt);
      expect(back.endAt, e.endAt);
      expect(back.start, isNotNull);
    });

    test('overlaps detects intersecting intervals only', () {
      CalEvent at(String start, String? end, {String id = 'x'}) => CalEvent(
            id: id,
            title: id,
            startAt: start,
            endAt: end,
            createdAt: '2026-01-01T00:00:00.000Z',
            updatedAt: '2026-01-01T00:00:00.000Z',
          );

      final a = at('2026-12-12T09:00:00.000Z', '2026-12-12T10:00:00.000Z');
      final b = at('2026-12-12T09:30:00.000Z', '2026-12-12T10:30:00.000Z',
          id: 'b');
      final c = at('2026-12-12T10:00:00.000Z', '2026-12-12T11:00:00.000Z',
          id: 'c');
      final d = at('2026-12-12T11:00:00.000Z', '2026-12-12T12:00:00.000Z',
          id: 'd');

      expect(a.overlaps(b), isTrue);
      expect(a.overlaps(c), isFalse, reason: 'touching edges do not overlap');
      expect(a.overlaps(d), isFalse);
      // Events without an end default to one hour.
      final open = at('2026-12-12T09:30:00.000Z', null, id: 'open');
      expect(a.overlaps(open), isTrue);
    });
  });

  group('Transaction / Account', () {
    test('transaction round-trips with numeric amount', () {
      final t = Transaction(
        id: 'tx1',
        type: 'expense',
        amount: 125000.5,
        category: 'food',
        occurredAt: '2026-12-12',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      );
      final back = Transaction.fromRow(t.toRow());
      expect(back.amount, 125000.5);
      expect(back.isIncome, isFalse);
      expect(back.occurredAt, '2026-12-12');
    });

    test('income flag follows type', () {
      final t = Transaction(
        id: 'tx2',
        type: 'income',
        amount: 10,
        occurredAt: '2026-12-12',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      );
      expect(t.isIncome, isTrue);
    });

    test('account round-trips opening balance', () {
      final a = Account(
        id: 'a1',
        name: 'Vault',
        kind: 'bank',
        openingBalance: 5000,
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      );
      final back = Account.fromRow(a.toRow());
      expect(back.openingBalance, 5000);
      expect(back.kind, 'bank');
    });
  });

  group('AppNotification', () {
    test('round-trips read state and version', () {
      final n = AppNotification(
        id: 'n1',
        kind: 'reminder',
        title: 'Task due',
        body: 'in 15 minutes',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
        version: 4,
      );
      expect(n.isRead, isFalse);
      final read = AppNotification.fromRow({
        ...n.toRow(),
        'read_at': '2026-12-12T01:00:00.000Z',
      });
      expect(read.isRead, isTrue);
      expect(read.version, 4);
      expect(read.updatedAt, n.updatedAt);
    });

    test('payload is valid JSON (needed by the sync queue)', () {
      final n = AppNotification(
        id: 'n2',
        kind: 'system',
        title: 'Hello',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      );
      final encoded = jsonEncode(n.toRow());
      final decoded = jsonDecode(encoded) as Map<String, Object?>;
      expect(decoded['id'], 'n2');
      expect(decoded['version'], 1);
    });
  });
}
