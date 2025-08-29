//
//  CoreDataManageable.swift
//  LifeCoach
//
//  Created by Alexandru Solomon on 12.06.2025.
//

import CoreData

public protocol CoreDataManageable {
  var viewContextForNotifications: NSManagedObjectContext { get }

  func reset()
}
