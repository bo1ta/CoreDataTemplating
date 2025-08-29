//
//  EntitySyncable.swift
//  WorkoutM8
//
//  Created by Alexandru Solomon on 29.08.2025.
//

import CoreData

public protocol EntitySyncable: Object {
  associatedtype ModelType: Sendable, Codable
  
  static func predicateForModel(_ model: ModelType) -> NSPredicate
  
  @discardableResult
  func importFromModel(_ model: ModelType, using storage: StorageType) throws -> Self

  @discardableResult
  func updateFromModel(_ model: ModelType, using storage: StorageType) throws -> Self
}
