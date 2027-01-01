import 'dart:convert';
import 'dart:math';
import 'package:sqflite/sqflite.dart';
import 'package:daily_counter/core/database/database_helper.dart';
import '../models/dummy_splitter_models.dart';

class DummySplitterService {
  final Database? _overrideDb;
  final _random = Random();

  DummySplitterService({Database? db}) : _overrideDb = db;

  String _nextId() => '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 24)}';

  Future<Database> get _db async {
    final db = _overrideDb ?? await DatabaseHelper.instance.database;
    await ensureTables(db);
    return db;
  }

  static Future<void> ensureTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS dummy_groups (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS dummy_members (
        id TEXT PRIMARY KEY NOT NULL,
        group_id TEXT NOT NULL,
        name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES dummy_groups(id) ON DELETE CASCADE
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS dummy_expenses (
        id TEXT PRIMARY KEY NOT NULL,
        group_id TEXT NOT NULL,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL DEFAULT 'Food',
        paid_by_member_id TEXT NOT NULL,
        paid_by_name TEXT NOT NULL,
        splits_json TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES dummy_groups(id) ON DELETE CASCADE
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS dummy_settlements (
        id TEXT PRIMARY KEY NOT NULL,
        group_id TEXT NOT NULL,
        from_member_id TEXT NOT NULL,
        from_name TEXT NOT NULL,
        to_member_id TEXT NOT NULL,
        to_name TEXT NOT NULL,
        amount REAL NOT NULL,
        settled_at TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES dummy_groups(id) ON DELETE CASCADE
      );
    ''');
  }

  Future<List<DummyGroup>> getGroups() async {
    final db = await _db;
    final rows = await db.query('dummy_groups', orderBy: 'updated_at DESC');
    final List<DummyGroup> groups = [];

    for (final row in rows) {
      final groupId = row['id'].toString();
      final memberCountRes = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM dummy_members WHERE group_id = ?',
        [groupId],
      );
      final expenseAggRes = await db.rawQuery(
        'SELECT COUNT(*) AS cnt, COALESCE(SUM(amount), 0) AS total FROM dummy_expenses WHERE group_id = ?',
        [groupId],
      );

      final memberCount = (memberCountRes.first['cnt'] as num?)?.toInt() ?? 0;
      final expenseCount = (expenseAggRes.first['cnt'] as num?)?.toInt() ?? 0;
      final totalSpend = (expenseAggRes.first['total'] as num?)?.toDouble() ?? 0.0;

      groups.add(DummyGroup(
        id: groupId,
        name: (row['name'] ?? '').toString(),
        description: (row['description'] ?? '').toString(),
        memberCount: memberCount,
        expenseCount: expenseCount,
        totalSpend: _round2(totalSpend),
        createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()) ?? DateTime.now(),
        updatedAt: DateTime.tryParse((row['updated_at'] ?? '').toString()) ?? DateTime.now(),
      ));
    }
    return groups;
  }

  Future<DummyGroup> createGroup({
    required String name,
    String description = '',
    List<String> memberNames = const [],
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw Exception('Group name is required');
    }

    final db = await _db;
    final now = DateTime.now().toIso8601String();
    final groupId = _nextId();

    await db.insert('dummy_groups', {
      'id': groupId,
      'name': cleanName,
      'description': description.trim(),
      'created_at': now,
      'updated_at': now,
    });

    int addedMembers = 0;
    for (final rawMember in memberNames) {
      final cleanMember = rawMember.trim();
      if (cleanMember.isEmpty) continue;
      await db.insert('dummy_members', {
        'id': _nextId(),
        'group_id': groupId,
        'name': cleanMember,
        'created_at': now,
      });
      addedMembers++;
    }

    return DummyGroup(
      id: groupId,
      name: cleanName,
      description: description.trim(),
      memberCount: addedMembers,
      expenseCount: 0,
      totalSpend: 0.0,
      createdAt: DateTime.parse(now),
      updatedAt: DateTime.parse(now),
    );
  }

  Future<void> deleteGroup(String groupId) async {
    final db = await _db;
    await db.delete('dummy_groups', where: 'id = ?', whereArgs: [groupId]);
  }

  Future<DummyMember> addMember(String groupId, String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw Exception('Member name is required');
    }
    final db = await _db;
    final now = DateTime.now().toIso8601String();
    final member = DummyMember(
      id: _nextId(),
      groupId: groupId,
      name: cleanName,
      createdAt: DateTime.parse(now),
    );

    await db.insert('dummy_members', {
      'id': member.id,
      'group_id': groupId,
      'name': cleanName,
      'created_at': now,
    });
    await db.update('dummy_groups', {'updated_at': now}, where: 'id = ?', whereArgs: [groupId]);
    return member;
  }

  Future<void> removeMember(String groupId, String memberId) async {
    final db = await _db;
    await db.delete('dummy_members', where: 'id = ? AND group_id = ?', whereArgs: [memberId, groupId]);
    await db.update(
      'dummy_groups',
      {'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [groupId],
    );
  }

  Future<({
    DummyGroup group,
    List<DummyMember> members,
    List<DummyExpense> expenses,
    DummyAnalyticsReport analytics,
  })> getGroupDetail(String groupId) async {
    final db = await _db;
    final groupRows = await db.query('dummy_groups', where: 'id = ?', whereArgs: [groupId]);
    if (groupRows.isEmpty) {
      throw Exception('Group not found');
    }
    final groupRow = groupRows.first;

    final memberRows = await db.query(
      'dummy_members',
      where: 'group_id = ?',
      whereArgs: [groupId],
      orderBy: 'created_at ASC',
    );
    final members = memberRows.map(DummyMember.fromMap).toList();

    final expenseRows = await db.query(
      'dummy_expenses',
      where: 'group_id = ?',
      whereArgs: [groupId],
      orderBy: 'date DESC',
    );
    final expenses = expenseRows.map(DummyExpense.fromMap).toList();

    final settlementRows = await db.query(
      'dummy_settlements',
      where: 'group_id = ?',
      whereArgs: [groupId],
    );

    final analytics = calculateAnalytics(members, expenses, settlementRows);
    final group = DummyGroup(
      id: groupId,
      name: (groupRow['name'] ?? '').toString(),
      description: (groupRow['description'] ?? '').toString(),
      memberCount: members.length,
      expenseCount: expenses.length,
      totalSpend: analytics.totalSpend,
      createdAt: DateTime.tryParse((groupRow['created_at'] ?? '').toString()) ?? DateTime.now(),
      updatedAt: DateTime.tryParse((groupRow['updated_at'] ?? '').toString()) ?? DateTime.now(),
    );

    return (
      group: group,
      members: members,
      expenses: expenses,
      analytics: analytics,
    );
  }

  Future<void> addExpense({
    required String groupId,
    required String title,
    required double amount,
    required String category,
    required DummyMember paidBy,
    required List<DummyMember> splitWith,
    required DateTime date,
    String note = '',
  }) async {
    if (title.trim().isEmpty) throw Exception('Expense title is required');
    if (amount <= 0) throw Exception('Amount must be positive');
    if (splitWith.isEmpty) throw Exception('Select at least one member to split with');

    final db = await _db;
    final splits = _buildEqualSplits(amount, splitWith);
    await db.insert('dummy_expenses', {
      'id': _nextId(),
      'group_id': groupId,
      'title': title.trim(),
      'amount': _round2(amount),
      'category': category,
      'paid_by_member_id': paidBy.id,
      'paid_by_name': paidBy.name,
      'splits_json': jsonEncode(splits.map((s) => s.toJson()).toList()),
      'note': note.trim(),
      'date': date.toIso8601String(),
    });
    await db.update(
      'dummy_groups',
      {'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [groupId],
    );
  }

  Future<void> updateExpense({
    required String groupId,
    required String expenseId,
    required String title,
    required double amount,
    required String category,
    required DummyMember paidBy,
    required List<DummyMember> splitWith,
    required DateTime date,
    String note = '',
  }) async {
    if (title.trim().isEmpty) throw Exception('Expense title is required');
    if (amount <= 0) throw Exception('Amount must be positive');
    if (splitWith.isEmpty) throw Exception('Select at least one member to split with');

    final db = await _db;
    final splits = _buildEqualSplits(amount, splitWith);
    await db.update(
      'dummy_expenses',
      {
        'title': title.trim(),
        'amount': _round2(amount),
        'category': category,
        'paid_by_member_id': paidBy.id,
        'paid_by_name': paidBy.name,
        'splits_json': jsonEncode(splits.map((s) => s.toJson()).toList()),
        'note': note.trim(),
        'date': date.toIso8601String(),
      },
      where: 'id = ? AND group_id = ?',
      whereArgs: [expenseId, groupId],
    );
    await db.update(
      'dummy_groups',
      {'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [groupId],
    );
  }

  Future<void> deleteExpense(String groupId, String expenseId) async {
    final db = await _db;
    await db.delete('dummy_expenses', where: 'id = ? AND group_id = ?', whereArgs: [expenseId, groupId]);
    await db.update(
      'dummy_groups',
      {'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [groupId],
    );
  }

  Future<void> markSettled({
    required String groupId,
    required List<DummySettlementDebt> debts,
  }) async {
    final db = await _db;
    final now = DateTime.now().toIso8601String();
    final batch = db.batch();
    for (final debt in debts) {
      if (debt.amount <= 0.01) continue;
      batch.insert('dummy_settlements', {
        'id': _nextId(),
        'group_id': groupId,
        'from_member_id': debt.fromMemberId,
        'from_name': debt.fromName,
        'to_member_id': debt.toMemberId,
        'to_name': debt.toName,
        'amount': _round2(debt.amount),
        'settled_at': now,
      });
    }
    await batch.commit(noResult: true);
    await db.update('dummy_groups', {'updated_at': now}, where: 'id = ?', whereArgs: [groupId]);
  }

  List<DummyExpenseSplit> _buildEqualSplits(double amount, List<DummyMember> members) {
    final roundedAmount = _round2(amount);
    final count = members.length;
    final baseShare = (roundedAmount / count * 100).floorToDouble() / 100.0;
    var remainder = _round2(roundedAmount - baseShare * count);

    return members.map((m) {
      var share = baseShare;
      if (remainder > 0.005) {
        share = _round2(share + 0.01);
        remainder = _round2(remainder - 0.01);
      }
      return DummyExpenseSplit(memberId: m.id, name: m.name, shareAmount: share);
    }).toList();
  }

  static DummyAnalyticsReport calculateAnalytics(
    List<DummyMember> members,
    List<DummyExpense> expenses,
    List<Map<String, dynamic>> recordedSettlements,
  ) {
    final paidMap = <String, double>{};
    final shareMap = <String, double>{};
    final deltaMap = <String, double>{};
    final nameMap = <String, String>{};

    for (final m in members) {
      paidMap[m.id] = 0.0;
      shareMap[m.id] = 0.0;
      deltaMap[m.id] = 0.0;
      nameMap[m.id] = m.name;
    }

    double totalSpend = 0.0;
    final categoryTotals = <String, double>{};

    for (final exp in expenses) {
      totalSpend += exp.amount;
      categoryTotals[exp.category] = (categoryTotals[exp.category] ?? 0.0) + exp.amount;

      if (paidMap.containsKey(exp.paidByMemberId)) {
        paidMap[exp.paidByMemberId] = (paidMap[exp.paidByMemberId] ?? 0.0) + exp.amount;
      }
      for (final s in exp.splits) {
        if (shareMap.containsKey(s.memberId)) {
          shareMap[s.memberId] = (shareMap[s.memberId] ?? 0.0) + s.shareAmount;
        }
      }
    }

    for (final st in recordedSettlements) {
      final fromId = (st['from_member_id'] ?? '').toString();
      final toId = (st['to_member_id'] ?? '').toString();
      final amt = (st['amount'] as num?)?.toDouble() ?? 0.0;
      if (amt <= 0) continue;
      if (deltaMap.containsKey(fromId)) deltaMap[fromId] = (deltaMap[fromId] ?? 0.0) + amt;
      if (deltaMap.containsKey(toId)) deltaMap[toId] = (deltaMap[toId] ?? 0.0) - amt;
    }

    final memberBreakdown = <DummyMemberBreakdown>[];
    final debtors = <({String id, String name, double remaining})>[];
    final creditors = <({String id, String name, double remaining})>[];

    for (final m in members) {
      final paid = _round2(paidMap[m.id] ?? 0.0);
      final share = _round2(shareMap[m.id] ?? 0.0);
      final net = _round2(paid - share + (deltaMap[m.id] ?? 0.0));
      memberBreakdown.add(DummyMemberBreakdown(
        memberId: m.id,
        name: m.name,
        totalPaid: paid,
        totalShare: share,
        netBalance: net,
      ));

      if (net > 0.01) {
        creditors.add((id: m.id, name: m.name, remaining: net));
      } else if (net < -0.01) {
        debtors.add((id: m.id, name: m.name, remaining: net.abs()));
      }
    }

    creditors.sort((a, b) => b.remaining.compareTo(a.remaining));
    debtors.sort((a, b) => b.remaining.compareTo(a.remaining));

    final settlements = <DummySettlementDebt>[];
    var dIdx = 0;
    var cIdx = 0;
    while (dIdx < debtors.length && cIdx < creditors.length) {
      final debtor = debtors[dIdx];
      final creditor = creditors[cIdx];
      final amt = _round2(min(debtor.remaining, creditor.remaining));
      if (amt > 0.01) {
        settlements.add(DummySettlementDebt(
          fromMemberId: debtor.id,
          fromName: debtor.name,
          toMemberId: creditor.id,
          toName: creditor.name,
          amount: amt,
        ));
      }
      final newDebtorRem = _round2(debtor.remaining - amt);
      final newCreditorRem = _round2(creditor.remaining - amt);
      debtors[dIdx] = (id: debtor.id, name: debtor.name, remaining: newDebtorRem);
      creditors[cIdx] = (id: creditor.id, name: creditor.name, remaining: newCreditorRem);
      if (newDebtorRem <= 0.01) dIdx++;
      if (newCreditorRem <= 0.01) cIdx++;
    }

    final categories = categoryTotals.entries.map((entry) {
      final pct = totalSpend > 0 ? _round2((entry.value / totalSpend) * 100) : 0.0;
      return DummyCategoryBreakdown(
        category: entry.key,
        totalAmount: _round2(entry.value),
        percentage: pct,
      );
    }).toList()
      ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return DummyAnalyticsReport(
      totalSpend: _round2(totalSpend),
      expenseCount: expenses.length,
      categoryBreakdown: categories,
      memberBreakdown: memberBreakdown,
      settlements: settlements,
    );
  }

  static double _round2(double v) => (v * 100).roundToDouble() / 100.0;
}
