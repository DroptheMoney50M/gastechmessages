// Flutter UI 프레임워크 임포트
import 'package:flutter/material.dart';
// 클립보드 기능을 위한 서비스 임포트
import 'package:flutter/services.dart';
// 로컬 저장소 기능을 위한 패키지 임포트
import 'package:shared_preferences/shared_preferences.dart';

/// 순찰 메시지 생성 화면의 위젯 클래스
/// StatefulWidget: 상태가 변할 수 있는 위젯 (사용자 입력에 따라 UI가 변함)
class PatrolMessageScreen extends StatefulWidget {
  const PatrolMessageScreen({super.key});

  @override
  State<PatrolMessageScreen> createState() => _PatrolMessageScreenState();
}

/// PatrolMessageScreen의 상태를 관리하는 클래스
/// 모든 데이터와 UI 상태가 여기서 관리됨
class _PatrolMessageScreenState extends State<PatrolMessageScreen> {
  // ==================== 데이터 저장 변수들 ====================
  
  /// 관리소 목록을 저장하는 리스트 (사용자가 추가/수정/삭제 가능)
  /// 초기값으로 기본 관리소들을 포함
  List<String> _managementOffices = [
    '풍각관리소',
    '금곡관리소',
    '성산관리소',
    '고령관리소',
    '쌍림관리소',
    '합천관리소',
    '개진관리소'
  ];

  /// 근무자 목록을 저장하는 리스트 (사용자가 추가/수정/삭제 가능)
  /// 초기값으로 기본 근무자들을 포함
  List<String> _workers = [
    '이영석',
    '권순욱',
    '최재광',
    '권혁돈',
    '이민재',
    '권준범',
  ];

  // ==================== UI 상태 변수들 ====================
  
  /// 현재 선택된 관리소 (null이면 선택되지 않음)
  String? _selectedOffice;
  
  /// 현재 선택된 근무자들의 집합 (Set을 사용하여 중복 방지, 최대 2명)
  final Set<String> _selectedWorkers = {};
  
  /// 철수 시간 설정 (출입 시간에서 몇 분 후에 철수할지)
  int _exitTimeMinutes = 10; // 기본값: 10분 후 철수
  
  /// 선택된 조 (A조 또는 B조)
  String _selectedTeam = 'A조'; // 기본값: A조
  
  /// 선택된 구간 번호 (1~12구간)
  int _selectedSection = 12; // 기본값: 12구간
  
  /// 시간 오프셋 (현재 시간에서 몇 분을 더하거나 뺄지, 분 단위)
  /// 양수: 미래 시간, 음수: 과거 시간
  int _timeOffset = 0;
  
  /// 로딩 상태 표시 (복사 버튼 클릭시 true가 되어 로딩 표시)
  bool _isLoading = false;

  // ==================== 근무 기록 추적 변수들 ====================
  
  /// 오늘 날짜별 근무자별 메시지 복사 횟수를 저장하는 맵
  /// key: "YYYY-MM-DD_근무자1,근무자2", value: 복사 횟수
  final Map<String, int> _todayCopyCount = {};

  // ==================== 생명주기 메서드 ====================
  
  /// 위젯이 처음 생성될 때 한 번만 실행되는 초기화 메서드
  /// 여기서 저장된 데이터를 불러옴
  @override
  void initState() {
    super.initState();
    _loadSavedData(); // 앱 시작시 저장된 관리소/근무자 데이터 로드
  }

  // ==================== 데이터 저장/로드 메서드들 ====================
  
  /// SharedPreferences를 사용하여 로컬에 저장된 데이터를 불러오는 메서드
  /// 앱을 삭제하기 전까지는 데이터가 영구적으로 보존됨
  Future<void> _loadSavedData() async {
    // SharedPreferences 인스턴스 가져오기 (로컬 저장소 접근)
    final prefs = await SharedPreferences.getInstance();
    
    // 저장된 관리소 목록 불러오기
    final savedOffices = prefs.getStringList('management_offices');
    if (savedOffices != null && savedOffices.isNotEmpty) {
      setState(() {
        _managementOffices = savedOffices; // 저장된 데이터로 교체
      });
    }
    
    // 저장된 근무자 목록 불러오기
    final savedWorkers = prefs.getStringList('workers');
    if (savedWorkers != null && savedWorkers.isNotEmpty) {
      setState(() {
        _workers = savedWorkers; // 저장된 데이터로 교체
      });
    }

    // 마지막 선택했던 설정들 불러오기
    _loadLastSelections();

    // 오늘 날짜의 복사 횟수 불러오기
    _loadTodayCopyCount();
  }

  /// 마지막 선택했던 설정들을 불러오는 메서드
  /// 구간, 관리소, 근무자, 조, 시간 설정 등을 복원
  Future<void> _loadLastSelections() async {
    final prefs = await SharedPreferences.getInstance();
    
    setState(() {
      // 마지막 선택된 구간 불러오기 (기본값: 12)
      _selectedSection = prefs.getInt('last_selected_section') ?? 12;
      
      // 마지막 선택된 관리소 불러오기
      final lastOffice = prefs.getString('last_selected_office');
      if (lastOffice != null && _managementOffices.contains(lastOffice)) {
        _selectedOffice = lastOffice;
      }
      
      // 마지막 선택된 조 불러오기 (기본값: A조)
      _selectedTeam = prefs.getString('last_selected_team') ?? 'A조';
      
      // 마지막 선택된 근무자들 불러오기
      final lastWorkers = prefs.getStringList('last_selected_workers') ?? [];
      _selectedWorkers.clear();
      for (final worker in lastWorkers) {
        if (_workers.contains(worker)) {
          _selectedWorkers.add(worker);
        }
      }
      
      // 마지막 철수 시간 설정 불러오기 (기본값: 10분)
      _exitTimeMinutes = prefs.getInt('last_exit_time_minutes') ?? 10;
      
      // 마지막 시간 오프셋 불러오기 (기본값: 0)
      _timeOffset = prefs.getInt('last_time_offset') ?? 0;
    });
  }

  /// 오늘 날짜의 메시지 복사 횟수를 불러오는 메서드
  Future<void> _loadTodayCopyCount() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now();
    final todayString = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    
    // 오늘 날짜의 모든 복사 횟수 키를 찾아서 로드
    final keys = prefs.getKeys().where((key) => key.startsWith('copy_count_$todayString'));
    for (final key in keys) {
      final count = prefs.getInt(key) ?? 0;
      final workersKey = key.substring('copy_count_'.length); // 'copy_count_' 제거
      _todayCopyCount[workersKey] = count;
    }
  }

  /// 현재 관리소 목록을 로컬 저장소에 저장하는 메서드
  /// 관리소 추가/수정/삭제시 자동으로 호출됨
  Future<void> _saveOffices() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('management_offices', _managementOffices);
  }

  /// 현재 근무자 목록을 로컬 저장소에 저장하는 메서드
  /// 근무자 추가/수정/삭제시 자동으로 호출됨
  Future<void> _saveWorkers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('workers', _workers);
  }

  /// 현재 선택된 설정들을 로컬 저장소에 저장하는 메서드
  /// 구간, 관리소, 근무자, 조, 시간 설정 등이 변경될 때마다 호출
  Future<void> _saveLastSelections() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 현재 선택된 구간 저장
    await prefs.setInt('last_selected_section', _selectedSection);
    
    // 현재 선택된 관리소 저장
    if (_selectedOffice != null) {
      await prefs.setString('last_selected_office', _selectedOffice!);
    } else {
      await prefs.remove('last_selected_office');
    }
    
    // 현재 선택된 조 저장
    await prefs.setString('last_selected_team', _selectedTeam);
    
    // 현재 선택된 근무자들 저장
    await prefs.setStringList('last_selected_workers', _selectedWorkers.toList());
    
    // 현재 철수 시간 설정 저장
    await prefs.setInt('last_exit_time_minutes', _exitTimeMinutes);
    
    // 현재 시간 오프셋 저장
    await prefs.setInt('last_time_offset', _timeOffset);
  }

  // ==================== 근무 기록 관련 메서드들 ====================
  
  /// 메시지 복사 횟수를 증가시키고 저장하는 메서드
  Future<void> _incrementCopyCount() async {
    if (_selectedWorkers.length != 2) return; // 근무자가 정확히 2명이 아니면 리턴

    final today = DateTime.now();
    final todayString = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final workersList = _selectedWorkers.toList()..sort(); // 정렬하여 일관된 키 생성
    final workersKey = '${todayString}_${workersList.join(',')}';
    
    // 현재 복사 횟수 가져오기 (없으면 0)
    final currentCount = _todayCopyCount[workersKey] ?? 0;
    final newCount = currentCount + 1;
    
    // 메모리와 로컬 저장소에 새로운 복사 횟수 저장
    _todayCopyCount[workersKey] = newCount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('copy_count_$workersKey', newCount);
    
    // 복사 후 가장 많이 복사한 팀이 있는지 확인하여 달력에 기록
    await _checkAndUpdateCalendarRecord(today);
  }

  /// 오늘의 모든 복사 현황을 확인하여 가장 많이 복사한 팀을 달력에 기록하는 메서드
  Future<void> _checkAndUpdateCalendarRecord(DateTime date) async {
    final todayString = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    
    // 오늘 날짜의 모든 복사 데이터 수집
    final todayCopyCounts = <String, int>{};
    for (final entry in _todayCopyCount.entries) {
      if (entry.key.startsWith(todayString)) {
        final workersKey = entry.key.substring('${todayString}_'.length); // 날짜 부분 제거
        todayCopyCounts[workersKey] = entry.value;
      }
    }
    
    // 복사 횟수가 있는 팀들 중 진짜 과반수(가장 많이 복사한)팀만 찾기
    if (todayCopyCounts.isNotEmpty) {
      final maxCount = todayCopyCounts.values.reduce((a, b) => a > b ? a : b);
      
      // 최고 복사 횟수를 달성한 팀들 중에서 첫 번째 팀만 선택 (동점이어도 하나만)
      final topTeamEntry = todayCopyCounts.entries
          .firstWhere((entry) => entry.value == maxCount);
      
      final topTeam = topTeamEntry.key.split(',');
      
      // 과반수를 달성한 단 하나의 팀만 달력에 기록
      await _addWorkRecordToCalendar(date, topTeam);
    }
  }

  /// 달력에 자동으로 근무 기록을 추가하는 메서드
  Future<void> _addWorkRecordToCalendar(DateTime date, List<String> workers) async {
    final prefs = await SharedPreferences.getInstance();
    final dateString = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final eventKey = 'event_$dateString';
    
    // 기존 이벤트 가져오기
    final existingEvents = prefs.getStringList(eventKey) ?? [];
    
    // 근무 기록 메시지 생성
    final workRecord = '🚨 ${workers.join(', ')} 근무 완료';
    
    // 오늘 날짜에 이미 다른 근무 기록이 있는지 확인
    final hasExistingRecord = existingEvents.any((event) => 
        event.contains('🚨') && event.contains('근무 완료'));
    
    // 기존 자동 기록들을 모두 제거 (하루에 하나의 과반수 팀만 기록)
    existingEvents.removeWhere((event) => 
        event.contains('🚨') && event.contains('근무 완료'));
    
    // 새로운 과반수 근무 기록 추가
    existingEvents.add(workRecord);
    await prefs.setStringList(eventKey, existingEvents);
    
    // 사용자에게 알림 표시 (기존 기록 교체시와 새 기록시 다른 메시지)
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hasExistingRecord 
              ? '🔄 ${workers.join(', ')} 팀이 과반수 달성! 기록이 교체되었습니다!'
              : '🎉 ${workers.join(', ')} 팀이 과반수 달성! 달력에 기록되었습니다!'),
          backgroundColor: hasExistingRecord ? Colors.orange : Colors.green,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: '달력 보기',
            textColor: Colors.white,
            onPressed: () {
              // 바텀 네비게이션을 통해 달력 탭으로 이동
              // 이 기능은 MainNavigationScreen에서 구현 필요
            },
          ),
        ),
      );
    }
  }

  // ==================== 메시지 생성 및 복사 메서드들 ====================
  
  /// 선택된 정보들을 바탕으로 순찰 메시지를 생성하는 메서드
  /// 반환값: 완성된 메시지 문자열 (선택사항이 부족하면 빈 문자열)
  String _generateMessage() {
    // 필수 선택사항 검증 (관리소와 근무자가 선택되어야 함)
    if (_selectedOffice == null || _selectedWorkers.isEmpty) {
      return ''; // 필수 정보가 없으면 빈 메시지 반환
    }

    // 현재 시간에 오프셋을 적용한 출입 시간 계산
    final now = DateTime.now().add(Duration(minutes: _timeOffset));
    // 출입 시간에 철수 시간을 더한 철수 시간 계산
    final exitTime = now.add(Duration(minutes: _exitTimeMinutes));
    
    // 시간을 "HH:MM" 형식으로 포맷팅
    final timeFormat = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final exitTimeFormat = '${exitTime.hour.toString().padLeft(2, '0')}:${exitTime.minute.toString().padLeft(2, '0')}';
    
    // 선택된 근무자들을 쉼표로 구분하여 문자열로 합침
    final workerNames = _selectedWorkers.join(', ');
    
    // 최종 메시지 조합하여 반환
    // 형식: "관리소명 점검 구간수구간 조명 \n근무자명들 출입, 철수시간 \n시작시간~종료시간"
    return '$_selectedOffice 점검 $_selectedSection구간 $_selectedTeam \n$workerNames 출입, 철수시간 \n$timeFormat~$exitTimeFormat';
  }

  /// 생성된 메시지를 클립보드에 복사하는 메서드
  /// 사용자가 다른 앱에서 붙여넣기할 수 있도록 함
  Future<void> _copyToClipboard() async {
    final message = _generateMessage();
    
    // 메시지가 비어있으면 (필수 정보 미선택) 에러 메시지 표시
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('관리소와 근무자를 선택해주세요!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 로딩 상태 시작 (버튼을 비활성화하고 로딩 표시)
    setState(() => _isLoading = true);
    
    // 실제 클립보드에 메시지 복사
    await Clipboard.setData(ClipboardData(text: message));
    
    // 복사 횟수 증가 및 자동 근무 기록 체크
    await _incrementCopyCount();
    
    // 로딩 상태 종료
    setState(() => _isLoading = false);
    
    // 성공 메시지 표시
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('메시지가 클립보드에 복사되었습니다! 📋'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  // ==================== 관리소 관련 메서드들 ====================
  
  /// 새로운 관리소를 추가하는 다이얼로그를 표시하는 메서드
  /// 사용자가 텍스트를 입력하면 관리소 목록에 추가됨
  Future<void> _showAddOfficeDialog() async {
    // 텍스트 입력을 위한 컨트롤러 생성
    final TextEditingController controller = TextEditingController();
    
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('새 관리소 추가'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: '관리소 이름을 입력하세요',
              border: OutlineInputBorder(),
            ),
            autofocus: true, // 다이얼로그 열릴 때 자동으로 키보드 포커스
          ),
          actions: <Widget>[
            // 취소 버튼
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop(); // 다이얼로그 닫기
              },
            ),
            // 추가 버튼
            TextButton(
              child: const Text('추가'),
              onPressed: () {
                final officeName = controller.text.trim(); // 입력된 텍스트에서 공백 제거
                
                // 유효성 검사: 비어있지 않고 중복되지 않는 이름인지 확인
                if (officeName.isNotEmpty && !_managementOffices.contains(officeName)) {
                  setState(() {
                    _managementOffices.add(officeName); // 관리소 목록에 추가
                  });
                  _saveOffices(); // 로컬 저장소에 저장
                  Navigator.of(context).pop(); // 다이얼로그 닫기
                  
                  // 성공 메시지 표시
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$officeName이(가) 추가되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_managementOffices.contains(officeName)) {
                  // 중복된 이름인 경우 경고 메시지
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('이미 존재하는 관리소입니다.'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  /// 기존 관리소를 편집하거나 삭제할 수 있는 다이얼로그를 표시하는 메서드
  /// 사용자가 관리소를 길게 눌렀을 때 호출됨
  Future<void> _showEditOfficeDialog(String officeName) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(officeName), // 선택된 관리소 이름을 제목으로 표시
          content: const Text('이 관리소를 어떻게 하시겠습니까?'),
          actions: <Widget>[
            // 취소 버튼
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            // 편집 버튼 (파란색)
            TextButton(
              child: const Text('편집', style: TextStyle(color: Colors.blue)),
              onPressed: () {
                Navigator.of(context).pop(); // 현재 다이얼로그 닫기
                _showRenameOfficeDialog(officeName); // 이름 변경 다이얼로그 열기
              },
            ),
            // 삭제 버튼 (빨간색)
            TextButton(
              child: const Text('삭제', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop(); // 다이얼로그 닫기
                _deleteOffice(officeName); // 관리소 삭제 실행
              },
            ),
          ],
        );
      },
    );
  }

  /// 관리소 이름을 변경하는 다이얼로그를 표시하는 메서드
  /// 기존 이름이 입력 필드에 미리 채워져 있음
  Future<void> _showRenameOfficeDialog(String oldName) async {
    // 기존 이름으로 초기화된 텍스트 컨트롤러 생성
    final TextEditingController controller = TextEditingController(text: oldName);
    
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('관리소 이름 편집'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
            autofocus: true, // 다이얼로그 열릴 때 자동 포커스
          ),
          actions: <Widget>[
            // 취소 버튼
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            // 저장 버튼
            TextButton(
              child: const Text('저장'),
              onPressed: () {
                final newName = controller.text.trim(); // 새로운 이름 (공백 제거)
                
                // 유효성 검사: 비어있지 않고, 기존 이름과 다르고, 중복되지 않는지 확인
                if (newName.isNotEmpty && newName != oldName && !_managementOffices.contains(newName)) {
                  setState(() {
                    // 기존 이름의 인덱스를 찾아서 새 이름으로 변경
                    final index = _managementOffices.indexOf(oldName);
                    _managementOffices[index] = newName;
                    
                    // 만약 현재 선택된 관리소가 변경되는 관리소라면 선택도 업데이트
                    if (_selectedOffice == oldName) {
                      _selectedOffice = newName;
                    }
                  });
                  _saveOffices(); // 변경사항을 로컬 저장소에 저장
                  _saveLastSelections(); // 선택사항 저장
                  Navigator.of(context).pop(); // 다이얼로그 닫기
                  
                  // 성공 메시지 표시
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$oldName → $newName으로 변경되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_managementOffices.contains(newName)) {
                  // 중복된 이름인 경우 경고 메시지
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('이미 존재하는 관리소 이름입니다.'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  /// 관리소를 삭제하는 메서드
  /// 선택된 관리소를 목록에서 제거하고 로컬 저장소에 저장
  void _deleteOffice(String officeName) {
    setState(() {
      _managementOffices.remove(officeName); // 목록에서 제거
      
      // 만약 삭제되는 관리소가 현재 선택된 관리소라면 선택 해제
      if (_selectedOffice == officeName) {
        _selectedOffice = null;
      }
    });
    _saveOffices(); // 변경사항을 로컬 저장소에 저장
    _saveLastSelections(); // 선택사항 저장
    
    // 삭제 완료 메시지 표시
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$officeName이(가) 삭제되었습니다.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // ==================== 근무자 관련 메서드들 ====================
  
  /// 새로운 근무자를 추가하는 다이얼로그를 표시하는 메서드
  /// 사용자가 텍스트를 입력하면 근무자 목록에 추가됨
  Future<void> _showAddWorkerDialog() async {
    // 텍스트 입력을 위한 컨트롤러 생성
    final TextEditingController controller = TextEditingController();
    
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('새 근무자 추가'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: '근무자 이름을 입력하세요',
              border: OutlineInputBorder(),
            ),
            autofocus: true, // 다이얼로그 열릴 때 자동으로 키보드 포커스
          ),
          actions: <Widget>[
            // 취소 버튼
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop(); // 다이얼로그 닫기
              },
            ),
            // 추가 버튼
            TextButton(
              child: const Text('추가'),
              onPressed: () {
                final workerName = controller.text.trim(); // 입력된 텍스트에서 공백 제거
                
                // 유효성 검사: 비어있지 않고 중복되지 않는 이름인지 확인
                if (workerName.isNotEmpty && !_workers.contains(workerName)) {
                  setState(() {
                    _workers.add(workerName); // 근무자 목록에 추가
                  });
                  _saveWorkers(); // 로컬 저장소에 저장
                  Navigator.of(context).pop(); // 다이얼로그 닫기
                  
                  // 성공 메시지 표시
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$workerName님이 추가되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_workers.contains(workerName)) {
                  // 중복된 이름인 경우 경고 메시지
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('이미 존재하는 근무자입니다.'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  /// 기존 근무자를 편집하거나 삭제할 수 있는 다이얼로그를 표시하는 메서드
  /// 사용자가 근무자 칩을 길게 눌렀을 때 호출됨
  Future<void> _showEditWorkerDialog(String workerName) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(workerName), // 선택된 근무자 이름을 제목으로 표시
          content: const Text('이 근무자를 어떻게 하시겠습니까?'),
          actions: <Widget>[
            // 취소 버튼
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            // 편집 버튼 (파란색)
            TextButton(
              child: const Text('편집', style: TextStyle(color: Colors.blue)),
              onPressed: () {
                Navigator.of(context).pop(); // 현재 다이얼로그 닫기
                _showRenameWorkerDialog(workerName); // 이름 변경 다이얼로그 열기
              },
            ),
            // 삭제 버튼 (빨간색)
            TextButton(
              child: const Text('삭제', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop(); // 다이얼로그 닫기
                _deleteWorker(workerName); // 근무자 삭제 실행
              },
            ),
          ],
        );
      },
    );
  }

  /// 근무자 이름을 변경하는 다이얼로그를 표시하는 메서드
  /// 기존 이름이 입력 필드에 미리 채워져 있음
  Future<void> _showRenameWorkerDialog(String oldName) async {
    // 기존 이름으로 초기화된 텍스트 컨트롤러 생성
    final TextEditingController controller = TextEditingController(text: oldName);
    
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('근무자 이름 편집'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
            autofocus: true, // 다이얼로그 열릴 때 자동 포커스
          ),
          actions: <Widget>[
            // 취소 버튼
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            // 저장 버튼
            TextButton(
              child: const Text('저장'),
              onPressed: () {
                final newName = controller.text.trim(); // 새로운 이름 (공백 제거)
                
                // 유효성 검사: 비어있지 않고, 기존 이름과 다르고, 중복되지 않는지 확인
                if (newName.isNotEmpty && newName != oldName && !_workers.contains(newName)) {
                  setState(() {
                    // 기존 이름의 인덱스를 찾아서 새 이름으로 변경
                    final index = _workers.indexOf(oldName);
                    _workers[index] = newName;
                    
                    // 만약 현재 선택된 근무자 중에 변경되는 근무자가 있다면 선택도 업데이트
                    if (_selectedWorkers.contains(oldName)) {
                      _selectedWorkers.remove(oldName); // 기존 이름 제거
                      _selectedWorkers.add(newName); // 새 이름 추가
                    }
                  });
                  _saveWorkers(); // 변경사항을 로컬 저장소에 저장
                  _saveLastSelections(); // 선택사항 저장
                  Navigator.of(context).pop(); // 다이얼로그 닫기
                  
                  // 성공 메시지 표시
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$oldName → $newName으로 변경되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_workers.contains(newName)) {
                  // 중복된 이름인 경우 경고 메시지
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('이미 존재하는 근무자 이름입니다.'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  /// 근무자를 삭제하는 메서드
  /// 선택된 근무자를 목록에서 제거하고 로컬 저장소에 저장
  void _deleteWorker(String workerName) {
    setState(() {
      _workers.remove(workerName); // 근무자 목록에서 제거
      _selectedWorkers.remove(workerName); // 선택된 근무자 목록에서도 제거 (만약 선택되어 있었다면)
    });
    _saveWorkers(); // 변경사항을 로컬 저장소에 저장
    _saveLastSelections(); // 선택사항 저장
    
    // 삭제 완료 메시지 표시
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$workerName님이 삭제되었습니다.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // ==================== 시간 관련 메서드들 ====================
  
  /// 철수 시간을 현재 시각 기준으로 리셋하는 메서드
  /// 시간 오프셋을 0으로 되돌려서 현재 시각 기준으로 만듦
  void _resetExitTime() {
    setState(() {
      _timeOffset = 0; // 시간 오프셋 초기화
    });
    _saveLastSelections(); // 선택사항 저장
    
    // 리셋 완료 메시지 표시
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('철수 시간이 현재 시각 기준으로 리셋되었습니다! 🔄'),
        backgroundColor: Colors.blue,
        duration: Duration(seconds: 1),
      ),
    );
  }

  /// 시간을 1분씩 조정하는 메서드 (앞으로/뒤로)
  /// 양수를 전달하면 미래로, 음수를 전달하면 과거로 조정
  /// 출입시간과 철수시간이 모두 동일하게 조정됨
  void _adjustTime(int minutes) {
    setState(() {
      _timeOffset += minutes; // 시간 오프셋에 조정값 추가
    });
    _saveLastSelections(); // 선택사항 저장
  }

  /// 현재 시작 시간을 "HH:MM" 형식으로 포맷팅하여 반환
  /// 현재 시간 + 시간 오프셋 적용
  String _getFormattedStartTime() {
    final startTime = DateTime.now().add(Duration(minutes: _timeOffset));
    return '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}';
  }

  /// 현재 철수 시간을 "HH:MM" 형식으로 포맷팅하여 반환
  /// 현재 시간 + 시간 오프셋 + 철수 시간 적용
  String _getFormattedExitTime() {
    final exitTime = DateTime.now().add(Duration(minutes: _timeOffset + _exitTimeMinutes));
    return '${exitTime.hour.toString().padLeft(2, '0')}:${exitTime.minute.toString().padLeft(2, '0')}';
  }

  // ==================== UI 빌드 메서드 ====================
  
  /// 화면의 UI를 구성하는 메서드
  /// Flutter에서 위젯 트리를 만들어 화면에 표시할 내용을 정의
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ==================== 앱 바 (상단 제목 영역) ====================
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center, // 가운데 정렬
          mainAxisSize: MainAxisSize.min, // 최소 크기로 설정
          children: [
            // 회사 로고 이미지
            Image.asset(
              'assets/logo/kogastechlogo.png',
              height: 32, // 로고 높이 32픽셀
              fit: BoxFit.contain, // 비율 유지하며 크기 조정
            ),
            const SizedBox(width: 8), // 로고와 텍스트 사이 간격
            const Text('순찰 메시지 생성기'), // 앱 제목
          ],
        ),
        centerTitle: true, // 제목을 가운데 정렬
        elevation: 2, // 그림자 효과
      ),
      
      // ==================== 본문 영역 (스크롤 가능) ====================
      body: SingleChildScrollView( // 세로 스크롤 가능하게 만듦
        padding: const EdgeInsets.all(16.0), // 전체 여백 16픽셀
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, // 가로폭 전체 사용
          children: [
            // ==================== 구간 선택 카드 ====================
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📍 구간 선택',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    // 1~12구간을 선택할 수 있는 드롭다운 메뉴
                    DropdownButtonFormField<int>(
                      value: _selectedSection, // 현재 선택된 구간
                      hint: const Text('구간을 선택하세요'),
                      // 1부터 12까지의 구간 목록 생성
                      items: List.generate(12, (index) => index + 1).map((section) {
                        return DropdownMenuItem(
                          value: section,
                          child: Text('${section}구간'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedSection = value!); // 선택된 구간 업데이트
                        _saveLastSelections(); // 선택사항 저장
                      },
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16), // 카드 간 간격
            
            // ==================== 관리소 선택 카드 ====================
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '🏢 관리소 선택',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        // 새 관리소 추가 버튼
                        IconButton(
                          onPressed: _showAddOfficeDialog, // 관리소 추가 다이얼로그 표시
                          icon: const Icon(Icons.add_circle_outline),
                          tooltip: '새 관리소 추가',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 길게 누르면 편집/삭제 가능한 관리소 선택 드롭다운
                    GestureDetector(
                      onLongPress: _selectedOffice != null ? () => _showEditOfficeDialog(_selectedOffice!) : null,
                      child: DropdownButtonFormField<String>(
                        value: _selectedOffice, // 현재 선택된 관리소
                        hint: const Text('관리소를 선택하세요'),
                        // 관리소 목록을 드롭다운 아이템으로 변환
                        items: _managementOffices.map((office) {
                          return DropdownMenuItem(
                            value: office,
                            child: Text(office),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _selectedOffice = value); // 선택된 관리소 업데이트
                          _saveLastSelections(); // 선택사항 저장
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ),
                    // 관리소가 선택된 경우에만 안내 텍스트 표시
                    if (_selectedOffice != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '💡 길게 눌러서 편집/삭제',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16), // 카드 간 간격
            
            // ==================== 조 선택 카드 ====================
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🔥 조 선택',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    // A조와 B조를 선택할 수 있는 라디오 버튼들
                    Row(
                      children: [
                        // A조 라디오 버튼
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('A조'),
                            value: 'A조',
                            groupValue: _selectedTeam, // 현재 선택된 조
                            onChanged: (value) {
                              setState(() => _selectedTeam = value!); // A조 선택시 업데이트
                              _saveLastSelections(); // 선택사항 저장
                            },
                            contentPadding: EdgeInsets.zero, // 패딩 제거
                          ),
                        ),
                        // B조 라디오 버튼
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('B조'),
                            value: 'B조',
                            groupValue: _selectedTeam, // 현재 선택된 조
                            onChanged: (value) {
                              setState(() => _selectedTeam = value!); // B조 선택시 업데이트
                              _saveLastSelections(); // 선택사항 저장
                            },
                            contentPadding: EdgeInsets.zero, // 패딩 제거
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ==================== 근무자 선택 카드 ====================
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '👥 근무자 선택 (최대 2명)',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          onPressed: _showAddWorkerDialog,
                          icon: const Icon(Icons.person_add_outlined),
                          tooltip: '새 근무자 추가',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _workers.map((worker) {
                        final isSelected = _selectedWorkers.contains(worker);
                        return GestureDetector(
                          onLongPress: () => _showEditWorkerDialog(worker),
                          child: FilterChip(
                            label: Text(worker),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                if (selected && _selectedWorkers.length < 2) {
                                  _selectedWorkers.add(worker);
                                } else if (!selected) {
                                  _selectedWorkers.remove(worker);
                                }
                              });
                              _saveLastSelections(); // 선택사항 저장
                            },
                            selectedColor: Colors.blue.withOpacity(0.2),
                            checkmarkColor: Colors.blue,
                          ),
                        );
                      }).toList(),
                    ),
                    if (_selectedWorkers.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '선택된 근무자: ${_selectedWorkers.join(', ')}',
                        style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w500),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      '💡 근무자 칩을 길게 눌러서 편집/삭제',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ==================== 철수 시간 설정 카드 ====================
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '⏰ 철수 시간 설정',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          onPressed: _resetExitTime,
                          icon: const Icon(Icons.refresh),
                          tooltip: '현재 시각으로 리셋',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // 기본 시간 설정 (5분/10분)
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<int>(
                            title: const Text('+5분'),
                            value: 5,
                            groupValue: _exitTimeMinutes,
                            onChanged: (value) {
                              setState(() {
                                _exitTimeMinutes = value!;
                              });
                              _saveLastSelections(); // 선택사항 저장
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<int>(
                            title: const Text('+10분'),
                            value: 10,
                            groupValue: _exitTimeMinutes,
                            onChanged: (value) {
                              setState(() {
                                _exitTimeMinutes = value!;
                              });
                              _saveLastSelections(); // 선택사항 저장
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // 시간 미세 조정
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            '🎯 시간 미세 조정',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: () => _adjustTime(-1),
                                icon: const Icon(Icons.remove_circle_outline),
                                tooltip: '1분 빼기',
                                color: Colors.red,
                              ),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.blue[300]!),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '출입: ${_getFormattedStartTime()}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '철수: ${_getFormattedExitTime()}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.blue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => _adjustTime(1),
                                icon: const Icon(Icons.add_circle_outline),
                                tooltip: '1분 추가',
                                color: Colors.blueAccent,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // ==================== 생성된 메시지 미리보기 ====================
            Card(
              color: Colors.grey[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📝 생성된 메시지',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        _generateMessage().isEmpty 
                          ? '관리소와 근무자를 선택하면 메시지가 여기에 표시됩니다.'
                          : _generateMessage(),
                        style: TextStyle(
                          fontSize: 14, 
                          color: _generateMessage().isEmpty 
                            ? Colors.grey.shade600 
                            : Colors.black87,
                          fontStyle: _generateMessage().isEmpty 
                            ? FontStyle.italic 
                            : FontStyle.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ==================== 복사 버튼 ====================
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _copyToClipboard,
              icon: _isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.copy),
              label: Text(_isLoading ? '복사 중...' : '메시지 복사하기'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            
            const SizedBox(height: 16), // 하단 여백 추가
          ],
        ),
      ),
    );
  }
}