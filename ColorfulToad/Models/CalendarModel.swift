import EventKit
import Foundation
import Observation
import WidgetKit

/// The app's side of calendar components: asks for calendar access, lists the calendars and
/// the upcoming events, and reloads them when the calendar database changes.
@MainActor
@Observable
final class CalendarModel {
    private(set) var events: [CalendarEvent] = []
    private(set) var calendars: [CalendarInfo] = []
    private(set) var status: EKAuthorizationStatus
    private let store = EKEventStore()
    private var observer: NSObjectProtocol?

    init() {
        status = EKEventStore.authorizationStatus(for: .event)
        reload()
        observer = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged, object: store, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.reload()
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }

    var hasAccess: Bool { status == .fullAccess }

    /// Shows the system prompt the first time; later it only reads the answer.
    func requestAccess() async {
        if status == .notDetermined {
            _ = try? await store.requestFullAccessToEvents()
        }
        status = EKEventStore.authorizationStatus(for: .event)
        reload()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func reload() {
        status = EKEventStore.authorizationStatus(for: .event)
        guard hasAccess else {
            events = []
            calendars = []
            return
        }
        events = CalendarReader.events(at: .now, store: store)
        calendars = CalendarReader.calendars(store: store)
    }
}
