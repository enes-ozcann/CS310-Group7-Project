import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ab_alara/ab_theme.dart';
import '../bc_baler/bc_shared_widgets.dart';
import 'providers/ss_budget_provider.dart';
import 'ss_add_expense_dialog.dart';
import 'ss_budget_summary_card.dart';
import 'ss_expense_card.dart';
import 'ss_expense_model.dart';
import 'ss_trip_model.dart';
import 'ss_validator_utils.dart';

/// Budget tab of the trip hub. Uses [BudgetProvider] registered in main.dart.
class BudgetTab extends StatefulWidget {
  final Trip trip;

  const BudgetTab({super.key, required this.trip});

  @override
  State<BudgetTab> createState() => _BudgetTabState();
}

class _BudgetTabState extends State<BudgetTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BudgetProvider>().initializeForTrip(widget.trip);
      }
    });
  }

  @override
  void didUpdateWidget(covariant BudgetTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trip.id != widget.trip.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<BudgetProvider>().initializeForTrip(widget.trip);
        }
      });
    }
  }

  String _formatSyncTime(DateTime? time) {
    if (time == null) return 'recently';
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _runBudgetAction(
    Future<bool> Function(BudgetProvider provider) action,
    String successMessage,
  ) async {
    final provider = context.read<BudgetProvider>();
    if (provider.isSaving) return;
    final ok = await action(provider);
    if (!mounted) return;
    final message = !ok
        ? (provider.errorMessage ?? 'Operation failed.')
        : provider.lastWriteQueuedOffline
            ? '$successMessage (Saved offline — will sync when online)'
            : successMessage;
    showCustomSnackBar(context, message, isError: !ok);
  }

  Future<void> _openExpenseDialog({Expense? expenseToEdit}) async {
    final provider = context.read<BudgetProvider>();
    if (provider.isSaving) return;

    final draft = expenseToEdit == null
        ? await provider.loadExpenseDraft(widget.trip.id)
        : null;
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => AddExpenseDialog(
        currency: widget.trip.currency,
        expenseToEdit: expenseToEdit,
        initialDraft: draft,
        onDraftChanged: expenseToEdit == null
            ? (updatedDraft) =>
                provider.saveExpenseDraft(widget.trip.id, updatedDraft)
            : null,
        onDraftCleared: expenseToEdit == null
            ? () => provider.clearExpenseDraft(widget.trip.id)
            : null,
        onExpenseSaved: (saved) => _runBudgetAction(
          (p) => expenseToEdit == null
              ? p.addExpense(widget.trip, saved)
              : p.updateExpense(widget.trip, saved),
          expenseToEdit == null
              ? 'Expense "${saved.title}" saved!'
              : 'Expense "${saved.title}" updated!',
        ),
      ),
    );
  }

  void _openEditBudgetModal(double currentBudget) {
    final provider = context.read<BudgetProvider>();
    if (provider.isSaving) return;

    final formKey = GlobalKey<FormState>();
    var isSubmitting = false;
    final controller = TextEditingController(
      text: currentBudget == currentBudget.roundToDouble()
          ? currentBudget.toStringAsFixed(0)
          : currentBudget.toStringAsFixed(2),
    );
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Update Trip Budget',
            style: AppTextStyles.heading3.copyWith(
              color: isDark ? Colors.white : AppColors.navy,
            ),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Enter the total allocated financial budget for this journey.',
                  style: AppTextStyles.body.copyWith(
                    color: isDark ? Colors.white70 : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: '${widget.trip.currency} ',
                    labelText: 'Total Budget',
                  ),
                  validator: ValidatorUtils.validateAmount,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (isSubmitting) return;
                if (formKey.currentState!.validate()) {
                  isSubmitting = true;
                  final newBudget = double.parse(
                    controller.text.trim().replaceAll(',', '.'),
                  );
                  Navigator.of(ctx).pop();
                  _runBudgetAction(
                    (p) => p.updateTotalBudget(widget.trip, newBudget),
                    'Trip budget updated!',
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ).then((_) => controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. Loading State (Step 3.4)
    if (budgetProvider.isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 14),
              Text(
                'Loading trip budget...',
                style: AppTextStyles.body.copyWith(
                  color: isDark ? Colors.white70 : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 2. Error State when initial load fails and no cache exists
    if (budgetProvider.errorMessage != null && !budgetProvider.hasData) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 42,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Unable to load budget data',
                    style: AppTextStyles.heading3.copyWith(
                      color: isDark ? Colors.white : AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    budgetProvider.errorMessage!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      color: isDark ? Colors.white70 : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => budgetProvider.loadExpenses(
                      widget.trip,
                      forceRefresh: true,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final trip = widget.trip;
    final expenses = trip.expenses;
    final filteredExpenses = budgetProvider.filteredExpenses(trip);
    final totalBudget = trip.totalBudget;
    final totalSpent = trip.totalSpent;
    final remaining = trip.remainingBudget;
    final selectedFilter = budgetProvider.filterCategory;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step 5.2: Offline / Outdated Remote Data Banner
          if (budgetProvider.isOffline)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    color: AppColors.warning,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Offline mode — showing cached budget data',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.navy,
                          ),
                        ),
                        Text(
                          'Last updated ${_formatSyncTime(budgetProvider.lastSyncedAt)} • Syncs automatically when online',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white70
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh budget',
                    onPressed: () =>
                        budgetProvider.loadExpenses(trip, forceRefresh: true),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),

          if (budgetProvider.errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      budgetProvider.errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          BudgetSummaryCard(
            totalBudget: totalBudget,
            totalSpent: totalSpent,
            remaining: remaining,
            currency: widget.trip.currency,
            onEditBudget: () => _openEditBudgetModal(totalBudget),
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Planned Expenses',
                style: AppTextStyles.heading2.copyWith(
                  color: isDark ? Colors.white : AppColors.navy,
                ),
              ),
              ElevatedButton.icon(
                onPressed:
                    budgetProvider.isSaving ? null : () => _openExpenseDialog(),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Expense'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(
                  isDark: isDark,
                  label: 'All (${expenses.length})',
                  isSelected: selectedFilter == null,
                  onTap: () => budgetProvider.setFilterCategory(null),
                ),
                ...ExpenseCategory.values.map((cat) {
                  final count = expenses.where((e) => e.category == cat).length;
                  return _buildFilterChip(
                    isDark: isDark,
                    label: '${cat.label} ($count)',
                    isSelected: selectedFilter == cat,
                    onTap: () => budgetProvider.setFilterCategory(cat),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Empty State or Expense List
          if (filteredExpenses.isEmpty)
            SizedBox(
              width: double.infinity,
              child: PageCard(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(
                      Icons.wallet_outlined,
                      size: 36,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      expenses.isEmpty
                          ? 'No expenses recorded for this trip yet'
                          : 'No expenses recorded in this category',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyBold.copyWith(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap "+ Add Expense" to record a financial transaction.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: isDark ? Colors.white70 : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredExpenses.length,
              itemBuilder: (context, index) {
                final expense = filteredExpenses[index];
                return ExpenseCard(
                  expense: expense,
                  currency: widget.trip.currency,
                  onEdit: budgetProvider.isSaving
                      ? null
                      : () => _openExpenseDialog(expenseToEdit: expense),
                  onRemove: () => _runBudgetAction(
                    (p) => p.deleteExpense(widget.trip, expense.id),
                    'Removed "${expense.title}".',
                  ),
                );
              },
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required bool isDark,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary,
        backgroundColor: isDark ? const Color(0xFF202F3D) : Colors.white,
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isSelected
              ? Colors.white
              : (isDark ? Colors.white70 : AppColors.textSecondary),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected
                ? AppColors.primary
                : (isDark ? Colors.white24 : AppColors.cardBorder),
          ),
        ),
        showCheckmark: false,
      ),
    );
  }
}
