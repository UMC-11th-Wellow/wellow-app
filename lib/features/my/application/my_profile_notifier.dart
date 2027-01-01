import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/features/my/data/my_profile.dart';
import 'package:wellow_app/features/my/data/my_repository.dart';

final myProfileProvider = AsyncNotifierProvider<MyProfileNotifier, MyProfile>(
  MyProfileNotifier.new,
);

class MyProfileNotifier extends AsyncNotifier<MyProfile> {
  @override
  Future<MyProfile> build() => ref.watch(myRepositoryProvider).fetchProfile();

  /// 저장에 실패하면 오류를 그대로 던진다. 화면에 보이던 정보는 바꾸지 않는다.
  Future<void> updateCallName(String? callName) async {
    await ref.read(myRepositoryProvider).updateCallName(callName);
    final profile = state.value;
    if (profile != null) state = AsyncData(profile.copyWith(callName: () => callName));
  }
}
