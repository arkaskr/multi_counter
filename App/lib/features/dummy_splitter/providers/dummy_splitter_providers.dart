import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/dummy_splitter_models.dart';
import '../services/dummy_splitter_service.dart';

final dummySplitterServiceProvider = Provider<DummySplitterService>((ref) {
  return DummySplitterService();
});

class DummyGroupsNotifier extends AsyncNotifier<List<DummyGroup>> {
  @override
  Future<List<DummyGroup>> build() async {
    return await ref.watch(dummySplitterServiceProvider).getGroups();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      return await ref.read(dummySplitterServiceProvider).getGroups();
    });
  }

  Future<DummyGroup> createGroup({
    required String name,
    String description = '',
    List<String> memberNames = const [],
  }) async {
    final group = await ref.read(dummySplitterServiceProvider).createGroup(
          name: name,
          description: description,
          memberNames: memberNames,
        );
    await refresh();
    return group;
  }

  Future<void> deleteGroup(String groupId) async {
    await ref.read(dummySplitterServiceProvider).deleteGroup(groupId);
    await refresh();
  }
}

final dummyGroupsProvider =
    AsyncNotifierProvider<DummyGroupsNotifier, List<DummyGroup>>(DummyGroupsNotifier.new);

typedef DummyGroupDetailData = ({
  DummyGroup group,
  List<DummyMember> members,
  List<DummyExpense> expenses,
  DummyAnalyticsReport analytics,
});

final dummyGroupDetailProvider =
    FutureProvider.family<DummyGroupDetailData, String>((ref, groupId) async {
  return await ref.watch(dummySplitterServiceProvider).getGroupDetail(groupId);
});
