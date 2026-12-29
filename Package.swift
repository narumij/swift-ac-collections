// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import Foundation
import PackageDescription

var defines: [String] = [
  //  "USE_OLD_FIND",
  
//  "_TREE_INVARIANT",
//  "_TREE_ALLOCATION_COUNTER",
//  "_TREE_COPY_COUNTER",
//  "_TREE_ASSERT_INTERNAL",
//  "_UNSAFE_TREE_ASSERT_INTERNAL",
//  "ENABLE_EXPERIMENTAL_LRU",
//  "ENABLE_PERFORMANCE_TESTING",
//  "ENABLE_HEAVY_PERFORMANCE_TEST",

]

var _settings: [SwiftSetting] =
  [
    .define("USE_HEAD_BUCKET_PAIRING"),
    
    // コーディング時に頻繁にテストする場合の回転向上のためのマクロ定義
    // オフにすることでいろいろスキップできる
    .define("ENABLE_PERFORMANCE_TESTING", .when(configuration: .release)),
    .define(
      "ENABLE_HEAVY_PERFORMANCE_TEST",
      .when(configuration: .release, traits: ["NORMAL_RELEASE_TEST"])
    ),
    .define("DISABLE_BULK_DEINITIALIZE", .when(traits: ["DISABLE_BULK_DEINITIALIZE"])),
    // ノードの位置比較のパス表現を、既定の128bit幅から64bit幅に切り替える
    // 64bit幅ではノード数の上限が2^32 - 1になる
    // 128bit幅ではメモリ計算の都合、Int.max / pair.strideが上限となる
    .define("USE_PATH_BITMAP_64", .when(traits: ["USE_PATH_BITMAP_64"])),
    // オフセット計算がオーバーフロー演算になっているので、上限を超えたサイズでは内部計算が不正になる
    // 限界付近まで利用する場合の検査は既定で有効とし、以下で無効にできる
    // チェックコードは除算を利用していて、あくまで間に合わせ実装になっている
    .define(
      "DISABLE_OFFSET_OVERFLOW_GUARD",
      .when(traits: ["DISABLE_OFFSET_OVERFLOW_GUARD"])
    ),
    // ノードの付帯情報のビット幅を半分にするマクロ定義
    // 特定の条件の操作でパフォーマンスが改善するが、取り扱えるノード数の上限がInt32.maxとなる
    // 各種ベンチマークで余り差がみられないが、removeの際のfindの速度に変化がみられる
    .define(
      "USE_COMPACT_NODE_METADATA",
      .when(traits: ["USE_COMPACT_NODE_METADATA"])
    ),
    .define(
      "ENABLE_OPTIONAL_ELEMENT_BUFFER",
      .when(traits: ["ENABLE_OPTIONAL_ELEMENT_BUFFER"])
    ),
    .define(
      "ENABLE_EXPERIMENTAL_LRU",
      .when(traits: ["ENABLE_EXPERIMENTAL_LRU"])
    ),
    .define("DEATH_TEST", .when(platforms: [.macOS])),

    // macOS以外では明示的なtraitでDeath Testを有効化する。
    // Linux CIで#expect(processExitsWith:)の実動作を検証するために使用する。
    .define("DEATH_TEST",
            .when(traits: ["ENABLE_DEATH_TESTS"])),

    .define("_TREE_ALLOCATION_COUNTER",
            .when(traits: ["ENABLE_TREE_ALLOCATION_COUNTER"])),

    // CoWの挙動チェックを可能にするマクロ定義
    // アロケーション関連のテストを走らせるために必要
    .define("_TREE_COPY_COUNTER", .when(traits: ["ENABLE_TREE_COPY_COUNTER"])),
    .define("_TREE_ASSERT_INTERNAL",.when(traits: ["ENABLE_TREE_ASSERT_INTERNAL"])),
    .define("_TREE_INVARIANT", .when(traits: ["ENABLE_TREE_INVARIANT"])),
    .define("_UNSAFE_TREE_ASSERT_INTERNAL", .when(traits: ["ENABLE_UNSAFE_TREE_ASSERT_INTERNAL"])),

    .define("_TREE_INVARIANT", .when(traits: ["NORMAL_DEBUG_TEST"])),
    .define("_TREE_ALLOCATION_COUNTER", .when(traits: ["NORMAL_DEBUG_TEST"])),
    .define("_TREE_COPY_COUNTER", .when(traits: ["NORMAL_DEBUG_TEST"])),
    .define("_TREE_ASSERT_INTERNAL", .when(traits: ["NORMAL_DEBUG_TEST"])),
    .define("_UNSAFE_TREE_ASSERT_INTERNAL", .when(traits: ["NORMAL_DEBUG_TEST"])
    ),

  ] + defines.map { .define($0) }

var _treeSettings: [SwiftSetting] = _settings + [
  .enableExperimentalFeature("Lifetimes"),
  .enableExperimentalFeature("BuiltinModule"),
]
#if compiler(<6.4)
  _treeSettings.append(.enableExperimentalFeature("SuppressedAssociatedTypes"))
#endif

let package = Package(
  name: "swift-ac-collections",
  platforms: [
    // UInt128 requires these minimum OS versions.
    .macOS(.v15), .iOS(.v18), .tvOS(.v18), .watchOS(.v11), .visionOS(.v2),
  ],
  products: [.library(name: "AcCollections", targets: ["AcCollections"])],
  traits: [
    .trait(
      name: "USE_COMPACT_NODE_METADATA",
      // ノードの付帯情報を小さくし、メモリ使用量を減らす。木1本のノード数の上限は2^31 - 1になる。
      description:
        "Use compact node metadata to reduce memory footprint. This limits a single tree to 2^31 - 1 nodes."
    ),
    .trait(
      name: "DISABLE_BULK_DEINITIALIZE",
      // ノードと値の一括初期化解除を無効にし、バッファ破棄の性能より個々の削除の性能を優先する。
      description:
        "Disable bulk node and value deinitialization to favor individual removal performance over buffer destruction performance."
    ),
    .trait(
      name: "USE_PATH_BITMAP_64",
      // ノードの位置比較に使うパスビットマップを、既定の128ビットから64ビットにする。木1本のノード数の上限は2^32 - 1になる。
      description:
        "Use a 64-bit path bitmap instead of the default 128-bit one for node position comparison. This limits a single tree to 2^32 - 1 nodes."
    ),
    .trait(
      name: "ENABLE_EXPERIMENTAL_LRU",
      // 実験段階のノンコピーLRUCacheを公開する。APIは変更される可能性がある。
      description:
        "Expose the experimental noncopyable LRUCache. Its API may change."
    ),
    .trait(
      name: "ENABLE_OPTIONAL_ELEMENT_BUFFER",
      // AcCollections経由でOptionalElementBufferを公開する。競技プログラミング向けの低水準ユーティリティで、汎用Swift APIとしての契約を再検討している間は明示的な有効化を必要とする。
      description:
        "Expose OptionalElementBuffer through AcCollections. This low-level competitive-programming utility is opt-in while its general-purpose Swift contract is being reconsidered."
    ),
    .trait(
      name: "DISABLE_OFFSET_OVERFLOW_GUARD",
      // パスビットマップやコンパクトな付帯情報のtraitが有効な場合も含め、容量のオーバーフロー検査を無効にする。
      description: "Disable capacity overflow guards, including when path bitmap or compact metadata traits are enabled."
    ),
    .trait(
      name: "NORMAL_RELEASE_TEST",
      // Releaseのテスト実行で、重い性能テストを有効にする。
      description: "Enable heavy performance tests in Release test runs."
    ),
    .trait(
      name: "NORMAL_DEBUG_TEST",
      // Debugのテスト実行で、木の内部検査とカウンタを有効にする。
      description: "Enable internal tree checks and counters for Debug test runs."
    ),
    .trait(
      name: "CANDIDATE_DEBUG_TEST",
      // リリース候補のDebugテストで、内部検査を有効にする。
      description: "Enable internal checks for release-candidate Debug tests.",
      enabledTraits: [
        "ENABLE_TREE_INVARIANT", "ENABLE_TREE_ALLOCATION_COUNTER",
        "ENABLE_TREE_COPY_COUNTER", "ENABLE_TREE_ASSERT_INTERNAL",
        "ENABLE_UNSAFE_TREE_ASSERT_INTERNAL",
      ]
    ),
    .trait(
      name: "CANDIDATE_RELEASE_TEST",
      // XCTestの性能計測を含めずに、リリース候補のReleaseテストを実行する。
      description:
        "Run release-candidate Release tests without XCTest performance measurements."
    ),
    .trait(
      name: "ENABLE_TREE_ALLOCATION_COUNTER",
      // テスト用に、メモリ確保とノード・payloadの生存期間に関するカウンタを有効にする。
      description: "Enable allocation and node/payload lifetime counters for tests."
    ),
    .trait(
      name: "ENABLE_TREE_COPY_COUNTER",
      // テスト用に、CoWによるバッファのコピーを数える。
      description: "Count copy-on-write buffer copies for tests."
    ),
    .trait(
      name: "ENABLE_TREE_ASSERT_INTERNAL",
      // Debugビルドで、木の内部アサーションを有効にする。
      description: "Enable internal tree assertions in Debug builds."
    ),
    .trait(
      name: "ENABLE_TREE_INVARIANT",
      // テストヘルパーで、赤黒木の不変条件の検査を有効にする。
      description: "Enable red-black tree invariant checks in test helpers."
    ),
    .trait(
      name: "ENABLE_UNSAFE_TREE_ASSERT_INTERNAL",
      // Debugビルドで、unsafeな木の層の内部アサーションを有効にする。
      description: "Enable internal assertions of the unsafe tree layer in Debug builds."
    ),
    .trait(
      name: "ENABLE_DEATH_TESTS",
      // 既定では有効にならないプラットフォームで、Swift Testingの子プロセス終了テストをコンパイル・実行する。
      description:
        "Compile and run Swift Testing subprocess exit tests on platforms where they are not enabled by default."
    ),
  ],
  dependencies: [
    .package(
      url: "https://github.com/swiftlang/swift-docc-plugin.git",
      from: "1.4.1"
    ),
  ],
  targets: [
    // Targets are the basic building blocks of a package, defining a module or a test suite.
    // Targets can depend on other targets in this package and products from dependencies.

    .target(
      name: "AcCollections",
      dependencies: [
        "RedBlackTreeCollections",
        "NextPermutationModule",
        .target(
          name: "OptionalElementBufferModule",
          condition: .when(traits: ["ENABLE_OPTIONAL_ELEMENT_BUFFER"])
        ), "ElementBufferModule",
      ],
      swiftSettings: _settings + [.strictMemorySafety()]
    ),
    .testTarget(
      name: "AcCollectionsTests",
      dependencies: ["AcCollections", "RedBlackTreeCollections"],
      swiftSettings: _settings
    ),
    .target(
      name: "RedBlackTreeCollections",
      path: "Sources/RedBlackTreeCollections",
      exclude: ["Documentation"],
      swiftSettings: _treeSettings
    ),
    .target(
      name: "RedBlackTreeFixture",
      dependencies: ["RedBlackTreeCollections"],
      path: "Tests/RedBlackTreeFixture",
      swiftSettings: _settings
    ),
    .testTarget(
      name: "RedBlackTreeTests",
      dependencies: [
        "RedBlackTreeCollections", "RedBlackTreeFixture",
      ],
      exclude: ["Experimental/MultiSetAlgebra/README.md"],
      swiftSettings: _settings
    ),
    .testTarget(
      name: "RedBlackTreeLegacyTests",
      dependencies: [],
      swiftSettings: _settings
    ),
    .testTarget(
      name: "RedBlackTreeTreeTests",
      dependencies: [
        "RedBlackTreeCollections", "RedBlackTreeFixture", "NextPermutationModule",
      ],
      swiftSettings: _settings
    ), .target(name: "CppBehaviorReference", path: "Tests/CppBehaviorReference", publicHeadersPath: "include"),
    .testTarget(
      name: "CppBehaviorReferenceTests",
      dependencies: [
        "CppBehaviorReference", "AcCollections", "RedBlackTreeCollections",
      ],
      swiftSettings: _settings
    ),
    .target(
      name: "OptionalElementBufferModule",
      swiftSettings: [
        .enableExperimentalFeature("Lifetimes"),
      ]
    ),
    .testTarget(
      name: "OptionalElementBufferModuleTests",
      dependencies: ["OptionalElementBufferModule"],
      swiftSettings: _settings
    ),
    .target(
      name: "ElementBufferModule",
      swiftSettings: [
        .enableExperimentalFeature("Lifetimes"),
      ]
    ),
    .testTarget(
      name: "ElementBufferModuleTests",
      dependencies: ["ElementBufferModule"],
      swiftSettings: _settings
    ),
    .target(
      name: "NextPermutationModule",
      dependencies: [],
      swiftSettings: _settings + [
        .enableExperimentalFeature("Lifetimes"),
      ]
    ),
    .testTarget(
      name: "PermutationTests",
      dependencies: [
        "NextPermutationModule",
      ],
      swiftSettings: _settings + [.enableExperimentalFeature("Lifetimes")]
    ),
  ]
)
