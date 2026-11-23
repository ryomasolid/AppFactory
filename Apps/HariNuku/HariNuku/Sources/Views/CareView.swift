import SwiftData
import SwiftUI

/// 「お世話」タブ：爪切り・おふろ・床材・回し車・健診の前回と次回。
struct CareView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Hedgehog.position) private var hogs: [Hedgehog]
    @AppStorage(Current.key) private var current = ""
    @State private var pastFor: CareKind?

    private var hog: Hedgehog? { Current.pick(hogs, current) }

    var body: some View {
        NavigationStack {
            List {
                if let hog {
                    Section {
                        HogSwitcher(hogs: hogs, current: $current)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets())
                    }
                    Section {
                        ForEach(CarePlan.slots(lastDone: hog.lastCare)) { slot in
                            row(slot, hog)
                        }
                    } footer: {
                        Text("めやす：回し車を洗う 3日・床材 7日・爪切りとおふろ 30日・健康診断 1年。「やった」を押すと、きょうの日付で記録します。")
                    }
                    Section("最近のお世話") { history(hog) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.cream.ignoresSafeArea())
            .navigationTitle("お世話")
            .sheet(item: $pastFor) { kind in
                if let hog { PastCareSheet(hog: hog, kind: kind) }
            }
        }
    }

    private func row(_ slot: CareSlot, _ hog: Hedgehog) -> some View {
        HStack(spacing: 12) {
            Image(systemName: slot.kind.symbol)
                .frame(width: 28, height: 28)
                .foregroundStyle(Palette.acorn)
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.kind.label).foregroundStyle(Palette.ink)
                Text(slot.last.map { "前回 \(Fmt.day($0))" } ?? "まだ記録がありません")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let left = slot.daysLeft() { DueText(days: left) }
            Button("やった") {
                context.insert(CareDone(kind: slot.kind, hog: hog))
                Task { await Alarms.reschedule(context) }
            }
            .buttonStyle(.bordered)
            .font(.footnote)
            .accessibilityIdentifier("done-\(slot.kind.rawValue)")
        }
        .contextMenu {
            Button("別の日にやった…", systemImage: "calendar") { pastFor = slot.kind }
        }
    }

    @ViewBuilder
    private func history(_ hog: Hedgehog) -> some View {
        let list = (hog.cares ?? []).sorted { $0.on > $1.on }.prefix(20)
        if list.isEmpty { Text("まだ記録がありません").foregroundStyle(.secondary) }
        ForEach(Array(list)) { c in
            HStack {
                Label(c.kind.label, systemImage: c.kind.symbol).foregroundStyle(Palette.ink)
                Spacer()
                Text(Fmt.day(c.on)).foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .swipeActions {
                Button("削除", role: .destructive) { context.delete(c) }
            }
        }
    }
}

/// 過去の日付でお世話を記録する。
private struct PastCareSheet: View {
    let hog: Hedgehog
    let kind: CareKind
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var day = Date()

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("やった日", selection: $day, in: ...Date(), displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            .navigationTitle(kind.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        context.insert(CareDone(on: day, kind: kind, hog: hog))
                        Task { await Alarms.reschedule(context) }
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
