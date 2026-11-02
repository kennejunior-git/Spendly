import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/notification_feed.dart';
import '../data/transaction_store.dart';
import '../theme/app_theme.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/notification_prefs.dart';
import '../utils/formatters.dart';
import '../widgets/app_card.dart';
import '../services/export_service.dart';
import '../widgets/user_avatar.dart';
import 'about_page.dart';
import 'edit_profile_page.dart';
import 'help_support_page.dart';
import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _store = TransactionStore.instance;
  final _prefs = NotificationPrefs.instance;

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _exportData() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Export transactions',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
            ),
            ListTile(
              title: const Text('All transactions'),
              onTap: () => Navigator.pop(ctx, 'all'),
            ),
            ListTile(
              title: const Text('This month'),
              onTap: () => Navigator.pop(ctx, 'this'),
            ),
            ListTile(
              title: const Text('Last month'),
              onTap: () => Navigator.pop(ctx, 'last'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    final items = _store.all.where((t) {
      if (choice == 'this') {
        return t.date.year == now.year && t.date.month == now.month;
      }
      if (choice == 'last') {
        return t.date.year == lastMonth.year &&
            t.date.month == lastMonth.month;
      }
      return true;
    }).toList();

    if (items.isEmpty) {
      _say('There are no transactions to export for this period.');
      return;
    }
    try {
      await ExportService.shareCsv(items);
    } catch (e) {
      debugPrint('Export error: $e');
      _say(kDebugMode
          ? 'Could not create the file: $e'
          : 'Could not create the file. Please try again.');
    }
  }

  Future<void> _pickCurrency() async {
    final picked = await showModalBottomSheet<CurrencyOption>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Choose currency',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
            ),
            for (final c in Fmt.currencies)
              ListTile(
                leading: Container(
                  width: 46,
                  height: 46,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FittedBox(
                    child: Text(c.symbol,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                  ),
                ),
                title: Text(c.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(c.code),
                trailing: c.code == _store.currency.code
                    ? const Icon(Icons.check_circle_rounded,
                    color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, c),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked.code == _store.currency.code) return;

    _say('Getting today’s exchange rate…');
    final CurrencyPreview preview;
    try {
      preview = await _store.previewCurrency(picked);
    } on ApiException catch (e) {
      _say(e.message);
      return;
    }
    if (!mounted) return;

    final rate = preview.rate.toStringAsFixed(preview.rate < 1 ? 4 : 2);
    final n = preview.transactions;
    final what = n == 1 ? '1 transaction' : '$n transactions';
    final budgetFrom =
    Fmt.moneyIn(preview.budgetBefore, Fmt.byCode(preview.from));
    final budgetTo = Fmt.moneyIn(preview.budgetAfter, picked);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Convert to ${picked.code}?'),
        content: Text(
          'Today’s rate: 1 ${preview.from} = $rate ${preview.to}.\n\n'
          '$what and your monthly budget ($budgetFrom → $budgetTo) will be '
          'converted at this rate. Switching back later can give slightly '
          'different amounts because of rounding.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Convert')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _store.saveCurrency(picked);
      _say('Converted to ${picked.code}');
    } on ApiException catch (e) {
      _say(e.message);
    }
  }

  Future<void> _editBudget() async {
    final ctrl =
    TextEditingController(text: _store.monthlyBudget.toStringAsFixed(0));
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Monthly budget'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: InputDecoration(
              prefixText: Fmt.prefix, hintText: 'e.g. 1500'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim().replaceAll(',', '.'));
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) {
      try {
        await _store.saveBudget(result);
      } on ApiException catch (e) {
        _say(e.message);
      }
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to see your data.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService().logout();
    _store.clear();
    NotificationFeed.instance.reset();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([_store, _prefs]),
        builder: (context, _) {
          final now = DateTime.now();
          final spent = _store.expenseFor(now);
          final ratio = _store.monthlyBudget > 0
              ? spent / _store.monthlyBudget
              : 0.0;
          final name = _store.userName;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const Text('Profile',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 16),
              AppCard(
                child: Row(
                  children: [
                    UserAvatar(size: 62, name: name),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(_store.userEmail,
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _open(const EditProfilePage()),
                      icon: const Icon(Icons.edit_outlined,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                        label: 'Transactions',
                        value: '${_store.all.length}'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                        label: 'Budget used', value: Fmt.percent(ratio)),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const _SectionTitle('Preferences'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingTile(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Monthly budget',
                      trailing: Text(Fmt.money(_store.monthlyBudget),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary)),
                      onTap: _editBudget,
                    ),
                    const _Line(),
                    _SettingTile(
                      icon: Icons.attach_money_rounded,
                      title: 'Currency',
                      trailing: Text(_store.currency.code,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary)),
                      onTap: _pickCurrency,
                    ),
                    const _Line(),
                    _SettingTile(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notifications',
                      trailing: Switch(
                        value: _prefs.enabled,
                        onChanged: (v) => _prefs.setEnabled(v),
                      ),
                      onTap: () => _prefs.setEnabled(!_prefs.enabled),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const _SectionTitle('Support'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingTile(
                      icon: Icons.file_download_outlined,
                      title: 'Export data',
                      onTap: _exportData,
                    ),
                    const _Line(),
                    _SettingTile(
                      icon: Icons.help_outline_rounded,
                      title: 'Help & support',
                      onTap: () => _open(const HelpSupportPage()),
                    ),
                    const _Line(),
                    _SettingTile(
                      icon: Icons.info_outline_rounded,
                      title: 'About Spendly',
                      onTap: () => _open(const AboutPage()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log out',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                        color: AppColors.error.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text('Spendly v$kAppVersion',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(text,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary)),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SettingTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            trailing ??
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) {
    return const Divider(
        height: 1, indent: 68, endIndent: 16, color: AppColors.border);
  }
}
