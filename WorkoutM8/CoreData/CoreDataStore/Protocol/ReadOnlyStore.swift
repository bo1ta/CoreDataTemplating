//
//  ReadOnlyStore.swift
//  Storage
//
//  Created by Alexandru Solomon on 08.06.2025.
//

import CoreData

public typealias ReadStorageClosure<ResultType> = (StorageType) -> ResultType

// MARK: - ReadOnlyStore

public protocol ReadOnlyStore: Sendable {
  /// Perform a read operation. Uses `viewStorage`
  ///
  /// - Parameter readClosure: A closure that performs the read operation on the provided `StorageType`.
  /// - Returns: The result of the read operation.
  ///
  func performRead<ResultType>(_ readClosure: @escaping ReadStorageClosure<ResultType>) async -> ResultType

  /// Get the count of entities of the given type that match the optional predicate.
  ///
  /// - Parameters:
  ///   - type: The type of the entity to count.
  ///   - predicate: An optional `NSPredicate` to filter the entities.
  /// - Returns: The count of matching entities.
  ///
  func objectCount<T: EntityType>(ofType type: T.Type, predicate: NSPredicate?) async -> Int

  /// Get all entities of the given type that match the optional predicate.
  ///
  /// - Parameters:
  ///   - type: The type of the entity to fetch.
  ///   - predicate: An optional `NSPredicate` to filter the entities.
  /// - Returns: An array of read-only entities that match the criteria.
  ///
  func allObjects<T: EntityType>(ofType type: T.Type, predicate: Predicate<T>?, sortedBy descriptors: [NSSortDescriptor]?) async
    -> [T.ReadOnlyType]

  /// Get all entities of the given type that match the optional predicate, with a fetch limit.
  ///
  /// - Parameters:
  ///   - type: The type of the entity to fetch.
  ///   - fetchLimit: The maximum number of entities to fetch.
  ///   - predicate: An optional `NSPredicate` to filter the entities.
  /// - Returns: An array of read-only entities that match the criteria, limited by the fetch limit.
  ///
  func allObjects<T: EntityType>(
    ofType type: T.Type,
    fetchLimit: Int,
    predicate: Predicate<T>?,
    sortedBy descriptors: [NSSortDescriptor]?) async -> [T.ReadOnlyType]

  /// Get the first entity of the given type that matches the optional predicate.
  ///
  /// - Parameters:
  ///   - type: The type of the entity to fetch.
  ///   - predicate: An optional `NSPredicate` to filter the entities.
  /// - Returns: The first matching entity, or `nil` if no match is found.
  ///
  func firstObject<T: EntityType>(ofType type: T.Type, predicate: Predicate<T>?) async -> T.ReadOnlyType?

  /// Create an `AsyncEntityListener` for the given entity type that matches the specified predicate.
  ///
  /// - Parameters:
  ///   - predicate: The `NSPredicate` used to filter the entities.
  /// - Returns: An `AsyncEntityListener` that streams updates.
  ///
  func entityListener<T: EntityType>(matching predicate: Predicate<T>) -> AsyncEntityListener<T>

  /// Creates a `NSFetchedResultsController` for the given entity type that matches predicate, sort descriptors, fetchLimit, etc.
  ///
  ///
  func createFetchedResultsController<T: EntityType>(
    forType type: T.Type,
    matching predicate: Predicate<T>?,
    sortDescriptors: [NSSortDescriptor],
    fetchLimit: Int?,
    sectionNameKeyPath: String?,
    cacheName: String?) -> NSFetchedResultsController<NSFetchRequestResult>
  
  /// Create an `AsyncFetchedResults` for the given entity type that matches the specified predicate.
  ///
  func makeAsyncFetchedResults<T: EntityType>(matching predicate: Predicate<T>?, sortDescriptors: [NSSortDescriptor], fetchLimit: Int?) -> AsyncFetchedResults<T>
}
