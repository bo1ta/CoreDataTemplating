//
//  User.swift
//  WorkoutM8
//
//  Created by Alexandru Solomon on 29.08.2025.
//

import Foundation

// sourcery:CoreDataEntity
public struct User: Codable {
  
  // sourcery:AttributePrimaryKey = "true"
  public let id: Int
  
  public let username: String
  
  public let email: String
  
  public init(id: Int, username: String, email: String) {
    self.id = id
    self.username = username
    self.email = email
  }
}
