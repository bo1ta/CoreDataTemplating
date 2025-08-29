//
//  CoreDataStore+ReadOnlyStore.swift
//  Storage
//
//  Created by Alexandru Solomon on 08.06.2025.
//

import CoreData

// MARK: - CoreDataStore + ReadOnlyStore

extension CoreDataStore: ReadOnlyStore {
  public func performRead<ResultType>(_ readClosure: @escaping ReadStorageClosure<ResultType>) async -> ResultType {
    await viewStorage.perform {
      readClosure(self.viewStorage)
    }
  }

  public func objectCount(ofType type: (some EntityType).Type, predicate: NSPredicate?) async -> Int {
    await performRead { storage in
      storage.countObjects(ofType: type, matching: predicate)
    }
  }

  public func allObjects<T: EntityType>(
    ofType type: T.Type,
    predicate: Predicate<T>?,
    sortedBy descriptors: [NSSortDescriptor]? = nil)
    async -> [T.ReadOnlyType]
  {
    await performRead { storage in
      storage.allObjects(ofType: type, matching: predicate, sortedBy: descriptors)
        .map { $0.toReadOnly() }
    }
  }

  public func allObjects<T: EntityType>(
    ofType type: T.Type,
    fetchLimit: Int,
    predicate: Predicate<T>?,
    sortedBy descriptors: [NSSortDescriptor]? = nil)
    async -> [T.ReadOnlyType]
  {
    await performRead { storage in
      storage.allObjects(ofType: type, fetchLimit: fetchLimit, matching: predicate, sortedBy: descriptors)
        .map { $0.toReadOnly() }
    }
  }

  public func firstObject<T: EntityType>(ofType type: T.Type, predicate: Predicate<T>?) async -> T.ReadOnlyType? {
    await performRead { storage in
      storage.firstObject(of: type, matching: predicate)?.toReadOnly()
    }
  }

  public func entityListener<T: EntityType>(
    matching predicate: Predicate<T>)
    -> AsyncEntityListener<T>
  {
    AsyncEntityListener(predicate: predicate)
  }

  public func createFetchedResultsController<T: EntityType>(
    forType type: T.Type,
    matching predicate: Predicate<T>?,
    sortDescriptors: [NSSortDescriptor] = [],
    fetchLimit: Int? = nil,
    sectionNameKeyPath: String? = nil,
    cacheName: String? = nil)
    -> NSFetchedResultsController<NSFetchRequestResult>
  {
    viewStorage.createFetchedResultsController(
      for: type,
      predicate: predicate,
      sortDescriptors: sortDescriptors,
      fetchLimit: fetchLimit,
      sectionNameKeyPath: sectionNameKeyPath,
      cacheName: cacheName)
  }
  
  public func makeAsyncFetchedResults<T: EntityType>(
    matching predicate: Predicate<T>? = nil,
    sortDescriptors: [NSSortDescriptor] = [],
    fetchLimit: Int? = nil)
    -> AsyncFetchedResults<T>
  {
    AsyncFetchedResults(sortDescriptors: sortDescriptors, predicate: predicate, fetchLimit: fetchLimit)
  }
}
