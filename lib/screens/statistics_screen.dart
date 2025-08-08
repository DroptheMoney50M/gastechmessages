// Flutter UI 프레임워크 임포트
import 'package:flutter/material.dart';
// 로컬 저장소 기능을 위한 패키지 임포트
import 'package:shared_preferences/shared_preferences.dart';
// 차트 위젯을 위한 패키지 임포트
import 'package:fl_chart/fl_chart.dart';

/// 근무자별 월간 통계를 표시하는 화면
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

/// StatisticsScreen의 상태를 관리하는 클래스
class _StatisticsScreenState extends State<StatisticsScreen> {
  /// 현재 선택된 년월 (기본값: 현재 년월)
  DateTime _selectedMonth = DateTime.now();
  
  /// 각 날짜별 이벤트를 저장하는 맵
  final Map<DateTime, List<String>> _events = {};

  /// 한글 월 이름 배열
  final List<String> _monthNames = [
    '1월', '2월', '3월', '4월', '5월', '6월',
    '7월', '8월', '9월', '10월', '11월', '12월'
  ];

  @override
  void initState() {
    super.initState();
    _loadEvents(); // 저장된 이벤트 로드
  }

  /// SharedPreferences에서 모든 이벤트를 로드하는 메서드
  Future<void> _loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith('event_'));
    
    for (final key in keys) {
      final dateString = key.substring(6); // 'event_' 제거
      final dateParts = dateString.split('-');
      if (dateParts.length == 3) {
        final year = int.tryParse(dateParts[0]);
        final month = int.tryParse(dateParts[1]);
        final day = int.tryParse(dateParts[2]);
        
        if (year != null && month != null && day != null) {
          final date = DateTime(year, month, day);
          final events = prefs.getStringList(key) ?? [];
          if (events.isNotEmpty) {
            _events[date] = events;
          }
        }
      }
    }
    
    setState(() {}); // UI 업데이트
  }

  /// 특정 날짜의 근무자를 추출하는 메서드
  List<String> _getWorkersForDay(DateTime day) {
    final events = _events[DateTime(day.year, day.month, day.day)] ?? [];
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

  /// 선택된 월의 근무자별 통계를 계산하는 메서드
  Map<String, Map<String, int>> _calculateMonthlyStats() {
    final currentMonth = _selectedMonth.month;
    final currentYear = _selectedMonth.year;
    final stats = <String, Map<String, int>>{};

    // 선택된 월의 모든 날짜를 확인
    final lastDayOfMonth = DateTime(currentYear, currentMonth + 1, 0);

    for (int day = 1; day <= lastDayOfMonth.day; day++) {
      final currentDay = DateTime(currentYear, currentMonth, day);
      final workers = _getWorkersForDay(currentDay);
      
      // 주말인지 평일인지 확인 (일요일: 7, 토요일: 6)
      final isWeekend = currentDay.weekday == DateTime.saturday || 
                       currentDay.weekday == DateTime.sunday;
      
      // 각 근무자에 대해 통계 업데이트
      for (final worker in workers) {
        if (!stats.containsKey(worker)) {
          stats[worker] = {'weekday': 0, 'weekend': 0};
        }
        
        if (isWeekend) {
          stats[worker]!['weekend'] = stats[worker]!['weekend']! + 1;
        } else {
          stats[worker]!['weekday'] = stats[worker]!['weekday']! + 1;
        }
      }
    }

    return stats;
  }

  /// 월 선택 다이얼로그를 표시하는 메서드
  Future<void> _showMonthPicker() async {
    final DateTime? picked = await showDialog<DateTime>(
      context: context,
      builder: (BuildContext context) {
        int selectedYear = _selectedMonth.year;
        int selectedMonth = _selectedMonth.month;
        
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text(
                '통계 조회 월 선택',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Container(
                width: 300,
                height: 300,
                child: Column(
                  children: [
                    // 년도 선택
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '년도:',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  selectedYear--;
                                });
                              },
                              icon: const Icon(Icons.remove),
                            ),
                            Container(
                              width: 80,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$selectedYear',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  selectedYear++;
                                });
                              },
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // 월 선택 그리드
                    const Text(
                      '월 선택:',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: 12,
                        itemBuilder: (context, index) {
                          final month = index + 1;
                          final isSelected = month == selectedMonth;
                          
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedMonth = month;
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.blue : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected ? Colors.blue.shade700 : Colors.grey.shade300,
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  _monthNames[month - 1],
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.black,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('취소'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop(DateTime(selectedYear, selectedMonth));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('선택'),
                ),
              ],
            );
          },
        );
      },
    );
    
    if (picked != null && picked != _selectedMonth) {
      setState(() {
        _selectedMonth = picked;
      });
    }
  }

  /// 통계 위젯을 생성하는 메서드
  Widget _buildStatsWidget() {
    final stats = _calculateMonthlyStats();
    
    if (stats.isEmpty) {
      return Expanded(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.assessment_outlined,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                '${_monthNames[_selectedMonth.month - 1]} 근무 기록이 없습니다',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '순찰 메시지를 복사하면 자동으로 기록됩니다',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 총 근무 횟수로 정렬 (평일 + 주말)
    final sortedStats = stats.entries.toList()
      ..sort((a, b) {
        final totalA = a.value['weekday']! + a.value['weekend']!;
        final totalB = b.value['weekday']! + b.value['weekend']!;
        return totalB.compareTo(totalA); // 내림차순 정렬
      });

    return Expanded(
      child: Column(
        children: [
          // 원형 그래프 섹션
          _buildPieChart(sortedStats),
          // 상세 목록 섹션
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: sortedStats.length,
              itemBuilder: (context, index) {
                final entry = sortedStats[index];
                final worker = entry.key;
                final weekdayCount = entry.value['weekday']!;
                final weekendCount = entry.value['weekend']!;
                final totalCount = weekdayCount + weekendCount;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 근무자 이름과 총 근무 횟수
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              // 근무자별 색상 인디케이터
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: _getWorkerColor(index),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                worker,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Text(
                              '총 ${totalCount}회',
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // 평일/주말 근무 상세 정보
                      Row(
                        children: [
                          // 평일 근무
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.blue.shade100),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.business_center,
                                    color: Colors.blue.shade600,
                                    size: 20,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '평일',
                                    style: TextStyle(
                                      color: Colors.blue.shade700,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '${weekdayCount}회',
                                    style: TextStyle(
                                      color: Colors.blue.shade800,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // 주말 근무
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red.shade100),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.weekend,
                                    color: Colors.red.shade600,
                                    size: 20,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '주말',
                                    style: TextStyle(
                                      color: Colors.red.shade700,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '${weekendCount}회',
                                    style: TextStyle(
                                      color: Colors.red.shade800,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      // 근무 비율 표시 (선택사항)
                      if (totalCount > 0) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              '평일/주말 비율: ',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '${(weekdayCount / totalCount * 100).round()}% / ${(weekendCount / totalCount * 100).round()}%',
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 원형 그래프를 생성하는 메서드
  Widget _buildPieChart(List<MapEntry<String, Map<String, int>>> sortedStats) {
    final totalWorkCount = sortedStats.fold<int>(
      0, 
      (sum, entry) => sum + entry.value['weekday']! + entry.value['weekend']!,
    );

    return Container(
      height: 280,
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            '근무자별 투입 현황',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '총 ${totalWorkCount}회 근무',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Row(
              children: [
                // 파이 차트
                Expanded(
                  flex: 3,
                  child: PieChart(
                    PieChartData(
                      sections: sortedStats.asMap().entries.map((entry) {
                        final index = entry.key;
                        final workerData = entry.value;
                        final totalCount = workerData.value['weekday']! + workerData.value['weekend']!;
                        final percentage = (totalCount / totalWorkCount * 100);
                        
                        return PieChartSectionData(
                          color: _getWorkerColor(index),
                          value: totalCount.toDouble(),
                          title: '${percentage.toStringAsFixed(1)}%',
                          radius: 60,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 0,
                    ),
                  ),
                ),
                // 범례
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: sortedStats.asMap().entries.map((entry) {
                      final index = entry.key;
                      final workerData = entry.value;
                      final worker = workerData.key;
                      final totalCount = workerData.value['weekday']! + workerData.value['weekend']!;
                      
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: _getWorkerColor(index),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$worker (${totalCount}회)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 근무자별 색상을 반환하는 메서드
  Color _getWorkerColor(int index) {
    final colors = [
      Colors.blue.shade600,
      Colors.red.shade600,
      Colors.green.shade600,
      Colors.orange.shade600,
      Colors.purple.shade600,
      Colors.teal.shade600,
      Colors.indigo.shade600,
      Colors.pink.shade600,
      Colors.amber.shade600,
      Colors.cyan.shade600,
    ];
    return colors[index % colors.length];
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
            const Text('근무 통계'),
          ],
        ),
        centerTitle: true,
        elevation: 2,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      
      // ==================== 본문 영역 ====================
      body: Column(
        children: [
          // ==================== 월 선택 헤더 ====================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_selectedMonth.year}년 ${_monthNames[_selectedMonth.month - 1]}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      '근무자별 투입 현황',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _showMonthPicker,
                  icon: const Icon(Icons.calendar_month, size: 20),
                  label: const Text('년/월 선택'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          
          // ==================== 통계 목록 ====================
          _buildStatsWidget(),
        ],
      ),
    );
  }
}
