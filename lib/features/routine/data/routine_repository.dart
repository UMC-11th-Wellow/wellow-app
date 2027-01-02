import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/features/routine/data/today_routines.dart';

final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => RoutineRepository(ref.watch(apiClientProvider)),
);

class RoutineRepository {
  const RoutineRepository(this._api);

  final ApiClient _api;

  Future<TodayRoutines> fetchToday() async => TodayRoutines.fromJson(await _api.get('/routines'));

  Future<void> saveResult({
    required String serviceDate,
    required String routineId,
    required RoutineResult result,
  }) => _api.put('/checkins/$serviceDate/routines/$routineId', body: {'status': result.name});
}
