//
//  LastTimeUpdatedChecker.swift
//  Storage
//
//  Created by Alexandru Solomon on 30.05.2025.
//

import Foundation

public enum LastTimeUpdatedChecker {
  private static func getLastUpdatedKey(forType type: (some Object).Type, withID id: UUID? = nil) -> String {
    if let id {
      "LAST_UPDATE_CHECKER_\(type.entityName)_\(id.uuidString)"
    } else {
      "LAST_UPDATE_CHECKER_\(type.entityName)"
    }
  }

  public static func isDataOld(forType type: (some Object).Type, withID id: UUID? = nil) -> Bool {
    let key = getLastUpdatedKey(forType: type, withID: id)

    guard let lastUpdated = UserDefaults.standard.object(forKey: key) as? Date else {
      return true /// No date stored means data is old/never fetched
    }

    return Date.now.timeIntervalSince(lastUpdated) > type.expirationDeadline.timeInterval
  }

  public static func storeLastUpdateDate(forType type: (some Object).Type, withID id: UUID? = nil) {
    let key = getLastUpdatedKey(forType: type, withID: id)
    UserDefaults.standard.set(Date.now, forKey: key)
  }

  public static func resetLastUpdateDate(forType type: (some Object).Type, withID id: UUID? = nil) {
    let key = getLastUpdatedKey(forType: type, withID: id)
    UserDefaults.standard.removeObject(forKey: key)
  }
}
