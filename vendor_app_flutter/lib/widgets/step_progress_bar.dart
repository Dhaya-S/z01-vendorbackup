import 'package:flutter/material.dart';
import '../core/constants.dart';

/// Segmented tab-style step progress bar — matches the design mockup.
/// Shows short label (e.g. "TYPE") with a colored underline for each step.
class StepProgressBar extends StatelessWidget {
  final int currentStep; // 1-indexed
  final int totalSteps;

  const StepProgressBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  static const _labels = [
    'TYPE',
    'PROFILE',
    'LOCATION',
    'VERIFY',
    'BANK',
    'TERMS',
    'REVIEW',
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (i) {
        final stepNum = i + 1;
        final isCompleted = stepNum < currentStep;
        final isCurrent = stepNum == currentStep;
        final label = i < _labels.length ? _labels[i] : 'STEP $stepNum';

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < totalSteps - 1 ? 4 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isCurrent)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: kPrimaryColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 14),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 3,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? kPrimaryColor
                        : isCurrent
                            ? kPrimaryColor
                            : kBorderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
