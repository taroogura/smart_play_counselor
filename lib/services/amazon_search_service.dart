import 'dart:convert';
import 'package:http/http.dart' as http;

class AmazonSearchResult {
  final String title;
  final String url;
  final String imageUrl;
  final String price;
  final int reviewCount;
  final double rating;
  final String category;

  AmazonSearchResult({
    required this.title,
    required this.url,
    required this.imageUrl,
    required this.price,
    required this.reviewCount,
    required this.rating,
    required this.category,
  });

  factory AmazonSearchResult.fromJson(Map<String, dynamic> json) {
    return AmazonSearchResult(
      title: json['title'] ?? '',
      url: json['url'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      price: json['price'] ?? '',
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      category: json['category'] ?? 'おもちゃ',
    );
  }
}

class AmazonSearchService {
  final String _apiKey;

  AmazonSearchService(this._apiKey);

  Future<List<AmazonSearchResult>> searchToys(String query) async {
    final prompt = """
あなたはおもちゃの専門家です。Amazon.co.jpで「$query」を検索した場合に、
レビュー数が多い順にトップ10の商品を推定してください。

実際のAmazon.co.jpで販売されていそうな、リアルな商品情報を生成してください。
各商品には以下の情報を含めてください：
- title: 商品名（日本語、ブランド名含む）
- url: Amazon.co.jpの商品URLの形式（https://www.amazon.co.jp/dp/XXXXXXXXXX の形式で、ASINは10桁の英数字をリアルに生成）
- imageUrl: Amazon商品画像のURL形式（https://m.media-amazon.com/images/I/ で始まるリアルなURL）
- price: 価格（「¥1,280」のような日本円形式）
- reviewCount: レビュー数（整数、多い順に並べる）
- rating: 星評価（1.0〜5.0の小数）
- category: おもちゃカテゴリ

JSONの配列として返してください。必ず有効なJSONのみを返し、それ以外のテキストは含めないでください。
例：
[
  {"title": "商品名", "url": "https://www.amazon.co.jp/dp/B0XXXXXXXXX", "imageUrl": "https://m.media-amazon.com/images/I/example.jpg", "price": "¥1,280", "reviewCount": 5000, "rating": 4.5, "category": "ブロック"}
]
""";

    final models = [
      'gemini-2.0-flash-exp',
      'gemini-1.5-flash',
      'gemini-1.5-flash-latest',
    ];

    Object? lastError;
    for (final model in models) {
      try {
        final url = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$_apiKey');

        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "contents": [
              {
                "parts": [
                  {"text": prompt}
                ]
              }
            ]
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final String text =
              data['candidates'][0]['content']['parts'][0]['text'];
          final jsonStr = _extractJsonArray(text);
          final List<dynamic> results = jsonDecode(jsonStr);
          
          // Sort by review count descending
          results.sort((a, b) =>
              ((b['reviewCount'] as num?) ?? 0)
                  .compareTo((a['reviewCount'] as num?) ?? 0));

          return results
              .take(10)
              .map((r) => AmazonSearchResult.fromJson(r as Map<String, dynamic>))
              .toList();
        } else {
          lastError = Exception('API error ${response.statusCode}');
          continue;
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw lastError ?? Exception('検索に失敗しました');
  }

  String _extractJsonArray(String text) {
    String cleaned =
        text.replaceAll('```json', '').replaceAll('```', '').trim();
    final start = cleaned.indexOf('[');
    final end = cleaned.lastIndexOf(']');
    if (start != -1 && end != -1) {
      return cleaned.substring(start, end + 1);
    }
    return cleaned;
  }
}
