import 'dart:convert';

class DummyMember {
  final String id;
  final String groupId;
  final String name;
  final DateTime createdAt;

  DummyMember({
    required this.id,
    required this.groupId,
    required this.name,
    required this.createdAt,
  });

  factory DummyMember.fromMap(Map<String, dynamic> map) {
    return DummyMember(
      id: map['id'].toString(),
      groupId: map['group_id'].toString(),
      name: (map['name'] ?? '').toString(),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class DummyExpenseSplit {
  final String memberId;
  final String name;
  final double shareAmount;

  DummyExpenseSplit({
    required this.memberId,
    required this.name,
    required this.shareAmount,
  });

  factory DummyExpenseSplit.fromJson(Map<String, dynamic> json) {
    return DummyExpenseSplit(
      memberId: (json['memberId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      shareAmount: (json['shareAmount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'memberId': memberId,
        'name': name,
        'shareAmount': shareAmount,
      };
}

class DummyExpense {
  final String id;
  final String groupId;
  final String title;
  final double amount;
  final String category;
  final String paidByMemberId;
  final String paidByName;
  final List<DummyExpenseSplit> splits;
  final String note;
  final DateTime date;

  DummyExpense({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amount,
    required this.category,
    required this.paidByMemberId,
    required this.paidByName,
    required this.splits,
    required this.note,
    required this.date,
  });

  factory DummyExpense.fromMap(Map<String, dynamic> map) {
    final rawSplits = jsonDecode((map['splits_json'] ?? '[]').toString()) as List<dynamic>;
    return DummyExpense(
      id: map['id'].toString(),
      groupId: map['group_id'].toString(),
      title: (map['title'] ?? '').toString(),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      category: (map['category'] ?? 'Food').toString(),
      paidByMemberId: (map['paid_by_member_id'] ?? '').toString(),
      paidByName: (map['paid_by_name'] ?? '').toString(),
      splits: rawSplits
          .map((s) => DummyExpenseSplit.fromJson(s as Map<String, dynamic>))
          .toList(),
      note: (map['note'] ?? '').toString(),
      date: DateTime.tryParse((map['date'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class DummySettlementDebt {
  final String fromMemberId;
  final String fromName;
  final String toMemberId;
  final String toName;
  final double amount;

  DummySettlementDebt({
    required this.fromMemberId,
    required this.fromName,
    required this.toMemberId,
    required this.toName,
    required this.amount,
  });
}

class DummyCategoryBreakdown {
  final String category;
  final double totalAmount;
  final double percentage;

  DummyCategoryBreakdown({
    required this.category,
    required this.totalAmount,
    required this.percentage,
  });
}

class DummyMemberBreakdown {
  final String memberId;
  final String name;
  final double totalPaid;
  final double totalShare;
  final double netBalance;

  DummyMemberBreakdown({
    required this.memberId,
    required this.name,
    required this.totalPaid,
    required this.totalShare,
    required this.netBalance,
  });
}

class DummyAnalyticsReport {
  final double totalSpend;
  final int expenseCount;
  final List<DummyCategoryBreakdown> categoryBreakdown;
  final List<DummyMemberBreakdown> memberBreakdown;
  final List<DummySettlementDebt> settlements;

  DummyAnalyticsReport({
    required this.totalSpend,
    required this.expenseCount,
    required this.categoryBreakdown,
    required this.memberBreakdown,
    required this.settlements,
  });
}

class DummyGroup {
  final String id;
  final String name;
  final String description;
  final int memberCount;
  final int expenseCount;
  final double totalSpend;
  final DateTime createdAt;
  final DateTime updatedAt;

  DummyGroup({
    required this.id,
    required this.name,
    required this.description,
    this.memberCount = 0,
    this.expenseCount = 0,
    this.totalSpend = 0.0,
    required this.createdAt,
    required this.updatedAt,
  });
}
