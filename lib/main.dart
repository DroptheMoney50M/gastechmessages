import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '순찰 메시지 생성기',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const PatrolMessageScreen(),
    );
  }
}

class PatrolMessageScreen extends StatefulWidget {
  const PatrolMessageScreen({super.key});

  @override
  State<PatrolMessageScreen> createState() => _PatrolMessageScreenState();
}

class _PatrolMessageScreenState extends State<PatrolMessageScreen> {
  // 관리소 목록 (변경 가능하도록 수정)
  List<String> _managementOffices = [
    '풍각관리소',
    '금곡관리소',
    '성산관리소',
    '고령관리소',
    '쌍림관리소',
    '합천관리소',
    '개진관리소'
  ];

  // 근무자 목록 (변경 가능하도록 수정)
  List<String> _workers = [
    '이영석',
    '권순욱',
    '최재광',
    '권혁돈',
    '이민재',
    '권준범',
  ];

  String? _selectedOffice;
  final Set<String> _selectedWorkers = {};
  int _exitTimeMinutes = 10; // 기본값 10분
  String _selectedTeam = 'A조'; // 기본값 A조
  int _selectedSection = 12; // 기본값 12구간
  int _timeOffset = 0; // 시간 오프셋 (분 단위)
  bool _isLoading = false;

  String _generateMessage() {
    if (_selectedOffice == null || _selectedWorkers.isEmpty) {
      return '';
    }

    final now = DateTime.now().add(Duration(minutes: _timeOffset));
    final exitTime = now.add(Duration(minutes: _exitTimeMinutes));
    
    final timeFormat = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final exitTimeFormat = '${exitTime.hour.toString().padLeft(2, '0')}:${exitTime.minute.toString().padLeft(2, '0')}';
    
    final workerNames = _selectedWorkers.join(', ');
    
    return '$_selectedOffice 점검 $_selectedSection구간 $_selectedTeam \n$workerNames 출입, 철수시간 \n$timeFormat~$exitTimeFormat';
  }

  Future<void> _copyToClipboard() async {
    final message = _generateMessage();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('관리소와 근무자를 선택해주세요!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    
    await Clipboard.setData(ClipboardData(text: message));
    
    setState(() => _isLoading = false);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('메시지가 클립보드에 복사되었습니다! 📋'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  // 관리소 추가 다이얼로그
  Future<void> _showAddOfficeDialog() async {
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
            autofocus: true,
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
                final officeName = controller.text.trim();
                if (officeName.isNotEmpty && !_managementOffices.contains(officeName)) {
                  setState(() {
                    _managementOffices.add(officeName);
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$officeName이(가) 추가되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_managementOffices.contains(officeName)) {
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

  // 관리소 편집/삭제 다이얼로그
  Future<void> _showEditOfficeDialog(String officeName) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(officeName),
          content: const Text('이 관리소를 어떻게 하시겠습니까?'),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('편집', style: TextStyle(color: Colors.blue)),
              onPressed: () {
                Navigator.of(context).pop();
                _showRenameOfficeDialog(officeName);
              },
            ),
            TextButton(
              child: const Text('삭제', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteOffice(officeName);
              },
            ),
          ],
        );
      },
    );
  }

  // 관리소 이름 변경 다이얼로그
  Future<void> _showRenameOfficeDialog(String oldName) async {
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
            autofocus: true,
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('저장'),
              onPressed: () {
                final newName = controller.text.trim();
                if (newName.isNotEmpty && newName != oldName && !_managementOffices.contains(newName)) {
                  setState(() {
                    final index = _managementOffices.indexOf(oldName);
                    _managementOffices[index] = newName;
                    if (_selectedOffice == oldName) {
                      _selectedOffice = newName;
                    }
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$oldName → $newName으로 변경되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_managementOffices.contains(newName)) {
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

  // 관리소 삭제
  void _deleteOffice(String officeName) {
    setState(() {
      _managementOffices.remove(officeName);
      if (_selectedOffice == officeName) {
        _selectedOffice = null;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$officeName이(가) 삭제되었습니다.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // 근무자 추가 다이얼로그
  Future<void> _showAddWorkerDialog() async {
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
            autofocus: true,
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
                final workerName = controller.text.trim();
                if (workerName.isNotEmpty && !_workers.contains(workerName)) {
                  setState(() {
                    _workers.add(workerName);
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$workerName님이 추가되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_workers.contains(workerName)) {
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

  // 근무자 편집/삭제 다이얼로그
  Future<void> _showEditWorkerDialog(String workerName) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(workerName),
          content: const Text('이 근무자를 어떻게 하시겠습니까?'),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('편집', style: TextStyle(color: Colors.blue)),
              onPressed: () {
                Navigator.of(context).pop();
                _showRenameWorkerDialog(workerName);
              },
            ),
            TextButton(
              child: const Text('삭제', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteWorker(workerName);
              },
            ),
          ],
        );
      },
    );
  }

  // 근무자 이름 변경 다이얼로그
  Future<void> _showRenameWorkerDialog(String oldName) async {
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
            autofocus: true,
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('저장'),
              onPressed: () {
                final newName = controller.text.trim();
                if (newName.isNotEmpty && newName != oldName && !_workers.contains(newName)) {
                  setState(() {
                    final index = _workers.indexOf(oldName);
                    _workers[index] = newName;
                    if (_selectedWorkers.contains(oldName)) {
                      _selectedWorkers.remove(oldName);
                      _selectedWorkers.add(newName);
                    }
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$oldName → $newName으로 변경되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else if (_workers.contains(newName)) {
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

  // 근무자 삭제
  void _deleteWorker(String workerName) {
    setState(() {
      _workers.remove(workerName);
      _selectedWorkers.remove(workerName);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$workerName님이 삭제되었습니다.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // 철수 시간을 현재 시각으로 리셋
  void _resetExitTime() {
    setState(() {
      _timeOffset = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('철수 시간이 현재 시각 기준으로 리셋되었습니다! 🔄'),
        backgroundColor: Colors.blue,
        duration: Duration(seconds: 1),
      ),
    );
  }

  // 시간 1분 조정 (시작시간과 종료시간 모두 동일하게)
  void _adjustTime(int minutes) {
    setState(() {
      _timeOffset += minutes;
    });
  }

  // 현재 시작 시간 포맷팅
  String _getFormattedStartTime() {
    final startTime = DateTime.now().add(Duration(minutes: _timeOffset));
    return '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}';
  }

  // 현재 철수 시간 포맷팅
  String _getFormattedExitTime() {
    final exitTime = DateTime.now().add(Duration(minutes: _timeOffset + _exitTimeMinutes));
    return '${exitTime.hour.toString().padLeft(2, '0')}:${exitTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            const Text('순찰 메시지 생성기'),
          ],
        ),
        centerTitle: true,
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 구간 선택 (제일 상단으로 이동)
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
                    DropdownButtonFormField<int>(
                      value: _selectedSection,
                      hint: const Text('구간을 선택하세요'),
                      items: List.generate(12, (index) => index + 1).map((section) {
                        return DropdownMenuItem(
                          value: section,
                          child: Text('${section}구간'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedSection = value!);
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
            
            const SizedBox(height: 16),
            
            // 관리소 선택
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
                        IconButton(
                          onPressed: _showAddOfficeDialog,
                          icon: const Icon(Icons.add_circle_outline),
                          tooltip: '새 관리소 추가',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onLongPress: _selectedOffice != null ? () => _showEditOfficeDialog(_selectedOffice!) : null,
                      child: DropdownButtonFormField<String>(
                        value: _selectedOffice,
                        hint: const Text('관리소를 선택하세요'),
                        items: _managementOffices.map((office) {
                          return DropdownMenuItem(
                            value: office,
                            child: Text(office),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _selectedOffice = value);
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ),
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
            
            const SizedBox(height: 16),
            
            // 조 선택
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
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('A조'),
                            value: 'A조',
                            groupValue: _selectedTeam,
                            onChanged: (value) {
                              setState(() => _selectedTeam = value!);
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('B조'),
                            value: 'B조',
                            groupValue: _selectedTeam,
                            onChanged: (value) {
                              setState(() => _selectedTeam = value!);
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // 근무자 선택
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
            
            // 철수 시간 옵션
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
                                        '시작: ${_getFormattedStartTime()}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.green,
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
                                color: Colors.green,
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
            
            // 생성된 메시지 미리보기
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
            
            // 복사 버튼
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
