import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});

  final Future<void> Function() onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _slides = [
    (
      title: 'Selamat datang di Q-Kasir',
      description:
          'Catat transaksi harian dan pantau saldo kas tokomu dalam satu aplikasi.',
    ),
    (
      title: 'Catat dan pantau transaksi',
      description:
          'Catat uang masuk dan keluar, lampirkan foto bukti, dan lihat tren kas tujuh hari.',
    ),
    (
      title: 'Tetap jalan tanpa internet',
      description:
          'Transaksi tersimpan di database SQLite pada perangkat ini. Kamu bisa mencatat dan membuka riwayat secara offline.',
    ),
  ];

  final _controller = PageController();
  int _page = 0;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onComplete();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan belum tersimpan. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final lastPage = _page == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 510),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 20),
                    child: TextButton(
                      onPressed: _saving ? null : _finish,
                      child: const Text('Lewati'),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slides.length,
                    onPageChanged: (index) => setState(() => _page = index),
                    itemBuilder: (context, index) =>
                        _buildSlide(context, index),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
                  child: Column(
                    children: [
                      Semantics(
                        label: 'Slide ${_page + 1} dari ${_slides.length}',
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var index = 0; index < _slides.length; index++)
                              AnimatedContainer(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                width: index == _page ? 25 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: index == _page
                                      ? palette.primaryAction
                                      : palette.outlineStrong,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _saving
                              ? null
                              : lastPage
                              ? _finish
                              : () {
                                  if (reduceMotion) {
                                    _controller.jumpToPage(_page + 1);
                                    return;
                                  }
                                  _controller.nextPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOutCubic,
                                  );
                                },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 54),
                            backgroundColor: palette.primaryAction,
                            foregroundColor: palette.onPrimaryAction,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            lastPage ? 'Mulai pakai Q-Kasir' : 'Lanjut',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(BuildContext context, int index) {
    final slide = _slides[index];
    final palette = context.palette;
    final typography = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: (constraints.maxWidth - 48).clamp(0.0, 280.0).toDouble(),
                height: (constraints.maxHeight * 0.52)
                    .clamp(110.0, 250.0)
                    .toDouble(),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.navActiveBg,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: switch (index) {
                  0 => _buildWelcomeVisual(palette),
                  1 => _buildFeatureVisual(palette),
                  _ => Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Image.asset(
                        'assets/onboarding/sqlite.gif',
                        width: 152,
                        height: 70,
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo SQLite',
                      ),
                    ),
                  ),
                },
              ),
              const SizedBox(height: 22),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: typography.headlineLarge,
              ),
              const SizedBox(height: 10),
              Text(
                slide.description,
                textAlign: TextAlign.center,
                style: typography.bodyLarge?.copyWith(
                  color: palette.textMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeVisual(LedgerPalette palette) {
    return Stack(
      fit: StackFit.expand,
      alignment: AlignmentDirectional.bottomEnd,
      children: [
        Image.asset(
          'assets/onboarding/welcome.png',
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
        PositionedDirectional(
          bottom: 0,
          end: 0,
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: palette.surfaceLow,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: palette.outline),
            ),
            child: Image.asset(
              'assets/branding/app_icon_stitch.png',
              width: 30,
              height: 30,
              semanticLabel: 'Logo Q-Kasir',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureVisual(LedgerPalette palette) {
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            Container(
              width: 106,
              height: 112,
              decoration: BoxDecoration(
                color: palette.surfaceLow,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: palette.outline),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_rounded,
                    size: 34,
                    color: palette.primaryAction,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.south_west_rounded,
                        size: 20,
                        color: palette.inflow,
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        Icons.north_east_rounded,
                        size: 20,
                        color: palette.outflow,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              children: [
                _featureTile(palette, Icons.photo_camera_outlined),
                const SizedBox(height: 8),
                _featureTile(palette, Icons.show_chart_rounded),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureTile(LedgerPalette palette, IconData icon) {
    return Container(
      width: 64,
      height: 52,
      decoration: BoxDecoration(
        color: palette.surfaceLow,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: palette.outline),
      ),
      child: Icon(icon, size: 24, color: palette.primaryAction),
    );
  }
}
