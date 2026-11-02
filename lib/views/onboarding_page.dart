import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';
import 'login_page.dart';

class _Float {
  final IconData icon;
  final Color color;
  final Alignment alignment;
  const _Float(this.icon, this.color, this.alignment);
}

class _Slide {
  final IconData icon;
  final String title;
  final String text;
  final List<_Float> floats;
  const _Slide(this.icon, this.title, this.text, this.floats);
}

const _slides = [
  _Slide(
    Icons.account_balance_wallet_rounded,
    'Track every expense',
    'Log your spending in seconds and always know where your money goes.',
    [
      _Float(Icons.restaurant_rounded, Color(0xFFF2994A), Alignment(-0.95, -0.55)),
      _Float(Icons.directions_bus_rounded, Color(0xFF2D9CDB), Alignment(0.95, 0.15)),
      _Float(Icons.shopping_bag_rounded, Color(0xFFBB6BD9), Alignment(-0.6, 0.95)),
    ],
  ),
  _Slide(
    Icons.pie_chart_rounded,
    'See the big picture',
    'Clear charts and category breakdowns show your habits at a glance.',
    [
      _Float(Icons.trending_up_rounded, Color(0xFF12A072), Alignment(0.9, -0.6)),
      _Float(Icons.bar_chart_rounded, Color(0xFFF2A33A), Alignment(-0.95, 0.1)),
      _Float(Icons.donut_large_rounded, Color(0xFF2D9CDB), Alignment(0.55, 0.95)),
    ],
  ),
  _Slide(
    Icons.savings_rounded,
    'Stay on budget',
    'Set a monthly budget and get a clear signal before you overspend.',
    [
      _Float(Icons.flag_rounded, Color(0xFF12A072), Alignment(-0.9, -0.6)),
      _Float(Icons.notifications_active_rounded, Color(0xFFF2A33A), Alignment(0.95, -0.1)),
      _Float(Icons.verified_rounded, Color(0xFF6C63FF), Alignment(-0.5, 0.95)),
    ],
  ),
];

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() {
    AuthService().markOnboardingSeen();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Align(
                alignment: Alignment.centerRight,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _isLast ? 0 : 1,
                  child: TextButton(
                    onPressed: _isLast ? null : _finish,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('Skip',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary)),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => _SlideView(slide: _slides[i]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: PrimaryButton(
                    label: _isLast ? 'Get started' : 'Next',
                    onPressed: _next,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  final _Slide slide;
  const _SlideView({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Illustration(slide: slide),
            const SizedBox(height: 40),
            Text(slide.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 14),
            Text(slide.text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  final _Slide slide;
  const _Illustration({required this.slide});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.07),
            ),
          ),
          Container(
            width: 184,
            height: 184,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.12),
            ),
          ),
          Container(
            width: 124,
            height: 124,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryDark, AppColors.primary],
              ),
              boxShadow: [
                BoxShadow(
                    color: Color(0x3312A072),
                    blurRadius: 24,
                    offset: Offset(0, 10)),
              ],
            ),
            child: Icon(slide.icon, color: Colors.white, size: 58),
          ),
          for (final f in slide.floats)
            Align(
              alignment: f.alignment,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 14,
                        offset: Offset(0, 6)),
                  ],
                ),
                child: Icon(f.icon, color: f.color, size: 24),
              ),
            ),
        ],
      ),
    );
  }
}