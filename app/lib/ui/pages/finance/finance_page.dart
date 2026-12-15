import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/rows.dart';
import '../editors.dart';

/// Finance: accounts, transactions, real charts from local data.
class FinancePage extends StatefulWidget {
  const FinancePage({super.key});

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  int _tab = 0; // 0 = overview, 1 = transactions, 2 = accounts
  String _typeFilter = 'all';
  String _categoryFilter = 'all';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0);
    final from = Fmt.isoDate(monthStart);
    final to = Fmt.isoDate(monthEnd);

    final totals = scope.repos.totals(from: from, to: to);
    final byCategory = scope.repos.expenseByCategory(from: from, to: to);
    final daily = scope.repos.expenseByDay(from: from, to: to);
    final balance = _balance(scope);

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('مالی',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'تراکنش جدید',
                icon: Icons.add,
                onPressed: () => openTransactionEditor(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.md),
          Row(
            children: [
              for (final (i, label) in const [
                (0, 'نمای کلی'),
                (1, 'تراکنش‌ها'),
                (2, 'حساب‌ها'),
              ])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 7),
                  child: InkWell(
                    onTap: () => setState(() => _tab = i),
                    borderRadius: BorderRadius.circular(AmosRadius.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 7),
                      decoration: BoxDecoration(
                        color: _tab == i
                            ? AmosColors.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AmosRadius.sm),
                        border: Border.all(
                          color: _tab == i
                              ? AmosColors.primary
                              : AmosColors.border,
                        ),
                      ),
                      child: Text(
                        label,
                        style: AmosType.caption.copyWith(
                          color: _tab == i
                              ? AmosColors.primary
                              : AmosColors.textSecondary,
                          fontWeight:
                              _tab == i ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AmosSpacing.lg),
          switch (_tab) {
            0 => _overview(scope, totals, byCategory, daily, balance, from, to),
            1 => _transactions(scope),
            _ => _accounts(scope),
          },
        ],
      ),
    );
  }

  double _balance(AppScope scope) {
    var sum = scope.repos.accounts()
        .fold<double>(0, (s, a) => s + a.openingBalance);
    final all = scope.repos.transactions();
    for (final t in all) {
      sum += t.isIncome ? t.amount : -t.amount;
    }
    return sum;
  }

  Widget _overview(
    AppScope scope,
    ({double income, double expense}) totals,
    List<({String category, double amount})> byCategory,
    List<({String date, double amount})> daily,
    double balance,
    String from,
    String to,
  ) {
    final net = totals.income - totals.expense;
    final segments = <({String label, double value, Color color})>[];
    for (var i = 0; i < byCategory.length && i < 5; i++) {
      segments.add((
        label: Fmt.categoryFa(byCategory[i].category),
        value: byCategory[i].amount,
        color: AmosColors.chartSeries[i % AmosColors.chartSeries.length],
      ));
    }
    final catTotal =
        byCategory.fold<double>(0, (s, e) => s + e.amount);

    final barData = <BarDatum>[
      for (final d in daily)
        BarDatum(
          label: Fmt.toFa(int.tryParse(d.date.substring(8)) ?? 0),
          value: d.amount,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          crossAxisCount: isCompact(context) ? 2 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AmosSpacing.md,
          crossAxisSpacing: AmosSpacing.md,
          childAspectRatio: isCompact(context) ? 1.75 : 1.9,
          children: [
            MetricCard(
              label: 'درآمد این ماه',
              value: Fmt.compact(totals.income),
              icon: Icons.arrow_downward,
              accent: AmosColors.success,
              caption: 'ماه جاری',
            ),
            MetricCard(
              label: 'هزینه این ماه',
              value: Fmt.compact(totals.expense),
              icon: Icons.arrow_upward,
              accent: AmosColors.error,
              caption: 'ماه جاری',
            ),
            MetricCard(
              label: 'خالص',
              value: Fmt.compact(net),
              icon: Icons.account_balance_wallet_outlined,
              accent: net >= 0 ? AmosColors.success : AmosColors.error,
              caption: net >= 0 ? 'مثبت' : 'منفی',
            ),
            MetricCard(
              label: 'موجودی کل',
              value: Fmt.compact(balance),
              icon: Icons.savings_outlined,
              accent: AmosColors.info,
              caption: 'همه حساب‌ها',
            ),
          ],
        ),
        const SizedBox(height: AmosSpacing.lg),
        if (isCompact(context))
          Column(
            children: [
              _dailyChart(barData),
              const SizedBox(height: AmosSpacing.lg),
              _categoryChart(segments, catTotal),
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: _dailyChart(barData)),
              const SizedBox(width: AmosSpacing.lg),
              Expanded(flex: 2, child: _categoryChart(segments, catTotal)),
            ],
          ),
        const SizedBox(height: AmosSpacing.lg),
        PanelCard(
          title: 'میانگین روزانه',
          icon: Icons.show_chart_outlined,
          child: Builder(builder: (context) {
            final now = DateTime.now();
            final days = DateTime(now.year, now.month + 1, 0).day;
            final avg = totals.expense / days;
            final budget = scope.repos.monthlyBudget();
            final used = budget == 0 ? 0.0 : (totals.expense / budget);
            final over = budget > 0 && totals.expense > budget;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('میانگین هزینه روزانه', style: AmosType.bodySmall),
                    Text(Fmt.compact(avg),
                        style: AmosType.h3.copyWith(fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('بودجه ماهانه', style: AmosType.caption),
                    TextButton(
                      onPressed: () => _editBudget(context, budget),
                      child: Text(
                        budget == 0 ? 'تعریف کنید' : Fmt.compact(budget),
                        style: AmosType.button.copyWith(
                          color: budget == 0
                              ? AmosColors.warning
                              : AmosColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (budget > 0) ...[
                  const SizedBox(height: 6),
                  ProgressBar(
                    used.clamp(0.0, 1.0),
                    color: over
                        ? AmosColors.error
                        : used > .8
                            ? AmosColors.warning
                            : AmosColors.primary,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'مصرف ${Fmt.compact(totals.expense)} از ${Fmt.compact(budget)}',
                        style: AmosType.caption,
                      ),
                      Text(
                        '${Fmt.toFa((used * 100).round())}٪',
                        style: AmosType.caption.copyWith(
                          color: over ? AmosColors.error : null,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 6),
                  Text(
                    'بودجهٔ ماهانه تعریف کنید تا نوار مصرف فعال شود.',
                    style: AmosType.caption,
                  ),
                ],
              ],
            );
          }),
        ),
        const SizedBox(height: AmosSpacing.lg),
        PanelCard(
          title: 'آخرین تراکنش‌ها',
          icon: Icons.receipt_long_outlined,
          trailing: TextButton(
            onPressed: () => setState(() => _tab = 1),
            child: const Text('همه'),
          ),
          child: _txList(
            list: scope.repos.transactions().take(6).toList(),
            empty: 'تراکنشی ثبت نشده است',
          ),
        ),
      ],
    );
  }

  Widget _dailyChart(List<BarDatum> data) {
    return PanelCard(
      title: 'هزینه روزهای این ماه',
      icon: Icons.bar_chart_outlined,
      child: data.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('در این ماه هزینه‌ای ثبت نشده',
                    style: AmosType.bodySmall),
              ),
            )
          : BarChart(data: data, formatValue: Fmt.compact),
    );
  }

  Widget _categoryChart(
      List<({String label, double value, Color color})> segments,
      double total) {
    return PanelCard(
      title: 'تفکیک دسته‌ها',
      icon: Icons.pie_chart_outline,
      child: segments.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('داده‌ای موجود نیست', style: AmosType.bodySmall),
              ),
            )
          : Column(
              children: [
                DonutChart(
                  segments: segments,
                  centerValue: Fmt.compact(total),
                  centerLabel: 'کل هزینه',
                ),
                const SizedBox(height: AmosSpacing.md),
                ChartLegend([
                  for (final s in segments)
                    (label: s.label, color: s.color, value: Fmt.compact(s.value)),
                ]),
              ],
            ),
    );
  }

  Widget _transactions(AppScope scope) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final list = scope.repos
        .transactions(
          type: _typeFilter == 'all' ? null : _typeFilter,
          category: _categoryFilter == 'all' ? null : _categoryFilter,
          search: q.isEmpty ? null : q,
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmosSearchField(
          controller: _searchCtrl,
          hint: 'جستجو در تراکنش‌ها…',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AmosSpacing.md),
        ChipBar<String>(
          options: const ['all', 'income', 'expense'],
          selected: _typeFilter,
          onSelect: (v) => setState(() => _typeFilter = v),
          labelOf: (v) => switch (v) {
            'all' => 'همه',
            'income' => 'درآمد',
            _ => 'هزینه',
          },
        ),
        const SizedBox(height: AmosSpacing.sm),
        _categoryChips(),
        const SizedBox(height: AmosSpacing.md),
        _txList(list: list, empty: 'تراکنشی یافت نشد'),
      ],
    );
  }

  Widget _categoryChips() {
    const cats = [
      'all',
      'general',
      'food',
      'transport',
      'rent',
      'health',
      'education',
      'entertainment',
      'salary',
      'investment',
      'project',
    ];
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AmosSpacing.lg),
        children: [
          for (final c in cats)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: InkWell(
                onTap: () => setState(() => _categoryFilter = c),
                borderRadius: BorderRadius.circular(AmosRadius.sm),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _categoryFilter == c
                        ? AmosColors.primarySoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AmosRadius.sm),
                    border: Border.all(
                      color: _categoryFilter == c
                          ? AmosColors.primary
                          : AmosColors.border,
                    ),
                  ),
                  child: Text(
                    Fmt.categoryFa(c),
                    style: AmosType.caption.copyWith(
                      color: _categoryFilter == c
                          ? AmosColors.primary
                          : AmosColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _txList({
      required List<Transaction> list,
      required String empty}) {
    if (list.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 30),
        alignment: Alignment.center,
        child: Text(empty, style: AmosType.bodySmall),
      );
    }
    return Container(
      decoration: AmosGlass.box(radius: AmosRadius.md),
      padding: const EdgeInsets.symmetric(horizontal: AmosSpacing.md),
      child: Column(
        children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) const Divider(indent: 40, endIndent: 8),
            TxRow(
              tx: list[i],
              onTap: () => openTransactionEditor(context, tx: list[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _accounts(AppScope scope) {
    final accounts = scope.repos.accounts();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('حساب‌ها', style: AmosType.h3),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _newAccount(context),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('حساب جدید'),
            ),
          ],
        ),
        const SizedBox(height: AmosSpacing.sm),
        if (accounts.isEmpty)
          EmptyState(
            icon: Icons.account_balance_outlined,
            title: 'حسابی تعریف نشده',
            message:
                'برای ثبت تراکنش، ابتدا یک حساب (صندوق، بانک یا کیف پول) بسازید.',
            actionLabel: 'حساب جدید',
            onAction: () => _newAccount(context),
          )
        else
          Container(
            decoration: AmosGlass.box(radius: AmosRadius.md),
            padding: const EdgeInsets.all(AmosSpacing.md),
            child: Column(
              children: [
                for (final a in accounts)
                  _AccountTile(account: a),
              ],
            ),
          ),
      ],
    );
  }

  void _newAccount(BuildContext context) {
    final nameCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حساب جدید', style: AmosType.h3),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          style: AmosType.body,
          decoration: const InputDecoration(hintText: 'نام حساب، مثلاً صندوق'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final scope = AppScope.read(ctx);
              scope.repos.saveAccount(Account(
                id: newId(),
                name: name,
                createdAt: nowIso(),
                updatedAt: nowIso(),
              ));
              scope.data.reloadAll();
              Navigator.pop(ctx);
              showAmosSnack(context, 'حساب ایجاد شد');
            },
            child: const Text('ایجاد'),
          ),
        ],
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.read(context);
    final txs = s.repos.transactions(accountId: account.id);
    var balance = account.openingBalance;
    for (final t in txs) {
      balance += t.isIncome ? t.amount : -t.amount;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AmosColors.surfaceRaised,
              borderRadius: BorderRadius.circular(AmosRadius.sm),
              border: Border.all(color: AmosColors.border),
            ),
            child: Icon(
              account.kind == 'bank'
                  ? Icons.account_balance
                  : (account.kind == 'wallet'
                      ? Icons.account_balance_wallet_outlined
                      : Icons.savings_outlined),
              size: 17,
              color: AmosColors.info,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(account.name,
                    style: AmosType.bodySmall.copyWith(
                        color: AmosColors.textPrimary,
                        fontWeight: FontWeight.w600)),
                Text(
                  '${switch (account.kind) {
                    'bank' => 'بانک',
                    'wallet' => 'کیف پول',
                    _ => 'صندوق',
                  }} · ${Fmt.toFa(txs.length)} تراکنش',
                  style: AmosType.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Fmt.compact(balance),
                style: AmosType.bodySmall.copyWith(
                  color:
                      balance >= 0 ? AmosColors.success : AmosColors.error,
                  fontWeight: FontWeight.w700,
                ),
                textDirection: TextDirection.ltr,
              ),
              Text('موجودی', style: AmosType.caption),
            ],
          ),
          IconButton(
            tooltip: 'حذف',
            onPressed: () async {
              final ok = await confirmDestructive(
                context,
                title: 'حذف حساب',
                message: '«${account.name}» حذف شود؟ تراکنش‌های آن باقی می‌مانند.',
                confirmLabel: 'حذف',
              );
              if (ok && context.mounted) {
                s.data.removeAccount(account);
              }
            },
            icon: const Icon(Icons.delete_outline,
                size: 17, color: AmosColors.textMuted),
          ),
        ],
      ),
    );
  }
}


/// Prompts for a monthly budget and persists it as a plain setting.
Future<void> _editBudget(BuildContext context, double current) async {
  final ctrl = TextEditingController(
      text: current == 0 ? '' : current.toStringAsFixed(0));
  final value = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('بودجهٔ ماهانه', style: AmosType.h3),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'سقف هزینهٔ ماه جاری را به تومان یا ریال (همان واحد تراکنش‌ها) '
            'وارد کنید. برای حذف، صفر بگذارید.',
            style: AmosType.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'مثلاً ۲۵٬۰۰۰٬۰۰۰'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('انصراف'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(ctx, double.tryParse(ctrl.text.trim()) ?? -1),
          child: const Text('ذخیره'),
        ),
      ],
    ),
  );
  if (value == null || !context.mounted) return;
  final scope = AppScope.read(context);
  await scope.data.setBudget(value < 0 ? 0 : value);
}
