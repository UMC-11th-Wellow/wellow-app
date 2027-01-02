/// 추천 루틴의 아이콘.
abstract final class WellowRoutineIcons {
  /// 서버의 `catalogCode`(API 명세 2.4.1)마다 쓰는 아이콘 파일 이름. 모르는 코드면 아이콘 없이 보인다.
  static const names = {
    'body_walk': 'walk',
    'body_stretch': 'stretching',
    'body_water': 'water',
    'body_supplement': 'supplement',
    'mind_meditation': 'meditation',
    'mind_breath': 'breathing',
    'mind_journal': 'diary',
    'mind_tea': 'tea',
    'sleep_dim_lights': 'dim_light',
    'sleep_no_phone': 'phone_down',
    'sleep_warm_wash': 'warm_shower',
    'sleep_prepare_bed': 'bed_ready',
    'rel_family': 'family_call',
    'rel_friend': 'friend_greeting',
    'rel_thanks': 'gratitude',
    'rel_compliment': 'compliment',
    'hobby_reading': 'reading',
    'hobby_music': 'music',
    'hobby_movie': 'movie',
    'hobby_drawing': 'drawing',
    'space_ventilate': 'ventilation',
    'space_desk': 'desk_tidy',
    'space_bedding': 'bedding_tidy',
    'space_plant': 'plant_care',
  };

  /// 직접 만든 루틴(null)이나 모르는 코드면 null을 준다.
  static String? asset(String? code) => switch (names[code]) {
    final name? => 'assets/icons/ic_routine_$name.svg',
    null => null,
  };
}
