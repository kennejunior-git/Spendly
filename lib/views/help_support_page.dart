import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';

/// TODO: put your real support address here before the release.
const String kSupportEmail = 'support@spendly.app';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  static const _faqs = <(String, String)>[
    (
    'How do I add a transaction?',
    'Tap the green + button in the middle of the bottom bar, choose Expense or Income, enter the amount, pick a category and save.'
    ),
    (
    'How do I edit or delete a transaction?',
    'Tap a transaction on Home or Activity to change it or delete it. On Activity you can also swipe a row to delete it, and tap Undo if you change your mind.'
    ),
    (
    'How is my budget calculated?',
    'Your monthly budget is set in Profile. Home shows how much of it your expenses have used this month, and turns orange at 80% and red when you go over.'
    ),
    (
    'How do I change the currency?',
    'Open Profile and tap Currency. The new currency is saved with your account.'
    ),
    (
    'I forgot my password',
    'On the log in screen tap Forgot password, enter your email, then enter the 6-digit code you receive and choose a new password.'
    ),
    (
    'What do the notifications show?',
    'The bell on Home and the Notifications switch in Profile control budget alerts and a 7-day spending summary. Turn them off in Profile at any time.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & support',
            style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text('Common questions',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary)),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: Column(
                children: [
                  for (var i = 0; i < _faqs.length; i++) ...[
                    ExpansionTile(
                      tilePadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                      childrenPadding:
                      const EdgeInsets.fromLTRB(18, 0, 18, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      title: Text(_faqs[i].$1,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                      children: [
                        Text(_faqs[i].$2,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                    if (i < _faqs.length - 1)
                      const Divider(
                          height: 1,
                          indent: 18,
                          endIndent: 18,
                          color: AppColors.border),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text('Contact us',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary)),
          ),
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.mail_outline_rounded,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Email support',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      SizedBox(height: 2),
                      Text(kSupportEmail,
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await Clipboard.setData(
                        const ClipboardData(text: kSupportEmail));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                          const SnackBar(content: Text('Email copied')));
                  },
                  child: const Text('Copy',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
