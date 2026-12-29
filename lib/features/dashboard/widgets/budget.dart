import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/categories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/budget_providers.dart';

/// Monthly limit with what is left and how much that allows per day.
class BudgetCard extends ConsumerWidget {
  const BudgetCard({super.key, required this.spent});
  final double spent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final budget = ref.watch(budgetProvider).value;
    final days = ref.watch(insightsProvider).daysLeft;
    final muted = t.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    if (budget == null) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: const Icon(Icons.savings_rounded, color: AppColors.mint),
          title: Text('Set a monthly budget', style: t.titleMedium),
          subtitle: const Text('See how much you can still spend each day'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _edit(context, ref, null),
        ),
      );
    }

    final left = budget - spent;
    final used = spent / budget;
    final color = used >= 1 ? cs.error : (used >= 0.8 ? kWantColor : AppColors.mint);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _edit(context, ref, budget),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Monthly budget ${inr(budget)}', style: muted)),
              Icon(Icons.edit_rounded, size: 16, color: cs.onSurfaceVariant),
            ]),
            const SizedBox(height: 4),
            Text(left >= 0 ? '${inr(left.floor())} left' : 'Over by ${inr(-left)}',
                style: t.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800, fontFeatures: tabular, color: left < 0 ? cs.error : null)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: used.clamp(0, 1).toDouble(),
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 8),
            Text(
                left > 0
                    ? '${(used * 100).round()}% used · about ${inr((left / days).floor())} a day for $days ${days == 1 ? 'day' : 'days'}'
                    : '${(used * 100).round()}% used',
                style: muted),
          ]),
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, double? current) async {
    // The dialog returns null when dismissed and 0 to remove the budget.
    final v = await showDialog<double>(context: context, builder: (_) => _BudgetDialog(current: current));
    if (v == null) return;
    try {
      await ref.read(budgetProvider.notifier).set(v <= 0 ? null : v);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save the budget: $e')));
      }
    }
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.current});
  final double? current;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final _c = TextEditingController(text: widget.current?.toStringAsFixed(0) ?? '');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final v = double.tryParse(_c.text);
    if (v != null && v > 0) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Monthly budget'),
        content: TextField(
          controller: _c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(prefixText: '₹ ', hintText: '15000'),
          onSubmitted: (_) => _save(),
        ),
        actions: [
          if (widget.current != null)
            TextButton(onPressed: () => Navigator.pop(context, 0.0), child: const Text('Remove')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      );
}

/// Two or three plain sentences about this month's money.
class InsightsCard extends ConsumerWidget {
  const InsightsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(insightsProvider);
    final cs = Theme.of(context).colorScheme;
    final diff = i.vsLastMonth;
    final rows = <(IconData, Color, String)>[
      if (i.wants > 0)
        (
          Icons.local_cafe_rounded,
          kWantColor,
          '${inr(i.wants)} went on wants: things you could have skipped (${(i.wants / i.total * 100).round()}% of spending).'
        ),
      if (i.topWant != null)
        (
          Icons.repeat_rounded,
          kWantColor,
          'Biggest want: ${i.topWant}, ${inr(i.topWantAmount)}'
              '${i.topWantCount > 1 ? ' over ${i.topWantCount} times' : ''}.'
        ),
      if (diff != null && diff.round() != 0)
        (
          diff > 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          diff > 0 ? cs.error : AppColors.mint,
          '${inr(diff.abs().round())} ${diff > 0 ? 'more' : 'less'} than by this day last month.'
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('This month so far', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final (icon, color, text) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 10),
                  Expanded(child: Text(text)),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}
