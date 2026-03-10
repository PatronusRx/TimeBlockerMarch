import Foundation

public actor SyncService {
    private let persistenceService: ActivityPersisting
    private let supabaseService: SupabaseService

    public init(
        persistenceService: ActivityPersisting,
        supabaseService: SupabaseService
    ) {
        self.persistenceService = persistenceService
        self.supabaseService = supabaseService
    }

    public func sync() async throws {
        let localActivities = persistenceService.loadActivities()
        if !localActivities.isEmpty {
            try await supabaseService.uploadActivities(localActivities)
        }

        let cloudActivities = try await supabaseService.fetchActivities()
        let mergedActivities = merge(local: localActivities, cloud: cloudActivities)
        let latestTimestamp = mergedActivities.map(\.updatedAt).max() ?? Date()

        if cloudActivities.isEmpty && !localActivities.isEmpty {
            persistenceService.saveActivities(localActivities, lastModified: latestTimestamp)
            return
        }

        persistenceService.saveActivities(mergedActivities, lastModified: latestTimestamp)
    }

    private func merge(local: [Activity], cloud: [Activity]) -> [Activity] {
        var mergedByID = Dictionary(uniqueKeysWithValues: cloud.map { ($0.id, $0) })

        for localActivity in local {
            guard mergedByID[localActivity.id] != nil else {
                mergedByID[localActivity.id] = localActivity
                continue
            }

            mergedByID[localActivity.id] = localActivity
        }

        return mergedByID.values.sorted { lhs, rhs in
            if lhs.startTime == rhs.startTime {
                return lhs.updatedAt > rhs.updatedAt
            }
            return lhs.startTime < rhs.startTime
        }
    }
}
