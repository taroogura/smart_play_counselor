import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import '../../models/toy_model.dart';
import '../../services/ai_scan_service.dart';
import '../../services/amazon_search_service.dart';
import '../../config.dart';

class ToyRegistrationScreen extends StatefulWidget {
  const ToyRegistrationScreen({super.key});

  @override
  State<ToyRegistrationScreen> createState() => _ToyRegistrationScreenState();
}

class _ToyRegistrationScreenState extends State<ToyRegistrationScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Toy> _masterToys = [];
  List<Toy> _filteredToys = [];
  final List<Toy> _selectedToys = [];
  bool _isLoading = true;
  bool _isSearchingAmazon = false;
  String? _uid;
  List<AmazonSearchResult>? _amazonResults;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _checkAndSeedMasterToys();
    await _fetchMasterToys();
  }

  Future<void> _checkAndSeedMasterToys() async {
    final snapshot = await FirebaseFirestore.instance.collection('master_toys').limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      final oldDocs = await FirebaseFirestore.instance.collection('master_toys').get();
      final deleteBatch = FirebaseFirestore.instance.batch();
      for (var doc in oldDocs.docs) {
        deleteBatch.delete(doc.reference);
      }
      await deleteBatch.commit();
    }

    final batch = FirebaseFirestore.instance.batch();
    final collection = FirebaseFirestore.instance.collection('master_toys');
    
    final toys = [
      {
        "name": "シルバニアファミリー トイプードルの赤ちゃん",
        "category": "ごっこ遊び",
        "imageUri": "https://m.media-amazon.com/images/I/81ysuhlOr5L._AC_SX679_.jpg",
        "growthBoost": { "creativity": 10.0, "social": 9.0, "language": 8.0 },
        "associatedInterests": ["ごっこ遊び", "社会性"]
      },
      {
        "name": "メルちゃん おこさまランチセット",
        "category": "ごっこ遊び",
        "imageUri": "https://m.media-amazon.com/images/I/710zx1sRFfL._AC_SX679_.jpg",
        "growthBoost": { "social": 10.0, "language": 9.0, "creativity": 8.0 },
        "associatedInterests": ["ごっこ遊び", "社会性"]
      },
      {
        "name": "アークライト 虹のむこうに",
        "category": "社会性",
        "imageUri": "https://m.media-amazon.com/images/I/61OJDbESyLL._AC_SX679_.jpg",
        "growthBoost": { "logic": 8.0, "social": 10.0, "language": 7.0, "focus": 6.0 },
        "associatedInterests": ["パズル", "社会性"]
      },
      {
        "name": "キネティックサンド",
        "category": "工作・アート",
        "imageUri": "https://m.media-amazon.com/images/I/81hFq42UukL._AC_SX679_.jpg",
        "growthBoost": { "creativity": 10.0, "focus": 9.0, "physical": 8.0 },
        "associatedInterests": ["工作・アート", "自然"]
      },
      {
        "name": "木製立体パズル",
        "category": "パズル",
        "imageUri": "https://m.media-amazon.com/images/I/71l-ViBIQiL._AC_SX679_.jpg",
        "growthBoost": { "logic": 9.0, "focus": 10.0, "physical": 5.0 },
        "associatedInterests": ["パズル", "論理"]
      },
      {
        "name": "ポケモン ピカチュウぬいぐるみ",
        "category": "社会性",
        "imageUri": "https://m.media-amazon.com/images/I/61-KrmP8VRL._AC_SX679_.jpg",
        "growthBoost": { "social": 9.0, "language": 8.0, "creativity": 7.0 },
        "associatedInterests": ["ごっこ遊び", "社会性"]
      },
      {
        "name": "シルバニアファミリー 森のお医者さん",
        "category": "ごっこ遊び",
        "imageUri": "https://m.media-amazon.com/images/I/710FmB1SQVL._AC_SX679_.jpg",
        "growthBoost": { "social": 10.0, "language": 9.0, "creativity": 6.0, "logic": 7.0 },
        "associatedInterests": ["ごっこ遊び", "社会性"]
      },
      {
        "name": "アンパンマン はじめてハウス",
        "category": "ごっこ遊び",
        "imageUri": "https://m.media-amazon.com/images/I/914mNReZvKL._AC_SX679_.jpg",
        "growthBoost": { "creativity": 9.0, "social": 8.0, "logic": 7.0, "physical": 6.0 },
        "associatedInterests": ["ごっこ遊び", "論理"]
      },
      {
        "name": "レゴ / ブロック",
        "category": "組み立て",
        "imageUri": "https://m.media-amazon.com/images/I/81S6UqBTr9L._AC_SX679_.jpg",
        "growthBoost": { "creativity": 8.0, "logic": 7.0, "physical": 4.0, "focus": 6.0 },
        "associatedInterests": ["組み立て", "パズル"]
      },
      {
        "name": "UNO カードゲーム",
        "category": "カードゲーム",
        "imageUri": "https://m.media-amazon.com/images/I/71uK-G0+X-L._AC_SX679_.jpg",
        "growthBoost": { "social": 10.0, "logic": 8.0, "focus": 7.0, "language": 5.0 },
        "associatedInterests": ["社会性", "論理"]
      }
    ];

    for (var t in toys) {
      batch.set(collection.doc(), t);
    }
    await batch.commit();
  }

  Future<void> _fetchMasterToys() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('master_toys').get();
      if (mounted) {
        setState(() {
          _masterToys = snapshot.docs.map((doc) => Toy.fromMap(doc.data(), doc.id)).toList();
          _filteredToys = _masterToys;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterToys(String query) {
    setState(() {
      _filteredToys = _masterToys.where((toy) => 
        toy.name.toLowerCase().contains(query.toLowerCase()) ||
        toy.category.toLowerCase().contains(query.toLowerCase())
      ).toList();
    });
  }

  // --- Amazon Search ---
  Future<void> _searchAmazon(String query) async {
    if (query.trim().isEmpty) return;

    setState(() => _isSearchingAmazon = true);

    try {
      final service = AmazonSearchService(AppConfig.geminiApiKey);
      final results = await service.searchToys(query);
      
      if (mounted) {
        setState(() {
          _amazonResults = results;
          _isSearchingAmazon = false;
        });
        _showAmazonResultsSheet();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearchingAmazon = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Amazon検索エラー: $e')),
        );
      }
    }
  }

  void _showAmazonResultsSheet() {
    if (_amazonResults == null || _amazonResults!.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AmazonResultsSheet(
        results: _amazonResults!,
        onSelect: (result) {
          Navigator.pop(ctx);
          _addToyFromAmazon(result);
        },
      ),
    );
  }

  Future<void> _addToyFromAmazon(AmazonSearchResult result) async {
    setState(() => _isLoading = true);

    try {
      // Use AI to analyze the toy and get growth boost data
      final service = AIScanService(AppConfig.geminiApiKey);
      final analysis = await service.analyzeToy(amazonUrl: result.url);

      final newToy = Toy(
        id: 'amazon_${DateTime.now().millisecondsSinceEpoch}',
        name: result.title,
        category: analysis['category'] ?? result.category,
        imageUri: result.imageUrl,
        growthBoost: Map<String, double>.from(
          analysis['growthBoost']?.map((k, v) => MapEntry(k, (v as num).toDouble())) ?? {}
        ),
        associatedInterests: List<String>.from(analysis['associatedInterests'] ?? []),
      );

      // Save directly to user's toys
      if (_uid != null) {
        final toyData = newToy.toMap();
        toyData['amazonUrl'] = result.url;
        toyData['price'] = result.price;
        toyData['reviewCount'] = result.reviewCount;
        toyData['rating'] = result.rating;

        await FirebaseFirestore.instance
            .collection('users').doc(_uid)
            .collection('toys')
            .doc()
            .set(toyData);
      }

      // Also add to local state
      setState(() {
        _masterToys.insert(0, newToy);
        _filteredToys = List.from(_masterToys);
        _selectedToys.add(newToy);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('「${result.title}」を追加しました！'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        // Even if AI analysis fails, add with basic info
        final newToy = Toy(
          id: 'amazon_${DateTime.now().millisecondsSinceEpoch}',
          name: result.title,
          category: result.category,
          imageUri: result.imageUrl,
          growthBoost: {'creativity': 5.0, 'social': 5.0, 'focus': 5.0},
          associatedInterests: [result.category],
        );

        if (_uid != null) {
          final toyData = newToy.toMap();
          toyData['amazonUrl'] = result.url;
          toyData['price'] = result.price;
          await FirebaseFirestore.instance
              .collection('users').doc(_uid)
              .collection('toys')
              .doc()
              .set(toyData);
        }

        setState(() {
          _masterToys.insert(0, newToy);
          _filteredToys = List.from(_masterToys);
          _selectedToys.add(newToy);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('「${result.title}」を追加しました（基本情報）')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveToys() async {
    if (_uid == null) return;
    setState(() => _isLoading = true);
    
    try {
      final batch = FirebaseFirestore.instance.batch();
      final toysRef = FirebaseFirestore.instance.collection('users').doc(_uid).collection('toys');

      for (var toy in _selectedToys) {
        batch.set(toysRef.doc(), toy.toMap());
      }

      await batch.commit();
      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAiScan(String? url, Uint8List? photoBytes) async {
    setState(() => _isLoading = true);
    try {
      final service = AIScanService(AppConfig.geminiApiKey);
      final result = await service.analyzeToy(amazonUrl: url, photoBytes: photoBytes);
      
      final newToy = Toy(
        id: 'scanned_${DateTime.now().millisecondsSinceEpoch}',
        name: result['name'] ?? '新しいおもちゃ',
        category: result['category'] ?? 'その他',
        imageUri: result['thumbnailUrl'] ?? (photoBytes != null ? null : null),
        growthBoost: Map<String, double>.from(result['growthBoost']?.map((k, v) => MapEntry(k, (v as num).toDouble())) ?? {}),
        associatedInterests: List<String>.from(result['associatedInterests'] ?? []),
      );

      setState(() {
        _masterToys.insert(0, newToy);
        _filteredToys = List.from(_masterToys);
        _selectedToys.add(newToy);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AIが解析しました: ${newToy.name}! おもちゃを追加しました。')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('スキャン失敗: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showScanDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('AI Toy Scanner', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
            const SizedBox(height: 12),
            const Text('追加方法を選択してください:', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: _buildScanOption(
                    icon: Icons.camera_alt_outlined,
                    label: '写真を撮る',
                    onTap: () async {
                      Navigator.pop(ctx);
                      final picker = ImagePicker();
                      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                      if (image != null) {
                        final bytes = await image.readAsBytes();
                        _handleAiScan(null, bytes);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildScanOption(
                    icon: Icons.link,
                    label: 'Amazon URL',
                    onTap: () {
                      Navigator.pop(ctx);
                      _showUrlInput();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showUrlInput() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Amazon URLを貼り付け'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'https://www.amazon.co.jp/...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (controller.text.isNotEmpty) {
                _handleAiScan(controller.text, null);
              }
            },
            child: const Text('スキャン'),
          ),
        ],
      ),
    );
  }

  Widget _buildScanOption({required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.deepPurple.shade50,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.deepPurple, size: 32),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillIcon(String skill, double value) {
    IconData icon;
    Color color;
    switch (skill.toLowerCase()) {
      case 'creativity': 
      case '創造性': icon = Icons.brush_outlined; color = Colors.orange; break;
      case 'logic': 
      case '論理': icon = Icons.psychology_outlined; color = Colors.blue; break;
      case 'physical': 
      case '体、動': icon = Icons.directions_run; color = Colors.green; break;
      case 'language': 
      case '言葉': icon = Icons.chat_bubble_outline; color = Colors.purple; break;
      case 'social': 
      case '社会性': icon = Icons.people_outline; color = Colors.pink; break;
      case 'focus': 
      case '集中': icon = Icons.center_focus_strong; color = Colors.cyan; break;
      default: icon = Icons.star_border; color = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(right: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            value.toInt().toString(),
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      appBar: AppBar(
        title: const Text('おもちゃを追加', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          // Search bar with Amazon search button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'おもちゃを検索...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(color: Colors.deepPurple.withOpacity(0.1)),
                      ),
                    ),
                    onChanged: _filterToys,
                    onSubmitted: (query) => _searchAmazon(query),
                  ),
                ),
                const SizedBox(width: 8),
                // Amazon search button
                Material(
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: _isSearchingAmazon
                        ? null
                        : () => _searchAmazon(_searchController.text),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF9900), Color(0xFFFF6600)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF9900).withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _isSearchingAmazon
                          ? const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            )
                          : const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Hint text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: Colors.grey[400]),
                const SizedBox(width: 6),
                Text(
                  'Enterキーまたはボタンでamazon.co.jp検索',
                  style: TextStyle(fontSize: 11, color: Colors.grey[400], fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('または', style: TextStyle(color: Colors.grey[400], fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                const Expanded(child: Divider()),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: InkWell(
              onTap: _showScanDialog,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF2575FC).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 6)),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text('AIスキャンで自動解析', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: _filteredToys.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final toy = _filteredToys[index];
                    final isSelected = _selectedToys.any((t) => t.name == toy.name);
                    
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedToys.removeWhere((t) => t.name == toy.name);
                          } else {
                            _selectedToys.add(toy);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected ? Colors.deepPurple.withOpacity(0.1) : Colors.black.withOpacity(0.02),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                          border: Border.all(
                            color: isSelected ? Colors.deepPurple : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.shade50,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: toy.imageUri != null 
                                ? Image.network(
                                    toy.imageUri!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Icon(Icons.broken_image_outlined, color: Colors.deepPurple.shade300, size: 32),
                                  )
                                : Icon(Icons.toys_outlined, color: Colors.deepPurple.shade300, size: 32),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          toy.name, 
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (isSelected) const Icon(Icons.check_circle, color: Colors.deepPurple, size: 20),
                                    ],
                                  ),
                                  Text(toy.category, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    children: toy.growthBoost.entries.map((e) => _buildSkillIcon(e.key, e.value)).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -10))],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _showScanDialog,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('AIスキャン'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _selectedToys.isEmpty ? null : _saveToys,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        elevation: 0,
                      ),
                      child: Text('${_selectedToys.length}件を追加する'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- Amazon Search Results Bottom Sheet ---
class _AmazonResultsSheet extends StatelessWidget {
  final List<AmazonSearchResult> results;
  final Function(AmazonSearchResult) onSelect;

  const _AmazonResultsSheet({required this.results, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF9900), Color(0xFFFF6600)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.shopping_bag, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Amazon.co.jp 検索結果',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                        ),
                        Text(
                          'レビュー数が多い順 · ${results.length}件',
                          style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Results list
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final item = results[index];
                    return _buildResultCard(context, item, index);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResultCard(BuildContext context, AmazonSearchResult item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        child: InkWell(
          onTap: () => _showConfirmDialog(context, item),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.withOpacity(0.1)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Rank number
                Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.only(right: 10, top: 4),
                  decoration: BoxDecoration(
                    color: index < 3 ? const Color(0xFFFF9900) : Colors.grey[200],
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: index < 3 ? Colors.white : Colors.grey[600],
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                // Image placeholder
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    item.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.toys_outlined,
                      color: Colors.grey[400],
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      // Price
                      Text(
                        item.price,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Color(0xFFB12704),
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Rating and reviews
                      Row(
                        children: [
                          // Stars
                          ...List.generate(5, (i) {
                            if (i < item.rating.floor()) {
                              return const Icon(Icons.star_rounded, size: 14, color: Color(0xFFFF9900));
                            } else if (i < item.rating) {
                              return const Icon(Icons.star_half_rounded, size: 14, color: Color(0xFFFF9900));
                            } else {
                              return Icon(Icons.star_outline_rounded, size: 14, color: Colors.grey[300]);
                            }
                          }),
                          const SizedBox(width: 6),
                          Text(
                            '${item.rating}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFF9900)),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.chat_bubble_outline, size: 11, color: Colors.grey[400]),
                          const SizedBox(width: 3),
                          Text(
                            _formatReviewCount(item.reviewCount),
                            style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Category tag
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.category,
                          style: TextStyle(fontSize: 10, color: Colors.orange.shade800, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                // Arrow
                Icon(Icons.chevron_right, color: Colors.grey[300]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatReviewCount(int count) {
    if (count >= 10000) return '${(count / 10000).toStringAsFixed(1)}万';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return count.toString();
  }

  void _showConfirmDialog(BuildContext context, AmazonSearchResult item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('このおもちゃを追加', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.network(
                item.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(Icons.toys_outlined, color: Colors.grey[400], size: 48),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text(item.price, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFFB12704))),
            const SizedBox(height: 8),
            Text(
              'AIが能力への影響を自動解析して追加します',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('キャンセル', style: TextStyle(color: Colors.grey[500])),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onSelect(item);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF9900),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('追加する', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
