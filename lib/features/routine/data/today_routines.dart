import 'package:wellow_app/core/network/api_exception.dart';

/// 사용자가 고르는 오늘의 결과. 이름은 서버의 `status` 값과 같고, 순서는 시트에 놓이는 순서다.
enum RoutineResult {
  done,
  partial,
  missed,
  planned;

  /// 현황의 "N개 실천"에 세는지. 완료와 조금 했어요를 함께 센다.
  bool get isPracticed => this == done || this == partial;
}

/// 오늘의 루틴 화면에 보이는 루틴 하나.
class TodayRoutine {
  const TodayRoutine({
    required this.id,
    required this.name,
    required this.category,
    required this.target,
    required this.isToday,
    this.catalogCode,
    this.unitLabel,
    this.result,
    this.adjustmentLabel,
  });

  final String id;

  /// 추천 루틴이면 서버의 `catalogCode`, 직접 만든 루틴이면 null.
  final String? catalogCode;
  final String name;

  /// 서버의 영역 코드(`body`, `mind` …).
  final String category;
  final int target;

  /// 목표 뒤에 붙는 단위(분, 회 …). 체크만 하는 루틴은 목표를 보여 주지 않으므로 null이다.
  final String? unitLabel;

  /// 오늘 할 루틴인지. 아니면 "오늘 안 하는 루틴"이다(요일이 아니거나 일주일 쉬는 중).
  final bool isToday;

  /// 아직 고르지 않았으면 null.
  final RoutineResult? result;

  /// 목표를 조정하는 중이면 서버가 주는 문구.
  final String? adjustmentLabel;

  /// 결과를 아직 정하지 않았는지.
  bool get isUnchecked => result == null || result == RoutineResult.planned;

  /// `10분`. 목표를 보여 주지 않는 루틴이면 null.
  String? get goalLabel => unitLabel == null ? null : '$target$unitLabel';

  TodayRoutine withResult(RoutineResult? result) => TodayRoutine(
    id: id,
    catalogCode: catalogCode,
    name: name,
    category: category,
    target: target,
    unitLabel: unitLabel,
    isToday: isToday,
    result: result,
    adjustmentLabel: adjustmentLabel,
  );

  factory TodayRoutine.fromJson(Object? json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'category': final String category,
      'unit': final String unit,
      'currentTarget': final int target,
      'todayGroup': final String todayGroup,
    }) {
      return TodayRoutine(
        id: id,
        catalogCode: _textOrNull(json['catalogCode']),
        name: name,
        category: category,
        target: target,
        unitLabel: unit == 'check' ? null : _textOrNull(json['unitLabel']),
        isToday: todayGroup == 'today',
        // 서버가 붙이는 값(기록 없음, 확인 안 됨 등)은 아직 고르지 않은 것으로 본다.
        result: RoutineResult.values.asNameMap()[json['todayStatus']],
        adjustmentLabel: _textOrNull(json['activeAdjustmentLabel']),
      );
    }
    throw const ApiException(ApiException.invalidResponse);
  }
}

String? _textOrNull(Object? value) => value is String ? value : null;

/// 오늘(새벽 4시에 바뀌는 기준일)과 내 루틴 전체.
class TodayRoutines {
  const TodayRoutines({
    required this.serviceDate,
    required this.date,
    required this.items,
    this.savingIds = const {},
  });

  /// 서버가 정한 기준일(`YYYY-MM-DD`). 결과를 저장할 때 그대로 돌려보낸다.
  final String serviceDate;
  final DateTime date;
  final List<TodayRoutine> items;

  /// 결과를 저장하는 중인 루틴. 끝날 때까지 다시 고르지 못하게 한다.
  final Set<String> savingIds;

  List<TodayRoutine> get today => [
    for (final item in items)
      if (item.isToday) item,
  ];

  int get offCount => items.length - today.length;

  int get practicedCount => today.where((item) => item.result?.isPracticed ?? false).length;

  TodayRoutines withResult(String id, RoutineResult? result, {required bool isSaving}) =>
      TodayRoutines(
        serviceDate: serviceDate,
        date: date,
        items: [for (final item in items) item.id == id ? item.withResult(result) : item],
        savingIds: isSaving ? {...savingIds, id} : savingIds.difference({id}),
      );

  factory TodayRoutines.fromJson(Object? json) {
    if (json case {'serviceDate': final String serviceDate, 'items': final List<Object?> items}) {
      if (DateTime.tryParse(serviceDate) case final date?) {
        return TodayRoutines(
          serviceDate: serviceDate,
          date: date,
          items: [for (final item in items) TodayRoutine.fromJson(item)],
        );
      }
    }
    throw const ApiException(ApiException.invalidResponse);
  }
}
