import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/child_model.dart';
import '../../models/growth_metrics.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PlayFeedbackScreen extends StatefulWidget {
  final Map<String, dynamic> activityData;
  final String childId;

  const PlayFeedbackScreen({
    super.key, 
    required this.activityData,
    required this.childId,
  });

  @override
  State<PlayFeedbackScreen> createState() => _PlayFeedbackScreenState();
}

class _PlayFeedbackScreenState extends State<PlayFeedbackScreen> {
  double _funRating = 3.0; // 1-5
  double _durationPercent = 100.0; // 0-200%
  bool _isSaving = false;
  bool _showSuccessAnimation = false;
  Map<String, double>? _oldMetrics;
  Map<String, double>? _newMetrics;
  Map<String, double>? _deltas;
  List<Map<String, String>> _newAbilities = [];
  String? _hintMessage;

  Future<void> _submitFeedback() async {
    setState(() => _isSaving = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final childRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('children')
          .doc(widget.childId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final childSnapshot = await transaction.get(childRef);
        if (!childSnapshot.exists) return;

        final child = Child.fromMap(childSnapshot.data()!, childSnapshot.id);
        
        // Base growth multiplier from parent feedback
        // plannedDuration vs actual duration effect
        final plannedMin = (widget.activityData['plannedDuration'] as num?)?.toDouble() ?? 30.0;
        final actualDurationFactor = _durationPercent / 100.0;
        final qualityFactor = _funRating / 3.0; // 3.0 is neutral
        
        final multiplier = qualityFactor * actualDurationFactor * (plannedMin / 30.0);
        
        Map<String, double> deltas = {};
        
        // Use toy features if available
        final toyBoosts = widget.activityData['toyBoosts'] as Map<String, dynamic>?;
        if (toyBoosts != null) {
          toyBoosts.forEach((skill, boost) {
            deltas[skill] = (boost as num).toDouble() * 0.2 * multiplier;
          });
        } else {
          // Fallback logic if no toy was used
          String title = (widget.activityData['title'] ?? '').toLowerCase();
          if (title.contains('camping') || title.contains('tent') || title.contains('forest')) {
            deltas['creativity'] = 1.5 * multiplier;
            deltas['social'] = 1.0 * multiplier;
          } else {
            deltas['focus'] = 0.5 * multiplier;
            deltas['creativity'] = 0.5 * multiplier;
          }
        }

        // Update Interest Metrics (based on categorical matching)
        Map<String, double> oldGrowth = child.growthMetrics.toMap();
        Map<String, double> currentGrowth = Map<String, double>.from(oldGrowth);
        deltas.forEach((key, value) {
          currentGrowth[key] = (currentGrowth[key] ?? 0) + value;
        });
        currentGrowth.updateAll((key, value) => value > 100 ? 100.0 : value);

        Map<String, double> currentInterests = child.interestMetrics.toMap();
        // Simple logic: if a toy was used, boost that interest area
        if (toyBoosts != null) {
          // Mock categorical mapping for interest boost
          final toyName = (widget.activityData['title'] as String).toLowerCase();
          if (toyName.contains('block') || toyName.contains('lego') || toyName.contains('ブロック')) currentInterests['construction'] = (currentInterests['construction'] ?? 0) + 1.0 * qualityFactor;
          if (toyName.contains('puzzle') || toyName.contains('パズル')) currentInterests['puzzle'] = (currentInterests['puzzle'] ?? 0) + 1.0 * qualityFactor;
          if (toyName.contains('art') || toyName.contains('origami') || toyName.contains('工作') || toyName.contains('アート')) currentInterests['artsCrafts'] = (currentInterests['artsCrafts'] ?? 0) + 1.0 * qualityFactor;
        }

        transaction.update(childRef, {
          'growthMetrics': currentGrowth,
          'interestMetrics': currentInterests,
        });

        // Record history
        final historyRef = childRef.collection('history').doc();
        transaction.set(historyRef, {
          'title': widget.activityData['title'],
          'funRating': _funRating,
          'durationPercent': _durationPercent,
          'plannedDuration': plannedMin,
          'timestamp': FieldValue.serverTimestamp(),
          'growthDeltas': deltas,
        });

        // Save for animation
        _oldMetrics = oldGrowth;
        _newMetrics = currentGrowth;
        _deltas = deltas;
      });

      if (mounted) {
        // --- Pawapuro-style Special Ability System ---
        final random = DateTime.now().millisecondsSinceEpoch;
        final title = (widget.activityData['title'] ?? '').toString().toLowerCase();
        List<Map<String, String>> abilities = [];
        String? hint;

        // All possible special abilities pool (パワプロ風)
        final allAbilities = <Map<String, String>>[
          // ○ Positive skills
          {'name': '集中力○', 'desc': '遊びに没頭する力がアップ！', 'type': 'good', 'category': 'focus'},
          {'name': '想像力○', 'desc': '自由な発想が膨らみやすい！', 'type': 'good', 'category': 'creativity'},
          {'name': 'チャンス○', 'desc': '大事な場面で力を発揮できる！', 'type': 'good', 'category': 'social'},
          {'name': '逆境○', 'desc': '困難な状況でも諦めない！', 'type': 'good', 'category': 'focus'},
          {'name': 'ムード○', 'desc': '周りの雰囲気を明るくする！', 'type': 'good', 'category': 'social'},
          {'name': '器用○', 'desc': '手先が器用になってきた！', 'type': 'good', 'category': 'physical'},
          {'name': '対応力○', 'desc': '状況に合わせて考え方を変えられる！', 'type': 'good', 'category': 'logic'},
          {'name': '粘り○', 'desc': '長い遊びでも最後までやり切る！', 'type': 'good', 'category': 'focus'},
          // ★ Special rare skills
          {'name': '★ひらめきマスター', 'desc': '新しい遊び方を自ら発見する天才！', 'type': 'rare', 'category': 'creativity'},
          {'name': '★お片付けの達人', 'desc': '遊んだ後の片付けも楽しめる！', 'type': 'rare', 'category': 'social'},
          {'name': '★リーダーシップ', 'desc': '他の子に遊びのルールを教えられる！', 'type': 'rare', 'category': 'social'},
          {'name': '★威圧感', 'desc': '堂々とした態度で周りを引っ張る！', 'type': 'rare', 'category': 'social'},
          {'name': '★安定感', 'desc': '毎日コツコツ成長を続けている！', 'type': 'rare', 'category': 'focus'},
          {'name': '★芸術家', 'desc': '独自の世界観を作る才能あり！', 'type': 'rare', 'category': 'creativity'},
          // × Negative quirks (also Pawapuro-like)
          {'name': 'ムラっ気', 'desc': '日によって集中力にバラつきが…', 'type': 'bad', 'category': 'focus'},
          {'name': '飽き性', 'desc': 'すぐ次の遊びに移りたがる', 'type': 'bad', 'category': 'focus'},
        ];

        // Context-aware selection
        List<Map<String, String>> candidates = [];

        // High fun rating = more likely to get positive skills
        if (_funRating >= 4) {
          candidates.addAll(allAbilities.where((a) => a['type'] == 'good'));
          if (random % 5 == 0) {
            candidates.addAll(allAbilities.where((a) => a['type'] == 'rare'));
          }
        } else if (_funRating <= 2) {
          // Low fun rating might give a negative quirk
          if (random % 3 == 0) {
            candidates.addAll(allAbilities.where((a) => a['type'] == 'bad'));
          }
        }

        // Activity-based context
        if (title.contains('ブロック') || title.contains('lego') || title.contains('block')) {
          candidates.addAll(allAbilities.where((a) => a['category'] == 'creativity' || a['category'] == 'logic'));
        }
        if (title.contains('ボール') || title.contains('体') || title.contains('外')) {
          candidates.addAll(allAbilities.where((a) => a['category'] == 'physical'));
        }

        // Duration-based
        if (_durationPercent >= 120) {
          candidates.add({'name': '粘り○', 'desc': '予定時間を超えても集中が続いた！', 'type': 'good', 'category': 'focus'});
        }

        // Always have a fallback pool
        if (candidates.isEmpty) {
          candidates.addAll(allAbilities.where((a) => a['type'] == 'good'));
        }

        // Pick 0-2 random unique abilities
        candidates.shuffle();
        final seen = <String>{};
        for (var c in candidates) {
          if (seen.contains(c['name'])) continue;
          if (abilities.length >= 2) break;
          // ~40% chance per candidate to be selected
          if ((random + seen.length * 7) % 10 < 4) {
            abilities.add(c);
            seen.add(c['name']!);
          }
        }

        // Hint events (コツイベント)
        final hintPool = [
          'コツイベント発生！\n工作の楽しさをさらに伝えるチャンスです！',
          'コツイベント発生！\n一緒に遊ぶ人数を増やしてみよう！',
          'コツイベント発生！\n遊びのルールを子ども自身に決めさせよう！',
          'コツイベント発生！\n今日の遊びを絵日記にしてみよう！',
          'コツイベント発生！\n次は違うおもちゃを組み合わせてみよう！',
        ];
        if (random % 4 == 0) {
          hint = hintPool[random % hintPool.length];
        }

        // Persist acquired abilities to Firestore
        if (abilities.isNotEmpty) {
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            final childRef = FirebaseFirestore.instance
                .collection('users').doc(uid)
                .collection('children').doc(widget.childId);
            
            final childDoc = await childRef.get();
            final existing = List<String>.from(childDoc.data()?['specialSkills'] ?? []);
            for (var ab in abilities) {
              if (!existing.contains(ab['name'])) {
                existing.add(ab['name']!);
              }
            }
            await childRef.update({'specialSkills': existing});
          }
        }

        setState(() {
          _showSuccessAnimation = true;
          _newAbilities = abilities;
          _hintMessage = hint;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('記録の更新中にエラーが発生しました: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showSuccessAnimation && _oldMetrics != null && _newMetrics != null) {
      return _buildSuccessSuccessView();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('あそびの結果')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Image.asset('assets/images/mascot.png', height: 160)
                .animate()
                .scale(duration: 600.ms, curve: Curves.easeOutBack)
                .shimmer(delay: 800.ms, duration: 1500.ms),
            ),
            const SizedBox(height: 32),
            Text(
              '「${widget.activityData['title']}」はどうでしたか？',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -1.0),
            ),
            const SizedBox(height: 32),
            const Text('どのくらい楽しんでいましたか？', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  icon: Icon(
                    index < _funRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 40,
                  ),
                  onPressed: () => setState(() => _funRating = index + 1.0),
                );
              }),
            ),
            const SizedBox(height: 32),
            Text(
              'あそんだ時間: ${_durationPercent.toInt()}%',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const Text('予定していた時間との比較（100%で予定通り）'),
            Slider(
              value: _durationPercent,
              min: 0,
              max: 200,
              divisions: 20,
              label: '${_durationPercent.toInt()}%',
              onChanged: (val) => setState(() => _durationPercent = val),
            ),
            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submitFeedback,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A00E0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 12,
                  shadowColor: const Color(0xFF4A00E0).withOpacity(0.4),
                ),
                child: _isSaving 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text('あそびを終了して成長を記録！', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessSuccessView() {
    final metricsKeys = ['creativity', 'logic', 'physical', 'language', 'social', 'focus'];
    final labels = {
      'creativity': '創造性',
      'logic': '論理',
      'physical': '体、動',
      'language': '言葉',
      'social': '社会性',
      'focus': '集中',
    };

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF176), Color(0xFFFFD54F), Color(0xFFFFB300)],
          ),
        ),
        child: Stack(
          children: [
            // Floating mascots for celebration
            ...List.generate(5, (i) => Positioned(
              left: (i * 100) % 300,
              top: (i * 150) % 600,
              child: Opacity(
                opacity: 0.1,
                child: Image.asset('assets/images/mascot.png', width: 100),
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(begin: 0, end: 20, duration: (2 + i).seconds, curve: Curves.easeInOut)
              .rotate(begin: -0.1, end: 0.1),
            )),
            
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  const Text(
                    '成長の記録',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black26, offset: Offset(0, 4), blurRadius: 10)],
                    ),
                  ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack).shake(hz: 2),
                  const SizedBox(height: 12),
                  const Text(
                    'よくがんばりました！',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white70),
                  ),
                  const SizedBox(height: 48),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 30, offset: const Offset(0, 15)),
                        ],
                      ),
                      child: ListView.builder(
                        itemCount: metricsKeys.length,
                        itemBuilder: (context, index) {
                          final key = metricsKeys[index];
                          final oldVal = _oldMetrics![key] ?? 0.0;
                          final newVal = _newMetrics![key] ?? 0.0;
                          final delta = _deltas![key] ?? 0.0;
                          
                          if (delta <= 0 && newVal == 0) return const SizedBox.shrink();

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      labels[key]!,
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF5D4037)),
                                    ),
                                    if (delta > 0)
                                      Text(
                                        '+${delta.toStringAsFixed(1)}',
                                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFE53935)),
                                      ).animate(delay: (600 + index * 150).ms).scale(curve: Curves.elasticOut, duration: 800.ms).fadeOut(delay: 2500.ms)
                                    else
                                      const SizedBox.shrink(),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Stack(
                                  children: [
                                    Container(
                                      height: 32,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: Colors.brown.withOpacity(0.1)),
                                      ),
                                    ),
                                    TweenAnimationBuilder<double>(
                                      tween: Tween(begin: oldVal, end: newVal),
                                      duration: 2500.ms,
                                      curve: Curves.easeOutExpo,
                                      builder: (context, value, child) {
                                        return Container(
                                          height: 32,
                                          width: (MediaQuery.of(context).size.width - 112) * (value / 100.0),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [Color(0xFF43E97B), Color(0xFF38F9D7)],
                                            ),
                                            borderRadius: BorderRadius.circular(16),
                                            boxShadow: [
                                              BoxShadow(color: const Color(0xFF38F9D7).withOpacity(0.4), blurRadius: 8),
                                            ],
                                          ),
                                        ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 2.seconds, color: Colors.white24);
                                      },
                                    ),
                                    Positioned.fill(
                                      child: Center(
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween(begin: oldVal, end: newVal),
                                          duration: 2500.ms,
                                          builder: (context, value, child) {
                                            return Text(
                                              value.toStringAsFixed(1),
                                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF3E2723)),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ).animate(delay: (200 * index).ms).fadeIn().slideX(begin: 0.1);
                        },
                      ),
                    ),
                  ),
                  
                  // New "Special Abilities" Section
                  if (_newAbilities.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    ..._newAbilities.map((ab) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade700,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.stars, color: Colors.orangeAccent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${ab['name']} 取得！', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                                Text(ab['desc']!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ).animate(delay: 2600.ms).scale(curve: Curves.elasticOut, duration: 800.ms).shimmer(duration: 2.seconds)),
                  ],

                  // New "Hint Event" Section
                  if (_hintMessage != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.pink.shade50,
                        border: Border.all(color: Colors.pink.shade200, width: 2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Text('！', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.pink)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(_hintMessage!, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.pink)),
                          ),
                        ],
                      ),
                    ).animate(delay: 3500.ms).fadeIn().shake(duration: 1.seconds),
                  ],

                  const SizedBox(height: 48),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
                    child: SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: ElevatedButton(
                        onPressed: () => context.go('/home'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFFD84315),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                          elevation: 10,
                          shadowColor: Colors.black38,
                        ),
                        child: const Text('ホームに戻る', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      ).animate(delay: 3.seconds).fadeIn().scale().shimmer(duration: 2.seconds),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
