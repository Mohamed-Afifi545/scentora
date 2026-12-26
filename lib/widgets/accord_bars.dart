import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AccordBars extends StatelessWidget {
  final List<AccordItem> accords;

  const AccordBars({super.key, required this.accords});

  @override
  Widget build(BuildContext context) {
    if (accords.isEmpty) return const SizedBox.shrink();
    final isArabic = AppStateScope.of(context).isArabic;

    final sorted = [...accords]..sort((a, b) => b.intensity.compareTo(a.intensity));
    final maxVal = sorted.first.intensity.clamp(0.1, 1.0);

    return Column(
      children: sorted.map((accord) {
        final color = AppColors.accordColor(accord.name);
        final textColor = AppColors.accordTextColor(color);
        final widthFactor = (accord.intensity / maxVal).clamp(0.32, 1.0);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: widthFactor,
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadiusDirectional.only(
                    topEnd: Radius.circular(18),
                    bottomEnd: Radius.circular(18),
                    topStart: Radius.circular(6),
                    bottomStart: Radius.circular(6),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.22),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: AlignmentDirectional.center,
                child: Text(
                  ScentTranslator.accord(accord.name, isArabic),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
