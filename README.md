# ネコペディア

猫の種類一覧を表示するFlutterアプリ

## セットアップ

### Flutter SDKのインストール

1. [Flutter公式サイト](https://docs.flutter.dev/get-started/install)からSDKをダウンロード
2. 任意の場所に展開（例: `~/development/flutter`）
3. PATHに追加:
   ```bash
   export PATH="$PATH:~/development/flutter/bin"
   ```

### プラットフォーム別の準備

**iOS:**
```bash
xcode-select --install
```

**Android:**
```bash
brew install --cask android-studio
```
初回起動時にSDKとエミュレーターをセットアップ。

### セットアップ確認

```bash
flutter doctor
```
不足があれば指示に従ってインストール。

### アプリの実行

```bash
# プロジェクトディレクトリに移動
cd nekopedia

# 依存関係をインストール
flutter pub get

# アプリを実行（シミュレーター/実機が必要）
flutter run
```

## アーキテクチャ

```
lib/
├── main.dart           # エントリーポイント
├── constants/strings.dart  # 文字列リソース
├── models/breed.dart   # データモデル
├── providers/breeds_provider.dart  # 状態管理（Riverpod AsyncNotifier）
└── screens/
    ├── home_screen.dart    # 一覧画面
    └── detail_screen.dart  # 詳細画面
```

状態管理にRiverpod、ローカルキャッシュにHiveを使用。

## こだわりポイント

- **オフライン対応**: Hiveでキャッシュし、ネットワークがなくても閲覧可能
- **ページネーション**: スクロールで続きを自動取得、全データを閲覧可能
- **ローカル検索**: 取得済みデータから種類名・原産国で絞り込み（API不要）、結果なしの場合は専用UIを表示
- **Pull-to-refresh**: 引っ張って更新
- **Scroll-to-top FAB**: 一定量スクロールするとトップへ戻るボタンを表示
- **タップ重複防止**: 連続タップによる重複遷移を防止
- **画面回転対応**: 縦横どちらでも正常に表示
- **フォントサイズ対応**: システムの文字サイズ設定に追従
- **エラーハンドリング**: ネットワーク/タイムアウト/サーバーエラーを区別して日本語表示

### 設計判断

**Hiveを選んだ理由**

SharedPreferencesより高速で、型安全なオブジェクト保存が可能。SQLiteほどの複雑さは不要なため。

**複数クラスを同一ファイルに配置**

`breeds_provider.dart`に例外クラス、State、Notifierをまとめている。理由：
- 全て「breeds」機能に密結合しており、一緒に変更される
- 小規模アプリでは1ファイルで機能全体を把握できる方が可読性が高い
- Riverpodでは State + Notifier + Provider を同一ファイルに置くのが一般的

**タップ重複防止の拡張性**

現在は各画面でフラグ管理しているが、画面数が増えた場合はmixinで共通化できる設計になっている。

**文字列リソースの一元管理**

UI文字列を`constants/strings.dart`に集約。Flutter公式の多言語対応には`flutter_localizations`+ARBファイルがあるが、今回は単一言語の小規模アプリのため、シンプルな定数クラスを採用。理由：
- セットアップが簡単（ARBファイル+コード生成が不要）
- 文字列の変更が1箇所で完結
- 将来の多言語対応時に`flutter_localizations`への移行が容易

**ローカル検索の設計判断**

検索機能はクライアントサイドフィルタリングを採用。理由：
- 使用APIにサーバーサイド検索機能がない
- 全件取得してから検索する方式は、データ量が増えた場合にスケールしない
- UIで「読み込み済みのデータを絞り込み」と明示し、ユーザーの期待値を適切に設定
- 未取得ページのデータが検索対象外となる制約は、仕様として許容

### 動作デモ

Android:

https://github.com/user-attachments/assets/f396835b-2ad0-49be-90ab-ce27f1958eb5

iOS:

https://github.com/user-attachments/assets/0be218ce-8594-4924-b5b2-49473575b955
