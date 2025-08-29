//
//  FilterBuilding.swift
//  Predikit
//
//  Created by Alex Lynch on 2/21/18.
//  Copyright © 2018 IAM Apps. All rights reserved.
//

import Foundation

// swiftlint:disable identifier_name

public typealias Filter<T> = (T) -> Bool

public func == <S, E: Equatable>(lhs: KeyPath<S, E>, rhs: E) -> Filter<S> {
  {
    $0[keyPath: lhs] == rhs
  }
}

public func == <S, E: Equatable>(lhs: KeyPath<S, E?>, rhs: E) -> Filter<S> {
  {
    if let e = $0[keyPath: lhs] {
      e == rhs
    } else {
      false
    }
  }
}

public func != <S, E: Equatable>(lhs: KeyPath<S, E>, rhs: E) -> Filter<S> {
  !(lhs == rhs)
}

public func != <S, E: Equatable>(lhs: KeyPath<S, E?>, rhs: E) -> Filter<S> {
  !(lhs == rhs)
}

public func == <S, E: Equatable>(lhs: KeyPath<S, E>, rhs: E?) -> Filter<S> {
  { s in
    s[keyPath: lhs] == rhs
  }
}

public func != <S, E: Equatable>(lhs: KeyPath<S, E>, rhs: E?) -> Filter<S> {
  !(lhs == rhs)
}

public func < <S, C: Comparable>(lhs: KeyPath<S, C>, rhs: C) -> Filter<S> {
  {
    $0[keyPath: lhs] < rhs
  }
}

public func > <S, C: Comparable>(lhs: KeyPath<S, C>, rhs: C) -> Filter<S> {
  {
    $0[keyPath: lhs] > rhs
  }
}

public func <= <S, C: Comparable>(lhs: KeyPath<S, C>, rhs: C) -> Filter<S> {
  {
    $0[keyPath: lhs] <= rhs
  }
}

public func >= <S, C: Comparable>(lhs: KeyPath<S, C>, rhs: C) -> Filter<S> {
  {
    $0[keyPath: lhs] >= rhs
  }
}

public func < <S, C: Comparable>(lhs: KeyPath<S, C?>, rhs: C) -> Filter<S> {
  {
    if let c = $0[keyPath: lhs] {
      c < rhs
    } else {
      false
    }
  }
}

public func > <S, C: Comparable>(lhs: KeyPath<S, C?>, rhs: C) -> Filter<S> {
  {
    if let c = $0[keyPath: lhs] {
      c > rhs
    } else {
      false
    }
  }
}

public func <= <S, C: Comparable>(lhs: KeyPath<S, C?>, rhs: C) -> Filter<S> {
  {
    if let c = $0[keyPath: lhs] {
      c <= rhs
    } else {
      false
    }
  }
}

public func >= <S, C: Comparable>(lhs: KeyPath<S, C?>, rhs: C) -> Filter<S> {
  {
    if let c = $0[keyPath: lhs] {
      c >= rhs
    } else {
      false
    }
  }
}

public prefix func ! <S>(filter: @escaping Filter<S>) -> Filter<S> {
  {
    !filter($0)
  }
}

public func && <S>(lhs: @escaping Filter<S>, rhs: @escaping Filter<S>) -> Filter<S> {
  {
    lhs($0) && rhs($0)
  }
}

public func || <S>(lhs: @escaping Filter<S>, rhs: @escaping Filter<S>) -> Filter<S> {
  {
    lhs($0) || rhs($0)
  }
}

public prefix func ! <S>(keyPath: KeyPath<S, Bool>) -> Filter<S> {
  {
    !$0[keyPath: keyPath]
  }
}

public func && <S>(lhs: @escaping Filter<S>, rhs: KeyPath<S, Bool>) -> Filter<S> {
  {
    lhs($0) && $0[keyPath: rhs]
  }
}

public func || <S>(lhs: @escaping Filter<S>, rhs: KeyPath<S, Bool>) -> Filter<S> {
  {
    lhs($0) || $0[keyPath: rhs]
  }
}

public func && <S>(lhs: KeyPath<S, Bool>, rhs: @escaping Filter<S>) -> Filter<S> {
  {
    $0[keyPath: lhs] && rhs($0)
  }
}

public func || <S>(lhs: KeyPath<S, Bool>, rhs: @escaping Filter<S>) -> Filter<S> {
  {
    $0[keyPath: lhs] || rhs($0)
  }
}

public func && <S>(lhs: KeyPath<S, Bool>, _: KeyPath<S, Bool>) -> Filter<S> {
  {
    $0[keyPath: lhs] && $0[keyPath: lhs]
  }
}

public func || <S>(lhs: KeyPath<S, Bool>, _: KeyPath<S, Bool>) -> Filter<S> {
  {
    $0[keyPath: lhs] || $0[keyPath: lhs]
  }
}

public func | <S>(lhs: KeyPath<S, String>, rhs: StringOperator) -> Filter<S> {
  {
    filter(from: rhs)($0[keyPath: lhs])
  }
}

public func | <S>(lhs: KeyPath<S, String?>, rhs: StringOperator) -> Filter<S> {
  {
    if let string = $0[keyPath: lhs] {
      filter(from: rhs)(string)
    } else {
      false
    }
  }
}

private func filter(from operator: StringOperator) -> Filter<String> {
  switch `operator` {
  case .matches(let regex, let options):
    let finalOptions = options.stringComparisonOptions.union(.regularExpression)
    return {
      ($0 as NSString).range(of: regex, options: finalOptions).location != NSNotFound
    }
  #if canImport(ObjectiveC)
  case .like(let pattern, let options):
    let predicate = NSComparisonPredicate(
      leftExpression: NSExpression.expressionForEvaluatedObject(),
      rightExpression: NSExpression(forConstantValue: pattern),
      modifier: .direct,
      type: .like,
      options: options.predicateComparisionOptions)
    return {
      predicate.evaluate(with: $0)
    }
  #endif

  case .hasPrefix(let prefix, let options):
    if options.isEmpty {
      return {
        $0.hasPrefix(prefix)
      }
    } else {
      let finalOptions = options.stringComparisonOptions
      return {
        ($0 as NSString).range(of: prefix, options: finalOptions).location == 0
      }
    }

  case .hasSuffix(let suffix, let options):
    if options.isEmpty {
      return {
        $0.hasSuffix(suffix)
      }
    } else {
      let finalOptions = options.stringComparisonOptions
      return {
        let matchingLocation = $0.count - suffix.count
        return ($0 as NSString).range(of: suffix, options: finalOptions).location == matchingLocation
      }
    }

  case .contains(let fragment, let options):
    let finalOptions = options.stringComparisonOptions
    return {
      ($0 as NSString).range(of: fragment, options: finalOptions).location != NSNotFound
    }
  }
}

public func any<S, C: Sequence>(_ keyPath: KeyPath<S, C>, match filter: @escaping Filter<C.Element>) -> Filter<S> {
  {
    let sequence = $0[keyPath: keyPath]
    return sequence.contains(where: filter)
  }
}

public func all<S, C: Sequence>(_ keyPath: KeyPath<S, C>, match filter: @escaping Filter<C.Element>) -> Filter<S> {
  {
    let sequence = $0[keyPath: keyPath]
    var hasElements = false
    var isPassing = true
    for element in sequence {
      hasElements = true
      isPassing = filter(element)
      if !isPassing { break }
    }

    return hasElements && isPassing
  }
}

public func no<S, C: Sequence>(_ keyPath: KeyPath<S, C>, match filter: @escaping Filter<C.Element>) -> Filter<S> {
  {
    let sequence = $0[keyPath: keyPath]
    return sequence.contains(where: filter)
  }
}
