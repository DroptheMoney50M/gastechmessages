// Flutter UI 프레임워크 임포트
import 'package:flutter/material.dart';
// 로컬 저장소 기능을 위한 패키지 임포트
import 'package:shared_preferences/shared_preferences.dart';
// 달력 위젯을 위한 패키지 임포트
import 'package:table_calendar/table_calendar.dart';

/// 달력을 표시하는 페이지 클래스
/// 사용자가 날짜를 선택하고 해당 날짜의 일정을 관리할 수 있음
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

/// CalendarScreen의 상태를 관리하는 클래스
class _CalendarScreenState extends State<CalendarScreen> 
    with SingleTickerProviderStateMixin {
  /// 달력에 포커스된 날짜 (기본값: 오늘)
  DateTime _focusedDay = DateTime.now();
  
  /// 사용자가 선택한 날짜 (기본값: null로 변경하여 초기에는 일정 숨김)
  DateTime? _selectedDay;
  
  /// 각 날짜별 이벤트를 저장하는 맵
  /// key: DateTime, value: 해당 날짜의 이벤트 리스트
  final Map<DateTime, List<String>> _events = {};

  /// 애니메이션 컨트롤러
  late AnimationController _animationController;
  
  /// 슬라이드 애니메이션
  late Animation<Offset> _slideAnimation;
  
  /// 페이드 애니메이션
  late Animation<double> _fadeAnimation;

  /// 한글 월 이름 배열
  final List<String> _monthNames = [
    '1월', '2월', '3월', '4월', '5월', '6월',
    '7월', '8월', '9월', '10월', '11월', '12월'
  ];

  /// 한글 요일 이름 배열
  final List<String> _weekDayNames = [
    '일', '월', '화', '수', '목', '금', '토'
  ];

  /// 특정 날짜의 근무자를 추출하는 메서드
  List<String> _getWorkersForDay(DateTime day) {
    final events = _getEventsForDay(day);
    for (final event in events) {
      if (event.contains('🚨') && event.contains('근무 완료')) {
        // "🚨 이영석, 권순욱 근무 완료" 형태에서 근무자 이름 추출
        final match = RegExp(r'🚨 (.+?) 근무 완료').firstMatch(event);
        if (match != null) {
          final workersString = match.group(1)!;
          return workersString.split(', ').take(2).toList(); // 최대 2명만
        }
      }
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _loadEvents(); // 저장된 이벤트 로드
    
    // 애니메이션 컨트롤러 초기화
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    // 슬라이드 애니메이션 (아래에서 위로)
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    // 페이드 애니메이션
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// SharedPreferences에서 저장된 이벤트를 불러오는 메서드
  Future<void> _loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final eventKeys = prefs.getKeys().where((key) => key.startsWith('event_'));
    
    for (final key in eventKeys) {
      final dateString = key.substring(6); // 'event_' 제거
      final events = prefs.getStringList(key) ?? [];
      final date = DateTime.tryParse(dateString);
      
      if (date != null && events.isNotEmpty) {
        setState(() {
          _events[DateTime(date.year, date.month, date.day)] = events;
        });
      }
    }
  }

  /// 특정 날짜의 이벤트를 저장하는 메서드
  Future<void> _saveEvents(DateTime date, List<String> events) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'event_${date.toIso8601String().split('T')[0]}';
    
    if (events.isEmpty) {
      await prefs.remove(key); // 이벤트가 없으면 키 삭제
    } else {
      await prefs.setStringList(key, events); // 이벤트가 있으면 저장
    }
  }

  /// 특정 날짜의 이벤트 리스트를 반환하는 메서드
  List<String> _getEventsForDay(DateTime day) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    return _events[normalizedDay] ?? [];
  }

  /// 새 이벤트를 추가하는 다이얼로그를 표시하는 메서드
  Future<void> _showAddEventDialog() async {
    if (_selectedDay == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('먼저 날짜를 선택해주세요!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final TextEditingController controller = TextEditingController();
    
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('${_selectedDay!.month}월 ${_selectedDay!.day}일 일정 추가'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: '일정 내용을 입력하세요',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
            maxLines: 3, // 여러 줄 입력 가능
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('추가'),
              onPressed: () {
                final eventText = controller.text.trim();
                if (eventText.isNotEmpty) {
                  final normalizedDay = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
                  final currentEvents = List<String>.from(_events[normalizedDay] ?? []);
                  currentEvents.add(eventText);
                  
                  setState(() {
                    _events[normalizedDay] = currentEvents;
                  });
                  
                  _saveEvents(normalizedDay, currentEvents);
                  Navigator.of(context).pop();
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('일정이 추가되었습니다!'),
                      backgroundColor: Colors.green,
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

  /// 이벤트를 삭제하는 메서드
  void _deleteEvent(DateTime date, int index) {
    final normalizedDay = DateTime(date.year, date.month, date.day);
    final currentEvents = List<String>.from(_events[normalizedDay] ?? []);
    
    if (index < currentEvents.length) {
      currentEvents.removeAt(index); // 해당 인덱스의 이벤트 제거
      
      setState(() {
        if (currentEvents.isEmpty) {
          _events.remove(normalizedDay);
        } else {
          _events[normalizedDay] = currentEvents;
        }
      });
      
      _saveEvents(normalizedDay, currentEvents);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('일정이 삭제되었습니다'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ==================== 앱 바 ====================
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/logo/kogastechlogo.png',
              height: 32,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            const Text('달력'),
          ],
        ),
        centerTitle: true,
        elevation: 2,
        actions: [
          // 일정 추가 버튼
          IconButton(
            onPressed: _showAddEventDialog,
            icon: const Icon(Icons.add),
            tooltip: '일정 추가',
          ),
        ],
      ),
      
      // ==================== 본문 영역 ====================
      body: GestureDetector(
        // 달력 바깥 영역을 탭했을 때 선택 해제
        onTap: () {
          if (_selectedDay != null) {
            _animationController.reverse().then((_) {
              setState(() {
                _selectedDay = null;
              });
            });
          }
        },
        child: SingleChildScrollView(
          child: Column(
            children: [
            // ==================== 달력 위젯 ====================
            GestureDetector(
              // 달력 영역을 탭했을 때는 상위 GestureDetector의 onTap이 실행되지 않도록 함
              onTap: () {},
              child: Card(
                margin: const EdgeInsets.all(8.0), // 마진을 줄여서 달력이 더 크게 보이도록
                child: Container(
                  // 달력 전체 크기를 늘리기 위한 컨테이너
                  width: double.infinity,
                  padding: const EdgeInsets.all(8.0),
              child: TableCalendar<String>(
                // 달력의 첫 번째 날 (1년 전)
                firstDay: DateTime.utc(2020, 1, 1),
                // 달력의 마지막 날 (1년 후)
                lastDay: DateTime.utc(2030, 12, 31),
                // 현재 포커스된 날
                focusedDay: _focusedDay,
                // 한글 로케일 설정
                locale: 'ko_KR',
                // 한 주의 시작을 일요일로 설정
                startingDayOfWeek: StartingDayOfWeek.sunday,
                // 요일 헤더 높이
                daysOfWeekHeight: 50,
                // 각 날짜 셀의 높이 (근무자 표시를 위해 더 크게)
                rowHeight: 90,
              // 선택된 날
              selectedDayPredicate: (day) {
                return isSameDay(_selectedDay, day);
              },
              // 각 날짜의 이벤트를 반환하는 함수
              eventLoader: _getEventsForDay,
              // 요일 표시 형식 (한글)
              daysOfWeekStyle: const DaysOfWeekStyle(
                weekdayStyle: TextStyle(color: Colors.black),
                weekendStyle: TextStyle(color: Colors.red),
              ),
              // 달력 스타일 설정
              calendarStyle: const CalendarStyle(
                outsideDaysVisible: false, // 이전/다음 달 날짜 숨김
                weekendTextStyle: TextStyle(color: Colors.red), // 주말 색상
                holidayTextStyle: TextStyle(color: Colors.red), // 휴일 색상
                selectedDecoration: BoxDecoration(
                  color: Colors.blue, // 선택된 날짜 배경색
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Colors.orange, // 오늘 날짜 배경색
                  shape: BoxShape.circle,
                ),
                markersMaxCount: 0, // 마커 개수를 0으로 설정하여 마커 표시 비활성화
              ),
              // 헤더 스타일 설정
              headerStyle: const HeaderStyle(
                formatButtonVisible: false, // 형식 변경 버튼 숨김
                titleCentered: true, // 제목 가운데 정렬
                titleTextStyle: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                leftChevronIcon: Icon(Icons.chevron_left, color: Colors.blue),
                rightChevronIcon: Icon(Icons.chevron_right, color: Colors.blue),
              ),
              // 커스텀 빌더들
              calendarBuilders: CalendarBuilders(
                // 헤더 타이틀 커스텀 빌더 (한글 월 표시)
                headerTitleBuilder: (context, day) {
                  return Center(
                    child: Text(
                      '${day.year}년 ${_monthNames[day.month - 1]}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
                // 요일 헤더 커스텀 빌더 (한글 요일 표시)
                dowBuilder: (context, day) {
                  final weekday = day.weekday % 7; // 일요일=0, 월요일=1, ...
                  final isWeekend = weekday == 0 || weekday == 6;
                  return Center(
                    child: Text(
                      _weekDayNames[weekday],
                      style: TextStyle(
                        color: isWeekend ? Colors.red : Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  );
                },
                // 기본 날짜 셀 커스텀 빌더 (날짜 + 근무자 표시)
                defaultBuilder: (context, day, focusedDay) {
                  final workers = _getWorkersForDay(day);
                  final isWeekend = day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
                  
                  return Container(
                    width: double.infinity, // 전체 너비 사용
                    height: double.infinity, // 전체 높이 사용
                    margin: const EdgeInsets.all(0.5), // 마진을 더 줄여서 셀 너비 확보
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.grey.shade300),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.0, vertical: 4.0), // 패딩 조정
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 날짜 표시 (고정 위치)
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isWeekend ? Colors.red : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4), // 고정 간격
                          // 근무자 표시 영역 (항상 동일한 높이와 너비 유지)
                          SizedBox(
                            width: double.infinity, // 전체 너비 사용
                            height: 32, // 고정 높이 (2줄 텍스트 + 여백)
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: workers.isNotEmpty
                                  ? workers.map((worker) => SizedBox(
                                      width: double.infinity,
                                      child: Text(
                                        worker,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.green,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    )).toList()
                                  : [const SizedBox.shrink()], // 근무자가 없어도 공간 유지
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                // 선택된 날짜 셀 커스텀 빌더
                selectedBuilder: (context, day, focusedDay) {
                  final workers = _getWorkersForDay(day);
                  
                  return Container(
                    width: double.infinity, // 전체 너비 사용
                    height: double.infinity, // 전체 높이 사용
                    margin: const EdgeInsets.all(0.5), // 마진을 더 줄여서 셀 너비 확보
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.blue.shade700, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          spreadRadius: 2,
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.0, vertical: 4.0), // 패딩 조정
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 날짜 표시 (고정 위치)
                          Text(
                            '${day.day}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4), // 고정 간격
                          // 근무자 표시 영역 (항상 동일한 높이와 너비 유지)
                          SizedBox(
                            width: double.infinity, // 전체 너비 사용
                            height: 32, // 고정 높이 (2줄 텍스트 + 여백)
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: workers.isNotEmpty
                                  ? workers.map((worker) => SizedBox(
                                      width: double.infinity,
                                      child: Text(
                                        worker,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    )).toList()
                                  : [const SizedBox.shrink()], // 근무자가 없어도 공간 유지
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                // 오늘 날짜 셀 커스텀 빌더
                todayBuilder: (context, day, focusedDay) {
                  final workers = _getWorkersForDay(day);
                  
                  return Container(
                    width: double.infinity, // 전체 너비 사용
                    height: double.infinity, // 전체 높이 사용
                    margin: const EdgeInsets.all(0.5), // 마진을 더 줄여서 셀 너비 확보
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.orange.shade700, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.3),
                          spreadRadius: 2,
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.0, vertical: 4.0), // 패딩 조정
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 날짜 표시 (고정 위치)
                          Text(
                            '${day.day}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4), // 고정 간격
                          // 근무자 표시 영역 (항상 동일한 높이와 너비 유지)
                          SizedBox(
                            width: double.infinity, // 전체 너비 사용
                            height: 32, // 고정 높이 (2줄 텍스트 + 여백)
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: workers.isNotEmpty
                                  ? workers.map((worker) => SizedBox(
                                      width: double.infinity,
                                      child: Text(
                                        worker,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    )).toList()
                                  : [const SizedBox.shrink()], // 근무자가 없어도 공간 유지
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // 날짜 선택시 콜백
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
                
                // 날짜를 선택했을 때 애니메이션 시작
                _animationController.forward();
              },
              // 페이지 변경시 콜백
              onPageChanged: (focusedDay) {
                setState(() {
                  _focusedDay = focusedDay;
                });
              },
            ),
          ),
        ),
      ),
            
        // ==================== 선택된 날짜의 이벤트 리스트 ====================
        // 애니메이션과 함께 일정 표시
        if (_selectedDay != null)
          SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Container(
                height: 300, // 고정 높이로 설정
                child: Card(
                  margin: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 선택된 날짜 표시
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_selectedDay!.year}년 ${_selectedDay!.month}월 ${_selectedDay!.day}일 일정',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            // 닫기 버튼 추가
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _animationController.reverse().then((_) {
                                  setState(() {
                                    _selectedDay = null;
                                  });
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                      
                      // 이벤트 리스트
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            final events = _getEventsForDay(_selectedDay!);
                            
                            if (events.isEmpty) {
                              return const Center(
                                child: Text(
                                  '이 날에는 일정이 없습니다\n+ 버튼을 눌러 일정을 추가해보세요',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              );
                            }
                            
                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0),
                              itemCount: events.length,
                              itemBuilder: (context, index) {
                                final event = events[index];
                                final isAutoRecord = event.contains('🚨') && event.contains('근무 완료');
                                
                                return Card(
                                  color: isAutoRecord 
                                      ? Colors.green.shade50  // 자동 기록은 초록색 배경
                                      : Colors.blue.shade50,  // 수동 기록은 파란색 배경
                                  child: ListTile(
                                    leading: Icon(
                                      isAutoRecord ? Icons.work : Icons.event,
                                      color: isAutoRecord ? Colors.green : Colors.blue,
                                    ),
                                    title: Text(
                                      event,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isAutoRecord 
                                            ? FontWeight.bold 
                                            : FontWeight.normal,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () {
                                        _deleteEvent(_selectedDay!, index);
                                      },
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
      
      // ==================== 플로팅 액션 버튼 ====================
      floatingActionButton: _selectedDay != null
          ? FloatingActionButton(
              onPressed: _showAddEventDialog,
              backgroundColor: Colors.blue,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
