# SDL3移行計画 - LittleGPTracker

## 概要

本ドキュメントは、LittleGPTrackerをSDL 1.2.13からSDL3へ直接移行するための計画を記述します。

### 現状
- **現在のバージョン**: SDL 1.2.13（バンドル版）
- **SDL_image**: 1.2
- **対象プラットフォーム**: Linux/DEB, Windows, PSP, GP2X, DINGOO, CAANOO, BITTBOY, MIYOO, Raspberry Pi等

### 使用中のSDLサブシステム
- `SDL_INIT_VIDEO` - グラフィックス/ウィンドウ描画
- `SDL_INIT_JOYSTICK` - ジョイスティック/ゲームパッド入力
- `SDL_INIT_TIMER` - タイマーコールバック
- `SDL_INIT_EVENTTHREAD` - 一部プラットフォームでのイベントスレッド
- オーディオ - `SDL_OpenAudio()`経由（`SDL_INIT_AUDIO`フラグなし）

---

## SDL3の主な変更点

### 1. 初期化とシャットダウン
- `SDL_Init()` / `SDL_Quit()` は基本的に同じAPIだが、サブシステムフラグの名称変更
- `SDL_INIT_VIDEO` → `SDL_INIT_VIDEO` (変更なし)
- `SDL_INIT_TIMER` → `SDL_INIT_TIMER` (変更なし)
- `SDL_INIT_JOYSTICK` → `SDL_INIT_JOYSTICK` (変更なし)
- `SDL_INIT_EVENTTHREAD` → SDL3では削除（不要）

### 2. ビデオ/グラフィックス
SDL3では、ウィンドウとサーフェス/レンダラーの概念が明確に分離：

**SDL 1.2の方式:**
```cpp
SDL_Surface *screen = SDL_SetVideoMode(width, height, bpp, flags);
```

**SDL3での方式（2つのアプローチ）:**

#### アプローチA: ソフトウェアレンダリング（SDL_Surface）
```cpp
SDL_Window *window = SDL_CreateWindow(title, width, height, flags);
SDL_Surface *surface = SDL_GetWindowSurface(window);
// 描画後
SDL_UpdateWindowSurface(window);
```

#### アプローチB: ハードウェアレンダリング（SDL_Renderer）
```cpp
SDL_Window *window = SDL_CreateWindow(title, width, height, flags);
SDL_Renderer *renderer = SDL_CreateRenderer(window, NULL);
SDL_Texture *texture = SDL_CreateTexture(renderer, ...);
```

**推奨**: LittleGPTrackerの現在の実装（ピクセル直接操作、Surface使用）から、**アプローチA（ソフトウェアレンダリング）を採用**。

### 3. イベント処理
- イベント処理のコアAPIは互換性が高い
- `SDL_WaitEvent()`, `SDL_PollEvent()` は同じ
- キーコードの名称変更: `SDLK_*` → `SDLK_*` (ほぼ同じだが一部変更)
- `SDL_EnableUNICODE()` → 削除（SDL3はデフォルトでUTF-8テキスト入力をサポート）

**変更が必要な箇所:**
- `SDL_KEYDOWN` / `SDL_KEYUP` - イベント構造体のフィールド名が変更
- `SDL_Event.key.keysym.unicode` → `SDL_EVENT_TEXT_INPUT`イベントを使用

### 4. ジョイスティック/ゲームパッド
SDL3では、ジョイスティックAPIは維持されつつ、新しいGamepad APIが推奨：

**SDL 1.2 Joystick API:**
```cpp
SDL_Joystick *joy = SDL_JoystickOpen(index);
SDL_JoystickNumButtons(joy);
SDL_JoystickGetButton(joy, button);
```

**SDL3での選択肢:**
- 既存のJoystick APIはほぼ互換（関数名の変更あり）
- 新Gamepad APIの採用を推奨（Xbox/PS互換マッピング）

**推奨**: 段階的に移行。まずは既存Joystick APIの互換を維持し、後にGamepad APIを追加。

### 5. オーディオ
**SDL3の最大の変更点**。コールバックベースからストリームベースAPIへ：

**SDL 1.2の方式:**
```cpp
SDL_AudioSpec spec;
spec.freq = 44100;
spec.format = AUDIO_S16SYS;
spec.channels = 2;
spec.callback = audio_callback;
SDL_OpenAudio(&spec, NULL);
SDL_PauseAudio(0);
```

**SDL3での方式:**
```cpp
SDL_AudioSpec spec = { SDL_AUDIO_S16, 2, 44100 };
SDL_AudioStream *stream = SDL_OpenAudioDeviceStream(
    SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, NULL, NULL);
// データを書き込む
SDL_PutAudioStreamData(stream, buffer, buffer_size);
```

**互換性レイヤー**: SDL3にはコールバックAPIの互換サポートあり（`SDL_OpenAudioDevice()`でコールバック指定可能）。

**推奨**: 初期移行時は互換コールバックAPIを使用し、後にストリームAPIへ移行。

### 6. タイマー
- `SDL_AddTimer()` / `SDL_RemoveTimer()` は**ほぼ互換**
- `SDL_GetTicks()` → `SDL_GetTicks()` (同じ)
- `SDL_Delay()` → `SDL_Delay()` (同じ)

**変更点**: タイマーコールバックの戻り値の型が変更される可能性あり（詳細はSDL3ドキュメント参照）。

### 7. その他の変更
- `SDL_WM_SetIcon()` → `SDL_SetWindowIcon()`
- `SDL_ShowCursor()` → `SDL_ShowCursor()` (互換性あり)
- `SDL_FillRect()` → `SDL_FillSurfaceRect()`
- `SDL_UpdateRects()` → `SDL_UpdateWindowSurfaceRects()`
- `SDL_Flip()` → `SDL_UpdateWindowSurface()`

---

## 移行戦略

### フェーズ0: 準備（事前調査）
**目的**: SDL3の互換性と依存関係を確認

1. **SDL3ライブラリの入手**
   - SDL3のソースコードまたはバイナリを取得
   - 各プラットフォーム（Linux, Windows, 組み込み）でのビルド可能性を確認

2. **依存ライブラリの確認**
   - SDL_image 3.0の入手（現在1.2を使用）
   - SDL_mixer 3.0の入手（MIYOO/BITTBOYで使用）

3. **プラットフォーム互換性調査**
   - デスクトップ（Linux/Windows）: SDL3公式サポートあり
   - 組み込み（PSP, GP2X, DINGOO等）: クロスコンパイル環境の確認
   - **リスク**: 古いハンドヘルドプラットフォームでのSDL3サポートが未確認

**成果物**:
- SDL3互換性レポート
- プラットフォーム別のSDL3ビルド手順

**期間**: 1-2週間

---

### フェーズ1: ビルドシステムの更新
**目的**: SDL3ライブラリへのリンクを確立

1. **Makefileの更新**
   - 各プラットフォームのMakefileを編集
   - `sdl-config` → `sdl3-config`
   - `-lSDL` → `-lSDL3`
   - SDL_imageも `-lSDL3_image` へ更新

2. **Visual Studioプロジェクトの更新**
   - `lgpt.vcproj` / `lgpt.vcxproj` のSDL参照をSDL3へ変更

3. **バンドルSDLの置き換え**
   - `sources/Externals/SDL/` のSDL 1.2.13をSDL3へ置き換え
   - または、システムインストール版SDL3を使用するよう変更

**成果物**:
- 更新されたMakefile群（全プラットフォーム）
- 更新されたVSプロジェクトファイル

**期間**: 1週間

---

### フェーズ2: コアSDLアダプターの移行
**目的**: SDL APIの変更に対応したコード修正

#### 2-1. 初期化/シャットダウン（`*System.cpp`, `*main.cpp`）

**対象ファイル**:
- `sources/Adapters/SDL/System/DEBSystem.cpp`
- `sources/Adapters/SDL/System/WSDLSystem.cpp`
- `sources/Adapters/SDL/System/PSPSystem.cpp`
- その他全プラットフォームの`*System.cpp`

**変更内容**:
```cpp
// Before (SDL 1.2)
SDL_Init(SDL_INIT_VIDEO | SDL_INIT_JOYSTICK | SDL_INIT_TIMER);
SDL_EnableUNICODE(1);
SDL_ShowCursor(SDL_DISABLE);

// After (SDL3)
SDL_Init(SDL_INIT_VIDEO | SDL_INIT_JOYSTICK | SDL_INIT_TIMER);
// SDL_EnableUNICODE は不要（SDL3はデフォルトでUTF-8）
SDL_ShowCursor();
SDL_SetHint(SDL_HINT_QUIT_ON_LAST_WINDOW_CLOSE, "1");
```

**注意事項**:
- `SDL_INIT_EVENTTHREAD` の削除（SDL3では不要）
- `atexit(SDL_Quit)` はそのまま使用可能

#### 2-2. ビデオ/グラフィックス（`SDLGUIWindowImp.cpp/h`）

**対象ファイル**:
- `sources/Adapters/SDL/GUI/SDLGUIWindowImp.cpp`
- `sources/Adapters/SDL/GUI/SDLGUIWindowImp.h`

**変更内容**:

**ヘッダーファイル（SDLGUIWindowImp.h）**:
```cpp
// Before
SDL_Surface *surface_;

// After
SDL_Window *window_;
SDL_Surface *surface_;
```

**初期化コード**:
```cpp
// Before (SDL 1.2)
surface_ = SDL_SetVideoMode(w_, h_, 16, flags);

// After (SDL3)
Uint32 window_flags = 0;
if (fullscreen) window_flags |= SDL_WINDOW_FULLSCREEN;

window_ = SDL_CreateWindow(
    "Little GP Tracker",
    w_, h_,
    window_flags
);
surface_ = SDL_GetWindowSurface(window_);
```

**描画更新**:
```cpp
// Before
SDL_Flip(surface_);
SDL_UpdateRects(surface_, count, rects);

// After
SDL_UpdateWindowSurface(window_);
SDL_UpdateWindowSurfaceRects(window_, rects, count);
```

**その他のAPI変更**:
```cpp
// SDL_WM_SetIcon() → SDL_SetWindowIcon()
SDL_Surface *icon = SDL_LoadBMP("icon.bmp");
SDL_SetWindowIcon(window_, icon);
SDL_DestroySurface(icon);

// SDL_FillRect() → SDL_FillSurfaceRect()
SDL_FillSurfaceRect(surface_, &rect, color);
```

**注意事項**:
- `SDL_CreateRGBSurface()` → `SDL_CreateSurface()` (引数順序変更)
- `SDL_FreeSurface()` → `SDL_DestroySurface()`
- ピクセルフォーマットの指定方法が変更（`SDL_PixelFormat`の構造変更）

#### 2-3. イベント処理（`SDLEventManager.cpp`）

**対象ファイル**:
- `sources/Adapters/SDL/GUI/SDLEventManager.cpp`

**変更内容**:

**イベントタイプ**:
```cpp
// SDL3ではイベント名が変更される可能性あり（確認必要）
// 基本的に互換性は高い
SDL_EVENT_KEY_DOWN  // (SDL_KEYDOWN)
SDL_EVENT_KEY_UP    // (SDL_KEYUP)
SDL_EVENT_QUIT      // (SDL_QUIT)
```

**キーイベント処理**:
```cpp
// Before (SDL 1.2) - Unicode文字
if (event.type == SDL_KEYDOWN) {
    Uint16 unicode = event.key.keysym.unicode;
}

// After (SDL3) - テキスト入力イベント
if (event.type == SDL_EVENT_TEXT_INPUT) {
    const char *text = event.text.text; // UTF-8文字列
}
```

**ジョイスティックイベント**:
```cpp
// イベント名の確認が必要（SDL3ドキュメント参照）
// SDL_JOYBUTTONDOWN → SDL_EVENT_JOYSTICK_BUTTON_DOWN など
```

**注意事項**:
- `SDL_WaitEvent()`, `SDL_PollEvent()` は互換性あり
- キーコード定数の変更を確認（`SDLK_*`）
- ジョイスティックインスタンスIDの扱いが変更される可能性

#### 2-4. オーディオ（`SDLAudioDriver.cpp`）

**対象ファイル**:
- `sources/Adapters/SDL/Audio/SDLAudioDriver.cpp`
- `sources/Adapters/SDL/Audio/SDLAudioDriver.h`

**段階的アプローチ**:

**ステップ1: 互換コールバックAPIを使用（推奨初期移行）**
```cpp
// SDL3でもコールバックAPIをサポート
SDL_AudioSpec spec;
spec.freq = 44100;
spec.format = SDL_AUDIO_S16;  // SDL_AUDIO_S16SYS → SDL_AUDIO_S16
spec.channels = 2;

SDL_AudioDeviceID device = SDL_OpenAudioDevice(
    SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK,
    &spec
);

// コールバック関数は別途SDL_BindAudioStreamなどで設定
```

**ステップ2: ストリームAPIへの移行（将来的）**
```cpp
SDL_AudioStream *stream = SDL_OpenAudioDeviceStream(
    SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK,
    &spec,
    NULL,
    NULL
);

// オーディオループ内で
SDL_PutAudioStreamData(stream, buffer, buffer_size);
```

**注意事項**:
- `SDL_PauseAudio()` → `SDL_PauseAudioDevice(device)`
- `SDL_CloseAudio()` → `SDL_CloseAudioDevice(device)`
- コールバック方式からストリーム方式への移行は大きな変更
- **推奨**: まずは互換API、動作確認後にストリームへ移行

#### 2-5. タイマー（`SDLTimer.cpp`）

**対象ファイル**:
- `sources/Adapters/SDL/Timer/SDLTimer.cpp`

**変更内容**:
```cpp
// SDL_AddTimer() / SDL_RemoveTimer() はほぼ互換
// ただし、戻り値の型やコールバックシグネチャを確認

// Before
SDL_TimerID timer = SDL_AddTimer(interval, callback, param);

// After (SDL3)
SDL_TimerID timer = SDL_AddTimer(interval, callback, param);
// API互換性が高いため、変更不要の可能性
```

**注意事項**:
- コールバック関数のシグネチャ変更を確認
- SDL3ドキュメントで詳細を確認

**成果物**:
- 更新された全SDLアダプターファイル
- コンパイル可能な状態

**期間**: 3-4週間

---

### フェーズ3: プラットフォーム固有コードの対応
**目的**: 各プラットフォームでの動作確認と修正

#### 3-1. デスクトップ（Linux/Windows）
- SDL3の公式サポートあり、優先的に対応
- テスト環境でのビルドと動作確認
- DirectX/X11との互換性確認

**対象ファイル**:
- `sources/Adapters/SDL/System/DEBSystem.cpp`
- `sources/Adapters/SDL/System/WSDLSystem.cpp`

#### 3-2. 組み込み/ハンドヘルド
**課題**: 古いプラットフォームでのSDL3サポートが不明確

**プラットフォーム別対応**:
- **PSP**: SDL3のPSPサポートを確認（コミュニティビルドの可能性）
- **GP2X/DINGOO/CAANOO**: SDL3への移植が必要な可能性
- **BITTBOY/MIYOO**: 比較的新しいため、SDL3対応の可能性あり
- **Raspberry Pi**: SDL3公式サポートあり

**対応方針**:
1. デスクトップで完全動作を確認
2. 各プラットフォームで順次テスト
3. SDL3未対応の場合、SDL2への段階的移行も検討（ただし詳細は省略）

**成果物**:
- プラットフォーム別動作確認レポート
- 未対応プラットフォームの代替案

**期間**: 2-4週間（プラットフォーム数に依存）

---

### フェーズ4: テストと最適化
**目的**: 全機能の動作確認とパフォーマンス調整

1. **機能テスト**
   - グラフィックス表示（全解像度/カラーモード）
   - キーボード入力（Unicode文字含む）
   - ジョイスティック/ゲームパッド入力
   - オーディオ再生（レイテンシ確認）
   - タイマー精度

2. **パフォーマンステスト**
   - フレームレート測定
   - オーディオバッファリング最適化
   - メモリ使用量の確認

3. **リグレッションテスト**
   - 既存の楽曲ファイルの読み込み/再生
   - UI操作の互換性
   - セーブ/ロード機能

**成果物**:
- テストレポート
- パフォーマンスベンチマーク
- バグ修正パッチ

**期間**: 2-3週間

---

### フェーズ5: ドキュメントとリリース
**目的**: 移行完了とリリース準備

1. **ドキュメント更新**
   - README.mdのSDL3依存関係の記載
   - ビルド手順の更新（各プラットフォーム）
   - CHANGELOG.mdへの移行履歴追加

2. **リリースノート作成**
   - SDL3移行の告知
   - 既知の問題の記載
   - プラットフォーム別の注意事項

**成果物**:
- 更新されたドキュメント
- リリースパッケージ

**期間**: 1週間

---

## 想定される課題とリスク

### 高リスク項目

#### 1. オーディオAPI の大幅変更
**問題**: SDL3のオーディオAPIはコールバックからストリームへ大幅変更

**緩和策**:
- SDL3の互換コールバックAPIを初期利用
- 段階的にストリームAPIへ移行
- 既存のバッファリングロジックを再利用

#### 2. 組み込みプラットフォームのサポート
**問題**: 古いハンドヘルド（GP2X, DINGOO等）でのSDL3対応が不明

**緩和策**:
- デスクトッププラットフォームを優先
- コミュニティビルドのSDL3を探す
- 最悪の場合、SDL2への段階的移行を検討（詳細は別途）

#### 3. ビデオモードの互換性
**問題**: `SDL_SetVideoMode()`の単純なWindow/Surface分離により、既存コードの大幅な書き換えが必要

**緩和策**:
- ソフトウェアレンダリング（SDL_Surface）を維持
- 段階的にレンダラーAPIへ移行するオプションを残す

### 中リスク項目

#### 4. イベント処理の変更
**問題**: Unicode文字入力がテキストイベントへ分離

**緩和策**:
- テキスト入力用の新しいイベントハンドラ追加
- 既存のキーイベント処理を並行して維持

#### 5. ジョイスティックAPIの変更
**問題**: Gamepad APIへの移行が推奨されるが、既存の柔軟なマッピングとの兼ね合い

**緩和策**:
- Joystick APIの互換性を優先
- Gamepad APIは後で追加機能として実装

### 低リスク項目

#### 6. タイマーAPI
**影響**: ほぼ互換性あり、軽微な変更のみ

#### 7. 初期化/シャットダウン
**影響**: APIがほぼ同じ、変更は最小限

---

## 代替案: SDL2経由での段階的移行

**注**: ユーザーの要望により、SDL2移行の詳細は省略しますが、SDL3直接移行が困難な場合の選択肢として記載します。

別プロジェクトでSDL2への部分的移行が完了している場合、以下の2段階アプローチも可能：
1. **第1段階**: SDL 1.2 → SDL2（既存プロジェクトの成果を統合）
2. **第2段階**: SDL2 → SDL3（APIの変更は比較的小さい）

**SDL2 → SDL3の利点**:
- イベントAPIがほぼ互換
- Window/Renderer概念が共通
- オーディオAPIの変更は同様に発生

**推奨**: 可能であれば、SDL3への直接移行を優先。組み込みプラットフォームで問題が発生した場合にSDL2を検討。

---

## 見積もりと工数

| フェーズ | 期間 | 工数（人日） | 備考 |
|---------|------|-------------|------|
| フェーズ0: 準備 | 1-2週間 | 5-10日 | SDL3入手と互換性調査 |
| フェーズ1: ビルドシステム | 1週間 | 3-5日 | Makefile/VSプロジェクト更新 |
| フェーズ2: コアアダプター | 3-4週間 | 15-20日 | SDL API変更対応 |
| フェーズ3: プラットフォーム対応 | 2-4週間 | 10-20日 | プラットフォーム数に依存 |
| フェーズ4: テストと最適化 | 2-3週間 | 10-15日 | 全機能テスト |
| フェーズ5: ドキュメント | 1週間 | 3-5日 | リリース準備 |
| **合計** | **10-15週間** | **46-75日** | 約2.5-4ヶ月 |

**前提条件**:
- 1人のフルタイム開発者を想定
- SDL3の公式ドキュメントが充実していること
- 組み込みプラットフォームでの重大な問題が発生しないこと

---

## 成功基準

移行が成功したと判断する基準：

1. **機能的要件**
   - 全プラットフォームでコンパイル可能
   - デスクトップ（Linux/Windows）で完全動作
   - 最低3つの組み込みプラットフォームで動作
   - グラフィックス、オーディオ、入力が正常動作

2. **性能要件**
   - SDL 1.2版と同等以上のフレームレート
   - オーディオレイテンシが許容範囲（50ms以下）
   - メモリ使用量が10%以上増加しない

3. **互換性要件**
   - 既存の楽曲ファイルが読み込める
   - キー/ジョイスティックマッピングが機能
   - セーブデータに互換性がある

---

## 推奨実装順序

SDL3への直接移行を実施する場合、以下の順序を推奨：

1. **デスクトップ環境での検証** (Linux/Windows)
   - SDL3ライブラリのインストール
   - ビルドシステムの更新
   - コアアダプターの移行
   - 動作確認

2. **コアSDL機能の移行**
   - ビデオ/グラフィックス → 最初に対応（視覚的フィードバック）
   - イベント処理 → 入力動作確認
   - オーディオ → 互換コールバックAPIで移行
   - タイマー → 変更が少ない

3. **プラットフォーム展開**
   - Raspberry Pi → SDL3公式サポートあり
   - 新しいハンドヘルド（MIYOO/BITTBOY） → コミュニティサポート期待
   - 古いハンドヘルド（GP2X/DINGOO） → 最後に対応

4. **最適化とポリッシュ**
   - パフォーマンスチューニング
   - バグ修正
   - ドキュメント整備

---

## 参考資料

### SDL3公式ドキュメント
- SDL3 Migration Guide: https://wiki.libsdl.org/SDL3/CategoryMigration
- SDL3 API Documentation: https://wiki.libsdl.org/SDL3/
- SDL 1.2 to SDL3 Migration: https://wiki.libsdl.org/SDL3/MigrationGuide

### 関連ライブラリ
- SDL3_image: https://github.com/libsdl-org/SDL_image
- SDL3_mixer: https://github.com/libsdl-org/SDL_mixer

### コミュニティリソース
- SDL Discourse: https://discourse.libsdl.org/
- GitHub Issues: https://github.com/libsdl-org/SDL/issues

---

## 次のステップ

1. **このドキュメントのレビュー**
   - 開発チーム/コミュニティでの議論
   - 移行方針の合意形成

2. **フェーズ0の開始**
   - SDL3ライブラリの入手
   - デスクトップ環境でのビルドテスト

3. **プロトタイプ実装**
   - Linux版での最小限の動作確認
   - 主要な課題の早期発見

4. **進捗管理**
   - GitHubプロジェクト/Issueでの進捗追跡
   - 週次/隔週でのステータス更新

---

## 改訂履歴

| 日付 | バージョン | 変更内容 | 著者 |
|------|-----------|---------|------|
| 2025-11-17 | 1.0 | 初版作成 | Claude |

---

## まとめ

LittleGPTrackerのSDL3への直接移行は技術的に可能ですが、以下の点に注意が必要です：

**主な課題**:
- オーディオAPIの大幅変更（コールバック → ストリーム）
- 組み込みプラットフォームでのSDL3サポート状況
- Window/Surface分離によるビデオコードの書き換え

**推奨アプローチ**:
- デスクトップ優先で移行を開始
- オーディオは互換コールバックAPIを使用
- ソフトウェアレンダリング（SDL_Surface）を維持
- 組み込みプラットフォームは段階的に対応

**期待される利点**:
- SDL3の最新機能（Wayland完全サポート、新ゲームパッドAPI等）
- 長期的なメンテナンス性の向上
- パフォーマンスの改善（ハードウェアアクセラレーション）

**プロジェクト期間**: 約2.5-4ヶ月（フルタイム1名の場合）

移行を開始する前に、フェーズ0での互換性調査を強く推奨します。
