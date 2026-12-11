//
//  DiaryLabel.swift
//  Cookle Playgrounds
//
//  Created by Hiromu Nakano on 9/30/24.
//

import MHUI
import SwiftData
import SwiftUI

struct DiaryLabel: View {
    private enum Layout {
        static let photoGridMinimum: CGFloat = 80
        static let titleLineLimit = 2
        static let iconWidth: CGFloat = 28
    }

    @Environment(Diary.self)
    private var diary
    var body: some View {
        rowContent
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(accessibilitySummary))
    }
}

private extension DiaryLabel {
    var rowContent: some View {
        HStack(alignment: .top) {
            dateContent
            summaryContent
        }
    }

    var dateContent: some View {
        VStack {
            Text(diary.date.formatted(.dateTime.weekday()))
                .font(.caption.bold().monospaced())
                .textCase(.uppercase)
                .foregroundStyle(.tint)
            Text(diary.date.formatted(.dateTime.day(.twoDigits).locale(.init(identifier: "en_US"))))
                .font(.title2.monospacedDigit())
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .frame(width: Layout.iconWidth)
        .mhForegroundStyle(.primaryText)
    }

    var summaryContent: some View {
        VStack(alignment: .leading) {
            LazyVGrid(columns: [.init(.adaptive(minimum: Layout.photoGridMinimum))], alignment: .leading) {
                ForEach(
                    (diary.recipes ?? []).compactMap(\.primaryPhoto)
                ) { photo in
                    CooklePhotoImage(
                        data: photo.data,
                        identity: .stored(photo.persistentModelID),
                        size: .thumbnail
                    )
                    .accessibilityHidden(true)
                }
            }
            Text(DiaryListSummary.text(
                recipeNames: (diary.recipes ?? []).map(\.name),
                note: diary.note
            ))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineLimit(Layout.titleLineLimit)
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var diaries: [Diary]
    List {
        DiaryLabel()
            .environment(diaries[0])
    }
}

private extension DiaryLabel {
    var accessibilitySummary: String {
        [
            String(localized: "Diary: \(accessibilityDate)"),
            DiaryListSummary.text(
                recipeNames: (diary.recipes ?? []).map(\.name),
                note: diary.note
            )
        ]
        .joined(separator: ". ")
    }

    var accessibilityDate: String {
        diary.date.formatted(
            .dateTime
                .year()
                .month(.wide)
                .day()
                .weekday(.wide)
        )
    }
}
