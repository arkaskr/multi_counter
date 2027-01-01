import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:daily_counter/core/theme/app_theme.dart';
import 'package:daily_counter/core/utils/currency_utils.dart';
import 'package:daily_counter/shared/components/neumorphic_button.dart';
import 'package:daily_counter/shared/components/neumorphic_container.dart';
import 'package:daily_counter/shared/components/neumorphic_input.dart';
import '../models/dummy_splitter_models.dart';
import '../providers/dummy_splitter_providers.dart';
import 'dummy_group_detail_screen.dart';

class DummySplitterScreen extends ConsumerWidget {
  const DummySplitterScreen({super.key});

  Future<void> _handleCreateGroup(BuildContext context, WidgetRef ref) async {
    final created = await showDialog<DummyGroup>(
      context: context,
      builder: (_) => const _CreateDummyGroupDialog(),
    );

    if (created != null && context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DummyGroupDetailScreen(groupId: created.id)),
      );
      if (context.mounted) {
        ref.read(dummyGroupsProvider.notifier).refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.appTheme;
    final groupsAsync = ref.watch(dummyGroupsProvider);

    return Scaffold(
      backgroundColor: theme.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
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
                              Icon(Icons.grid_view_rounded, size: 14, color: theme.accent),
                              const SizedBox(width: 6),
                              Text('Hub', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.text)),
                            ],
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => ref.read(dummyGroupsProvider.notifier).refresh(),
                        child: NeumorphicContainer(
                          borderRadius: 14,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.refresh_rounded, size: 14, color: theme.accent),
                              const SizedBox(width: 6),
                              Text('Refresh', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.text)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'OFFLINE SPLITTER',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: theme.accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Dummy Splitter',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: theme.text),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: groupsAsync.when(
              loading: () => Center(child: CircularProgressIndicator(color: theme.accent)),
              error: (err, _) => Center(
                child: Text('Failed to load offline groups: $err', style: TextStyle(color: theme.text)),
              ),
              data: (groups) {
                if (groups.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.group_work_rounded, size: 56, color: theme.accent.withValues(alpha: 0.45)),
                          const SizedBox(height: 16),
                          Text(
                            'No Offline Groups Yet',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: theme.text),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create a group with just member names and split expenses offline—no accounts or invites needed.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: theme.secondaryText, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
                  physics: const BouncingScrollPhysics(),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DummyGroupDetailScreen(groupId: group.id),
                            ),
                          );
                          if (context.mounted) {
                            ref.read(dummyGroupsProvider.notifier).refresh();
                          }
                        },
                        child: NeumorphicContainer(
                          borderRadius: 20,
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFA855F7).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.group_work_rounded, color: Color(0xFFA855F7), size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.name,
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: theme.text),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${group.memberCount} members • ${group.expenseCount} expenses',
                                      style: TextStyle(fontSize: 12, color: theme.secondaryText),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    CurrencyUtils.formatCurrency(group.totalSpend, '₹'),
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: theme.text),
                                  ),
                                  Text(
                                    'Total Spend',
                                    style: TextStyle(fontSize: 10, color: theme.secondaryText),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: theme.accent,
        onPressed: () => _handleCreateGroup(context, ref),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'New Group',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _CreateDummyGroupDialog extends ConsumerStatefulWidget {
  const _CreateDummyGroupDialog();

  @override
  ConsumerState<_CreateDummyGroupDialog> createState() => _CreateDummyGroupDialogState();
}

class _CreateDummyGroupDialogState extends ConsumerState<_CreateDummyGroupDialog> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _membersController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _membersController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a group name');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final members = _membersController.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final group = await ref.read(dummyGroupsProvider.notifier).createGroup(
            name: name,
            description: _descController.text.trim(),
            memberNames: members,
          );
      if (mounted) Navigator.of(context).pop(group);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('Exception:', '').trim();
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return Dialog(
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'New Offline Group',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: theme.text),
              ),
              const SizedBox(height: 16),
              Text('Group Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.secondaryText)),
              const SizedBox(height: 6),
              NeumorphicInput(
                controller: _nameController,
                hintText: 'e.g. Goa Trip, Flat Split',
                autofocus: true,
              ),
              const SizedBox(height: 14),
              Text('Members (comma separated)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.secondaryText)),
              const SizedBox(height: 6),
              NeumorphicInput(
                controller: _membersController,
                hintText: 'e.g. Arka, Rahul, Subhajit',
              ),
              const SizedBox(height: 14),
              Text('Description (optional)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.secondaryText)),
              const SizedBox(height: 6),
              NeumorphicInput(
                controller: _descController,
                hintText: 'Short note',
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
                  ),
                  const SizedBox(width: 8),
                  NeumorphicButton(
                    isProminent: true,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    onTap: _isSaving ? null : _handleCreate,
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Create', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
