import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/routine/data/routine_repository.dart';
import 'package:wellow_app/features/routine/data/today_routines.dart';

/// 화면을 떠나면 지우고, 다시 들어오면 새로 불러온다.
final todayRoutinesProvider =
    AsyncNotifierProvider.autoDispose<TodayRoutinesNotifier, TodayRoutines>(
      TodayRoutinesNotifier.new,
    );

class TodayRoutinesNotifier extends AsyncNotifier<TodayRoutines> {
  /// 지금 불러오는 중인 요청 수.
  int _fetchCount = 0;

  /// 저장하는 중인 결과. 그 사이 목록을 다시 불러와도 고른 결과와 잠금이 남게 [state] 밖에 둔다.
  final Map<({String serviceDate, String id}), RoutineResult> _saving = {};

  @override
  Future<TodayRoutines> build() async {
    final repository = ref.watch(routineRepositoryProvider);
    _fetchCount++;
    try {
      var routines = await repository.fetchToday();
      for (final MapEntry(:key, :value) in _saving.entries) {
        if (key.serviceDate == routines.serviceDate) {
          routines = routines.withResult(key.id, value, isSaving: true);
        }
      }
      return routines;
    } finally {
      _fetchCount--;
    }
  }

  /// 고른 결과를 먼저 보여 주고 저장한다. 실패하면 되돌리고 `ApiException`을 던진다.
  /// 같은 루틴을 저장하는 중이면 바로 끝난다.
  Future<void> check(String id, RoutineResult result) async {
    final current = state.value;
    final routine = current?.items.where((item) => item.id == id).firstOrNull;
    if (current == null || routine == null || current.savingIds.contains(id)) return;

    final key = (serviceDate: current.serviceDate, id: id);
    _saving[key] = result;
    state = AsyncData(current.withResult(id, result, isSaving: true));
    try {
      await ref
          .read(routineRepositoryProvider)
          .saveResult(serviceDate: current.serviceDate, routineId: id, result: result);
    } on ApiException {
      if (ref.mounted) {
        _finish(key, routine.result);
        // 답만 못 받았거나 날짜가 바뀌었을 수 있어 서버의 값을 다시 확인한다.
        ref.invalidateSelf();
      }
      rethrow;
    }
    if (!ref.mounted) return;
    _finish(key, result);
    // 저장하기 전의 값을 불러오고 있었다면 방금 고른 결과를 덮어쓰지 않게 다시 불러온다.
    if (_fetchCount > 0) ref.invalidateSelf();
  }

  void _finish(({String serviceDate, String id}) key, RoutineResult? result) {
    _saving.remove(key);
    // 저장하는 사이 날짜가 바뀌었으면 새 날짜의 목록은 건드리지 않는다.
    if (state.value case final value? when value.serviceDate == key.serviceDate) {
      state = AsyncData(value.withResult(key.id, result, isSaving: false));
    }
  }
}
