import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:daily_counter/core/theme/app_theme.dart';
import 'package:daily_counter/core/utils/date_utils.dart';
import 'package:daily_counter/shared/components/neumorphic_button.dart';
import 'package:daily_counter/shared/components/neumorphic_container.dart';
import 'package:daily_counter/shared/components/neumorphic_input.dart';
import '../models/dummy_splitter_models.dart';
import '../providers/dummy_splitter_providers.dart';

class DummyAddExpenseScreen extends ConsumerStatefulWidget {
  final DummyGroup group;
  final List<DummyMember> members;
  final DummyExpense? existingExpense;

  const DummyAddExpenseScreen({
    super.key,
    required this.group,
    required this.members,
    this.existingExpense,
  });

  bool get isEditing => existingExpense != null;

  @override
  ConsumerState<DummyAddExpenseScreen> createState() => _DummyAddExpenseScreenState();
}

class _DummyAddExpenseScreenState extends ConsumerState<DummyAddExpenseScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _selectedCategory = 'Food';
  DateTime _selectedDate = DateTime.now();
  late String _paidByMemberId;
  late Set<String> _includedMemberIds;
  bool _isLoading = false;
  String? _errorMessage;

  static const List<Map<String, dynamic>> _categories = [
    {'name': 'Food', 'icon': Icons.restaurant_rounded},
    {'name': 'Travel', 'icon': Icons.directions_car_rounded},
    {'name': 'Groceries', 'icon': Icons.local_grocery_store_rounded},
    {'name': 'Rent', 'icon': Icons.home_rounded},
    {'name': 'Shopping', 'icon': Icons.shopping_bag_rounded},
    {'name': 'Entertainment', 'icon': Icons.movie_filter_rounded},
    {'name': 'Bills', 'icon': Icons.receipt_long_rounded},
    {'name': 'Other', 'icon': Icons.category_rounded},
  ];

  @override
  void initState() {
    super.initState();
    final memberIds = widget.members.map((m) => m.id).toSet();
    final existing = widget.existingExpense;
    if (existing != null) {
      _titleController.text = existing.title;
      _amountController.text = (existing.amount % 1 == 0)
          ? existing.amount.toInt().toString()
          : existing.amount.toStringAsFixed(2);
      _noteController.text = existing.note;
      _selectedCategory = existing.category;
      _selectedDate = existing.date;
      _paidByMemberId = memberIds.contains(existing.paidByMemberId)
          ? existing.paidByMemberId
          : widget.members.first.id;
      final splitIds = existing.splits.map((s) => s.memberId).toSet().intersection(memberIds);
      _includedMemberIds = splitIds.isNotEmpty ? splitIds : memberIds;
    } else {
      _paidByMemberId = widget.members.first.id;
      _includedMemberIds = memberIds;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        final theme = context.appTheme;
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: theme.accent,
              surface: theme.surface,
              onSurface: theme.text,
            ),
            dialogBackgroundColor: theme.surface,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _handleSubmit() async {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());

    if (title.isEmpty) {
      setState(() => _errorMessage = 'Please enter a title for the expense');
      return;
    }
    if (amount == null || amount <= 0) {
      setState(() => _errorMessage = 'Please enter a valid positive amount');
      return;
    }
    if (_includedMemberIds.isEmpty) {
      setState(() => _errorMessage = 'Please select at least one member to split with');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(dummySplitterServiceProvider);
      final paidBy = widget.members.firstWhere(
        (m) => m.id == _paidByMemberId,
        orElse: () => widget.members.first,
      );
      final splitWith = widget.members
          .where((m) => _includedMemberIds.contains(m.id))
          .toList();

      if (widget.isEditing) {
        await service.updateExpense(
          groupId: widget.group.id,
          expenseId: widget.existingExpense!.id,
          title: title,
          amount: amount,
          category: _selectedCategory,
          paidBy: paidBy,
          splitWith: splitWith,
          date: _selectedDate,
          note: _noteController.text.trim(),
        );
      } else {
        await service.addExpense(
          groupId: widget.group.id,
          title: title,
          amount: amount,
          category: _selectedCategory,
          paidBy: paidBy,
          splitWith: splitWith,
          date: _selectedDate,
          note: _noteController.text.trim(),
        );
      }

      ref.invalidate(dummyGroupDetailProvider(widget.group.id));
      ref.invalidate(dummyGroupsProvider);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final amountVal = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final splitCount = _includedMemberIds.isNotEmpty ? _includedMemberIds.length : 1;
    final perPersonShare = amountVal > 0 ? (amountVal / splitCount) : 0.0;

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).maybePop(),
                child: NeumorphicContainer(
                  borderRadius: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_ios_new_rounded, size: 12, color: theme.secondaryText),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_back_rounded, size: 14, color: theme.accent),
                      const SizedBox(width: 6),
                      Text(
                        'Group',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.text),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                widget.isEditing ? 'EDIT EXPENSE' : 'NEW EXPENSE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: theme.accent,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.isEditing ? 'Edit Expense' : 'Add Expense',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: theme.text),
              ),
              const SizedBox(height: 20),

              // Paid By Selector
              Text(
                'WHO PAID?',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.members.map((member) {
                  final isSelected = _paidByMemberId == member.id;
                  return GestureDetector(
                    onTap: () => setState(() => _paidByMemberId = member.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: isSelected ? theme.accent : theme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? theme.accent : theme.cardBorder,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_rounded,
                            size: 16,
                            color: isSelected ? Colors.white : theme.accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            member.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: isSelected ? Colors.white : theme.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Amount Input
              Text(
                'AMOUNT PAID',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              NeumorphicInput(
                controller: _amountController,
                hintText: '0.00',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                prefixText: '₹ ',
                onChanged: (_) => setState(() {}),
                autofocus: !widget.isEditing,
              ),
              const SizedBox(height: 20),

              // Title
              Text(
                'WHAT WAS THIS FOR?',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              NeumorphicInput(
                controller: _titleController,
                hintText: 'e.g. Dinner, Cab, Snacks',
              ),
              const SizedBox(height: 20),

              // Category Selector
              Text(
                'CATEGORY / TAG',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((cat) {
                  final name = cat['name'] as String;
                  final icon = cat['icon'] as IconData;
                  final isSelected = _selectedCategory == name;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = name),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: isSelected ? theme.accent : theme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? theme.accent : theme.cardBorder,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 16, color: isSelected ? Colors.white : theme.text),
                          const SizedBox(width: 6),
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: isSelected ? Colors.white : theme.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Date Selector
              Text(
                'DATE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickDate,
                child: NeumorphicContainer(
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_rounded, color: theme.accent, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        AppDateUtils.formatDisplayDate(
                          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                        ),
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.text),
                      ),
                      const Spacer(),
                      Text('Change', style: TextStyle(color: theme.accent, fontSize: 13, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Split Between Members
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'SPLIT BETWEEN (${_includedMemberIds.length}/${widget.members.length})',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: theme.secondaryText,
                    ),
                  ),
                  if (perPersonShare > 0)
                    Text(
                      '₹${perPersonShare.toStringAsFixed(1)} / person',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.accent),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              NeumorphicContainer(
                borderRadius: 20,
                padding: const EdgeInsets.all(12),
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: widget.members.map((member) {
                      final isChecked = _includedMemberIds.contains(member.id);
                      return CheckboxListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        activeColor: theme.accent,
                        dense: true,
                        title: Text(
                          member.name,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.text),
                        ),
                        value: isChecked,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _includedMemberIds.add(member.id);
                            } else if (_includedMemberIds.length > 1) {
                              _includedMemberIds.remove(member.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Note
              Text(
                'NOTE (OPTIONAL)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              NeumorphicInput(
                controller: _noteController,
                hintText: 'Additional details or notes',
              ),
              const SizedBox(height: 20),

              if (_errorMessage != null) ...[
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
              ],

              SizedBox(
                width: double.infinity,
                child: NeumorphicButton(
                  isProminent: true,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  onTap: _isLoading ? null : _handleSubmit,
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : Text(
                            widget.isEditing ? 'Update Expense' : 'Save Expense',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
