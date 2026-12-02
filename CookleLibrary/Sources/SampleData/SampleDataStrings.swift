import Foundation

enum SampleDataStrings {
    static func localized(
        _ key: String.LocalizationValue,
        locale: Locale?
    ) -> String {
        guard let locale else {
            return .init(localized: key, table: "SampleData", bundle: .module)
        }
        return .init(
            localized: LocalizedStringResource(
                key,
                table: "SampleData",
                locale: locale,
                bundle: .atURL(Bundle.module.bundleURL)
            )
        )
    }
}
