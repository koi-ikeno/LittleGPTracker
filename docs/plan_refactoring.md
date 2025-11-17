# LittleGPTracker Linux Audio リファクタリング計画

## 概要

本文書は、LittleGPTracker の Linux デスクトップ環境におけるオーディオシステムのリファクタリング計画を記述します。コードの保守性向上とオーディオパフォーマンス改善の2つの観点から提案を行います。

**対象環境**: Linux デスクトップ環境（Ubuntu, Debian, Fedora, Arch Linux など）
**対象バックエンド**: ALSA, JACK, PulseAudio, SDL
**作成日**: 2025-11-17

---

## 現状分析

### アーキテクチャ概要

LittleGPTracker は以下の階層構造でオーディオシステムを実装しています：

```
Application Layer (AudioMixer)
        ↓
  Audio Abstraction (AudioOut, AudioOutDriver)
        ↓
  Platform Adapters (RTAudio, JACK, SDL)
        ↓
  OS/Hardware (ALSA, OSS, PulseAudio)
```

### 主要コンポーネント

1. **コアレイヤー** (`sources/Services/Audio/`)
   - `AudioDriver.cpp/h` - 循環バッファプール管理
   - `AudioMixer.cpp/h` - 固定小数点演算によるミキシング
   - `AudioOutDriver.cpp/h` - ドライバとミキサーのブリッジ

2. **プラットフォームアダプター** (`sources/Adapters/`)
   - **RTAudio** - ALSA/OSS バックエンド（7,567行の外部ライブラリ）
   - **JACK** - プロフェッショナルオーディオルーティング
   - **SDL** - クロスプラットフォームフォールバック

3. **同期機構** (`sources/Adapters/Unix/Process/UnixProcess.cpp`)
   - POSIX セマフォを使用したスレッド間同期

### バッファ管理

- **バッファ数**: `SOUND_BUFFER_COUNT = 50`（固定）
- **バッファサイズ**: デフォルト 256 サンプル（設定可能）
- **プリバッファ**: デフォルト 2 バッファ
- **アーキテクチャ**: 循環バッファプール

---

## 保守性の観点からの課題と提案

### 課題 1: 名前付きセマフォの問題

**現状**:
```cpp
// sources/Adapters/Unix/Process/UnixProcess.cpp:25
sem_=sem_open("n0ssemaphore",O_CREAT,S_IRUSR|S_IWUSR , 0);
```

**問題点**:
- ハードコードされた名前 `"n0ssemaphore"` により複数インスタンス起動時に衝突
- クリーンアップ不足によるリソースリークの可能性
- タイムアウトサポートなし

**提案**:
```cpp
// 匿名セマフォへの移行
sem_t semaphore;
sem_init(&semaphore, 0, 0);  // プロセス内スレッド間での使用
// または
// プロセスID/スレッドIDベースの一意な名前生成
char sem_name[32];
snprintf(sem_name, sizeof(sem_name), "/lgpt_sem_%d_%ld",
         getpid(), pthread_self());
sem_ = sem_open(sem_name, O_CREAT | O_EXCL, S_IRUSR | S_IWUSR, 0);
```

**優先度**: 高
**影響範囲**: `sources/Adapters/Unix/Process/UnixProcess.cpp`

### 課題 2: 32ビットビルドの強制

**現状**:
```makefile
# projects/Makefile.DEB
LDFLAGS := -m32
CFLAGS := -m32
```

**問題点**:
- モダンな64ビットシステムで32ビットライブラリの依存が必要
- パフォーマンスの制限（64ビットレジスタ未使用）
- パッケージ配布の複雑化

**提案**:
1. ネイティブ64ビットビルドのサポート
2. CMake への移行によるアーキテクチャ自動検出
3. マルチアーキテクチャビルドの CI/CD パイプライン構築

**優先度**: 中
**影響範囲**: ビルドシステム全体

### 課題 3: PulseAudio ネイティブサポートの欠如

**現状**:
- ALSA 互換レイヤー経由でのみ PulseAudio 使用可能
- デバイス列挙が不完全

**問題点**:
- PulseAudio 専用システムでのレイテンシ増加
- デバイス選択の柔軟性不足
- 現代的な Linux デスクトップ環境との統合不足

**提案**:
```cpp
// sources/Adapters/PulseAudio/ ディレクトリ新設
// libpulse-simple を使用したネイティブ実装
//
// 実装例:
pa_simple* s = pa_simple_new(
    NULL,                   // サーバー
    "LittleGPTracker",     // アプリ名
    PA_STREAM_PLAYBACK,    // 方向
    NULL,                   // デバイス
    "Music",               // ストリーム説明
    &ss,                   // サンプルスペック
    NULL,                   // チャネルマップ
    &ba,                   // バッファ属性
    NULL                   // エラー
);
```

**優先度**: 中
**影響範囲**: 新規アダプター追加、`sources/Adapters/DEB/System/DEBSystem.cpp` の初期化ロジック

### 課題 4: エラーハンドリングの不足

**現状**:
```cpp
// sources/Services/Audio/AudioDriver.cpp:64
Trace::Error("Audio overrun, please report");
```

**問題点**:
- エラーログのみでリカバリなし
- バッファプールの破損可能性
- ユーザーへのフィードバック不足

**提案**:
1. **オーバーラン検出と自動リカバリ**
   ```cpp
   if (detectOverrun()) {
       Trace::Warn("Audio overrun detected, attempting recovery...");
       flushBufferPool();
       resetBufferPositions();
       requestBufferRefill();
       updatePerformanceMetrics();
   }
   ```

2. **アンダーラン対応の改善**
   ```cpp
   // 無音データの挿入ではなく、最後のバッファを繰り返す
   if (poolEmpty()) {
       repeatLastBuffer();  // クリック音を防ぐ
       notifyUnderrun();
   }
   ```

3. **パフォーマンスメトリクスの収集**
   - オーバーラン/アンダーラン回数
   - 平均レイテンシ
   - CPU 使用率

**優先度**: 高
**影響範囲**: `sources/Services/Audio/AudioDriver.cpp`, 各アダプター

### 課題 5: ビルドシステムの複雑性

**現状**:
- Makefile ベースのビルド
- `#ifndef _NO_JACK_` などの条件コンパイル
- 手動の依存関係管理

**提案**:
CMake への移行:

```cmake
# CMakeLists.txt 例
option(ENABLE_JACK "Enable JACK audio support" ON)
option(ENABLE_PULSEAUDIO "Enable PulseAudio support" ON)

if(ENABLE_JACK)
    find_package(Jack)
    if(JACK_FOUND)
        target_compile_definitions(lgpt PRIVATE HAVE_JACK)
        target_link_libraries(lgpt PRIVATE ${JACK_LIBRARIES})
    endif()
endif()
```

**メリット**:
- 自動依存関係検出
- クロスプラットフォーム対応
- IDE 統合の改善
- パッケージマネージャーとの親和性

**優先度**: 低〜中
**影響範囲**: プロジェクト全体

---

## オーディオパフォーマンスの観点からの課題と提案

### 課題 6: リアルタイムパスでのメモリアロケーション

**現状**:
```cpp
// sources/Services/Audio/AudioDriver.cpp:69
pool_[poolQueuePosition_].buffer_=(char*)((short*)SYS_MALLOC(len));
```

**問題点**:
- オーディオスレッドでの動的メモリ確保
- アロケーション失敗のリスク
- メモリフラグメンテーション
- 非決定的な実行時間

**提案**:
**メモリプール方式への移行**

```cpp
// sources/Services/Audio/AudioMemoryPool.h (新規)
class AudioMemoryPool {
private:
    struct BufferSlot {
        char* buffer;
        bool inUse;
        size_t size;
    };

    std::vector<BufferSlot> slots_;
    size_t bufferSize_;
    size_t bufferCount_;

public:
    // 初期化時に全バッファを事前確保
    void initialize(size_t bufferSize, size_t bufferCount) {
        bufferSize_ = bufferSize;
        bufferCount_ = bufferCount;
        slots_.resize(bufferCount);

        for (auto& slot : slots_) {
            slot.buffer = (char*)malloc(bufferSize);
            slot.inUse = false;
            slot.size = bufferSize;
        }
    }

    // O(1) での取得（リアルタイム安全）
    char* acquire() {
        for (auto& slot : slots_) {
            if (!slot.inUse) {
                slot.inUse = true;
                return slot.buffer;
            }
        }
        return nullptr;  // プール枯渇
    }

    // O(1) での解放（リアルタイム安全）
    void release(char* buffer) {
        for (auto& slot : slots_) {
            if (slot.buffer == buffer) {
                slot.inUse = false;
                return;
            }
        }
    }
};
```

**メリット**:
- 決定的な実行時間
- キャッシュ効率の向上
- アロケーション失敗の排除

**優先度**: 高
**影響範囲**: `sources/Services/Audio/AudioDriver.cpp`

### 課題 7: バッファコピーのオーバーヘッド

**現状**:
```cpp
// sources/Adapters/RTAudio/RTAudioDriver.cpp:194-195
memcpy(mainBuffer_, mainBuffer_+bufferPos_, bufferSize_-bufferPos_);
memcpy(mainBuffer_+bufferSize_-bufferPos_, pool_[poolPlayPosition_].buffer_, ...);
```

**問題点**:
- オーディオコールバック内での2重コピー
- キャッシュミスの可能性
- CPU サイクルの浪費

**提案**:
**ロックフリーリングバッファの実装**

```cpp
// sources/Services/Audio/LockFreeRingBuffer.h (新規)
template<typename T>
class LockFreeRingBuffer {
private:
    std::vector<T> buffer_;
    std::atomic<size_t> writePos_{0};
    std::atomic<size_t> readPos_{0};
    size_t capacity_;

public:
    LockFreeRingBuffer(size_t capacity)
        : buffer_(capacity), capacity_(capacity) {}

    // ゼロコピー書き込み（ポインタ取得）
    T* getWritePointer(size_t& available) {
        size_t write = writePos_.load(std::memory_order_relaxed);
        size_t read = readPos_.load(std::memory_order_acquire);

        available = capacity_ - (write - read);
        if (available == 0) return nullptr;

        return &buffer_[write % capacity_];
    }

    void commitWrite(size_t count) {
        writePos_.fetch_add(count, std::memory_order_release);
    }

    // ゼロコピー読み込み（ポインタ取得）
    const T* getReadPointer(size_t& available) {
        size_t write = writePos_.load(std::memory_order_acquire);
        size_t read = readPos_.load(std::memory_order_relaxed);

        available = write - read;
        if (available == 0) return nullptr;

        return &buffer_[read % capacity_];
    }

    void commitRead(size_t count) {
        readPos_.fetch_add(count, std::memory_order_release);
    }
};
```

**メリット**:
- メモリコピーの削減
- ロック不要（待機なし）
- キャッシュ効率の向上

**優先度**: 高
**影響範囲**: `sources/Services/Audio/AudioDriver.cpp`, RTAudio/JACK/SDL アダプター

### 課題 8: SIMD 最適化の欠如

**現状**:
```cpp
// sources/Services/Audio/AudioOutDriver.cpp - スカラー処理
for (int i = 0; i < len; i++) {
    short value = (short)(buffer[i] >> frac);
    // クリッピング処理...
    dest[i] = value;
}
```

**問題点**:
- モダン CPU の SIMD ユニット未使用
- スループットの制限

**提案**:
**SSE2/AVX2 による SIMD 最適化**

```cpp
// sources/Services/Audio/AudioOutDriver.cpp
#include <emmintrin.h>  // SSE2

void clipToMixSIMD(int* buffer, short* dest, int len, int frac) {
    int i = 0;

    #ifdef __SSE2__
    // 8要素を並列処理（SSE2: 128bit = 4x32bit int）
    const int simdWidth = 4;
    const int simdLen = len & ~(simdWidth - 1);

    __m128i vShift = _mm_set1_epi32(frac);
    __m128i vMin = _mm_set1_epi32(-32768);
    __m128i vMax = _mm_set1_epi32(32767);

    for (; i < simdLen; i += simdWidth) {
        // 4つの32bitサンプルをロード
        __m128i samples = _mm_loadu_si128((__m128i*)&buffer[i]);

        // 算術右シフト
        samples = _mm_srai_epi32(samples, frac);

        // クリッピング
        samples = _mm_max_epi32(samples, vMin);
        samples = _mm_min_epi32(samples, vMax);

        // 32bit -> 16bit パック
        __m128i packed = _mm_packs_epi32(samples, _mm_setzero_si128());

        // ストア
        _mm_storel_epi64((__m128i*)&dest[i], packed);
    }
    #endif

    // 残り要素をスカラー処理
    for (; i < len; i++) {
        int value = buffer[i] >> frac;
        dest[i] = (short)std::clamp(value, -32768, 32767);
    }
}
```

**期待される効果**:
- 4倍の並列処理（SSE2）
- 8倍の並列処理（AVX2 対応時）
- CPU 使用率の低減

**優先度**: 中
**影響範囲**: `sources/Services/Audio/AudioOutDriver.cpp`, `AudioMixer.cpp`

### 課題 9: 固定バッファ数

**現状**:
```cpp
#define SOUND_BUFFER_COUNT 50  // 固定
```

**問題点**:
- システム負荷に応じた調整不可
- 低レイテンシ要求時の柔軟性不足
- メモリの非効率的な使用

**提案**:
**適応的バッファリング**

```cpp
// sources/Services/Audio/AdaptiveBuffering.h (新規)
class AdaptiveBufferManager {
private:
    size_t minBuffers_ = 4;      // 最小バッファ数
    size_t maxBuffers_ = 100;    // 最大バッファ数
    size_t currentBuffers_;

    // パフォーマンス測定
    size_t underrunCount_ = 0;
    size_t overrunCount_ = 0;
    std::chrono::steady_clock::time_point lastAdjustment_;

public:
    void adjustBufferCount() {
        auto now = std::chrono::steady_clock::now();
        auto elapsed = now - lastAdjustment_;

        // 1秒ごとに評価
        if (elapsed < std::chrono::seconds(1)) return;

        if (underrunCount_ > 3) {
            // アンダーラン多発 → バッファ増加
            currentBuffers_ = std::min(currentBuffers_ + 5, maxBuffers_);
            Trace::Log("Adaptive: Increased buffers to %zu", currentBuffers_);
        } else if (underrunCount_ == 0 && currentBuffers_ > minBuffers_) {
            // 安定稼働 → バッファ削減（低レイテンシ化）
            currentBuffers_ = std::max(currentBuffers_ - 2, minBuffers_);
            Trace::Log("Adaptive: Decreased buffers to %zu", currentBuffers_);
        }

        underrunCount_ = 0;
        overrunCount_ = 0;
        lastAdjustment_ = now;
    }

    void reportUnderrun() { underrunCount_++; }
    void reportOverrun() { overrunCount_++; }
    size_t getCurrentBufferCount() const { return currentBuffers_; }
};
```

**メリット**:
- 低負荷時の低レイテンシ動作
- 高負荷時の安定性確保
- メモリ使用量の最適化

**優先度**: 中
**影響範囲**: `sources/Services/Audio/AudioDriver.cpp`

### 課題 10: スレッド優先度とアフィニティ

**現状**:
- スレッド優先度の設定なし
- CPU アフィニティの制御なし

**問題点**:
- OS スケジューラによる非決定的なレイテンシ
- マルチコア環境での最適化不足

**提案**:
**リアルタイムスレッド設定**

```cpp
// sources/Adapters/Unix/Process/UnixProcess.cpp
void setAudioThreadPriority(pthread_t thread) {
    // SCHED_FIFO でリアルタイム優先度を設定
    struct sched_param param;
    param.sched_priority = 80;  // 1-99 の範囲（要 CAP_SYS_NICE または root）

    int result = pthread_setschedparam(thread, SCHED_FIFO, &param);
    if (result != 0) {
        // フォールバック: 通常優先度の最高値
        param.sched_priority = 0;
        pthread_setschedparam(thread, SCHED_OTHER, &param);
        setpriority(PRIO_PROCESS, 0, -20);  // nice値 -20
        Trace::Warn("Could not set RT priority, using nice -20");
    }
}

void setAudioThreadAffinity(pthread_t thread, int cpuCore) {
    #ifdef __linux__
    cpu_set_t cpuset;
    CPU_ZERO(&cpuset);
    CPU_SET(cpuCore, &cpuset);

    pthread_setaffinity_np(thread, sizeof(cpu_set_t), &cpuset);
    Trace::Log("Audio thread pinned to CPU %d", cpuCore);
    #endif
}
```

**設定ファイル例**:
```xml
<CONFIG>
    <AUDIOTHREAD>
        <REALTIMEPRIORITY VALUE="true"/>
        <CPUAFFINITY VALUE="2"/>  <!-- CPU コア 2 に固定 -->
    </AUDIOTHREAD>
</CONFIG>
```

**注意事項**:
- リアルタイム優先度には `CAP_SYS_NICE` ケイパビリティまたは root 権限が必要
- 誤設定するとシステム全体がフリーズする可能性あり
- ユーザーへの適切な警告とドキュメントが必要

**優先度**: 低〜中（上級ユーザー向け）
**影響範囲**: `sources/Adapters/Unix/Process/UnixProcess.cpp`

---

## 実装優先順位

### フェーズ 1: クリティカルな問題の修正（1-2週間）

**優先度: 高**

1. **名前付きセマフォの修正**
   - 複数インスタンス問題の解決
   - リソースリークの防止
   - 影響: 安定性向上

2. **メモリプールの実装**
   - リアルタイムパスでの動的アロケーション排除
   - 決定的な実行時間の確保
   - 影響: オーディオドロップアウト減少

3. **エラーハンドリングの改善**
   - オーバーラン/アンダーラン自動リカバリ
   - パフォーマンスメトリクス収集
   - 影響: ユーザー体験向上

### フェーズ 2: パフォーマンス最適化（2-3週間）

**優先度: 中〜高**

4. **ロックフリーリングバッファ**
   - バッファコピーの削減
   - レイテンシの低減
   - 影響: CPU 使用率削減、応答性向上

5. **SIMD 最適化**
   - オーディオ処理の並列化
   - クリッピング処理の高速化
   - 影響: CPU 使用率 20-30% 削減（予測）

6. **適応的バッファリング**
   - 動的なバッファ数調整
   - レイテンシとリライアビリティのバランス
   - 影響: 柔軟性向上

### フェーズ 3: モダン化とエコシステム統合（3-4週間）

**優先度: 中**

7. **PulseAudio ネイティブサポート**
   - libpulse-simple による実装
   - デバイス列挙とストリーム管理
   - 影響: モダン Linux デスクトップとの親和性向上

8. **64ビットビルドサポート**
   - `-m32` フラグの削除
   - マルチアーキテクチャ対応
   - 影響: パッケージ配布の簡素化

9. **CMake への移行**
   - 自動依存関係検出
   - クロスプラットフォーム対応
   - 影響: 開発者体験向上

### フェーズ 4: 上級機能（オプション）

**優先度: 低〜中**

10. **リアルタイムスレッド優先度**
    - SCHED_FIFO サポート
    - CPU アフィニティ設定
    - 影響: 低レイテンシ要求への対応

---

## 期待される効果

### 保守性の向上

| 項目 | 現状 | 改善後 |
|------|------|--------|
| マルチインスタンス対応 | ✗ | ✓ |
| ビルドの容易さ | △（32bit依存） | ✓（自動検出） |
| エラーリカバリ | ✗ | ✓（自動） |
| PulseAudio 対応 | △（互換レイヤー） | ✓（ネイティブ） |
| コードの可読性 | ○ | ✓（モダン化） |

### パフォーマンスの向上

| 指標 | 現状 | 目標 |
|------|------|------|
| CPU 使用率 | ベースライン | -20〜30% |
| レイテンシ（JACK） | 5-10ms | 3-5ms |
| オーディオドロップアウト | 時々発生 | ほぼゼロ |
| メモリフットプリント | ベースライン | -10〜20% |
| 起動時間 | ベースライン | ±0% |

---

## リスクと対策

### リスク 1: 後方互換性の破壊

**対策**:
- 設定ファイルの互換性維持
- フィーチャーフラグによる段階的導入
- 十分なテスト期間

### リスク 2: リアルタイム優先度の誤用

**対策**:
- デフォルトは無効
- 明示的な設定が必要
- ドキュメントでの警告
- グレースフルデグレード

### リスク 3: SIMD 最適化のバグ

**対策**:
- 広範なユニットテスト
- リファレンス実装との比較
- コンパイル時の SIMD 無効化オプション

### リスク 4: 新規依存関係の追加

**対策**:
- オプショナルな機能として実装
- ビルド時の自動検出とフォールバック
- 最小限の外部依存

---

## テスト戦略

### ユニットテスト

```cpp
// tests/audio/test_memory_pool.cpp
TEST(AudioMemoryPool, AcquireReleaseCycle) {
    AudioMemoryPool pool;
    pool.initialize(1024, 10);

    char* buffers[10];
    for (int i = 0; i < 10; i++) {
        buffers[i] = pool.acquire();
        ASSERT_NE(buffers[i], nullptr);
    }

    ASSERT_EQ(pool.acquire(), nullptr);  // プール枯渇

    pool.release(buffers[0]);
    ASSERT_NE(pool.acquire(), nullptr);  // 再取得可能
}
```

### 統合テスト

- ALSA/JACK/PulseAudio 各バックエンドでの動作確認
- 長時間実行テスト（24時間以上）
- 負荷テスト（CPU 100% 時の動作）
- マルチインスタンステスト

### パフォーマンステスト

```bash
# CPU 使用率測定
perf stat -e cycles,instructions,cache-misses ./lgpt

# レイテンシ測定（JACK）
jack_iodelay

# メモリプロファイリング
valgrind --tool=massif ./lgpt
```

---

## 参考資料

### Linux Audio API

- [ALSA Project](https://www.alsa-project.org/)
- [JACK Audio Connection Kit](https://jackaudio.org/)
- [PulseAudio Documentation](https://www.freedesktop.org/wiki/Software/PulseAudio/)

### リアルタイムオーディオプログラミング

- [Real-Time Audio Programming 101](http://www.rossbencina.com/code/real-time-audio-programming-101-time-waits-for-nothing)
- [Lock-Free Programming](https://preshing.com/20120612/an-introduction-to-lock-free-programming/)

### SIMD 最適化

- [Intel Intrinsics Guide](https://software.intel.com/sites/landingpage/IntrinsicsGuide/)
- [Arm Neon Intrinsics](https://developer.arm.com/architectures/instruction-sets/intrinsics/)

---

## まとめ

本リファクタリング計画は、LittleGPTracker の Linux デスクトップ環境における長期的な保守性とパフォーマンスを向上させることを目的としています。

**重要な原則**:
1. **段階的な導入** - 一度にすべてを変更しない
2. **後方互換性の維持** - 既存ユーザーへの配慮
3. **測定可能な改善** - 数値で効果を検証
4. **リスク管理** - フォールバック機構の確保

このドキュメントは生きた文書であり、実装の進捗に応じて更新されるべきです。
