import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const FitnessTrackerApp());
}

class FitnessTrackerApp extends StatelessWidget {
  const FitnessTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fitness Tracker',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: const FitnessDashboardScreen(),
    );
  }
}

class WorkoutLog {
  final String id;
  final String exerciseType;
  final int durationMinutes;
  final int caloriesBurned;
  final int steps;
  final DateTime date;

  WorkoutLog({
    required this.id,
    required this.exerciseType,
    required this.durationMinutes,
    required this.caloriesBurned,
    required this.steps,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'exerciseType': exerciseType,
    'durationMinutes': durationMinutes,
    'caloriesBurned': caloriesBurned,
    'steps': steps,
    'date': date.toIso8601String(),
  };

  factory WorkoutLog.fromJson(Map<String, dynamic> json) => WorkoutLog(
    id: json['id'],
    exerciseType: json['exerciseType'],
    durationMinutes: json['durationMinutes'],
    caloriesBurned: json['caloriesBurned'],
    steps: json['steps'],
    date: DateTime.parse(json['date']),
  );
}

class DailySummary {
  final String label;
  final int calories;
  final bool isToday;

  DailySummary({
    required this.label,
    required this.calories,
    required this.isToday,
  });
}

class FitnessDashboardScreen extends StatefulWidget {
  const FitnessDashboardScreen({super.key});

  @override
  State<FitnessDashboardScreen> createState() => _FitnessDashboardScreenState();
}

class _FitnessDashboardScreenState extends State<FitnessDashboardScreen> {
  List<WorkoutLog> _logs = [];
  final int _dailyStepGoal = 8000;
  final int _dailyCalorieGoal = 600;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? rawData = prefs.getString('fitness_logs_v1');

    if (rawData != null) {
      final decoded = jsonDecode(rawData) as List;
      setState(() {
        _logs = decoded.map((e) => WorkoutLog.fromJson(e)).toList();
      });
    } else {
      final now = DateTime.now();
      setState(() {
        _logs = [
          WorkoutLog(
            id: '1',
            exerciseType: 'Morning Run',
            durationMinutes: 35,
            caloriesBurned: 320,
            steps: 4200,
            date: now,
          ),
          WorkoutLog(
            id: '2',
            exerciseType: 'Brisk Walk',
            durationMinutes: 25,
            caloriesBurned: 140,
            steps: 2600,
            date: now,
          ),
          WorkoutLog(
            id: '3',
            exerciseType: 'Cycling',
            durationMinutes: 40,
            caloriesBurned: 380,
            steps: 1200,
            date: now.subtract(const Duration(days: 1)),
          ),
          WorkoutLog(
            id: '4',
            exerciseType: 'Gym Workout',
            durationMinutes: 50,
            caloriesBurned: 450,
            steps: 1800,
            date: now.subtract(const Duration(days: 2)),
          ),
        ];
      });
      _saveLogs();
    }
  }

  Future<void> _saveLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_logs.map((e) => e.toJson()).toList());
    await prefs.setString('fitness_logs_v1', encoded);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  int get _todaySteps {
    final today = DateTime.now();
    return _logs
        .where((log) => _isSameDay(log.date, today))
        .fold(0, (sum, item) => sum + item.steps);
  }

  int get _todayCalories {
    final today = DateTime.now();
    return _logs
        .where((log) => _isSameDay(log.date, today))
        .fold(0, (sum, item) => sum + item.caloriesBurned);
  }

  int get _todayMinutes {
    final today = DateTime.now();
    return _logs
        .where((log) => _isSameDay(log.date, today))
        .fold(0, (sum, item) => sum + item.durationMinutes);
  }

  List<DailySummary> get _weeklySummary {
    final today = DateTime.now();
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final List<DailySummary> result = [];

    for (int i = 6; i >= 0; i--) {
      final targetDate = today.subtract(Duration(days: i));
      final dayCalories = _logs
          .where((log) => _isSameDay(log.date, targetDate))
          .fold(0, (sum, item) => sum + item.caloriesBurned);
      result.add(
        DailySummary(
          label: dayLabels[targetDate.weekday - 1],
          calories: dayCalories,
          isToday: i == 0,
        ),
      );
    }
    return result;
  }

  void _deleteLog(String id) {
    setState(() {
      _logs.removeWhere((item) => item.id == id);
    });
    _saveLogs();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Activity deleted')),
    );
  }

  void _showAddWorkoutSheet() {
    String selectedType = 'Running';
    final durationController = TextEditingController();
    final caloriesController = TextEditingController();
    final stepsController = TextEditingController();

    final activityTypes = [
      'Running',
      'Walking',
      'Cycling',
      'Gym Workout',
      'Yoga',
      'Swimming',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Log Fitness Activity',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedType,
                decoration: const InputDecoration(
                  labelText: 'Exercise Type',
                  border: OutlineInputBorder(),
                ),
                items: activityTypes
                    .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setModalState(() => selectedType = val);
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Duration (min)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: caloriesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Calories (kcal)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stepsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Steps Count (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    final duration = int.tryParse(durationController.text.trim()) ?? 0;
                    final calories = int.tryParse(caloriesController.text.trim()) ?? 0;
                    final steps = int.tryParse(stepsController.text.trim()) ?? 0;

                    if (duration <= 0 && calories <= 0 && steps <= 0) return;

                    setState(() {
                      _logs.insert(
                        0,
                        WorkoutLog(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          exerciseType: selectedType,
                          durationMinutes: duration,
                          caloriesBurned: calories,
                          steps: steps,
                          date: DateTime.now(),
                        ),
                      );
                    });
                    _saveLogs();
                    Navigator.pop(context);
                  },
                  style: FilledButton.styleFrom(backgroundColor: Colors.deepOrange),
                  child: const Text('Save Activity', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForType(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('run')) return Icons.directions_run_rounded;
    if (lower.contains('walk')) return Icons.directions_walk_rounded;
    if (lower.contains('bike') || lower.contains('cycling')) {
      return Icons.directions_bike_rounded;
    }
    if (lower.contains('swim')) return Icons.pool_rounded;
    if (lower.contains('yoga')) return Icons.self_improvement_rounded;
    return Icons.fitness_center_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final stepProgress = (_todaySteps / _dailyStepGoal).clamp(0.0, 1.0);
    final calorieProgress = (_todayCalories / _dailyCalorieGoal).clamp(0.0, 1.0);
    final weeklyData = _weeklySummary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'FitPulse Tracker',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Today's Summary",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildGoalCard(
                    title: 'Steps',
                    value: '$_todaySteps',
                    goal: '/ $_dailyStepGoal',
                    progress: stepProgress,
                    icon: Icons.directions_walk_rounded,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildGoalCard(
                    title: 'Calories',
                    value: '$_todayCalories',
                    goal: '/ $_dailyCalorieGoal kcal',
                    progress: calorieProgress,
                    icon: Icons.local_fire_department_rounded,
                    color: Colors.deepOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.timer_rounded, color: Colors.teal.shade600),
                      const SizedBox(width: 10),
                      const Text(
                        'Active Workout Time Today',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ],
                  ),
                  Text(
                    '$_todayMinutes mins',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.teal.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Weekly Calorie Burn',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: weeklyData.map((day) {
                  final int cals = day.calories;
                  final bool isToday = day.isToday;
                  final double barHeight = ((cals / 700) * 110).clamp(8.0, 110.0);

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        cals > 0 ? '$cals' : '',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        width: 24,
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: isToday
                              ? Colors.deepOrange
                              : Colors.deepOrange.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        day.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                          color: isToday ? Colors.deepOrange : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Recent Activities',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (_logs.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('No workouts logged yet. Tap + Log Activity to start!'),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _logs.length,
                itemBuilder: (context, index) {
                  final log = _logs[index];
                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: CircleAvatar(
                        backgroundColor: Colors.deepOrange.withValues(alpha: 0.12),
                        child: Icon(_getIconForType(log.exerciseType), color: Colors.deepOrange),
                      ),
                      title: Text(
                        log.exerciseType,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${log.durationMinutes} min  •  ${log.caloriesBurned} kcal  •  ${log.steps} steps',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.grey),
                        onPressed: () => _deleteLog(log.id),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 60),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddWorkoutSheet,
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Log Activity'),
      ),
    );
  }

  Widget _buildGoalCard({
    required String title,
    required String value,
    required String goal,
    required double progress,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            goal,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}