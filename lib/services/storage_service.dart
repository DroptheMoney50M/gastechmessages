// 로컬 저장소 기능을 위한 패키지 임포트
import 'package:shared_preferences/shared_preferences.dart';

/// 달력 이벤트를 관리하는 서비스 클래스
/// 다른 화면에서 달력에 이벤트를 추가할 수 있도록 공용 메서드 제공
class CalendarService {
  /// 특정 날짜에 이벤트를 추가하는 정적 메서드
  /// [date]: 이벤트를 추가할 날짜
  /// [eventText]: 추가할 이벤트 내용
  static Future<void> addEvent(DateTime date, String eventText) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final key = 'event_${normalizedDate.toIso8601String().split('T')[0]}';
    
    // 기존 이벤트 목록 가져오기
    final existingEvents = prefs.getStringList(key) ?? [];
    
    // 새 이벤트 추가
    existingEvents.add(eventText);
    
    // 저장
    await prefs.setStringList(key, existingEvents);
  }

  /// 특정 날짜의 이벤트 목록을 가져오는 정적 메서드
  /// [date]: 이벤트를 조회할 날짜
  /// 반환값: 해당 날짜의 이벤트 목록
  static Future<List<String>> getEventsForDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final key = 'event_${normalizedDate.toIso8601String().split('T')[0]}';
    
    return prefs.getStringList(key) ?? [];
  }

  /// 특정 날짜에 특정 패턴의 이벤트가 이미 존재하는지 확인하는 메서드
  /// [date]: 확인할 날짜
  /// [pattern]: 찾을 패턴 (예: '자동기록', '근무')
  /// 반환값: 패턴이 포함된 이벤트가 존재하면 true
  static Future<bool> hasEventWithPattern(DateTime date, String pattern) async {
    final events = await getEventsForDate(date);
    return events.any((event) => event.contains(pattern));
  }
}

/// 복사 횟수를 관리하는 서비스 클래스
/// 날짜별, 근무자별 복사 횟수를 추적하고 관리
class CopyTrackingService {
  /// 특정 날짜와 근무자의 복사 횟수를 증가시키는 메서드
  /// [date]: 복사가 발생한 날짜
  /// [worker]: 복사를 수행한 근무자 이름
  /// 반환값: 해당 근무자의 현재 복사 횟수
  static Future<int> incrementCopyCount(DateTime date, String worker) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final key = 'copy_${normalizedDate.toIso8601String().split('T')[0]}_$worker';
    
    final currentCount = prefs.getInt(key) ?? 0;
    final newCount = currentCount + 1;
    
    await prefs.setInt(key, newCount);
    return newCount;
  }

  /// 특정 날짜와 근무자의 복사 횟수를 조회하는 메서드
  /// [date]: 조회할 날짜
  /// [worker]: 조회할 근무자 이름
  /// 반환값: 해당 근무자의 복사 횟수
  static Future<int> getCopyCount(DateTime date, String worker) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final key = 'copy_${normalizedDate.toIso8601String().split('T')[0]}_$worker';
    
    return prefs.getInt(key) ?? 0;
  }

  /// 특정 날짜의 모든 근무자별 복사 횟수를 조회하는 메서드
  /// [date]: 조회할 날짜
  /// [workers]: 확인할 근무자 목록
  /// 반환값: 근무자별 복사 횟수 맵
  static Future<Map<String, int>> getAllCopyCountsForDate(DateTime date, List<String> workers) async {
    final result = <String, int>{};
    
    for (final worker in workers) {
      final count = await getCopyCount(date, worker);
      result[worker] = count;
    }
    
    return result;
  }

  /// 특정 날짜에 과반수 이상 복사한 근무자들을 찾는 메서드
  /// [date]: 확인할 날짜
  /// [workers]: 확인할 근무자 목록
  /// [threshold]: 과반수 기준 (기본값: 3)
  /// 반환값: 과반수 이상 복사한 근무자 목록
  static Future<List<String>> getWorkersAboveThreshold(DateTime date, List<String> workers, {int threshold = 3}) async {
    final copyCountsMap = await getAllCopyCountsForDate(date, workers);
    
    return copyCountsMap.entries
        .where((entry) => entry.value >= threshold)
        .map((entry) => entry.key)
        .toList();
  }

  /// 복사 횟수를 초기화하는 메서드 (테스트 또는 초기화 목적)
  /// [date]: 초기화할 날짜
  /// [worker]: 초기화할 근무자 (null이면 모든 근무자)
  static Future<void> resetCopyCount(DateTime date, {String? worker}) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = DateTime(date.year, date.month, date.day);
    
    if (worker != null) {
      // 특정 근무자만 초기화
      final key = 'copy_${normalizedDate.toIso8601String().split('T')[0]}_$worker';
      await prefs.remove(key);
    } else {
      // 해당 날짜의 모든 복사 횟수 초기화
      final allKeys = prefs.getKeys();
      final datePrefix = 'copy_${normalizedDate.toIso8601String().split('T')[0]}_';
      
      for (final key in allKeys) {
        if (key.startsWith(datePrefix)) {
          await prefs.remove(key);
        }
      }
    }
  }
}

/// 데이터 저장소 관리 서비스 클래스
/// 관리소, 근무자, 기타 앱 데이터의 저장과 로드를 담당
class DataStorageService {
  // ==================== 관리소 관련 메서드 ====================
  
  /// 관리소 목록을 저장하는 메서드
  /// [offices]: 저장할 관리소 목록
  static Future<void> saveOffices(List<String> offices) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('offices', offices);
  }

  /// 저장된 관리소 목록을 로드하는 메서드
  /// 반환값: 저장된 관리소 목록 (없으면 빈 리스트)
  static Future<List<String>> loadOffices() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('offices') ?? [];
  }

  // ==================== 근무자 관련 메서드 ====================
  
  /// 근무자 목록을 저장하는 메서드
  /// [workers]: 저장할 근무자 목록
  static Future<void> saveWorkers(List<String> workers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('workers', workers);
  }

  /// 저장된 근무자 목록을 로드하는 메서드
  /// 반환값: 저장된 근무자 목록 (없으면 빈 리스트)
  static Future<List<String>> loadWorkers() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('workers') ?? [];
  }

  // ==================== 선택된 값 관련 메서드 ====================
  
  /// 마지막으로 선택된 관리소를 저장하는 메서드
  /// [selectedOffice]: 선택된 관리소명
  static Future<void> saveSelectedOffice(String selectedOffice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedOffice', selectedOffice);
  }

  /// 마지막으로 선택된 관리소를 로드하는 메서드
  /// 반환값: 마지막으로 선택된 관리소 (없으면 null)
  static Future<String?> loadSelectedOffice() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selectedOffice');
  }

  /// 마지막으로 선택된 근무자들을 저장하는 메서드
  /// [selectedWorkers]: 선택된 근무자 목록
  static Future<void> saveSelectedWorkers(List<String> selectedWorkers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('selectedWorkers', selectedWorkers);
  }

  /// 마지막으로 선택된 근무자들을 로드하는 메서드
  /// 반환값: 마지막으로 선택된 근무자 목록 (없으면 빈 리스트)
  static Future<List<String>> loadSelectedWorkers() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('selectedWorkers') ?? [];
  }

  // ==================== 유틸리티 메서드 ====================
  
  /// 모든 저장된 데이터를 삭제하는 메서드 (초기화 목적)
  static Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  /// 특정 키의 데이터가 존재하는지 확인하는 메서드
  /// [key]: 확인할 키
  /// 반환값: 데이터 존재 여부
  static Future<bool> hasData(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(key);
  }

  /// 저장된 모든 키 목록을 반환하는 메서드 (디버깅 목적)
  /// 반환값: 저장된 모든 키의 집합
  static Future<Set<String>> getAllKeys() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getKeys();
  }
}
