import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:daily_counter/core/theme/app_theme.dart';
import 'package:daily_counter/core/utils/currency_utils.dart';
import 'package:daily_counter/core/utils/date_utils.dart';
import 'package:daily_counter/shared/components/neumorphic_button.dart';
import 'package:daily_counter/shared/components/neumorphic_container.dart';
import 'package:daily_counter/shared/components/neumorphic_input.dart';
import '../models/dummy_splitter_models.dart';
import '../providers/dummy_splitter_providers.dart';
import 'dummy_add_expense_screen.dart';

class DummyGroupDetailScreen extends ConsumerStatefulWidget {
  final String groupId;

  const DummyGroupDetailScreen({super.key, required this.groupId});

  @override
  ConsumerState<DummyGroupDetailScreen> createState() => _DummyGroupDetailScreenState();
}

class _DummyGroupDetailScreenState extends ConsumerState<DummyGroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _expandedExpenseIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'travel':
        return Icons.directions_car_rounded;
      case 'groceries':
        return Icons.local_grocery_store_rounded;
      case 'rent':
        return Icons.home_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'entertainment':
        return Icons.movie_filter_rounded;
      case 'bills':
        return Icons.receipt_long_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  Future<void> _handleAddMember() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddDummyMemberDialog(),
    );

    if (name != null && name.isNotEmpty && mounted) {
      await ref.read(dummySplitterServiceProvider).addMember(widget.groupId, name);
      ref.invalidate(dummyGroupDetailProvider(widget.groupId));
      ref.invalidate(dummyGroupsProvider);
    }
  }

  Future<void> _handleDeleteExpense(DummyExpense exp) async {
    final theme = context.appTheme;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Expense?', style: TextStyle(color: theme.text, fontWeight: FontWeight.bold)),
        content: Text('Delete "${exp.title}" of ₹${exp.amount}?', style: TextStyle(color: theme.secondaryText)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref.read(dummySplitterServiceProvider).deleteExpense(widget.groupId, exp.id);
      ref.invalidate(dummyGroupDetailProvider(widget.groupId));
      ref.invalidate(dummyGroupsProvider);
    }
  }

  Future<void> _handleMarkSettled({
    required String title,
    required String description,
    required List<DummySettlementDebt> debts,
  }) async {
    final theme = context.appTheme;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: TextStyle(color: theme.text, fontWeight: FontWeight.bold)),
        content: Text(description, style: TextStyle(color: theme.secondaryText)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Mark Settled', style: TextStyle(color: Colors.green[400], fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref.read(dummySplitterServiceProvider).markSettled(
            groupId: widget.groupId,
            debts: debts,
          );
      ref.invalidate(dummyGroupDetailProvider(widget.groupId));
      ref.invalidate(dummyGroupsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Marked as settled'), backgroundColor: Colors.green[700]),
        );
      }
    }
  }

  Future<void> _handleDeleteGroup(DummyGroup group) async {
    final theme = context.appTheme;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Group?', style: TextStyle(color: theme.text, fontWeight: FontWeight.bold)),
        content: Text(
          'Delete "${group.name}" and all its offline expenses?',
          style: TextStyle(color: theme.secondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Group', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref.read(dummyGroupsProvider.notifier).deleteGroup(group.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final detailAsync = ref.watch(dummyGroupDetailProvider(widget.groupId));

    return Scaffold(
      backgroundColor: theme.background,
      body: detailAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: theme.accent)),
        error: (err, _) => Center(
          child: Text('Failed to load group: $err', style: TextStyle(color: theme.text)),
        ),
        data: (data) {
          final group = data.group;
          final members = data.members;
          final expenses = data.expenses;
          final analytics = data.analytics;

          return SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  Icon(Icons.group_work_rounded, size: 14, color: theme.accent),
                                  const SizedBox(width: 6),
                                  Text('Groups', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.text)),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: _handleAddMember,
                                child: NeumorphicContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.person_add_alt_1_rounded, size: 14, color: theme.accent),
                                      const SizedBox(width: 6),
                                      Text('Add Member', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.text)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _handleDeleteGroup(group),
                                child: NeumorphicContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red[300]),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'OFFLINE GROUP',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: theme.accent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        group.name,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: theme.text),
                      ),
                    ],
                  ),
                ),

                // Summary Card
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: NeumorphicContainer(
                    borderRadius: 22,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TOTAL GROUP SPEND',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                    color: theme.secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  CurrencyUtils.formatCurrency(analytics.totalSpend, '₹'),
                                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: theme.text),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: theme.accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${members.length} ${members.length == 1 ? 'Member' : 'Members'}',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: theme.accent),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Tab Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: NeumorphicContainer(
                    borderRadius: 16,
                    padding: const EdgeInsets.all(4),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: theme.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: Colors.white,
                      unselectedLabelColor: theme.secondaryText,
                      dividerColor: Colors.transparent,
                      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      tabs: const [
                        Tab(text: 'Expenses'),
                        Tab(text: 'Settlement'),
                        Tab(text: 'Analytics'),
                        Tab(text: 'Members'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildExpensesTab(group, members, expenses, theme),
                      _buildSettlementsTab(analytics.settlements, theme),
                      _buildAnalyticsTab(analytics, theme),
                      _buildMembersTab(group, members, theme),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: detailAsync.maybeWhen(
        data: (data) => FloatingActionButton.extended(
          backgroundColor: theme.accent,
          onPressed: () {
            if (data.members.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Add at least one member first')),
              );
              _handleAddMember();
              return;
            }
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DummyAddExpenseScreen(group: data.group, members: data.members),
              ),
            );
          },
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text('Add Expense', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        orElse: () => null,
      ),
    );
  }

  Widget _buildExpensesTab(
    DummyGroup group,
    List<DummyMember> members,
    List<DummyExpense> expenses,
    dynamic theme,
  ) {
    if (expenses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.receipt_long_rounded, size: 54, color: theme.secondaryText.withValues(alpha: 0.4)),
              const SizedBox(height: 16),
              Text('No expenses logged yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: theme.text)),
              const SizedBox(height: 6),
              Text(
                'Add members and tap "+ Add Expense" to log who paid what.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: theme.secondaryText),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 8, bottom: 80),
      physics: const BouncingScrollPhysics(),
      itemCount: expenses.length,
      itemBuilder: (context, index) {
        final exp = expenses[index];
        final isExpanded = _expandedExpenseIds.contains(exp.id);
        final dateStr = AppDateUtils.formatShortDate(
          '${exp.date.year}-${exp.date.month.toString().padLeft(2, '0')}-${exp.date.day.toString().padLeft(2, '0')}',
        );

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedExpenseIds.remove(exp.id);
                } else {
                  _expandedExpenseIds.add(exp.id);
                }
              });
            },
            child: NeumorphicContainer(
              borderRadius: 18,
              padding: const EdgeInsets.all(16),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: theme.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(_getCategoryIcon(exp.category), color: theme.accent, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                exp.title,
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.text),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      '${exp.paidByName} paid',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: theme.secondaryText),
                                    ),
                                  ),
                                  Text(' • $dateStr', style: TextStyle(fontSize: 11, color: theme.secondaryText)),
                                ],
                              ),
                              if (exp.note.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  exp.note,
                                  maxLines: isExpanded ? null : 1,
                                  overflow: isExpanded ? null : TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: theme.secondaryText),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              CurrencyUtils.formatCurrency(exp.amount, '₹'),
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: theme.text),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => DummyAddExpenseScreen(
                                          group: group,
                                          members: members,
                                          existingExpense: exp,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Edit',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.accent),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => _handleDeleteExpense(exp),
                                  child: Text(
                                    'Delete',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.red[300]),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (exp.splits.isNotEmpty) ...[
                                  Icon(Icons.people_outline_rounded, size: 13, color: theme.secondaryText),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${exp.splits.length}',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.secondaryText),
                                  ),
                                ],
                                AnimatedRotation(
                                  turns: isExpanded ? 0.5 : 0.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: theme.secondaryText),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (isExpanded) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1, thickness: 1, color: theme.cardBorder),
                      ),
                      Text(
                        'Split between ${exp.splits.length} ${exp.splits.length == 1 ? 'person' : 'people'}',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: theme.secondaryText),
                      ),
                      const SizedBox(height: 8),
                      ...exp.splits.map((s) {
                        final initial = s.name.isNotEmpty ? s.name[0].toUpperCase() : '?';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: theme.accent.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(initial, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: theme.accent)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(s.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: theme.text)),
                              ),
                              Text(
                                CurrencyUtils.formatCurrency(s.shareAmount, '₹'),
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.text),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettlementsTab(List<DummySettlementDebt> settlements, dynamic theme) {
    if (settlements.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.15), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_outline_rounded, size: 48, color: Colors.green),
              ),
              const SizedBox(height: 16),
              Text('All Settled Up!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.text)),
              const SizedBox(height: 6),
              Text(
                'No one owes any money. The group balance is zero.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: theme.secondaryText),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 80),
      physics: const BouncingScrollPhysics(),
      children: [
        NeumorphicContainer(
          borderRadius: 16,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: theme.accent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Debts are mathematically simplified to clear all group balances with the fewest possible payments.',
                  style: TextStyle(fontSize: 12, color: theme.secondaryText, height: 1.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...settlements.map((debt) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: NeumorphicContainer(
              borderRadius: 20,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.accent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        debt.fromName.isNotEmpty ? debt.fromName[0].toUpperCase() : 'U',
                        style: TextStyle(fontWeight: FontWeight.bold, color: theme.accent),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(fontSize: 14, color: theme.text),
                        children: [
                          TextSpan(text: debt.fromName, style: const TextStyle(fontWeight: FontWeight.w800)),
                          const TextSpan(text: ' owes '),
                          TextSpan(text: debt.toName, style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: theme.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          CurrencyUtils.formatCurrency(debt.amount, '₹'),
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: theme.accent),
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _handleMarkSettled(
                          title: 'Mark as Settled?',
                          description:
                              'Mark ${CurrencyUtils.formatCurrency(debt.amount, '₹')} from ${debt.fromName} to ${debt.toName} as settled?',
                          debts: [debt],
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Mark Settled',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.green[400]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAnalyticsTab(DummyAnalyticsReport analytics, dynamic theme) {
    return ListView(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 80),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          'SPENDING BY CATEGORY',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: theme.secondaryText),
        ),
        const SizedBox(height: 10),
        NeumorphicContainer(
          borderRadius: 20,
          padding: const EdgeInsets.all(18),
          child: analytics.categoryBreakdown.isEmpty
              ? Text('No category data available', style: TextStyle(color: theme.secondaryText))
              : Column(
                  children: analytics.categoryBreakdown.map((cat) {
                    final percent = (cat.percentage / 100.0).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(_getCategoryIcon(cat.category), size: 16, color: theme.accent),
                                  const SizedBox(width: 8),
                                  Text(cat.category, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: theme.text)),
                                ],
                              ),
                              Text(
                                '${CurrencyUtils.formatCurrency(cat.totalAmount, '₹')} (${cat.percentage.toStringAsFixed(0)}%)',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.text),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: percent,
                              minHeight: 8,
                              backgroundColor: theme.background,
                              valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 24),
        Text(
          'MEMBER CONTRIBUTIONS & SHARES',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: theme.secondaryText),
        ),
        const SizedBox(height: 10),
        NeumorphicContainer(
          borderRadius: 20,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: analytics.memberBreakdown.map((member) {
              final matchingDebts = analytics.settlements
                  .where((d) => d.fromMemberId == member.memberId || d.toMemberId == member.memberId)
                  .toList();

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(member.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: theme.text)),
                          Text(
                            'Paid: ${CurrencyUtils.formatCurrency(member.totalPaid, '₹')} • Share: ${CurrencyUtils.formatCurrency(member.totalShare, '₹')}',
                            style: TextStyle(fontSize: 11, color: theme.secondaryText),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          member.netBalance > 0.01
                              ? '+${CurrencyUtils.formatCurrency(member.netBalance, '₹')}'
                              : (member.netBalance < -0.01
                                  ? '-${CurrencyUtils.formatCurrency(member.netBalance.abs(), '₹')}'
                                  : 'Settled'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: member.netBalance > 0.01
                                ? Colors.green[400]
                                : (member.netBalance < -0.01 ? Colors.redAccent : theme.secondaryText),
                          ),
                        ),
                        if (matchingDebts.isNotEmpty && member.netBalance.abs() > 0.01) ...[
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: () => _handleMarkSettled(
                              title: 'Settle ${member.name}\'s Share?',
                              description: 'Mark all pending settlements for ${member.name} as settled?',
                              debts: matchingDebts,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Mark Settled',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.green[400]),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMembersTab(DummyGroup group, List<DummyMember> members, dynamic theme) {
    return ListView(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 80),
      physics: const BouncingScrollPhysics(),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'MEMBERS (${members.length})',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: theme.secondaryText),
            ),
            GestureDetector(
              onTap: _handleAddMember,
              child: Row(
                children: [
                  Icon(Icons.add_rounded, size: 16, color: theme.accent),
                  const SizedBox(width: 4),
                  Text('Add Member', style: TextStyle(color: theme.accent, fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...members.map((m) {
          final initial = m.name.isNotEmpty ? m.name[0].toUpperCase() : 'U';
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: NeumorphicContainer(
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: theme.accent.withValues(alpha: 0.15), shape: BoxShape.circle),
                    child: Center(
                      child: Text(initial, style: TextStyle(color: theme.accent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(m.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: theme.text)),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: theme.secondaryText),
                    onPressed: () async {
                      await ref.read(dummySplitterServiceProvider).removeMember(group.id, m.id);
                      ref.invalidate(dummyGroupDetailProvider(group.id));
                      ref.invalidate(dummyGroupsProvider);
                    },
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 28),
        Text(
          'DANGER ZONE',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: Colors.redAccent),
        ),
        const SizedBox(height: 10),
        NeumorphicContainer(
          borderRadius: 18,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Delete Group', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: theme.text)),
                    const SizedBox(height: 2),
                    Text('Permanently delete this offline group and its expenses', style: TextStyle(fontSize: 12, color: theme.secondaryText)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              NeumorphicButton(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                onTap: () => _handleDeleteGroup(group),
                child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddDummyMemberDialog extends StatefulWidget {
  const _AddDummyMemberDialog();

  @override
  State<_AddDummyMemberDialog> createState() => _AddDummyMemberDialogState();
}

class _AddDummyMemberDialogState extends State<_AddDummyMemberDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return AlertDialog(
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Add Member', style: TextStyle(color: theme.text, fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter a name for this offline group member.',
            style: TextStyle(fontSize: 13, color: theme.secondaryText),
          ),
          const SizedBox(height: 12),
          NeumorphicInput(
            controller: _controller,
            hintText: 'e.g. Rahul',
            autofocus: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text('Add', style: TextStyle(color: theme.accent, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
