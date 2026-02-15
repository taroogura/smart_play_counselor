import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/growth_metrics.dart';
import '../../models/child_model.dart';

class ChildRegistrationScreen extends StatefulWidget {
  const ChildRegistrationScreen({super.key});

  @override
  State<ChildRegistrationScreen> createState() => _ChildRegistrationScreenState();
}

class _ChildRegistrationScreenState extends State<ChildRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  DateTime? _selectedDate;
  String _selectedGender = '男の子';
  
  bool _isSaving = false;
  Map<String, int> _answers = {};
  final Set<String> _selectedGoals = {};

  // All available growth direction options
  static const List<Map<String, dynamic>> _growthGoals = [
    {'id': 'creativity', 'label': '創造性', 'icon': Icons.palette, 'color': 0xFFE91E63, 'desc': '自由な発想・工作・アートの力'},
    {'id': 'logic', 'label': '論理的思考', 'icon': Icons.psychology, 'color': 0xFF3F51B5, 'desc': 'パズル・数字・因果関係の理解'},
    {'id': 'physical', 'label': '運動・身体', 'icon': Icons.directions_run, 'color': 0xFF4CAF50, 'desc': '体を動かす力・バランス・器用さ'},
    {'id': 'language', 'label': '言語・表現', 'icon': Icons.menu_book, 'color': 0xFFFF9800, 'desc': '話す・読む・物語を作る力'},
    {'id': 'social', 'label': '社会性', 'icon': Icons.people, 'color': 0xFF9C27B0, 'desc': '協調性・思いやり・コミュニケーション'},
    {'id': 'focus', 'label': '集中力', 'icon': Icons.center_focus_strong, 'color': 0xFF00BCD4, 'desc': '一つのことに没頭する力・粘り強さ'},
  ];

  int get _ageInYears {
    if (_selectedDate == null) return 0;
    final now = DateTime.now();
    int age = now.year - _selectedDate!.year;
    if (now.month < _selectedDate!.month || (now.month == _selectedDate!.month && now.day < _selectedDate!.day)) {
      age--;
    }
    return age;
  }

  List<Map<String, dynamic>> _getQuestions() {
    final age = _ageInYears;
    if (age < 1) {
      return [
        {'id': 'q1', 'text': '寝返りやハイハイはできますか？', 'metric': 'physical', 'weight': 2.0},
        {'id': 'q2', 'text': 'あー、うー、など声を出して反応しますか？', 'metric': 'language', 'weight': 2.0},
        {'id': 'q3', 'text': 'おもちゃをじっと見つめたり、手を伸ばしたりしますか？', 'metric': 'focus', 'weight': 2.0},
      ];
    } else if (age < 3) {
      return [
        {'id': 'q1', 'text': '積み木を2〜3個積み上げられますか？', 'metric': 'logic', 'weight': 1.5},
        {'id': 'q2', 'text': '「わんわん」「まんま」など意味のある言葉を言いますか？', 'metric': 'language', 'weight': 1.5},
        {'id': 'q3', 'text': '音楽に合わせて体を動かしたり踊ったりしますか？', 'metric': 'creativity', 'weight': 1.5},
        {'id': 'q4', 'text': '他のお子さんに興味を示したり、近づいたりしますか？', 'metric': 'social', 'weight': 1.5},
      ];
    } else if (age < 6) {
      return [
        {'id': 'q1', 'text': '自分の名前や年齢を言えますか？', 'metric': 'language', 'weight': 1.2},
        {'id': 'q2', 'text': 'ハサミを使って紙を切ったり、絵を描いたりしますか？', 'metric': 'creativity', 'weight': 1.2},
        {'id': 'q3', 'text': '順番を待ったり、おもちゃを貸したりできますか？', 'metric': 'social', 'weight': 1.2},
        {'id': 'q4', 'text': '平仮名や数字に興味を示していますか？', 'metric': 'logic', 'weight': 1.2},
      ];
    } else {
      return [
        {'id': 'q1', 'text': '簡単な計算（1+1など）や時計の読みに興味がありますか？', 'metric': 'logic', 'weight': 1.0},
        {'id': 'q2', 'text': '物語を自分で作って話したり、長い絵本を読めますか？', 'metric': 'language', 'weight': 1.0},
        {'id': 'q3', 'text': 'ボール投げや縄跳びなど、複雑な動きができますか？', 'metric': 'physical', 'weight': 1.0},
        {'id': 'q4', 'text': '15分以上、一つのことに集中して取り組めますか？', 'metric': 'focus', 'weight': 1.0},
      ];
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 3)),
      firstDate: DateTime(2010),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.deepPurple,
              onPrimary: Colors.white,
              onSurface: Colors.deepPurple.shade900,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveChild() async {
    if (!_formKey.currentState!.validate() || _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('生年月日を選択してください')));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      final newChildRef = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('children').doc();

      // Calculate automated metrics
      final questions = _getQuestions();
      Map<String, double> baseMetrics = {
        'creativity': 3.0,
        'logic': 3.0,
        'physical': 3.0,
        'language': 3.0,
        'social': 3.0,
        'focus': 3.0,
      };

      for (var q in questions) {
        final answerLevel = _answers[q['id']] ?? 0; // 0, 1, 2
        final metric = q['metric'] as String;
        final weight = q['weight'] as double;
        baseMetrics[metric] = (baseMetrics[metric] ?? 0) + (answerLevel * weight);
      }

      final child = Child(
        id: newChildRef.id,
        name: _nameController.text,
        birthDate: _selectedDate!,
        gender: _selectedGender,
        growthMetrics: GrowthMetrics(
          creativity: baseMetrics['creativity']!,
          logic: baseMetrics['logic']!,
          physical: baseMetrics['physical']!,
          language: baseMetrics['language']!,
          social: baseMetrics['social']!,
          focus: baseMetrics['focus']!,
        ),
        interestMetrics: InterestMetrics(),
      );

      final childData = child.toMap();
      childData['growthGoals'] = _selectedGoals.toList();
      await newChildRef.set(childData);
      if (mounted) context.go('/home');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('エラー: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('お子様のプロフィール登録', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShape.circle == BoxShape.circle ? BoxShadow(color: Colors.deepPurple.withOpacity(0.1), blurRadius: 20) : const BoxShadow(),
                  ],
                ),
                child: Image.asset('assets/images/mascot.png', height: 100),
              ),
            ),
            const SizedBox(height: 32),
            const Text('基本情報', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'お名前',
                  filled: true,
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
                validator: (value) => value!.isEmpty ? 'お名前を入力してください' : null,
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => _selectDate(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_outlined, color: Colors.grey[600], size: 20),
                      const SizedBox(width: 12),
                      Text(
                        _selectedDate == null ? '生年月日を選択' : _selectedDate!.toLocal().toString().split(' ')[0],
                        style: TextStyle(color: _selectedDate == null ? Colors.grey[600] : Colors.black, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedGender,
                items: ['男の子', '女の子', 'その他'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (val) => setState(() => _selectedGender = val!),
                decoration: InputDecoration(
                  labelText: '性別',
                  filled: true,
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 32),
              if (_selectedDate != null) ...[
                const Text('現在のようす', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                const SizedBox(height: 4),
                Text('お子様の現在の発達状況に合わせて、いくつか教えてください', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)),
                const SizedBox(height: 24),
                ..._getQuestions().map((q) => _buildQuestionItem(q)),
                const SizedBox(height: 16),
                const Text('育てたい方向性', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                const SizedBox(height: 4),
                Text('特に伸ばしたい能力を最大3つまで選んでください', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)),
                const SizedBox(height: 16),
                _buildGrowthGoalSelector(),
                const SizedBox(height: 16),
              ],
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveChild,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A00E0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 8,
                  shadowColor: const Color(0xFF4A00E0).withOpacity(0.4),
                  ),
                  child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('プロフィールを作成する', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionItem(Map<String, dynamic> q) {
    final currentVal = _answers[q['id']] ?? 1; // Default to "Middle"

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Colors.deepPurple, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  q['text'],
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1D1B20)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildChoiceChip(q['id'], 0, 'まだこれから'),
              const SizedBox(width: 8),
              _buildChoiceChip(q['id'], 1, 'できる'),
              const SizedBox(width: 8),
              _buildChoiceChip(q['id'], 2, 'バッチリ！'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceChip(String qId, int value, String label) {
    bool isSelected = (_answers[qId] ?? 1) == value;
    return Expanded(
      child: ChoiceChip(
        label: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.deepPurple,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        selected: isSelected,
        onSelected: (selected) {
          if (selected) {
            setState(() => _answers[qId] = value);
          }
        },
        selectedColor: Colors.deepPurple,
        backgroundColor: Colors.deepPurple.shade50,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide.none),
        showCheckmark: false,
      ),
    );
  }

  Widget _buildGrowthGoalSelector() {
    return Column(
      children: [
        // Show counter
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _selectedGoals.length == 3 ? Colors.green.shade50 : Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _selectedGoals.length == 3 ? Icons.check_circle : Icons.touch_app,
                size: 16,
                color: _selectedGoals.length == 3 ? Colors.green : Colors.grey[500],
              ),
              const SizedBox(width: 8),
              Text(
                '${_selectedGoals.length} / 3 選択中',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _selectedGoals.length == 3 ? Colors.green.shade700 : Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Goal cards
        ..._growthGoals.map((goal) {
          final isSelected = _selectedGoals.contains(goal['id']);
          final goalColor = Color(goal['color'] as int);

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedGoals.remove(goal['id']);
                  } else if (_selectedGoals.length < 3) {
                    _selectedGoals.add(goal['id'] as String);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('最大3つまで選択できます'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                });
              },
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? goalColor.withOpacity(0.1) : Colors.grey[50],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? goalColor : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected ? goalColor : Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        goal['icon'] as IconData,
                        color: isSelected ? Colors.white : Colors.grey[500],
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal['label'] as String,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              color: isSelected ? goalColor : Colors.grey[800],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            goal['desc'] as String,
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isSelected ? goalColor : Colors.grey[200],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isSelected ? Icons.check : Icons.add,
                        color: isSelected ? Colors.white : Colors.grey[400],
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
