import 'package:flutter/material.dart';
import 'package:kogastech_message/screens/patrol_message_screen.dart';
import 'package:kogastech_message/screens/calendar_screen.dart';
import 'package:kogastech_message/screens/statistics_screen.dart';

/// 바텀 네비게이션을 관리하는 메인 화면
/// 순찰 메시지 생성 페이지, 달력 페이지, 통계 페이지 간의 전환을 담당
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

/// MainNavigationScreen의 상태를 관리하는 클래스
class _MainNavigationScreenState extends State<MainNavigationScreen> {
  /// 현재 선택된 바텀 네비게이션 탭의 인덱스
  /// 0: 순찰 메시지 생성 페이지, 1: 달력 페이지, 2: 통계 페이지
  int _currentIndex = 0;

  /// 각 탭에 해당하는 페이지들의 리스트
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    // 페이지 리스트 초기화
    _pages = [
      const PatrolMessageScreen(), // 첫 번째 탭: 순찰 메시지 생성 페이지
      const CalendarScreen(),      // 두 번째 탭: 달력 페이지
      const StatisticsScreen(),    // 세 번째 탭: 통계 페이지
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 현재 선택된 인덱스에 해당하는 페이지 표시
      body: _pages[_currentIndex],
      
      // ==================== 바텀 네비게이션 바 ====================
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex, // 현재 선택된 탭
        onTap: (index) {
          setState(() {
            _currentIndex = index; // 탭 변경시 인덱스 업데이트
          });
        },
        type: BottomNavigationBarType.fixed, // 고정형 네비게이션 바
        selectedItemColor: Colors.blue, // 선택된 아이템 색상
        unselectedItemColor: Colors.grey, // 선택되지 않은 아이템 색상
        items: const [
          // 첫 번째 탭: 순찰 메시지 생성
          BottomNavigationBarItem(
            icon: Icon(Icons.message),
            label: '메시지 생성',
          ),
          // 두 번째 탭: 달력
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: '달력',
          ),
          // 세 번째 탭: 통계
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: '근무 통계',
          ),
        ],
      ),
    );
  }
}
