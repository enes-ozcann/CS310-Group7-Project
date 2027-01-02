import 'package:flutter/material.dart';

import '../ab_alara/ab_theme.dart';
import 'services/ss_budget_service.dart';
import 'ss_expense_model.dart';
import 'ss_validator_utils.dart';

class AddExpenseDialog extends StatefulWidget {
  final String currency;
  final Expense? expenseToEdit;
  final ExpenseFormDraft? initialDraft;
  final ValueChanged<ExpenseFormDraft>? onDraftChanged;
  final VoidCallback? onDraftCleared;
  final Function(Expense) onExpenseSaved;

  const AddExpenseDialog({
    super.key,
    this.currency = '€',
    this.expenseToEdit,
    this.initialDraft,
    this.onDraftChanged,
    this.onDraftCleared,
    required this.onExpenseSaved,
  });

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late TextEditingController _dateController;
  late TextEditingController _notesController;
  late ExpenseCategory _selectedCategory;
  late DateTime _selectedDate;
  bool _hasRestoredDraft = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.expenseToEdit != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.expenseToEdit;
    final draft = edit == null ? widget.initialDraft : null;
    _hasRestoredDraft = draft != null && !draft.isEmpty;

    _titleController = TextEditingController(
      text: edit?.title ?? draft?.title ?? '',
    );
    _amountController = TextEditingController(
      text: edit != null
          ? (edit.amount == edit.amount.roundToDouble()
              ? edit.amount.toStringAsFixed(0)
              : edit.amount.toStringAsFixed(2))
          : (draft?.amount ?? ''),
    );
    _dateController = TextEditingController(
      text: edit?.date ??
          ((draft != null && draft.date.trim().isNotEmpty)
              ? draft.date
              : formatToReadableDate(DateTime.now())),
    );
    _notesController = TextEditingController(
      text: edit?.notes ?? draft?.notes ?? '',
    );
    _selectedCategory =
        edit?.category ?? draft?.category ?? ExpenseCategory.food;
    _selectedDate = DateTime.now();

    if (!_isEditing) {
      _titleController.addListener(_persistDraft);
      _amountController.addListener(_persistDraft);
      _notesController.addListener(_persistDraft);
    }
  }

  void _persistDraft() {
    if (_isEditing || _isSubmitting || widget.onDraftChanged == null) return;
    widget.onDraftChanged!(
      ExpenseFormDraft(
        title: _titleController.text,
        amount: _amountController.text,
        category: _selectedCategory,
        date: _dateController.text,
        notes: _notesController.text,
      ),
    );
  }

  void _clearDraftFields() {
    _titleController.clear();
    _amountController.clear();
    _notesController.clear();
    setState(() {
      _selectedCategory = ExpenseCategory.food;
      _dateController.text = formatToReadableDate(DateTime.now());
      _hasRestoredDraft = false;
    });
    widget.onDraftCleared?.call();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(primary: AppColors.primaryTeal)
                : const ColorScheme.light(primary: AppColors.primaryTeal),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = formatToReadableDate(picked);
      });
      _persistDraft();
    }
  }

  void _handleSavePressed() {
    if (_isSubmitting) return;
    if (_formKey.currentState!.validate()) {
      final title = _titleController.text.trim();
      final amount = double.parse(
        _amountController.text.trim().replaceAll(',', '.'),
      );

      showDialog(
        context: context,
        builder: (confirmCtx) {
          final isDark = Theme.of(confirmCtx).brightness == Brightness.dark;
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              _isEditing ? 'Update Expense?' : 'Save Expense?',
              style: AppTextStyles.heading3.copyWith(
                color: isDark ? Colors.white : AppColors.navy,
              ),
            ),
            content: Text(
              'Are you sure you want to ${_isEditing ? "update" : "add"} "$title" (${widget.currency}$amount) to your budget?',
              style: AppTextStyles.body.copyWith(
                color: isDark ? Colors.white70 : AppColors.textPrimary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(confirmCtx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (_isSubmitting) return;
                  _isSubmitting = true;
                  final savedExpense = Expense(
                    id: widget.expenseToEdit?.id ??
                        'exp-${DateTime.now().millisecondsSinceEpoch}',
                    title: title,
                    amount: amount,
                    category: _selectedCategory,
                    date: _dateController.text.trim(),
                    notes: _notesController.text.trim().isNotEmpty
                        ? _notesController.text.trim()
                        : null,
                    createdBy: widget.expenseToEdit?.createdBy,
                    createdAt:
                        widget.expenseToEdit?.createdAt ?? DateTime.now(),
                  );

                  if (!_isEditing) {
                    widget.onDraftCleared?.call();
                  }
                  Navigator.of(confirmCtx).pop();
                  Navigator.of(context).pop();
                  widget.onExpenseSaved(savedExpense);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryTeal,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? Colors.white : AppColors.navy;
    final subtitleColor = isDark ? Colors.white70 : AppColors.textSecondary;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit Expense' : 'New Expense',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTextStyles.heading2.copyWith(color: headingColor),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Text(
                  'Record or update an itinerary expense.',
                  style: AppTextStyles.caption.copyWith(color: subtitleColor),
                ),
                if (_hasRestoredDraft && !_isEditing) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.restore_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Unfinished draft restored',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : AppColors.tealDark,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _clearDraftFields,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(0, 26),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Clear',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Title (e.g. Dinner, Bus Ticket) *',
                  style: AppTextStyles.caption.copyWith(color: subtitleColor),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _titleController,
                  autocorrect: false,
                  maxLength: 80,
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) =>
                      null,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Dinner at Marina, Ferry Ticket',
                    prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter an expense title';
                    }
                    if (val.trim().length < 2) {
                      return 'Title must be at least 2 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Amount (${widget.currency}) *',
                  style: AppTextStyles.caption.copyWith(color: subtitleColor),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        widget.currency,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  validator: ValidatorUtils.validateAmount,
                ),
                const SizedBox(height: 14),
                Text(
                  'Category',
                  style: AppTextStyles.caption.copyWith(color: subtitleColor),
                ),
                const SizedBox(height: 4),
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.category_outlined, size: 20),
                  ),
                  items: ExpenseCategory.values.map((cat) {
                    return DropdownMenuItem(
                      value: cat,
                      child: Row(
                        children: [
                          Icon(cat.icon, size: 18, color: cat.color),
                          const SizedBox(width: 8),
                          Text(
                            cat.label,
                            style: AppTextStyles.body.copyWith(
                              color:
                                  isDark ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedCategory = val);
                      _persistDraft();
                    }
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Date',
                  style: AppTextStyles.caption.copyWith(color: subtitleColor),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _dateController,
                  readOnly: true,
                  onTap: _pickDate,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    suffixIcon: Icon(Icons.arrow_drop_down),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Notes (Optional)',
                  style: AppTextStyles.caption.copyWith(color: subtitleColor),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _notesController,
                  maxLength: 140,
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) =>
                      null,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Includes tip or shared payment',
                    prefixIcon: Icon(Icons.notes_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _handleSavePressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryTeal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 1,
                        ),
                        child: Text(
                          _isEditing ? 'Update Expense' : 'Save Expense',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
