import 'package:flutter/material.dart';
import '../data/transaction_store.dart';
import '../models/transaction.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_page.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _store = TransactionStore.instance;
  String _query = '';
  int _filter = 0; // 0 = all, 1 = expenses, 2 = income
  DateTimeRange? _range; // null = all time
  String _rangeLabel = 'All time';

  OutlineInputBorder _border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c),
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final q = _query.trim().toLowerCase();
          final items = _store.all.where((t) {
            if (_filter == 1 && !t.isExpense) return false;
            if (_filter == 2 && t.isExpense) return false;
            final r = _range;
            if (r != null) {
              final d = DateTime(t.date.year, t.date.month, t.date.day);
              if (d.isBefore(r.start) || d.isAfter(r.end)) return false;
            }
            if (q.isEmpty) return true;
            return t.title.toLowerCase().contains(q) ||
                t.category.name.toLowerCase().contains(q);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Transactions',
                              style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary)),
                        ),
                        _RangeButton(
                          label: _rangeLabel,
                          active: _range != null,
                          onTap: _pickRange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Search transactions',
                        hintStyle: const TextStyle(color: Color(0xFFA3AFAA)),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.textSecondary),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: _border(AppColors.border),
                        enabledBorder: _border(AppColors.border),
                        focusedBorder: _border(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _Pill(
                            label: 'All',
                            selected: _filter == 0,
                            onTap: () => setState(() => _filter = 0)),
                        const SizedBox(width: 8),
                        _Pill(
                            label: 'Expenses',
                            selected: _filter == 1,
                            onTap: () => setState(() => _filter = 1)),
                        const SizedBox(width: 8),
                        _Pill(
                            label: 'Income',
                            selected: _filter == 2,
                            onTap: () => setState(() => _filter = 2)),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? const _Empty()
                    : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _store.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: _buildList(context, items),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _pickRange() async {
    const options = [
      'All time',
      'This week',
      'This month',
      'Last month',
      'Last 30 days',
      'Custom range',
    ];
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final o in options)
              ListTile(
                title: Text(o,
                    style: TextStyle(
                        fontWeight: o == _rangeLabel ||
                            (o == 'Custom range' &&
                                !options.contains(_rangeLabel))
                            ? FontWeight.w800
                            : FontWeight.w500)),
                trailing: o == _rangeLabel
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, o),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    final now = DateTime.now();
    final today = _day(now);
    DateTimeRange? range;
    var label = choice;

    if (choice == 'This week') {
      range = DateTimeRange(
          start: today.subtract(Duration(days: today.weekday - 1)),
          end: today);
    } else if (choice == 'This month') {
      range = DateTimeRange(start: DateTime(today.year, today.month, 1), end: today);
    } else if (choice == 'Last month') {
      range = DateTimeRange(
          start: DateTime(today.year, today.month - 1, 1),
          end: DateTime(today.year, today.month, 0));
    } else if (choice == 'Last 30 days') {
      range = DateTimeRange(
          start: today.subtract(const Duration(days: 29)), end: today);
    } else if (choice == 'Custom range') {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: now,
        initialDateRange: _range,
      );
      if (picked == null || !mounted) return;
      range = DateTimeRange(start: _day(picked.start), end: _day(picked.end));
      label = '${Fmt.shortDate(range.start)} – ${Fmt.shortDate(range.end)}';
    }

    setState(() {
      _range = range;
      _rangeLabel = label;
    });
  }

  void _edit(Transaction t) {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => AddTransactionPage(existing: t),
    ));
  }

  List<Widget> _buildList(BuildContext context, List<Transaction> items) {
    final children = <Widget>[];
    DateTime? lastDay;

    for (final t in items) {
      if (lastDay == null || !Fmt.sameDay(lastDay, t.date)) {
        final dayTotal = items
            .where((x) => Fmt.sameDay(x.date, t.date))
            .fold<double>(
            0, (s, x) => s + (x.isExpense ? -x.amount : x.amount));
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Row(
            children: [
              Text(Fmt.dayLabel(t.date),
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary)),
              const Spacer(),
              Text(Fmt.money(dayTotal, signed: true),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ));
        lastDay = t.date;
      }

      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Dismissible(
          key: ValueKey(t.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            decoration: BoxDecoration(
              color: AppColors.error,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.delete_outline_rounded,
                color: Colors.white, size: 26),
          ),
          onDismissed: (_) async {
            final messenger = ScaffoldMessenger.of(context);
            messenger.hideCurrentSnackBar();
            try {
              await _store.remove(t.id);
              messenger.showSnackBar(SnackBar(
                content: Text('Deleted "${t.title}"'),
                action: SnackBarAction(
                    label: 'Undo', onPressed: () => _store.restore(t)),
              ));
            } on ApiException catch (e) {
              messenger.showSnackBar(SnackBar(content: Text(e.message)));
            }
          },
          child: TransactionTile(transaction: t, onTap: () => _edit(t)),
        ),
      ));
    }
    return children;
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_outlined,
              size: 56, color: AppColors.textSecondary),
          SizedBox(height: 12),
          Text('No transactions found',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 4),
          Text('Try a different search or filter',
              style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _RangeButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _RangeButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.textSecondary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 190),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: active ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_month_rounded, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: color)),
            ),
            Icon(Icons.arrow_drop_down_rounded, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}