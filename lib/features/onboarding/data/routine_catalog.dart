import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/onboarding/data/routine_category.dart';

/// 추천 루틴 하나.
class CatalogRoutine {
  const CatalogRoutine({required this.code, required this.category, required this.name});

  /// 서버의 `catalogCode`. 루틴을 만들 때 보낸다.
  final String code;
  final RoutineCategory category;
  final String name;

  /// 앱이 모르는 영역이면 null을 준다. 서버에 영역이 늘어도 나머지는 보여 주기 위해서다.
  static CatalogRoutine? fromJson(Object? json) {
    if (json case {
      'catalogCode': final String code,
      'category': final String category,
      'shortName': final String name,
    }) {
      final known = RoutineCategory.values.asNameMap()[category];
      return known == null ? null : CatalogRoutine(code: code, category: known, name: name);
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
