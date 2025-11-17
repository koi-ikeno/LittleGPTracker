# LittleGPTracker ディレクトリ構成レポート

## 概要

LittleGPTrackerは、複数のデバイス上で動作するトラッカー形式の音楽制作アプリケーションです。本ドキュメントでは、プロジェクトの各ディレクトリの構成と役割について説明します。

---

## ディレクトリ一覧

### 📁 bitmaps/

**サイズ**: 17KB
**ファイル数**: 12個のPNG画像ファイル

#### 概要
GP2X（GamePark GP2X）ハンドヘルドゲーム機向けのUI要素とグラフィックリソースを格納しています。

#### 主な内容
- **GP2X.png**, **GP2X_2.png**: 基本アイコン（18x11px、95x57px）
- **GP2X_bg.png**: 背景画像
- **GP2X_overlay.png**: オーバーレイ画像
- **ボタン画像群** (7x7px):
  - GP2X_Button.png（基本ボタン）
  - GP2X_DOWN.png, GP2X_UP.png, GP2X_LEFT.png, GP2X_RIGHT.png（方向キー）
  - GP2X_LS.png, GP2X_RS.png（左右ショルダーボタン）
  - GP2X_SS.png（セレクト/スタートボタン）

#### 用途
- GP2Xプラットフォーム向けのUIグラフィックス
- ボタンマッピングの視覚的表示
- ユーザーインターフェースの装飾要素

---

### 📚 docs/

**サイズ**: 238KB
**構造**: 2つのサブディレクトリ（toot, wiki）と複数のドキュメントファイル

#### 概要
ユーザーマニュアル、設定ガイド、チュートリアル、技術ドキュメントを含むドキュメント集です。

#### ディレクトリ構造
```
docs/
├── toot/                           # チュートリアルファイル
│   ├── 1.txt, 2.txt, 3.txt, 5.txt
│   ├── 4
│   └── scenario.txt
├── wiki/                           # Wikiドキュメント
│   ├── What-is-LittleGPTracker.md
│   ├── config_xml.md
│   ├── lgpt_midi.md
│   ├── mapping_xml.md
│   ├── revision.txt
│   ├── tips_and_tricks.md
│   └── ubuntu_install.md
├── What-is-LittleGPTracker.md      # メインリファレンスマニュアル
├── LGPTConfiguration.md            # 設定ガイド
├── littlegptracker.zuml            # UMLダイアグラム
└── revision.txt                    # バージョン履歴
```

#### 主要ドキュメント

**What-is-LittleGPTracker.md**
- LittleGPTrackerの完全なリファレンスマニュアル
- 8チャンネル・16ビット・44.1kHzステレオサンプルプレイバック対応
- 16チャンネルMIDI出力対応
- 元々GameParkハンドヘルド向けに開発、現在はWindows/Mac/Linux対応

**LGPTConfiguration.md**
- config.xmlとmapping.xmlの詳細な設定ガイド
- キーマッピング、画面設定、オーディオ設定の説明
- プラットフォーム別の設定例

**wiki/config_xml.md & wiki/mapping_xml.md**
- XMLベースの設定システムの詳細
- ジョイスティック、MIDIコントローラーのマッピング方法
- プラットフォーム別のボタンマッピング表

#### 用途
- ユーザーマニュアルとリファレンスガイド
- インストールと設定の説明書
- プラットフォーム別の技術情報
- チュートリアルとTips & Tricks

---

### 📦 libs/

**サイズ**: 14MB（最大のディレクトリ）
**構造**: 3つのプラットフォーム別サブディレクトリ

#### 概要
SDL（Simple DirectMedia Layer）のプリコンパイル済みライブラリを格納しています。

#### ディレクトリ構造
```
libs/
├── GP2XSDL/           # GP2X向けSDLライブラリ
│   └── libSDL.a       (スタティックライブラリ)
├── WSDL/              # Windows向けSDLライブラリ
│   ├── SDL.lib
│   ├── SDL-release.lib
│   ├── SDLmain.lib
│   ├── SDLmain-release.lib
│   └── SDL_image.lib
└── Wsdl-mingw/        # MinGW向けSDLライブラリ
    ├── libSDL.a
    ├── libSDL.dll.a
    └── libSDLmain.a
```

#### SDL（Simple DirectMedia Layer）の役割
- **オーディオ入出力**: リアルタイムオーディオ処理
- **グラフィックス描画**: 2D描画とフレームバッファ管理
- **入力デバイス管理**: キーボード、ジョイスティック、マウスの入力
- **タイミング・イベント処理**: ゲームループとイベントキュー

#### プラットフォーム別の提供形態
1. **GP2XSDL**: GP2Xハンドヘルド向けにコンパイル済み
2. **WSDL**: Windows Visual Studio向け（デバッグ/リリース版）
3. **Wsdl-mingw**: MinGW（Windows上のGNUツールチェーン）向け

---

### 🔧 projects/

**サイズ**: 3.1MB
**構造**: マルチプラットフォームビルドシステムと設定ファイル

#### 概要
15以上のプラットフォーム向けのビルド設定、リソース、パッケージングスクリプトを含みます。

#### ディレクトリ構造
```
projects/
├── Makefile系ファイル (15種類)
│   ├── Makefile              # メインMakefile
│   ├── Makefile.BITTBOY
│   ├── Makefile.CAANOO
│   ├── Makefile.DEB          # Debian/Ubuntu Linux
│   ├── Makefile.DINGOO
│   ├── Makefile.GP2X
│   ├── Makefile.GP32
│   ├── Makefile.MIYOO        # Miyoo Mini
│   ├── Makefile.OSX          # macOS
│   ├── Makefile.PSP          # PlayStation Portable
│   ├── Makefile.RASPI        # Raspberry Pi
│   ├── Makefile.RS97         # RG350/RS97
│   ├── Makefile.STEAM        # Steam Deck
│   ├── Makefile.W32          # Windows 32-bit
│   └── Makefile.BEAGLEBOARD
├── Visual Studio プロジェクト
│   ├── lgpt.vcxproj          # Visual Studio 2008+
│   ├── lgpt.vcproj
│   └── lgpt.sln              # ソリューションファイル
├── Xcode プロジェクト
│   ├── lgpt.xcodeproj/
│   ├── lgptProj.xcconfig
│   └── lgptTarget.xcconfig
├── resources/                # プラットフォーム別リソース
│   ├── CHIP/
│   ├── DEB/
│   ├── MIYOO/
│   ├── PSP/
│   ├── RASPI/
│   ├── STEAM/
│   ├── W32/
│   ├── config.xml            # デフォルト設定
│   └── packaging/            # パッケージング用スクリプト
├── アイコン・画像ファイル
│   ├── lgpt_icon.bmp
│   ├── psp_icon.png
│   ├── psp_bg.png
│   └── piggy.icns            # macOS用アイコン
├── macOS用ファイル
│   ├── English.lproj/
│   └── Info.plist
└── README.md                 # ビルド手順
```

#### 対応プラットフォーム（15以上）

**ハンドヘルドゲーム機**
- GP2X, GP32, PSP, Dingoo, Bittboy, Miyoo Mini, RS97/RG350, Caanoo

**デスクトップOS**
- Windows（32-bit）, macOS, Linux（Debian/Ubuntu）, Steam Deck

**シングルボードコンピュータ**
- Raspberry Pi, BeagleBoard

#### 主な機能

**プラットフォーム別設定ファイル**
- **config.xml**: 画面設定、キーマッピング、オーディオ設定
- **mapping.xml**: ジョイスティック/MIDIコントローラーマッピング
- プラットフォーム固有のDLLやライブラリ

**パッケージングシステム**
- 各プラットフォーム向けの配布パッケージ作成
- Dockerベースのビルド（Steam Deck向け）
- サンプルライブラリの同梱

**config.xmlの設定例**
```xml
<CONFIG>
    <SCREENMULT value="3"/>        <!-- 画面倍率 -->
    <ROOTFOLDER value="..."/>      <!-- プロジェクトルート -->
    <SAMPLELIB value="..."/>       <!-- サンプルライブラリ -->
    <RENDER value="FILE"/>         <!-- レンダリングモード -->
    <SONGVIEW_FE value="653B6F"/>  <!-- 色設定 -->
</CONFIG>
```

---

### 💻 sources/

**サイズ**: 3.1MB
**ファイル数**: 517個（C++実装ファイル227個 + ヘッダーファイル290個）

#### 概要
LittleGPTrackerのC++ソースコードを格納する、高度に構造化されたディレクトリです。

#### ディレクトリ構造
```
sources/
├── Adapters/              # プラットフォーム固有の実装（70サブディレクトリ）
│   ├── CAANOO/
│   │   ├── Audio/        # オーディオドライバ
│   │   ├── FileSystem/   # ファイルシステム
│   │   ├── Main/         # エントリーポイント
│   │   ├── Midi/         # MIDI実装
│   │   ├── System/       # システム機能
│   │   └── UI/           # GUI実装
│   ├── DEB/, DINGOO/, GP2X/, Jack/, NDS/, OSX/
│   ├── PSP/, RTAudio/, RTMidi/, SDL/
│   ├── Unix/, W32/, W32FileSystem/
│   ├── WSDLSystem/, WSDLUI/
│   └── Dummy/            # ダミー実装（テスト用）
├── Application/           # アプリケーションロジック
│   ├── Audio/            # オーディオエンジン
│   ├── Commands/         # コマンドシステム
│   ├── Controllers/      # コントローラー管理
│   ├── Instruments/      # 楽器システム
│   │   ├── SampleInstrument.cpp/h      (1,433行)
│   │   ├── MidiInstrument.cpp/h
│   │   ├── SamplePool.cpp/h
│   │   ├── Filters.cpp/h
│   │   ├── SoundFontManager.cpp/h
│   │   ├── WavFile.cpp/h
│   │   └── InstrumentBank.cpp/h
│   ├── Mixer/            # オーディオミキサー
│   ├── Model/            # データモデル
│   ├── Persistency/      # 保存/読込システム
│   ├── Player/           # 再生エンジン
│   │   ├── Player.cpp/h                (1,216行)
│   │   ├── PlayerChannel.cpp/h
│   │   ├── PlayerMixer.cpp/h
│   │   ├── SyncMaster.cpp/h
│   │   └── TablePlayback.cpp/h
│   ├── Utils/            # ユーティリティ
│   ├── Views/            # UIビュー
│   │   ├── BaseClasses/
│   │   ├── ModalDialogs/
│   │   ├── SongView.cpp/h     # ソング画面
│   │   ├── ChainView.cpp/h    # チェーン画面
│   │   ├── PhraseView.cpp/h   # フレーズ画面
│   │   ├── InstrumentView.cpp/h
│   │   ├── TableView.cpp/h
│   │   ├── GrooveView.cpp/h
│   │   ├── ProjectView.cpp/h
│   │   └── MixerView.cpp/h
│   ├── Application.cpp/h
│   └── AppWindow.cpp/h
├── Externals/             # 外部ライブラリ
│   ├── Compression/      # 圧縮ライブラリ
│   ├── RTAudio/          # クロスプラットフォームオーディオI/O
│   ├── RtMidi/           # クロスプラットフォームMIDI I/O
│   ├── SDL/              # SDL関連
│   ├── Soundfont/        # SoundFont (.sf2) サポート
│   └── TinyXML/          # XML解析ライブラリ
├── Foundation/            # 基礎フレームワーク
│   ├── Services/         # サービスレジストリ
│   ├── Types/            # 基本型定義
│   ├── Variables/        # 変数管理
│   ├── T_Singleton.h     # シングルトンパターン
│   ├── T_Factory.h       # ファクトリーパターン
│   ├── T_SimpleList.h    # リストコンテナ
│   ├── Observable.cpp/h  # オブザーバーパターン
│   └── SingletonRegistry.cpp
├── Resources/             # リソース管理
├── Services/              # アプリケーションサービス
│   ├── Audio/            # オーディオサービス
│   ├── Controllers/      # 入力コントローラー
│   └── Midi/             # MIDIサービス
├── System/                # システムレイヤー
│   ├── Console/          # コンソール出力
│   ├── Errors/           # エラー処理
│   ├── FileSystem/       # ファイルシステム抽象化
│   ├── Memory/           # メモリ管理
│   ├── Process/          # プロセス管理
│   ├── Timer/            # タイマー
│   ├── _Midi/            # MIDI抽象化
│   └── io/               # 入出力
└── UIFramework/           # UIフレームワーク
    ├── BasicDatas/       # 基本データ構造
    ├── Framework/        # フレームワークコア
    ├── Interfaces/       # インターフェース定義
    └── SimpleBaseClasses/ # 基底クラス
```

#### アーキテクチャの特徴

**階層化アーキテクチャ**
1. **Foundation**: 最下層の基礎フレームワーク（デザインパターン実装）
2. **System**: OSとの抽象化レイヤー
3. **Services**: アプリケーション共通サービス
4. **Application**: ビジネスロジック
5. **Adapters**: プラットフォーム固有実装

**プラットフォーム抽象化**
各プラットフォーム向けAdapterが以下を実装:
- **Audio**: オーディオ入出力ドライバ
- **FileSystem**: ファイルシステムアクセス
- **Midi**: MIDI入出力
- **System**: イベントキュー、メモリ操作
- **UI**: プラットフォーム固有のGUI
- **Main**: エントリーポイント

**MVC（Model-View-Controller）パターン**
- **Model**: Application/Model/
- **View**: Application/Views/
- **Controller**: Application/Controllers/

#### 主要コンポーネント

**Instruments（楽器システム）**
- **SampleInstrument**: サンプルベースの楽器（1,433行）
  - ループモード（none, loop, looper sync, oscillator）
  - フィルター（ローパス、ハイパス、バンドパス）
  - エフェクト（crush, downsample, distortion）
- **MidiInstrument**: MIDI出力楽器
- **SoundFont**: .sf2ファイルサポート

**Player（再生エンジン）**
- **Player.cpp**: メイン再生ロジック（1,216行）
- **PlayerChannel**: 8チャンネルの管理
- **PlayerMixer**: リアルタイムミキシング
- **SyncMaster**: 同期とタイミング制御

**Views（ユーザーインターフェース）**
トラッカー特有の画面構成:
- **SongView**: ソング構成画面（チェーンの配置）
- **ChainView**: チェーン編集画面（フレーズの配置）
- **PhraseView**: フレーズ編集画面（ノート入力）
- **InstrumentView**: 楽器パラメーター編集
- **TableView**: テーブルコマンド編集
- **GrooveView**: グルーブ/スウィング設定

**Externals（外部ライブラリ統合）**
- **RTAudio**: Windows ASIO、macOS CoreAudio、Linux ALSAなど複数のオーディオAPIをサポート
- **RtMidi**: クロスプラットフォームMIDI I/O
- **TinyXML**: config.xmlとmapping.xmlの解析
- **Soundfont**: SF2ファイルのロードと再生

#### 設計パターン

Foundation層で実装されているパターン:
- **Singleton**: T_Singleton.h（アプリケーション全体で一つのインスタンス）
- **Factory**: T_Factory.h（オブジェクト生成の抽象化）
- **Observer**: Observable.cpp/h（イベント通知）
- **Service Registry**: ServiceRegistry.cpp（サービス管理）

#### コーディング規約
- C++のヘッダー(.h)と実装(.cpp)の分離
- インターフェース定義（I_で始まるクラス）
- テンプレートクラス（T_で始まるクラス）
- プラットフォーム固有のプレフィックス（GP2X, WIN32など）

---

## 全体的な構造のまとめ

### LittleGPTrackerの特徴

1. **高度なマルチプラットフォーム対応**: 15以上のプラットフォームをサポート
2. **モジュラー設計**: プラットフォーム抽象化により、コア機能とプラットフォーム固有実装を分離
3. **トラッカー形式**: Song → Chain → Phrase → Noteの階層構造
4. **リアルタイム音楽制作**: 8チャンネルのサンプルプレイバック + 16チャンネルMIDI
5. **豊富なエフェクト**: フィルター、ビットクラッシュ、リトリガーなど
6. **柔軟な設定**: XMLベースの設定システム
7. **外部コントローラー対応**: MIDI、ジョイスティックのマッピング

### ディレクトリサイズ比較

| ディレクトリ | サイズ | 説明 |
|------------|--------|------|
| libs | 14MB | プリコンパイル済みライブラリ（最大） |
| projects | 3.1MB | ビルド設定とリソース |
| sources | 3.1MB | 517個のソースファイル |
| docs | 238KB | ドキュメント |
| bitmaps | 17KB | UI画像 |

### 技術スタック

- **プログラミング言語**: C++
- **マルチメディアライブラリ**: SDL (Simple DirectMedia Layer)
- **オーディオI/O**: RTAudio, プラットフォーム固有API（ASIO, CoreAudio, ALSA）
- **MIDI I/O**: RtMidi
- **設定管理**: TinyXML
- **サウンドフォーマット**: WAV, SF2 (SoundFont)
- **ビルドシステム**: Make, Visual Studio, Xcode

### 開発履歴

元々GameParkハンドヘルドゲーム機向けに開発されたLittleGPTrackerは、現在では幅広いプラットフォームに対応する、非常に洗練されたクロスプラットフォーム音楽制作ソフトウェアへと進化しています。

---

**作成日**: 2025-11-17
**バージョン**: 1.0
**対象ブランチ**: claude/document-folder-structure-01PkX7piXxVym1ebuNVfCUVQ
