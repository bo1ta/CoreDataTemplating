//
//  BaseRepository.swift
//  WorkoutM8
//
//  Created by Alexandru Solomon on 29.08.2025.
//

public protocol BaseRepository {
  var readOnlyStore: ReadOnlyStore { get }
  var writeOnlyStore: WriteOnlyStore { get }
}

public extension BaseRepository {
  var readOnlyStore: ReadOnlyStore {
    CoreDataStore.readOnlyStore()
  }
  
  var writeOnlyStore: WriteOnlyStore {
    CoreDataStore.writeOnlyStore()
  }
}
