import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/features/my/data/my_profile.dart';
import 'package:wellow_app/features/my/data/my_repository.dart';

final myProfileProvider = AsyncNotifierProvider<MyProfileNotifier, MyProfile>(
  MyProfileNotifier.new,
);

class MyProfileNotifier extends AsyncNotifier<MyProfile> {
  @override
  Future<MyProfile> build() => ref.watch(myRepositoryProvider).fetchProfile();
}
