//===----------------------------------------------------------------------===//
//
// This source file is part of the swift-ac-collections project.
//
// Copyright (c) 2024-2026 narumij.
// Licensed under the Apache License v2.0.
//
// SPDX-License-Identifier: Apache-2.0
//
// This implementation includes code derived from LLVM libc++'s red-black tree
// implementation, originally distributed under the Apache License v2.0 with
// LLVM Exceptions.
//
// Copyright © 2003-2026 The LLVM Project.
// Licensed under the Apache License v2.0 with LLVM Exceptions.
// The original license can be found at https://llvm.org/LICENSE.txt
//
// This Swift implementation includes modifications and adaptations made by
// narumij.
//
//===----------------------------------------------------------------------===//

#if DEBUG
  @testable import RedBlackTreeCollections

  extension UnsafeTreeV2 {

    /// 木の状態をGraphvizのdigraphとして返します。
    public func ___graphviz() -> Graphviz.Digraph {
      buildGraphviz()
    }
  }

  extension UnsafeTreeHostV2 {

    /// 木の状態をGraphvizのdigraphとして返します。
    ///
    /// デバッガで次のようにすると、Graphvizのソースをコンソールに出力できます。
    ///
    /// ```
    /// p print(set.___graphviz())
    /// ```
    ///
    /// - 要素を持つノードは赤黒の丸で、値と`#tracking tag`を表示します。
    /// - 回収済みのノードは灰色で、世代(recycle count)を表示します。
    ///   回収スタックは`stack`から破線でたどれます。
    /// - 回収済みノードの子・親リンクは、`GRAPHVIZ_DEBUG`構成でなければ古い値が残るため描きません。
    public func ___graphviz() -> Graphviz.Digraph {
      __tree_.___graphviz()
    }
  }

  public enum Graphviz {}

  extension Graphviz {

    public struct Digraph {
      var options: [Option] = []
      var nodes: [Node] = []
      var edges: [Edge] = []
    }

    struct Node {
      var id: String
      var properties: [NodeProperty]
    }

    enum Shape: String {
      case circle
      case note
    }

    enum Style: String {
      case filled
      case dashed
    }

    enum Color: String {
      case white
      case black
      case red
      case blue
      case gray
      case lightYellow = "lightyellow"
    }

    enum LabelJust: String {
      case l
      case r
    }

    enum Port: String {
      case n
      case nw
      case w
      case sw
      case s
      case se
      case e
      case ne
    }

    enum Spline: String {
      case line
    }

    enum Option {
      case splines(Spline)
    }

    enum NodeProperty {
      case shape(Shape)
      case style(Style)
      case fillColor(Color)
      case fontColor(Color)
      case label(String)
      case labelJust(LabelJust)
    }

    struct Edge {
      var from: (id: String, port: Port?)
      var to: (id: String, port: Port?)
      var properties: [EdgeProperty]
    }

    enum EdgeProperty {
      case label(String)
      case labelAngle(Double)
      case style(Style)
    }
  }

  extension Graphviz {

    /// ノードに表示する値。`RedBlackTreePair`は型名を省き、キーと値の組だけを表示します。
    static func valueText(_ value: Any) -> String {
      let children = Mirror(reflecting: value).children
      if children.count == 1, let child = children.first, child.label == "tuple" {
        return "\(child.value)"
      }
      return "\(value)"
    }

    /// Graphvizのラベル文字列として安全な形に変換します。
    static func escape(_ s: String) -> String {
      s.reduce(into: "") { result, c in
        switch c {
        case "\\": result += "\\\\"
        case "\"": result += "\\\""
        case "\n": result += "\\n"
        default: result.append(c)
        }
      }
    }
  }

  extension Array where Element == Graphviz.NodeProperty {
    static func circle(fill: Graphviz.Color, font: Graphviz.Color = .black) -> Self {
      [.shape(.circle), .style(.filled), .fillColor(fill), .fontColor(font)]
    }
    static var red: Self { circle(fill: .red) }
    static var black: Self { circle(fill: .black, font: .white) }
    static var blue: Self { circle(fill: .blue, font: .white) }
    static var gray: Self { circle(fill: .gray, font: .white) }
  }

  extension Array where Element == Graphviz.EdgeProperty {
    static var begin: Self { [.label(""), .labelAngle(45)] }
    static var left: Self { [.label("left"), .labelAngle(45)] }
    static var right: Self { [.label("right"), .labelAngle(-45)] }
    static var next: Self { [.label("next"), .labelAngle(45), .style(.dashed)] }
  }

  extension Graphviz.NodeProperty: CustomStringConvertible {
    var description: String {
      switch self {
      case .shape(let shape): "shape = \(shape.rawValue)"
      case .style(let style): "style = \(style.rawValue)"
      case .fillColor(let color): "fillcolor = \(color.rawValue)"
      case .fontColor(let color): "fontcolor = \(color.rawValue)"
      case .label(let s): "label = \"\(Graphviz.escape(s))\""
      case .labelJust(let l): "labeljust = \(l.rawValue)"
      }
    }
  }

  extension Graphviz.EdgeProperty: CustomStringConvertible {
    var description: String {
      switch self {
      case .label(let label): "label = \"\(Graphviz.escape(label))\""
      case .labelAngle(let angle): "labelangle = \(angle)"
      case .style(let style): "style = \(style.rawValue)"
      }
    }
  }

  extension Graphviz.Option: CustomStringConvertible {
    var description: String {
      switch self {
      case .splines(let s): "splines = \(s.rawValue)"
      }
    }
  }

  extension Graphviz.Node: CustomStringConvertible {
    var description: String {
      "\(id) [\(properties.map(\.description).joined(separator: " "))];"
    }
  }

  extension Graphviz.Edge: CustomStringConvertible {
    private func endpoint(_ p: (id: String, port: Graphviz.Port?)) -> String {
      p.port.map { "\(p.id):\($0.rawValue)" } ?? p.id
    }
    var description: String {
      "\(endpoint(from)) -> \(endpoint(to)) [\(properties.map(\.description).joined(separator: " "))];"
    }
  }

  extension Graphviz.Digraph: CustomStringConvertible {
    public var description: String {
      let lines =
        options.map { "\($0.description);" }
        + nodes.map(\.description)
        + edges.map(\.description)
      return "digraph {\n" + lines.map { "  " + $0 }.joined(separator: "\n") + "\n}"
    }
  }

  extension UnsafeTreeV2 {

    func buildGraphviz() -> Graphviz.Digraph {
      /// ノードのGraphviz上のID。特殊ノードは名前、それ以外は`n` + tracking tag。
      func id(_ p: _NodePtr) -> String {
        p == end ? "end" : "n\(p.pointee.___tracking_tag)"
      }
      func tagLabel(_ p: _NodePtr) -> String {
        switch p {
        case nullptr: "-"
        case end: "end"
        default: "#\(p.pointee.___tracking_tag)"
        }
      }

      let nodes = (0..<_buffer.header.freshPoolUsedCount).map {
        try! __retrieve_(_TrackingTag($0)).get()
      }
      let live = nodes.filter { $0.pointee.___has_payload_content }
      let recycled = nodes.filter { !$0.pointee.___has_payload_content }

      var digraph = Graphviz.Digraph()
      digraph.options.append(.splines(.line))

      for p in live {
        let value = Graphviz.valueText(p.__value_(as: _PayloadValue.self).pointee)
        let color: [Graphviz.NodeProperty] = p.__is_black_ ? .black : .red
        digraph.nodes.append(
          .init(id: id(p), properties: color + [.label("\(value)\n\n\(tagLabel(p))")]))
      }
      for p in recycled {
        digraph.nodes.append(
          .init(
            id: id(p),
            properties: .gray + [.label("\(tagLabel(p))\ngen \(p.pointee.___recycle_count)")]))
      }
      for name in ["begin", "stack", "end"] {
        digraph.nodes.append(.init(id: name, properties: .blue + [.label(name)]))
      }
      digraph.nodes.append(.init(id: "header", properties: headerNote(tagLabel)))

      if __root != nullptr {
        digraph.edges.append(.init(from: ("end", .sw), to: (id(__root), .n), properties: .left))
      }
      if __begin_node_ != nullptr {
        digraph.edges.append(.init(from: ("begin", .s), to: (id(__begin_node_), .n), properties: .begin))
      }
      for p in live {
        if p.__left_ != nullptr {
          digraph.edges.append(.init(from: (id(p), .sw), to: (id(p.__left_), .n), properties: .left))
        }
        if p.__right_ != nullptr {
          digraph.edges.append(.init(from: (id(p), .se), to: (id(p.__right_), .n), properties: .right))
        }
      }
      // 回収スタックは__left_で次の回収済みノードへつながる
      var from = "stack"
      var p = _buffer.header.recycleHead
      while p != nullptr {
        digraph.edges.append(.init(from: (from, .s), to: (id(p), .n), properties: .next))
        from = id(p)
        p = p.__left_
      }
      return digraph
    }

    private func headerNote(_ tagLabel: (_NodePtr) -> String) -> [Graphviz.NodeProperty] {
      var lines = [
        "[Header]",
        "count: \(count)",
        "capacity: \(capacity)",
        "root: \(tagLabel(__root))",
        "begin: \(tagLabel(__begin_node_))",
        "initializedCount: \(_buffer.header.freshPoolUsedCount)",
        "recycleCount: \(_buffer.header.recycleCount)",
        "recycleHead: \(tagLabel(_buffer.header.recycleHead))",
        "__tree_invariant: \(__tree_invariant(__root))",
      ]
      #if _TREE_COPY_COUNTER
        lines.append("copyCount: \(_buffer.header.copyCount)")
      #endif
      return [
        .shape(.note),
        .label(lines.joined(separator: "\n")),
        .labelJust(.l),
        .style(.filled),
        .fillColor(.lightYellow),
        .fontColor(.black),
      ]
    }
  }
#endif
