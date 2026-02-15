import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/child_model.dart';
import '../../models/growth_metrics.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _childId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _findChildId();
  }

  Future<void> _findChildId() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      context.go('/login');
      return;
    }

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
    } else {
      if (mounted) context.go('/register-child');
    }
  }

  Future<void> _getSuggestion(Child child) async {
    // 1. Show duration selection
    final int? selectedMinutes = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _DurationSelectionSheet(),
    );

    if (selectedMinutes == null) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;

    // 2. Fetch the child's growth goals
    final childDoc = await FirebaseFirestore.instance
        .collection('users').doc(uid)
        .collection('children').doc(child.id)
        .get();
    final growthGoals = List<String>.from(childDoc.data()?['growthGoals'] ?? []);

    // 3. Fetch one of the user's toys
    final toysSnapshot = await FirebaseFirestore.instance
        .collection('users').doc(uid)
        .collection('toys')
        .limit(5)
        .get();

    Map<String, dynamic>? toyData;
    if (toysSnapshot.docs.isNotEmpty) {
      // Pick a random toy
      final toys = toysSnapshot.docs;
      toyData = toys[DateTime.now().millisecond % toys.length].data();
      toyData['id'] = toys[DateTime.now().millisecond % toys.length].id;
    }

    // 4. Activity templates by growth category
    final activityPool = <String, List<Map<String, dynamic>>>{
      'creativity': [
        {'title': 'おえかきチャレンジ', 'inventory': 'クレヨン、紙、シール', 'instructions': ['テーマを決めて自由に描いてみよう', 'いろんな色を混ぜて新しい色を作ろう', '描いた絵にお話をつけてみよう', '最後にお気に入り作品を飾ろう']},
        {'title': '工作タイム', 'inventory': 'はさみ、のり、折り紙、空き箱', 'instructions': ['今日作りたいものを一緒に考えよう', '材料を選んで組み合わせてみよう', '自分だけのオリジナル作品に仕上げよう', '完成したら名前をつけよう']},
        {'title': 'ごっこ遊びシアター', 'inventory': 'ぬいぐるみ、布、おもちゃ', 'instructions': ['登場人物を決めよう', '簡単なストーリーを考えよう', 'セリフを言いながら演じてみよう', '最後にみんなで拍手！']},
      ],
      'logic': [
        {'title': 'パズル＆なぞなぞ大会', 'inventory': 'パズル、積み木、紙', 'instructions': ['簡単なパズルから始めてみよう', 'なぞなぞを出し合おう', '積み木で見本と同じ形を作ろう', 'どんどん難しくチャレンジ！']},
        {'title': 'かず・かたち探検', 'inventory': '積み木、おはじき、カード', 'instructions': ['身のまわりの形を探してみよう', '数を数えながら遊ぼう', '大きさや長さを比べてみよう', 'パターンを見つけてみよう']},
        {'title': '仲間分けゲーム', 'inventory': '家にあるおもちゃ、カード', 'instructions': ['色ごとに分けてみよう', '大きさ順に並べてみよう', '仲間じゃないものを探そう', '自分で新しいルールを作ろう']},
      ],
      'physical': [
        {'title': '体あそびサーキット', 'inventory': 'クッション、座布団、タオル', 'instructions': ['お部屋に障害物コースを作ろう', 'ジャンプ、くぐる、バランスなど挑戦', 'タイムを計ってみよう', '新しいコースを子どもに設計させよう']},
        {'title': 'ダンス＆リズムあそび', 'inventory': '音楽プレーヤー', 'instructions': ['好きな音楽をかけよう', 'リズムに合わせて体を動かそう', '動物になりきって動こう', 'オリジナルダンスを作ってみよう']},
        {'title': 'ボールあそびチャレンジ', 'inventory': 'ボール、空きペットボトル', 'instructions': ['転がし合いをしよう', '的に当てるゲームに挑戦', 'いろんな投げ方を試してみよう', 'ボーリングごっこをしよう']},
      ],
      'language': [
        {'title': '絵本の世界にとびこもう', 'inventory': '絵本、紙、ペン', 'instructions': ['一緒に絵本を読もう', '登場人物の気持ちを考えよう', 'お話の続きを考えてみよう', '好きな場面を絵に描こう']},
        {'title': 'ことばあそびタイム', 'inventory': 'カード、紙', 'instructions': ['しりとりに挑戦しよう', '「○○で始まることば」ゲームをしよう', '早口ことばにチャレンジ', '今日のできごとをお話ししよう']},
        {'title': 'お手紙・カード作り', 'inventory': '紙、ペン、シール、スタンプ', 'instructions': ['誰に書くか決めよう', 'メッセージを考えよう', '絵やシールでデコレーション', '渡す練習をしてみよう']},
      ],
      'social': [
        {'title': 'お店屋さんごっこ', 'inventory': 'おもちゃ、紙のお金、空き箱', 'instructions': ['お店の種類を決めよう', '商品を並べて値段をつけよう', '「いらっしゃいませ」から始めよう', '順番に店員さんとお客さんを交代']},
        {'title': 'チームワークチャレンジ', 'inventory': '積み木、折り紙、ブロック', 'instructions': ['一緒に大きな作品を作る目標を立てよう', '役割分担を決めよう', '困ったら相談しながら進めよう', '完成したらお祝いしよう']},
        {'title': 'ルールのある遊び', 'inventory': 'トランプ、カード、ボードゲーム', 'instructions': ['ルールを確認しよう', '順番を守って遊ぼう', '勝っても負けても楽しもう', '新しいルールを提案してみよう']},
      ],
      'focus': [
        {'title': 'じっくり制作チャレンジ', 'inventory': 'ブロック、粘土、折り紙', 'instructions': ['完成イメージを最初に決めよう', '途中で投げ出さず最後まで作ろう', '細かい部分にもこだわってみよう', '完成まどの時間を記録しよう']},
        {'title': 'めいろ＆さがし絵あそび', 'inventory': '迷路の本、探し絵', 'instructions': ['簡単なものから始めよう', '集中してじっくり取り組もう', 'ヒントなしでまず挑戦してみよう', 'タイムアタックに挑戦！']},
        {'title': '観察チャレンジ', 'inventory': '虫めがね、紙、色鉛筆', 'instructions': ['身近なものをじっくり観察しよう', '見つけた発見を絵に描こう', '5分間、ひとつのものだけを見つめよう', '発見したことを言葉にしよう']},
      ],
    };

    // 5. Choose activity based on growth goals
    String selectedCategory;
    if (growthGoals.isNotEmpty) {
      // Weighted random: prioritize user-selected goals
      final rand = DateTime.now().millisecondsSinceEpoch;
      // 70% chance to pick from user's goals, 30% from all categories
      if (rand % 10 < 7) {
        selectedCategory = growthGoals[rand % growthGoals.length];
      } else {
        final allCategories = activityPool.keys.toList();
        selectedCategory = allCategories[rand % allCategories.length];
      }
    } else {
      final allCategories = activityPool.keys.toList();
      selectedCategory = allCategories[DateTime.now().millisecondsSinceEpoch % allCategories.length];
    }

    final activities = activityPool[selectedCategory]!;
    final activity = activities[DateTime.now().millisecondsSinceEpoch % activities.length];

    // 6. Build final plan data
    final toyName = toyData?['name'] ?? '家にあるもの';
    final goalLabels = {
      'creativity': '創造性', 'logic': '論理的思考', 'physical': '運動・身体',
      'language': '言語・表現', 'social': '社会性', 'focus': '集中力',
    };

    final data = {
      'title': activity['title'],
      'inventory': toyData != null ? '$toyName, ${activity['inventory']}' : activity['inventory'],
      'plannedDuration': selectedMinutes,
      'toyId': toyData?['id'],
      'toyBoosts': toyData?['growthBoost'],
      'instructions': activity['instructions'],
      'targetGoal': selectedCategory,
      'reasoning': '${goalLabels[selectedCategory]}を伸ばす遊びとして「${activity['title']}」を提案します。${selectedMinutes}分間、楽しみながら成長しましょう！',
    };

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PlayPlanSheet(
        data: data,
        onStart: () {
          Navigator.pop(ctx);
          context.push('/play-feedback', extra: {
            'activity': data,
            'childId': child.id,
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('children')
          .doc(_childId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        
        final child = Child.fromMap(snapshot.data!.data() as Map<String, dynamic>, snapshot.data!.id);

        return Scaffold(
          backgroundColor: const Color(0xFFFBF9FF),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 80,
            title: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('children')
                  .snapshots(),
              builder: (context, childrenSnapshot) {
                if (!childrenSnapshot.hasData) return const SizedBox.shrink();
                final children = childrenSnapshot.data!.docs.map((doc) => Child.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
                
                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.deepPurple.withOpacity(0.1),
                            blurRadius: 10,
                          )
                        ],
                      ),
                      child: const CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.white,
                        backgroundImage: AssetImage('assets/images/mascot.png'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () => _showChildSelector(context, children),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('おかえりなさい、', style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w500)),
                                const Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey),
                              ],
                            ),
                            Text(child.name, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20)),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.settings_outlined, color: Colors.black87),
                  onPressed: () => context.push('/register-toy'),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                _buildGrowthCard(child).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1),
                const SizedBox(height: 24),
                _buildSpecialSkillsSection(uid).animate().fadeIn(delay: 150.ms, duration: 600.ms).slideY(begin: 0.1),
                const SizedBox(height: 24),
                _buildActionCard(child).animate().fadeIn(delay: 300.ms, duration: 600.ms).slideY(begin: 0.1),
                const SizedBox(height: 30),
                const Text('クイックアクション', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)).animate().fadeIn(delay: 400.ms),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildShortcut(Icons.toys, 'おもちゃ', () => context.push('/register-toy')),
                    const SizedBox(width: 12),
                    _buildShortcut(Icons.history, '履歴', () => context.push('/history')),
                  ],
                ).animate().fadeIn(delay: 500.ms),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGrowthCard(Child child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.08),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
        border: Border.all(color: Colors.deepPurple.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          const Text('能力パラメータ', 
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5, color: Color(0xFF3E2723))
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatCell('創造性', child.growthMetrics.creativity),
              const SizedBox(width: 8),
              _buildStatCell('論理', child.growthMetrics.logic),
              const SizedBox(width: 8),
              _buildStatCell('運動', child.growthMetrics.physical),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildStatCell('言語', child.growthMetrics.language),
              const SizedBox(width: 8),
              _buildStatCell('社会性', child.growthMetrics.social),
              const SizedBox(width: 8),
              _buildStatCell('集中', child.growthMetrics.focus),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCell(String label, double value) {
    final displayValue = value.clamp(0.0, 100.0);
    String rank;
    Color color;
    
    if (displayValue >= 90) { rank = 'A'; color = const Color(0xFFE91E63); }
    else if (displayValue >= 80) { rank = 'B'; color = const Color(0xFFFF9800); }
    else if (displayValue >= 70) { rank = 'C'; color = const Color(0xFFFFC107); }
    else if (displayValue >= 60) { rank = 'D'; color = const Color(0xFF4CAF50); }
    else if (displayValue >= 50) { rank = 'E'; color = const Color(0xFF03A9F4); }
    else if (displayValue >= 30) { rank = 'F'; color = const Color(0xFF3F51B5); }
    else { rank = 'G'; color = const Color(0xFF9E9E9E); }

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              rank,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: color,
                height: 1.0,
                shadows: [Shadow(color: color.withOpacity(0.3), offset: const Offset(0, 2), blurRadius: 4)],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              displayValue.toInt().toString(),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color.withOpacity(0.7)),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF5D4037)),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildSpecialSkillsSection(String uid) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users').doc(uid)
          .collection('children').doc(_childId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final skills = List<String>.from(data?['specialSkills'] ?? []);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.deepPurple.withOpacity(0.06),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
            border: Border.all(color: Colors.deepPurple.withOpacity(0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFFFFB300), size: 22),
                  const SizedBox(width: 8),
                  const Text('特殊能力', 
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5, color: Color(0xFF3E2723))
                  ),
                  const SizedBox(width: 8),
                  Text('${skills.length}個', style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 16),
              if (skills.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.stars_outlined, size: 40, color: Colors.grey[300]),
                      const SizedBox(height: 8),
                      Text('遊びを記録すると特殊能力を獲得できます！', 
                        style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: skills.map((skill) {
                    // Determine chip style by type
                    Color bgColor;
                    Color textColor;
                    IconData icon;

                    if (skill.startsWith('★')) {
                      // Rare skill - gold/rainbow
                      bgColor = const Color(0xFFFFF8E1);
                      textColor = const Color(0xFFFF6F00);
                      icon = Icons.star;
                    } else if (skill.contains('○')) {
                      // Good skill - blue
                      bgColor = const Color(0xFFE3F2FD);
                      textColor = const Color(0xFF1565C0);
                      icon = Icons.arrow_circle_up;
                    } else {
                      // Bad skill - red tint
                      bgColor = const Color(0xFFFFEBEE);
                      textColor = const Color(0xFFC62828);
                      icon = Icons.arrow_circle_down;
                    }

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: textColor.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 14, color: textColor),
                          const SizedBox(width: 4),
                          Text(
                            skill,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textColor),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionCard(Child child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8E2DE2), Color(0xFF4A00E0)], // Vibrant premium purple
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A00E0).withOpacity(0.3),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('遊びのアイデアをお探しですか？', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'お子様のペースに合わせた、今日だけの特別な遊びを提案します。',
            style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => _getSuggestion(child),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.rocket_launch),
                const SizedBox(width: 8),
                const Text('遊びプランを作成する', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showChildSelector(BuildContext context, List<Child> children) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('お子様を切り替える', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              ...children.map((c) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: c.id == _childId ? Colors.deepPurple : Colors.grey[200],
                  child: Icon(c.gender == '男の子' ? Icons.boy : Icons.girl, color: c.id == _childId ? Colors.white : Colors.grey),
                ),
                title: Text(c.name, style: TextStyle(fontWeight: c.id == _childId ? FontWeight.bold : FontWeight.normal)),
                trailing: c.id == _childId ? const Icon(Icons.check, color: Colors.deepPurple) : null,
                onTap: () {
                  setState(() => _childId = c.id);
                  Navigator.pop(ctx);
                },
              )),
              const Divider(height: 32),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Colors.deepPurple, child: Icon(Icons.add, color: Colors.white)),
                title: const Text('お子様を追加する', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/register-child');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShortcut(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5)),
              ],
              border: Border.all(color: Colors.deepPurple.withOpacity(0.05)),
            ),
          child: Column(
            children: [
              Icon(icon, color: Colors.deepPurple),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}


class _PlayPlanSheet extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onStart;

  const _PlayPlanSheet({required this.data, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Image.asset('assets/images/mascot.png', height: 60),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: const Text('✨ おすすめ', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                    const SizedBox(height: 4),
                    Text('${data['plannedDuration']}分のあそびプラン', style: TextStyle(color: Colors.grey[600], fontSize: 14, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(data['title'], style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 24),
          const Text('必要なもの', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 8),
          Text(data['inventory'], style: TextStyle(color: Colors.grey[700], fontSize: 15)),
          const SizedBox(height: 24),
          const Text('あそびかた', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 12),
          ...(data['instructions'] as List<String>).map((step) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(color: Color(0xFF4A00E0), shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(step, style: const TextStyle(fontSize: 15, height: 1.5))),
              ],
            ),
          )),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 64,
            child: ElevatedButton(
              onPressed: onStart,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A00E0),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                elevation: 8,
                shadowColor: const Color(0xFF4A00E0).withOpacity(0.4),
              ),
              child: const Text('あそびをはじめる', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _DurationSelectionSheet extends StatefulWidget {
  const _DurationSelectionSheet();

  @override
  State<_DurationSelectionSheet> createState() => _DurationSelectionSheetState();
}

class _DurationSelectionSheetState extends State<_DurationSelectionSheet> {
  int _selected = 30;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('どのくらい時間がありますか？', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [15, 30, 60, 120].map((mins) {
              final isSelected = _selected == mins;
              return GestureDetector(
                onTap: () => setState(() => _selected = mins),
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.deepPurple : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isSelected ? Colors.deepPurple : Colors.grey.shade300),
                  ),
                  child: Center(
                    child: Text(
                      '${mins}m',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, _selected),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('プランを表示する', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
