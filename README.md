# Smart Play Counselor

AI を活用した、子どもの発達に合わせた遊び提案アプリです。Gemini AI と Vertex AI を使い、おもちゃの分析や年齢に応じた遊びアクティビティを提案します。

## 主な機能

- **Google / ゲストログイン** - Firebase Auth による認証
- **子どもプロフィール管理** - 年齢・性別・興味・成長指標の登録と追跡
- **おもちゃ登録** - 手動登録、写真からの AI 分析、Amazon 検索による登録
- **遊びプラン提案** - 子どもの特性・手持ちのおもちゃ・時間に基づく AI 生成アクティビティ
- **成長記録** - 遊びセッションの履歴と発達指標の可視化

## 技術スタック

| カテゴリ | 技術 |
|---------|------|
| フロントエンド | Flutter / Dart |
| 状態管理 | Provider |
| ルーティング | GoRouter |
| バックエンド | Firebase (Auth, Firestore, Storage, Cloud Functions) |
| AI | Gemini API, Vertex AI |
| UI | Material Design 3, Flutter Animate, FL Chart |

## プロジェクト構成

```
lib/
├── config.dart              # API キー設定 (.gitignore 対象)
├── firebase_options.dart    # Firebase 設定 (.gitignore 対象)
├── main.dart                # アプリエントリーポイント
├── models/                  # データモデル
│   ├── child_model.dart
│   ├── toy_model.dart
│   ├── play_session_model.dart
│   ├── user_model.dart
│   └── growth_metrics.dart
├── services/                # ビジネスロジック
│   ├── auth_service.dart
│   ├── ai_scan_service.dart
│   └── amazon_search_service.dart
└── ui/screens/              # 画面
    ├── login_screen.dart
    ├── home_screen.dart
    ├── child_registration_screen.dart
    ├── toy_registration_screen.dart
    ├── play_feedback_screen.dart
    └── history_screen.dart

functions/                   # Firebase Cloud Functions (Node.js)
├── index.js
├── seed_toys.js
└── package.json
```

## セットアップ

### 前提条件

- Flutter SDK (3.7.0 以上)
- Node.js (22.x)
- Firebase CLI
- Google Cloud プロジェクト（Gemini API / Vertex AI 有効化済み）

### 手順

1. **リポジトリをクローン**

   ```bash
   git clone https://github.com/<your-username>/smart_play_counselor.git
   cd smart_play_counselor
   ```

2. **Firebase の設定**

   ```bash
   # FlutterFire CLI でFirebase設定ファイルを生成
   flutterfire configure
   ```

   または `lib/firebase_options.dart.example` をコピーして値を埋めてください。

   ```bash
   cp lib/firebase_options.dart.example lib/firebase_options.dart
   ```

3. **Gemini API キーの設定**

   ```bash
   cp lib/config.dart.example lib/config.dart
   ```

   `lib/config.dart` を開き、Gemini API キーを設定します。

4. **依存関係のインストール**

   ```bash
   flutter pub get
   ```

5. **Cloud Functions の設定**

   ```bash
   cd functions
   npm install
   cd ..
   ```

6. **アプリの起動**

   ```bash
   flutter run
   ```

## Cloud Functions のデプロイ

```bash
firebase deploy --only functions
```

## 対応プラットフォーム

- Android
- iOS
- Web

## ライセンス

MIT
