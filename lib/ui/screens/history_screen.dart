import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/play_session_model.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _childId;
  bool _isLoading = true;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _findChildId();
  }

  Future<void> _findChildId() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('children')
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      if (mounted) {
        setState(() {
          _childId = snapshot.docs.first.id;
          _isLoading = false;
        });
      }
    }
  }

  // Group sessions by date (yyyy-MM-dd)
  Map<String, List<PlaySession>> _groupByDate(List<PlaySession> sessions) {
    final map = <String, List<PlaySession>>{};
    for (var s in sessions) {
      final key = DateFormat('yyyy-MM-dd').format(s.timestamp);
      map.putIfAbsent(key, () => []);
      map[key]!.add(s);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_childId == null) return const Scaffold(body: Center(child: Text('お子様が見つかりません')));

    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      appBar: AppBar(
        title: const Text('プレイ履歴', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('children')
            .doc(_childId)
            .collection('history')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final sessions = snapshot.data!.docs
              .map((doc) => PlaySession.fromMap(doc.data() as Map<String, dynamic>, doc.id))
              .toList();

          if (sessions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/mascot.png', height: 120).animate().scale(curve: Curves.easeOutBack),
                  const SizedBox(height: 24),
                  Text('履歴がありません', style: TextStyle(color: Colors.grey[600], fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                  const SizedBox(height: 8),
                  const Text('最初のあそびを完了すると、ここに履歴が表示されます！', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final grouped = _groupByDate(sessions);
          final selectedKey = DateFormat('yyyy-MM-dd').format(_selectedDay);
          final selectedSessions = grouped[selectedKey] ?? [];

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Calendar Card
                _buildCalendarCard(grouped).animate().fadeIn().slideY(begin: 0.1),
                const SizedBox(height: 20),

                // Selected date detail
                _buildSelectedDateHeader(selectedSessions),
                const SizedBox(height: 12),

                if (selectedSessions.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.event_busy, size: 48, color: Colors.grey[300]),
                        const SizedBox(height: 12),
                        Text(
                          'この日の記録はありません',
                          style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: selectedSessions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _buildSessionCard(selectedSessions[index])
                          .animate()
                          .fadeIn(delay: (100 * index).ms)
                          .slideX(begin: 0.05);
                    },
                  ),

                const SizedBox(height: 24),

                // Growth trend chart
                _buildGrowthTrendCard(sessions).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalendarCard(Map<String, List<PlaySession>> grouped) {
    // Activity icon mapping by title keyword
    IconData _getActivityIcon(String title) {
      if (title.contains('おえかき') || title.contains('工作') || title.contains('アート')) return Icons.palette;
      if (title.contains('パズル') || title.contains('なぞなぞ') || title.contains('かず')) return Icons.extension;
      if (title.contains('体') || title.contains('ダンス') || title.contains('ボール')) return Icons.directions_run;
      if (title.contains('絵本') || title.contains('ことば') || title.contains('手紙')) return Icons.menu_book;
      if (title.contains('お店') || title.contains('チーム') || title.contains('ルール')) return Icons.people;
      if (title.contains('制作') || title.contains('めいろ') || title.contains('観察')) return Icons.center_focus_strong;
      return Icons.play_circle_outline;
    }

    Color _getActivityColor(String title) {
      if (title.contains('おえかき') || title.contains('工作') || title.contains('アート')) return Colors.pinkAccent;
      if (title.contains('パズル') || title.contains('なぞなぞ') || title.contains('かず')) return Colors.indigo;
      if (title.contains('体') || title.contains('ダンス') || title.contains('ボール')) return Colors.green;
      if (title.contains('絵本') || title.contains('ことば') || title.contains('手紙')) return Colors.orange;
      if (title.contains('お店') || title.contains('チーム') || title.contains('ルール')) return Colors.purple;
      if (title.contains('制作') || title.contains('めいろ') || title.contains('観察')) return Colors.teal;
      return Colors.deepPurple;
    }

    return Container(
      padding: const EdgeInsets.only(top: 16, left: 8, right: 8, bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(color: Colors.deepPurple.withOpacity(0.06), blurRadius: 30, offset: const Offset(0, 10)),
        ],
      ),
      child: TableCalendar(
        firstDay: DateTime(2024, 1, 1),
        lastDay: DateTime(2030, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        calendarFormat: _calendarFormat,
        locale: 'ja_JP',
        startingDayOfWeek: StartingDayOfWeek.monday,
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
        },
        onFormatChanged: (format) {
          setState(() => _calendarFormat = format);
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(
            color: Colors.deepPurple.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          todayTextStyle: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
          selectedDecoration: const BoxDecoration(
            color: Colors.deepPurple,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          weekendTextStyle: TextStyle(color: Colors.red.shade300),
          outsideDaysVisible: false,
          cellMargin: const EdgeInsets.all(4),
        ),
        headerStyle: HeaderStyle(
          formatButtonVisible: true,
          formatButtonDecoration: BoxDecoration(
            border: Border.all(color: Colors.deepPurple.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          formatButtonTextStyle: const TextStyle(color: Colors.deepPurple, fontSize: 12, fontWeight: FontWeight.bold),
          titleCentered: true,
          titleTextStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Color(0xFF3E2723)),
          leftChevronIcon: Icon(Icons.chevron_left, color: Colors.deepPurple.shade300),
          rightChevronIcon: Icon(Icons.chevron_right, color: Colors.deepPurple.shade300),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold, fontSize: 12),
          weekendStyle: TextStyle(color: Colors.red.shade200, fontWeight: FontWeight.bold, fontSize: 12),
        ),
        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, day, events) {
            final key = DateFormat('yyyy-MM-dd').format(day);
            final daySessions = grouped[key];
            if (daySessions == null || daySessions.isEmpty) return null;

            // Show up to 3 activity icons as markers
            return Positioned(
              bottom: 2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: daySessions.take(3).map((session) {
                  final color = _getActivityColor(session.title);
                  return Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSelectedDateHeader(List<PlaySession> sessions) {
    final dateLabel = DateFormat('M月d日 (E)', 'ja_JP').format(_selectedDay);
    final isToday = isSameDay(_selectedDay, DateTime.now());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isToday ? Colors.deepPurple : const Color(0xFF3E2723),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              dateLabel,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${sessions.length}件の記録',
            style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthTrendCard(List<PlaySession> sessions) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('成長のトレンド', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: sessions.asMap().entries.map((e) {
                      return FlSpot(e.key.toDouble(), (10 + e.key * 2).toDouble());
                    }).toList().reversed.toList(),
                    isCurved: true,
                    color: const Color(0xFF6A11CB),
                    barWidth: 6,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.deepPurple.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(child: Text('獲得した総ポイント数', style: TextStyle(color: Colors.grey, fontSize: 12))),
        ],
      ),
    );
  }

  Widget _buildSessionCard(PlaySession session) {
    final timeStr = DateFormat('HH:mm').format(session.timestamp);

    // Activity icon/color by title
    IconData icon = Icons.play_circle_outline;
    Color color = Colors.deepPurple;
    final title = session.title;
    if (title.contains('おえかき') || title.contains('工作') || title.contains('シアター')) {
      icon = Icons.palette; color = Colors.pinkAccent;
    } else if (title.contains('パズル') || title.contains('かず') || title.contains('仲間分け')) {
      icon = Icons.extension; color = Colors.indigo;
    } else if (title.contains('体') || title.contains('ダンス') || title.contains('ボール')) {
      icon = Icons.directions_run; color = Colors.green;
    } else if (title.contains('絵本') || title.contains('ことば') || title.contains('手紙')) {
      icon = Icons.menu_book; color = Colors.orange;
    } else if (title.contains('お店') || title.contains('チーム') || title.contains('ルール')) {
      icon = Icons.people; color = Colors.purple;
    } else if (title.contains('制作') || title.contains('めいろ') || title.contains('観察')) {
      icon = Icons.center_focus_strong; color = Colors.teal;
    }

    // Growth deltas summary
    final topDelta = session.growthDeltas.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final labelMap = {
      'creativity': '創造性', 'logic': '論理', 'physical': '運動',
      'language': '言語', 'social': '社会性', 'focus': '集中',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Activity icon thumbnail
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(session.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey[400]),
                        const SizedBox(width: 4),
                        Text(timeStr, style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w500)),
                        const SizedBox(width: 12),
                        Text(
                          '目標の${session.durationPercent.toInt()}%',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: color),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Star rating
              Column(
                children: [
                  Row(
                    children: List.generate(5, (index) {
                      return Icon(
                        index < session.funRating ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 16,
                        color: index < session.funRating ? Colors.amber : Colors.grey[300],
                      );
                    }),
                  ),
                ],
              ),
            ],
          ),
          // Growth deltas chips
          if (topDelta.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: topDelta.take(3).map((entry) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${labelMap[entry.key] ?? entry.key} +${entry.value.toStringAsFixed(1)}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.deepPurple.shade700),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
