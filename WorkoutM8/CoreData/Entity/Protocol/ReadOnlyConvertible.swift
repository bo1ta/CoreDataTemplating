//
//  ReadOnlyConvertible.swift
//  WorkoutM8
//
//  Created by Alexandru Solomon on 29.08.2025.
//

public protocol ReadOnlyConvertible {
  associatedtype ReadOnlyType
  
  func toReadOnly() -> ReadOnlyType
}
