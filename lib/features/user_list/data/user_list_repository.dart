import 'package:mischie/core/api/misskey_api_client.dart';
import 'package:mischie/features/profile/domain/user_detailed.dart';
import 'package:mischie/features/user_list/domain/user_list.dart';

class UserListRepository {
  const UserListRepository(this._client);

  final MisskeyApiClient _client;

  Future<List<UserList>> fetchLists() async {
    final list = await _client.postList('users/lists/list');
    return list.map(UserList.fromJson).toList();
  }

  Future<UserList> create(String name) async => UserList.fromJson(
    await _client.post('users/lists/create', body: {'name': name}),
  );

  Future<UserList> rename(String listId, String name) async =>
      UserList.fromJson(
        await _client.post(
          'users/lists/update',
          body: {'listId': listId, 'name': name},
        ),
      );

  Future<void> delete(String listId) =>
      _client.postVoid('users/lists/delete', body: {'listId': listId});

  Future<void> addUser(String listId, String userId) => _client.postVoid(
    'users/lists/push',
    body: {'listId': listId, 'userId': userId},
  );

  Future<void> removeUser(String listId, String userId) => _client.postVoid(
    'users/lists/pull',
    body: {'listId': listId, 'userId': userId},
  );

  Future<List<UserDetailed>> fetchUsers(List<String> userIds) async {
    if (userIds.isEmpty) return const [];
    final list = await _client.postList(
      'users/show',
      body: {'userIds': userIds},
    );
    return list.map(UserDetailed.fromJson).toList();
  }
}
