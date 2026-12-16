import MeasureEngine
import ScreenModels
import SwiftUI

/// Where a row in the jobs list leads.
enum JobRoute: Hashable {
    case new(JobKind)
    case saved(UUID)
}

/// The guided jobs, and the ones the user has saved.
struct JobsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(Shop.self) private var shop
    var prefs = Prefs()

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.jobsPath) {
            List {
                Section {
                    ForEach(JobKind.allCases) { kind in
                        NavigationLink(value: JobRoute.new(kind)) {
                            JobRow(kind: kind, isLocked: !kind.isFree && !shop.isPro, system: prefs.system, formatter: prefs.formatter)
                        }
                        .listRowBackground(Theme.surface)
                        .accessibilityIdentifier("job-\(kind.rawValue)")
                    }
                }
                Section {
                    if model.library.jobs.isEmpty {
                        Text("Jobs you save are kept here, ready to open on site.")
                            .font(Theme.body(15))
                            .foregroundStyle(Theme.muted)
                            .listRowBackground(Theme.surface)
                    } else {
                        ForEach(model.library.jobs) { job in
                            NavigationLink(value: JobRoute.saved(job.id)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: job.name)
                                        .font(Theme.body(17, .semibold))
                                        .foregroundStyle(Theme.text)
                                    Text(LocalizedStringKey(job.form.kind.title))
                                        .font(Theme.body(14))
                                        .foregroundStyle(Theme.muted)
                                }
                                .padding(.vertical, 4)
                            }
                            .listRowBackground(Theme.surface)
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                model.removeJob(model.library.jobs[index].id)
                            }
                        }
                    }
                } header: {
                    Text("Saved")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.ground.ignoresSafeArea())
            .navigationTitle("Jobs")
            .navigationDestination(for: JobRoute.self) { route in
                switch route {
                case .new(let kind):
                    JobScreen(kind: kind, saved: nil)
                case .saved(let id):
                    if let job = model.library.jobs.first(where: { $0.id == id }) {
                        JobScreen(kind: job.form.kind, saved: job)
                    } else {
                        // The job was deleted while its screen was open.
                        Text("This job has been deleted.")
                            .font(Theme.body(17))
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }
}

/// One job in the list: a small drawing of it, its name and what it works out.
private struct JobRow: View {
    let kind: JobKind
    let isLocked: Bool
    let system: UnitSystem
    let formatter: MeasureFormatter

    var body: some View {
        HStack(spacing: 14) {
            DiagramView(
                diagram: JobForm.sample(kind, system: system).solve(system: system, formatter: formatter) { _ in "" }.diagram,
                showsTags: false
            )
            .frame(width: 54, height: 44)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(LocalizedStringKey(kind.title))
                        .font(Theme.body(18, .semibold))
                        .foregroundStyle(Theme.text)
                    if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.muted)
                            .accessibilityLabel(Text("Sample sizes until unlocked"))
                    }
                }
                Text(LocalizedStringKey(kind.summary))
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 6)
    }
}
