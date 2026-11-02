import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/transaction_store.dart';
import '../models/transaction.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_card.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/primary_button.dart';

class AddTransactionPage extends StatefulWidget {
  /// When set, the page edits this transaction instead of creating a new one.
  final Transaction? existing;
  const AddTransactionPage({super.key, this.existing});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _amount = TextEditingController();
  final _desc = TextEditingController();
  bool _isExpense = true;
  Category _category = Categories.expense.first;
  DateTime _date = DateTime.now();
  String? _error;
  bool _saving = false;

  List<Category> get _cats => _isExpense ? Categories.expense : Categories.income;
  Color get _accent => _isExpense ? AppColors.error : AppColors.primary;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _isExpense = e.isExpense;
      _category = e.category;
      _date = e.date;
      _amount.text = e.amount.toStringAsFixed(2);
      _desc.text = e.title == e.category.name ? '' : e.title;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _setType(bool expense) {
    setState(() {
      _isExpense = expense;
      _category = _cats.first;
      _error = null;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      final now = DateTime.now();
      setState(() => _date =
          DateTime(picked.year, picked.month, picked.day, now.hour, now.minute));
    }
  }

  Future<void> _save() async {
    final value = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (value == null || value <= 0) {
      setState(() => _error = 'Enter an amount greater than 0');
      return;
    }
    final desc = _desc.text.trim();
    final t = Transaction(
      id: widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: desc.isEmpty ? _category.name : desc,
      amount: value,
      isExpense: _isExpense,
      category: _category,
      date: _date,
    );
    final store = TransactionStore.instance;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      if (_editing) {
        await store.update(t);
      } else {
        await store.add(t);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: Text(_editing
          ? 'Changes saved'
          : (_isExpense ? 'Expense added' : 'Income added')),
    ));
  }

  Future<void> _delete() async {
    final t = widget.existing!;
    final store = TransactionStore.instance;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    try {
      await store.remove(t.id);
      messenger.showSnackBar(SnackBar(
        content: Text('Deleted "${t.title}"'),
        action: SnackBarAction(label: 'Undo', onPressed: () => store.restore(t)),
      ));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit transaction' : 'Add transaction',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Delete',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error),
            ),
        ],
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TypeToggle(isExpense: _isExpense, onChanged: _setType),
                const SizedBox(height: 20),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: Column(
                    children: [
                      const Text('Amount',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 260),
                        child: TextField(
                          controller: _amount,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                          ],
                          onChanged: (_) {
                            if (_error != null) setState(() => _error = null);
                          },
                          style: TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              color: _accent),
                          decoration: InputDecoration(
                            prefixText: Fmt.prefix,
                            prefixStyle: TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w800,
                                color: _accent),
                            hintText: '0.00',
                            hintStyle: const TextStyle(color: Color(0xFFCBD5D0)),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(_error!,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.error)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Category',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 14,
                  spacing: 8,
                  children: [
                    for (final c in _cats)
                      _CategoryItem(
                        category: c,
                        selected: c == _category,
                        onTap: () => setState(() => _category = c),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text('Date',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 20, color: AppColors.textSecondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                              '${Fmt.dayLabel(_date)} · ${Fmt.shortDate(_date)}, ${_date.year}',
                              style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textPrimary)),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                AuthTextField(
                  controller: _desc,
                  label: 'Description (optional)',
                  hint: 'e.g. Groceries at the market',
                  icon: Icons.notes_rounded,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  label: _editing
                      ? 'Save changes'
                      : (_isExpense ? 'Save expense' : 'Save income'),
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  final bool isExpense;
  final ValueChanged<bool> onChanged;

  const _TypeToggle({required this.isExpense, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Segment(
              label: 'Expense',
              selected: isExpense,
              color: AppColors.error,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _Segment(
              label: 'Income',
              selected: !isExpense,
              color: AppColors.primary,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 13),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  final Category category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryItem({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = category.color;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: selected ? c : c.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(category.icon,
                  color: selected ? Colors.white : c, size: 26),
            ),
            const SizedBox(height: 6),
            Text(category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}