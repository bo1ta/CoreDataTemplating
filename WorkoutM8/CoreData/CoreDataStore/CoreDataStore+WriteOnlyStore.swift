//
//  CoreDataStore+WriteOnlyStore.swift
//  Storage
//
//  Created by Alexandru Solomon on 08.06.2025.
//

import CoreData

// MARK: - CoreDataStore + WriteOnlyStore

extension CoreDataStore: WriteOnlyStore {
  @discardableResult
  public func performWrite<ResultType>(
    _ saveSchedule: SaveSchedule,
    _ writeClosure: @escaping WriteStorageClosure<ResultType>)
    async throws -> ResultType
  {
    try await writerDerivedStorage.perform {
      let result = try writeClosure(self.writerDerivedStorage)

      switch saveSchedule {
      case .now:
        self.writerDerivedStorage.saveIfNeeded()
      case .scheduled:
        (self.writerDerivedStorage as? NSManagedObjectContext)?.processPendingChanges()
      }

      return result
    }
  }

  public func update<T: EntitySyncable>(_ model: T.ModelType, ofType type: T.Type) async throws {
    try await performWrite(.scheduled) { storage in
      guard let firstObject = storage.firstObject(of: type, matching: T.predicateForModel(model)) else {
        return
      }
      try firstObject.updateFromModel(model, using: storage)
    }
  }

  public func delete<T: EntitySyncable>(_ model: T.ModelType, ofType type: T.Type) async throws {
    try await performWrite(.scheduled) { storage in
      guard let firstObject = storage.firstObject(of: type, matching: T.predicateForModel(model)) else {
        return
      }
      storage.deleteObject(firstObject)
    }
  }

  public func synchronize<T: EntitySyncable>(_ model: T.ModelType, ofType type: T.Type) async throws {
    try await performWrite(.scheduled) { storage in
      if let firstObject = storage.firstObject(of: type, matching: T.predicateForModel(model)) {
        try firstObject.updateFromModel(model, using: storage)
      } else {
        let newObject = storage.insertNewObject(ofType: type)
        try newObject.importFromModel(model, using: storage)
      }
    }
  }

  public func synchronize<T: EntitySyncable>(_ models: [T.ModelType], ofType type: T.Type) async throws {
    try await performWrite(.scheduled) { storage in
      for model in models {
        if let firstObject = storage.firstObject(of: type, matching: T.predicateForModel(model)) {
          try firstObject.updateFromModel(model, using: storage)
        } else {
          let newObject = storage.insertNewObject(ofType: type)
          try newObject.importFromModel(model, using: storage)
        }
      }
    }

    LastTimeUpdatedChecker.storeLastUpdateDate(forType: type)
  }
}

// MARK: - WriteOnlyStore + entities

extension WriteOnlyStore {
  public func synchronize<T: EntitySyncable>(_ model: T.ModelType, ofType type: T.Type, withID id: UUID) async throws {
    try await synchronize(model, ofType: type)
    LastTimeUpdatedChecker.storeLastUpdateDate(forType: type, withID: id)
  }

  public func deleteFirst<T: EntitySyncable>(_: T.Type, where predicate: Predicate<T>) async throws {
    try await performWrite(.now) { storage in
      guard let firstObject = storage.firstObject(of: T.self, matching: predicate) else {
        return
      }
      storage.deleteObject(firstObject)
    }
  }
}
