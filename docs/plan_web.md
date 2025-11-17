# LittleGPTracker Webアプリ化計画

## 1. プロジェクト概要

### 1.1 現在の状態
LittleGPTracker（通称 piggy tracker）は、ポータブルゲームコンソール向けに最適化された音楽トラッカーです。

**技術スタック:**
- 言語: C++
- グラフィックス: SDL 1.2
- オーディオ: SDL Audio / RTAudio / プラットフォーム固有
- アーキテクチャ: アダプターパターン（プラットフォーム抽象化）
- コア機能: 約13,000行のC++コード

**対応プラットフォーム:**
- Windows (W32)
- macOS (OSX)
- Linux (DEB/RASPI/BeagleBoard)
- ゲームコンソール (PSP, GP2X, CAANOO, DINGOO, MIYOO, BITTBOY)
- NDS

### 1.2 Webアプリ化の目的
- ブラウザから直接利用可能にする
- インストール不要でクロスプラットフォーム対応
- モバイルデバイス（タブレット、スマートフォン）での利用
- オンライン共有・コラボレーション機能の追加可能性

## 2. 技術アプローチ

### 2.1 コンパイル戦略: Emscripten + WebAssembly

**選択理由:**
- C++コードをそのままWebAssemblyにコンパイル可能
- SDLに対応（SDL1.2およびSDL2）
- 既存のコードベースを最大限活用できる
- パフォーマンスが良好

**実装方針:**
```
C++ Source Code
    ↓
Emscripten (emcc)
    ↓
WebAssembly (.wasm) + JavaScript Glue Code
    ↓
Web Browser
```

### 2.2 コンポーネント別対応戦略

#### 2.2.1 グラフィックス (SDL GUI)
**現状:** SDL 1.2ベースのGUI実装 (`sources/Adapters/SDL/GUI/`)

**Web対応:**
1. **オプションA: SDL2への移行 (推奨)**
   - Emscriptenは SDL2を完全サポート
   - HTML5 Canvas APIに自動マッピング
   - より良いパフォーマンスとモダンな機能

2. **オプションB: SDL1.2互換レイヤー**
   - EmscriptenのSDL1.2互換レイヤー使用
   - コード変更最小限
   - 一部機能制限あり

**推奨アプローチ:**
- SDL2へ段階的移行
- 新しいWebアダプター作成: `sources/Adapters/Web/GUI/`

#### 2.2.2 オーディオ
**現状:**
- SDL Audio (`sources/Adapters/SDL/Audio/`)
- RTAudio (`sources/Adapters/RTAudio/`)
- プラットフォーム固有実装

**Web対応:**
1. Emscripten SDL2 Audioを使用（内部的にWeb Audio APIを利用）
2. または、Web Audio API直接利用の新アダプター作成

**検討事項:**
- レイテンシー管理（Web Audio APIの制限）
- サンプルレート: 44.1kHz対応確認
- AudioWorkletの活用検討（低レイテンシー）

**推奨実装:**
```cpp
// sources/Adapters/Web/Audio/WebAudioDriver.h
class WebAudioDriver : public AudioOutDriver {
    // Web Audio API wrapper implementation
};
```

#### 2.2.3 ファイルシステム
**現状:**
- Unix FileSystem (`sources/Adapters/Unix/FileSystem/`)
- プラットフォーム固有実装

**Web対応:**
Emscriptenの仮想ファイルシステムを使用:

1. **MEMFS (Memory File System)**
   - メモリ上に仮想ファイルシステム
   - 高速だがセッション終了で消失

2. **IDBFS (IndexedDB File System)**
   - ブラウザのIndexedDBに永続保存
   - プロジェクトの保存に最適

3. **WORKERFS**
   - Web Workerから File/Blob アクセス

**推奨構成:**
- サンプルライブラリ: 起動時にMEMFSへロード（プリロードファイル）
- プロジェクトデータ: IDBFS（永続化）
- Import/Export: File System Access API または File API

**実装例:**
```javascript
// Emscripten設定
Module = {
  preRun: [function() {
    // MEMFSにサンプルライブラリマウント
    FS.mkdir('/lgpt');
    FS.mkdir('/SampleLib');

    // IDBFSをプロジェクトディレクトリにマウント
    FS.mount(IDBFS, {}, '/lgpt');
    FS.syncfs(true, function (err) {
      // 起動
    });
  }]
};
```

#### 2.2.4 MIDI
**現状:**
- RTMidi (`sources/Adapters/RTMidi/`)
- プラットフォーム固有MIDI実装
- MIDI In/Out対応

**Web対応:**
Web MIDI APIを使用した新アダプター作成

**実装:**
```cpp
// sources/Adapters/Web/Midi/WebMidiService.h
class WebMidiService : public MidiService {
    // Web MIDI API wrapper
    // EM_ASM_を使用してJavaScript側と連携
};
```

**注意点:**
- Web MIDI APIはHTTPSまたはlocalhostでのみ動作
- ユーザー権限要求が必要

#### 2.2.5 入力
**現状:**
- SDL Event handling
- キーボード、ジョイスティック対応

**Web対応:**
1. **キーボード:** SDL2経由で自動対応
2. **ゲームパッド:** Gamepad API（SDL2でサポート）
3. **タッチ:** 新規実装が必要

**タッチ対応:**
```cpp
// sources/Adapters/Web/Input/WebTouchInput.h
// バーチャルパッド実装
// - 画面上にボタン表示
// - タッチイベントをゲームパッドイベントに変換
```

#### 2.2.6 タイマー
**現状:** SDL Timer (`sources/Adapters/SDL/Timer/`)

**Web対応:**
- SDL2のタイマーがEmscriptenでサポート済み
- requestAnimationFrameベースの実装に自動変換

## 3. 実装ステップ

### フェーズ1: 基本的なWeb移植（1-2ヶ月）

#### ステップ1.1: 開発環境構築
- [ ] Emscripten SDKインストール・設定
- [ ] WebAssemblyビルドシステム作成
  - 新規Makefile: `projects/Makefile.WEB`
  - CMake設定追加（推奨）
- [ ] 基本的なビルド確認

#### ステップ1.2: SDL2への移行
- [ ] SDL2互換レイヤーの調査
- [ ] 既存SDLコードのSDL2対応
  - `SDLGUIWindowImp`: SDL2 APIへ更新
  - イベント処理の更新
  - サーフェス/テクスチャ処理の更新
- [ ] ローカルでのSDL2ビルド・テスト

#### ステップ1.3: 基本的なEmscriptenビルド
- [ ] Webアダプターディレクトリ作成: `sources/Adapters/Web/`
- [ ] WebMain実装
  ```cpp
  // sources/Adapters/Web/Main/WebMain.cpp
  #include <emscripten.h>

  void main_loop() {
      // メインループ処理
  }

  int main(int argc, char *argv[]) {
      // 初期化
      emscripten_set_main_loop(main_loop, 0, 1);
  }
  ```
- [ ] 基本的なHTML/JSラッパー作成
- [ ] ローカルサーバーで動作確認

#### ステップ1.4: オーディオ統合
- [ ] Emscripten SDL2 Audioでの動作確認
- [ ] レイテンシー測定・調整
- [ ] サンプル再生テスト

#### ステップ1.5: ファイルシステム統合
- [ ] MEMFS基本実装
- [ ] サンプルファイルのプリロード
- [ ] プロジェクト読み込みテスト

### フェーズ2: 機能完成（1-2ヶ月）

#### ステップ2.1: ファイル永続化
- [ ] IDBFS統合
- [ ] プロジェクト保存/読み込み実装
- [ ] 自動セーブ機能

#### ステップ2.2: ファイルImport/Export
- [ ] サンプルインポート（File APIまたはDrag & Drop）
- [ ] プロジェクトエクスポート（ダウンロード）
- [ ] プロジェクトインポート（アップロード）

#### ステップ2.3: MIDI対応
- [ ] Web MIDI APIアダプター実装
- [ ] MIDI In/Out動作確認
- [ ] 権限リクエストUI

#### ステップ2.4: タッチ/モバイル対応
- [ ] バーチャルパッド実装
- [ ] タッチイベント処理
- [ ] レスポンシブレイアウト
- [ ] モバイルブラウザテスト

### フェーズ3: 最適化とUI改善（1ヶ月）

#### ステップ3.1: パフォーマンス最適化
- [ ] WebAssemblyビルド最適化（-O3, --closure 1）
- [ ] ファイルサイズ削減
- [ ] 起動時間短縮
- [ ] メモリ使用量最適化

#### ステップ3.2: ユーザー体験向上
- [ ] ローディング画面
- [ ] プログレスインジケーター
- [ ] エラーハンドリング改善
- [ ] オンラインヘルプ統合

#### ステップ3.3: PWA対応（オプション）
- [ ] Service Worker実装
- [ ] オフライン動作
- [ ] アプリアイコン・マニフェスト
- [ ] インストール可能化

### フェーズ4: 拡張機能（追加機能）

#### ステップ4.1: クラウド統合
- [ ] プロジェクトクラウド保存
- [ ] サンプルライブラリオンライン化
- [ ] プロジェクト共有機能

#### ステップ4.2: コラボレーション
- [ ] リアルタイム共同編集（WebRTC/WebSocket）
- [ ] コメント機能
- [ ] バージョン管理

## 4. ビルドシステム

### 4.1 Makefile.WEB
```makefile
# projects/Makefile.WEB
PLATFORM := WEB

CC := emcc
CXX := em++

WEBDIRS := ../sources/Adapters/Web/Main \
           ../sources/Adapters/Web/FileSystem \
           ../sources/Adapters/Web/System \
           ../sources/Adapters/SDL/Timer \
           ../sources/Adapters/SDL/GUI \
           ../sources/Adapters/SDL/Audio

WEBFILES := WebMain.o \
            WebFileSystem.o \
            WebSystem.o \
            SDLTimer.o \
            SDLGUIWindowImp.o \
            SDLEventManager.o \
            SDLAudioDriver.o \
            GUIFactory.o

CXXFLAGS := -O3 \
            -s USE_SDL=2 \
            -s USE_SDL_MIXER=2 \
            -s ALLOW_MEMORY_GROWTH=1 \
            -s EXPORTED_FUNCTIONS='["_main"]' \
            -s EXPORTED_RUNTIME_METHODS='["ccall","cwrap"]' \
            --preload-file ../SampleLib@/SampleLib

LDFLAGS := -s WASM=1 \
           -s TOTAL_MEMORY=67108864 \
           --shell-file ../resources/web/shell.html

TARGET := lgpt.html

include Makefile
```

### 4.2 CMake設定（推奨）
```cmake
# CMakeLists.txt
if(EMSCRIPTEN)
    set(CMAKE_EXECUTABLE_SUFFIX ".html")

    set_target_properties(lgpt PROPERTIES
        LINK_FLAGS "\
            -s USE_SDL=2 \
            -s ALLOW_MEMORY_GROWTH=1 \
            -s WASM=1 \
            --preload-file ${CMAKE_SOURCE_DIR}/SampleLib@/SampleLib \
            --shell-file ${CMAKE_SOURCE_DIR}/resources/web/shell.html"
    )
endif()
```

## 5. Webインターフェース設計

### 5.1 HTMLシェル構造
```html
<!DOCTYPE html>
<html lang="ja">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>LittleGPTracker Web</title>
    <style>
        body {
            margin: 0;
            background: #000;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
        }
        #canvas {
            border: 1px solid #333;
        }
        #controls {
            position: fixed;
            bottom: 20px;
        }
    </style>
</head>
<body>
    <canvas id="canvas"></canvas>
    <div id="controls">
        <!-- ファイル操作ボタン等 -->
    </div>
    <div id="virtual-pad" class="mobile-only">
        <!-- バーチャルパッド -->
    </div>
    <script src="lgpt.js"></script>
</body>
</html>
```

### 5.2 UIコントロール
- ファイルアップロード（サンプル、プロジェクト）
- ファイルダウンロード（プロジェクト、レンダリング）
- フルスクリーンボタン
- MIDI設定パネル
- キーボードショートカットヘルプ

### 5.3 バーチャルパッド（モバイル用）
```
+---------------------------+
|  [↑]                      |
|[←][→]  [A] [B]           |
|  [↓]    [START]  [SELECT]|
|         [LT]     [RT]     |
+---------------------------+
```

## 6. 技術的課題と対策

### 6.1 パフォーマンス
**課題:**
- WebAssemblyのオーバーヘッド
- ブラウザのオーディオレイテンシー

**対策:**
- 最適化フラグの使用（-O3）
- AudioWorkletの活用
- SharedArrayBufferの検討（クロスオリジン分離必要）

### 6.2 ファイルサイズ
**課題:**
- WebAssemblyファイルが大きくなる可能性
- サンプルライブラリの容量

**対策:**
- 不要なコードの除外
- サンプルのオンデマンドロード
- Brotli圧縮
- CDN活用

### 6.3 互換性
**課題:**
- ブラウザ間の差異
- モバイルブラウザの制限

**対策:**
- 主要ブラウザでのテスト（Chrome, Firefox, Safari, Edge）
- ポリフィルの使用
- 機能検出とグレースフルデグレーデーション

### 6.4 セキュリティ
**課題:**
- HTTPS必須（MIDI, SharedArrayBuffer等）
- CORS制限

**対策:**
- HTTPS環境でのデプロイ
- 適切なCORSヘッダー設定
- Content Security Policy設定

## 7. 開発環境

### 7.1 必要なツール
```bash
# Emscripten SDKインストール
git clone https://github.com/emscripten-core/emsdk.git
cd emsdk
./emsdk install latest
./emsdk activate latest
source ./emsdk_env.sh
```

### 7.2 ビルドコマンド
```bash
cd projects
make -f Makefile.WEB

# または
mkdir build-web
cd build-web
emcmake cmake ..
emmake make
```

### 7.3 ローカルサーバー
```bash
# Python
python -m http.server 8000

# Node.js
npx http-server -p 8000

# Emscriptenのサーバー
emrun --port 8000 lgpt.html
```

## 8. テスト計画

### 8.1 機能テスト
- [ ] プロジェクト作成・保存・読み込み
- [ ] サンプルインポート・再生
- [ ] 全画面遷移（Song, Chain, Phrase, Instrument, Table, Groove, Project）
- [ ] 各種コマンド動作
- [ ] エフェクト処理
- [ ] レンダリング機能

### 8.2 パフォーマンステスト
- [ ] CPU使用率（目標: <50%）
- [ ] オーディオレイテンシー（目標: <20ms）
- [ ] メモリ使用量（目標: <512MB）
- [ ] 起動時間（目標: <5秒）

### 8.3 互換性テスト
- [ ] Chrome (desktop/Android)
- [ ] Firefox (desktop/Android)
- [ ] Safari (desktop/iOS)
- [ ] Edge (desktop)

### 8.4 デバイステスト
- [ ] Windows PC
- [ ] Mac
- [ ] Linux
- [ ] iPad
- [ ] Android タブレット
- [ ] iPhone
- [ ] Android スマートフォン

## 9. デプロイメント

### 9.1 静的ホスティング
**推奨サービス:**
- GitHub Pages（無料、HTTPS）
- Netlify（無料プラン、CI/CD）
- Vercel（無料プラン、高速）
- Cloudflare Pages（無料、CDN統合）

### 9.2 デプロイ手順例（GitHub Pages）
```bash
# ビルド
make -f Makefile.WEB

# gh-pagesブランチにデプロイ
git checkout -b gh-pages
cp lgpt.* docs/
git add docs/
git commit -m "Deploy web version"
git push origin gh-pages
```

### 9.3 CI/CD設定例（GitHub Actions）
```yaml
# .github/workflows/build-web.yml
name: Build Web Version
on: [push]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Setup Emscripten
        uses: mymindstorm/setup-emsdk@v11
      - name: Build
        run: |
          cd projects
          make -f Makefile.WEB
      - name: Deploy to GitHub Pages
        uses: peaceiris/actions-gh-pages@v3
        with:
          github_token: ${{ secrets.GITHUB_TOKEN }}
          publish_dir: ./projects
```

## 10. ドキュメント更新

- [ ] README.mdにWeb版の説明追加
- [ ] ビルド手順ドキュメント
- [ ] Webブラウザ要件
- [ ] トラブルシューティングガイド
- [ ] モバイル使用ガイド

## 11. リスクとマイルストーン

### 11.1 主要リスク
1. **SDL1.2→SDL2移行の複雑さ** (中リスク)
   - 軽減策: 段階的移行、テストカバレッジ強化

2. **オーディオレイテンシー問題** (高リスク)
   - 軽減策: 早期プロトタイプ、代替案検討

3. **ファイルサイズ肥大化** (中リスク)
   - 軽減策: 最適化、遅延ロード、CDN利用

4. **モバイル入力UI** (中リスク)
   - 軽減策: ユーザーテスト、段階的改善

### 11.2 マイルストーン

**M1: プロトタイプ (1ヶ月)**
- 基本的なEmscriptenビルド成功
- 画面表示確認
- 簡単なオーディオ再生

**M2: アルファ版 (2ヶ月)**
- 主要機能動作
- ファイル保存/読み込み
- キーボード操作

**M3: ベータ版 (3ヶ月)**
- 全機能実装
- モバイル対応
- パフォーマンス最適化

**M4: リリース (4ヶ月)**
- 安定版
- ドキュメント完備
- 公開デプロイ

## 12. 今後の展望

### 12.1 短期（6ヶ月以内）
- 基本的なWebアプリ完成
- デスクトップと同等の機能
- モバイルでの基本操作

### 12.2 中期（1年以内）
- PWA対応
- オフライン機能
- クラウド同期

### 12.3 長期（1年以降）
- コラボレーション機能
- ソーシャル機能（作品共有）
- プラグインシステム
- AIアシスト機能（サンプル生成、パターン提案など）

## 13. 参考リソース

### 13.1 技術ドキュメント
- Emscripten: https://emscripten.org/docs/
- WebAssembly: https://webassembly.org/
- SDL2: https://wiki.libsdl.org/
- Web Audio API: https://developer.mozilla.org/en-US/docs/Web/API/Web_Audio_API
- Web MIDI API: https://developer.mozilla.org/en-US/docs/Web/API/Web_MIDI_API
- IndexedDB: https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API

### 13.2 参考プロジェクト
- DOSBox Emscripten: https://github.com/dreamlayers/em-dosbox
- ScummVM Web: https://github.com/scummvm/scummvm-web
- Pygame to Web: https://github.com/pygame-web/pygame-web

### 13.3 コミュニティ
- LittleGPTracker公式: http://www.littlegptracker.com/
- Emscripten Discord/Forum
- WebAssembly Community Group

---

**最終更新:** 2025-11-17
**作成者:** AI Assistant
**ステータス:** 計画段階
