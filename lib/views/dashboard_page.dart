import 'package:flutter/material.dart';
import '../data/notification_feed.dart';
import '../data/transaction_store.dart';
import '../services/notification_prefs.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_card.dart';
import '../widgets/error_banner.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/user_avatar.dart';
import '../widgets/weekly_bar_chart.dart';
import 'add_transaction_page.dart';
import 'notifications_page.dart';

class DashboardPage extends StatelessWidget {
  final VoidCallback onSeeAll;
  const DashboardPage({super.key, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final store = TransactionStore.instance;
    final prefs = NotificationPrefs.instance;
    final feed = NotificationFeed.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([store, prefs, feed]),
      builder: (context, _) {
        final now = DateTime.now();
        final income = store.incomeFor(now);
        final expense = store.expenseFor(now);
        final week = store.lastSevenDays();
        final labels = List.generate(
          7,
              (i) => Fmt.dayName(DateTime(now.year, now.month, now.day - (6 - i))),
        );
        final recent = store.all.take(5).toList();
        final showDot = prefs.enabled && feed.unread > 0;

        final content = SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              _Header(
                name: store.userName,
                balance: store.balance,
                income: income,
                expense: expense,
                showDot: showDot,
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (store.error != null) ...[
                          ErrorBanner(
                              message: store.error!, onRetry: store.load),
                          const SizedBox(height: 16),
                        ],
                        _BudgetCard(
                            spent: expense, budget: store.monthlyBudget),
                        const SizedBox(height: 16),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text('Last 7 days',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary)),
                                  const Spacer(),
                                  Text(
                                    Fmt.money(week.fold<double>(
                                        0, (a, b) => a + b)),
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text('Daily spending',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                              const SizedBox(height: 18),
                              WeeklyBarChart(values: week, labels: labels),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            const Text('Recent transactions',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary)),
                            const Spacer(),
                            TextButton(
                              onPressed: onSeeAll,
                              child: const Text('See all',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        for (final t in recent)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child:
                            TransactionTile(
                              transaction: t,
                              showDate: true,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  fullscreenDialog: true,
                                  builder: (_) =>
                                      AddTransactionPage(existing: t),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: store.load,
          child: content,
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  final double balance;
  final double income;
  final double expense;
  final bool showDot;

  const _Header({
    required this.name,
    required this.balance,
    required this.income,
    required this.expense,
    required this.showDot,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -40,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UserAvatar(size: 44, name: name, glass: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(Fmt.greeting(),
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 13)),
                            Text(name,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const NotificationsPage()),
                        ),
                        child: Stack(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                  Icons.notifications_none_rounded,
                                  color: Colors.white),
                            ),
                            if (showDot)
                              Positioned(
                                top: 11,
                                right: 12,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFB84D),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: AppColors.primaryDark,
                                        width: 1.5),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total balance',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13)),
                        const SizedBox(height: 6),
                        Text(Fmt.money(balance),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStat(
                                label: 'Income',
                                amount: income,
                                icon: Icons.south_west_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MiniStat(
                                label: 'Expenses',
                                amount: expense,
                                icon: Icons.north_east_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;

  const _MiniStat({
    required this.label,
    required this.amount,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 12)),
              Text(Fmt.money(amount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final double spent;
  final double budget;

  const _BudgetCard({required this.spent, required this.budget});

  @override
  Widget build(BuildContext context) {
    final ratio = budget > 0 ? spent / budget : 0.0;
    final bar = ratio.clamp(0.0, 1.0).toDouble();
    final color = ratio >= 1
        ? AppColors.error
        : ratio >= 0.8
        ? const Color(0xFFF2A33A)
        : AppColors.primary;
    final left = budget - spent;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Monthly budget',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              const Spacer(),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(Fmt.percent(ratio),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: color)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: bar),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 10,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Spent ${Fmt.money(spent)}',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary)),
              const Spacer(),
              Text(
                left >= 0
                    ? '${Fmt.money(left)} left'
                    : 'Over by ${Fmt.money(-left)}',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
