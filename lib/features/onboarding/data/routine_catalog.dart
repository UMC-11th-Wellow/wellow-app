import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/onboarding/data/routine_category.dart';
import 'package:wellow_app/features/onboarding/data/routine_goal.dart';

/// 추천 루틴 하나.
class CatalogRoutine {
  const CatalogRoutine({
    required this.code,
    required this.category,
    required this.name,
    required this.goal,
  });

  /// 서버의 `catalogCode`. 루틴을 만들 때 보낸다.
  final String code;
  final RoutineCategory category;
  final String name;

  /// 서버가 정한 기본 목표. 루틴 설정(F1-08)에서 바꿀 수 있다.
  final RoutineGoal goal;

  /// 앱이 모르는 영역이나 단위면 null을 준다. 서버에 종류가 늘어도 나머지는 보여 주기 위해서다.
  static CatalogRoutine? fromJson(Object? json) {
    if (json case {
      'catalogCode': final String code,
      'category': final String category,
      'shortName': final String name,
      'unit': final String unit,
      'unitLabel': final String? unitLabel,
      'defaultTarget': final int target,
    }) {
      final knownCategory = RoutineCategory.values.asNameMap()[category];
      final knownUnit = RoutineUnit.values.asNameMap()[unit];
      if (knownCategory == null || knownUnit == null) return null;
      return CatalogRoutine(
        code: code,
        category: knownCategory,
        name: name,
        goal: RoutineGoal(unit: knownUnit, target: target, unitLabel: unitLabel),
      );
    }
    throw const ApiException(ApiException.invalidResponse);
  }
}

final routineCatalogProvider = FutureProvider.autoDispose<List<CatalogRoutine>>((ref) async {
  final result = await ref.watch(apiClientProvider).get('/routines/catalog');
  if (result case {'items': final List<Object?> items}) {
    return [for (final item in items) ?CatalogRoutine.fromJson(item)];
  }
  throw const ApiException(ApiException.invalidResponse);
});
