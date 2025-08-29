//
//  ComparatorBuilding.swift
//  Predikit
//
//  Created by Alex Lynch on 3/25/18.
//  Copyright © 2018 IAM Apps. All rights reserved.
//

import Foundation

// swiftlint:disable identifier_name
public typealias Comparator<T> = (T, T) -> Bool

private func < <T: Comparable>(a: T?, b: T?) -> Bool {
  compareOptionals(a: a, b: b, nilLast: true)
}

private func > <T: Comparable>(a: T?, b: T?) -> Bool {
  compareOptionals(a: b, b: a, nilLast: false)
}

private func compareOptionals<T: Comparable>(a: T?, b: T?, nilLast: Bool = true) -> Bool {
  switch (a, b) {
  case (let realA?, let realB?): realA < realB
  case (_?, nil): nilLast
  case (nil, _?), (nil, nil): !nilLast
  }
}

public func | <Root, Value>(lhs: KeyPath<Root, Value>, rhs: GeneralComparison) -> Comparator<Root> where Value: OptionalProtocol,
  Value.WrappedType: Comparable
{
  switch rhs {
  case .asc:
    { a, b in
      a[keyPath: lhs].wrapped < b[keyPath: lhs].wrapped
    }

  case .desc:
    { a, b in
      a[keyPath: lhs].wrapped > b[keyPath: lhs].wrapped
    }
  }
}

public func | <Root>(lhs: KeyPath<Root, some Comparable>, rhs: GeneralComparison) -> Comparator<Root> {
  switch rhs {
  case .asc:
    { a, b in
      a[keyPath: lhs] < b[keyPath: lhs]
    }

  case .desc:
    { a, b in
      a[keyPath: lhs] > b[keyPath: lhs]
    }
  }
}

public func | <Root, Value>(lhs: KeyPath<Root, Value>, rhs: DateComparison) -> Comparator<Root> where Value: OptionalProtocol,
  Value.WrappedType == Date
{
  lhs | rhs.genaralComparison
}

public func | <Root>(lhs: KeyPath<Root, Date>, rhs: DateComparison) -> Comparator<Root> {
  lhs | rhs.genaralComparison
}
