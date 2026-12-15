import Foundation
import SwiftData
import Testing
@testable import Fitness

@Test @MainActor
func futureWorkoutKeepsItsDayAndTimestampsAfterReopening() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, url: directory.appendingPathComponent("fitness.store"))
    let start = Date(timeIntervalSince1970: 1_800_057_540)
    let finish = start.addingTimeInterval(120)
    let future = start.addingTimeInterval(7 * 24 * 60 * 60)
    let day = WorkoutDay.from(future)
    let updatedTitle = "Ноги"
    let workoutID: UUID
    let otherID: UUID

    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let store = WorkoutStore(context: container.mainContext)
        let workout = try store.create(on: future)
        workoutID = workout.id
        otherID = try store.create(on: start).id
        #expect(workout.startedAt == nil)
        #expect(workout.finishedAt == nil)

        try store.finish(workout, at: finish)
        #expect(workout.finishedAt == nil)
        try store.start(workout, at: start)
        #expect(workout.startedAt == start)
        #expect(workout.finishedAt == nil)
    }

    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        let workout = try #require(context.fetch(FetchDescriptor<Workout>()).first { $0.id == workoutID })
        let store = WorkoutStore(context: context)
        #expect(workout.startedAt == start)
        #expect(workout.finishedAt == nil)

        try store.start(workout, at: finish)
        #expect(workout.startedAt == start)
        try store.finish(workout, at: finish)
        #expect(workout.finishedAt == finish)
        try store.finish(workout, at: future)
        try store.start(workout, at: future)
    }

    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        let workout = try #require(context.fetch(FetchDescriptor<Workout>()).first { $0.id == workoutID })
        #expect(workout.startedAt == start)
        #expect(workout.finishedAt == finish)
        workout.title = updatedTitle
        try context.save()
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let saved = try reopened.mainContext.fetch(FetchDescriptor<Workout>())
    let workout = try #require(saved.first { $0.id == workoutID })
    let other = try #require(saved.first { $0.id == otherID })
    #expect(workout.title == updatedTitle)
    #expect(workout.date == day)
    #expect(workout.startedAt == start)
    #expect(workout.finishedAt == finish)
    #expect(other.startedAt == nil)
    #expect(other.finishedAt == nil)
}

@Test @MainActor
func failedTimestampSavesRestoreThePreviousMarks() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let schema = Schema(FitnessApp.modelTypes)
    let url = directory.appendingPathComponent("fitness.store")
    let start = Date(timeIntervalSince1970: 1_800_057_540)
    let finish = start.addingTimeInterval(120)
    let startedID: UUID
    do {
        let configuration = ModelConfiguration(schema: schema, url: url)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let store = WorkoutStore(context: container.mainContext)
        _ = try store.create(on: start)
        let started = try store.create(on: finish)
        started.startedAt = start
        startedID = started.id
        try container.mainContext.save()
    }

    let configuration = ModelConfiguration(schema: schema, url: url, allowsSave: false)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    let context = container.mainContext
    let store = WorkoutStore(context: context)
    let workouts = try context.fetch(FetchDescriptor<Workout>())
    let pending = try #require(workouts.first { $0.id != startedID })
    let started = try #require(workouts.first { $0.id == startedID })

    pending.title = "Несохранённое название"
    #expect(throws: Error.self) { try store.start(pending, at: start) }
    #expect(pending.startedAt == nil)
    #expect(pending.finishedAt == nil)
    #expect(pending.title == "Несохранённое название")

    #expect(throws: Error.self) { try store.finish(started, at: finish) }
    #expect(started.startedAt == start)
    #expect(started.finishedAt == nil)
}
