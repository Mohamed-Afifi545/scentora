import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/perfume_bottle_art.dart';
import 'perfume_detail_screen.dart';

class ScentWheelScreen extends StatefulWidget {
  const ScentWheelScreen({super.key});

  @override
  State<ScentWheelScreen> createState() => _ScentWheelScreenState();
}

class _ScentWheelScreenState extends State<ScentWheelScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Animation<double>? _rotationAnim;
  double _currentAngle = 0;
  String _poolFilter = 'all'; // all | tray | favorites | cat_...
  Perfume? _winner;
  bool _isSpinning = false;
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Perfume> _resolvePool(AppState state) {
    final owned = state.ownedPerfumes;
    if (_poolFilter == 'tray') return state.trayPerfumes;
    if (_poolFilter == 'favorites') {
      return owned.where((p) => p.isFavorite).toList();
    }
    if (_poolFilter != 'all') {
      return owned.where((p) => p.categoryIds.contains(_poolFilter)).toList();
    }
    return owned;
  }

  void _spin(List<Perfume> pool) {
    if (_isSpinning || pool.isEmpty) return;
    final sliceAngle = (2 * math.pi) / pool.length;
    final winIndex = _rng.nextInt(pool.length);
    // Target angle so slice center lands cleanly under the top pointer (-pi/2)
    final sliceCenter = winIndex * sliceAngle + sliceAngle / 2;
    final desiredMod = (-math.pi / 2 - sliceCenter) % (2 * math.pi);
    final currentMod = _currentAngle % (2 * math.pi);
    double delta = desiredMod - currentMod;
    if (delta < 0) delta += 2 * math.pi;
    final fullSpins = (5 + _rng.nextInt(3)) * 2 * math.pi;
    final targetAngle = _currentAngle + fullSpins + delta;

    _rotationAnim = Tween<double>(begin: _currentAngle, end: targetAngle).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    setState(() {
      _isSpinning = true;
      _winner = null;
    });

    _controller.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() {
        _currentAngle = targetAngle;
        _isSpinning = false;
        _winner = pool[winIndex];
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final pool = _resolvePool(state).take(12).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('Spin the Scent Wheel', 'عجلة الحظ العطرية')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Filter Strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text('${strings.allFilter} (${state.ownedPerfumes.length})'),
                    selected: _poolFilter == 'all',
                    onSelected: (_) => setState(() {
                      _poolFilter = 'all';
                      _winner = null;
                    }),
                  ),
                ),
                if (state.trayPerfumes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text('${strings.t("Tray", "الصينية")} (${state.trayPerfumes.length})'),
                      selected: _poolFilter == 'tray',
                      onSelected: (_) => setState(() {
                        _poolFilter = 'tray';
                        _winner = null;
                      }),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(strings.favoritesFilter),
                    selected: _poolFilter == 'favorites',
                    onSelected: (_) => setState(() {
                      _poolFilter = 'favorites';
                      _winner = null;
                    }),
                  ),
                ),
                ...state.categories.map((c) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(c.label(state.isArabic)),
                        selected: _poolFilter == c.id,
                        onSelected: (_) => setState(() {
                          _poolFilter = c.id;
                          _winner = null;
                        }),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (pool.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  strings.t(
                    'No perfumes in this filter yet — add perfumes or select "All"!',
                    'مفيش عطور في الفلتر ده حالياً — اختاري "الكل" أو ضيفي عطورك الأول!',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else ...[
            // Roulette Wheel with Pointer
            Center(
              child: SizedBox(
                width: 290,
                height: 310,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 22,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (_, __) {
                          final angle = _rotationAnim?.value ?? _currentAngle;
                          return Transform.rotate(
                            angle: angle,
                            child: CustomPaint(
                              size: const Size(276, 276),
                              painter: _WheelPainter(
                                perfumes: pool,
                                borderColor: theme.colorScheme.surface,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    // Center Luxury Medallion
                    Positioned(
                      top: 132,
                      child: GestureDetector(
                        onTap: () => _spin(pool),
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.gold, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 8),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text('✨', style: TextStyle(fontSize: 22)),
                        ),
                      ),
                    ),
                    // Top Pointer Triangle
                    Positioned(
                      top: 0,
                      child: Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 46,
                        color: AppColors.goldDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _isSpinning ? null : () => _spin(pool),
                icon: const Icon(Icons.casino_outlined),
                label: Text(
                  _isSpinning
                      ? strings.t('Spinning...', 'العجلة بتلف...')
                      : strings.t('🎡 Spin for Today\'s Scent!', '🎡 لفّي العجلة واختاري عطر النهاردة!'),
                ),
              ),
            ),
          ],

          // Winner Reveal Card
          if (_winner != null) ...[
            const SizedBox(height: 20),
            Card(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      strings.t('🎉 Today\'s Destiny Pick!', '🎉 اختيار العجلة ليكي النهاردة!'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        PerfumeBottleArt(
                          perfume: _winner!,
                          width: 76,
                          height: 102,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _winner!.brand.toUpperCase(),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _winner!.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${ScentTranslator.accord(_winner!.primaryAccord, state.isArabic)} • ${ScentTranslator.concentration(_winner!.concentration, state.isArabic)}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PerfumeDetailScreen(perfumeId: _winner!.id),
                              ),
                            ),
                            child: Text(strings.t('Details', 'التفاصيل')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              await state.logScentOfTheDay(
                                perfumeIds: [_winner!.id],
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(strings.t(
                                      'Logged ${_winner!.name} for today!',
                                      'تم تسجيل ${_winner!.name} كعطر النهاردة!',
                                    )),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.check_rounded, size: 17),
                            label: Text(strings.t('Wear Today', 'لبسته النهاردة')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<Perfume> perfumes;
  final Color borderColor;

  _WheelPainter({required this.perfumes, required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sliceAngle = (2 * math.pi) / perfumes.length;

    for (int i = 0; i < perfumes.length; i++) {
      final p = perfumes[i];
      final start = i * sliceAngle;
      final baseColor = AppColors.accordColor(p.primaryAccord);
      final sliceColor = Color.lerp(
        baseColor,
        i.isEven ? AppColors.gold : AppColors.roseBronze,
        0.18,
      )!;

      canvas.drawArc(
        rect,
        start,
        sliceAngle,
        true,
        Paint()..color = sliceColor,
      );
      canvas.drawArc(
        rect,
        start,
        sliceAngle,
        true,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Slice Label
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(start + sliceAngle / 2);
      final label = p.name.length > 13 ? '${p.name.substring(0, 12)}…' : p.name;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: AppColors.accordTextColor(sliceColor),
            fontSize: perfumes.length > 8 ? 10 : 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: radius * 0.56);
      tp.paint(canvas, Offset(radius * 0.34, -tp.height / 2));
      canvas.restore();
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.perfumes != perfumes;
}
