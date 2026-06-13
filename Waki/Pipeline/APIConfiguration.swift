import Foundation

/// Reads pipeline configuration (provider + API key + model names) from the
/// app's Info.plist, which is populated at build time from
/// `Config/Secrets.xcconfig`. Trimming guards against stray whitespace from the
/// xcconfig substitution.
struct APIConfiguration {
    enum Provider: String {
        case openai
    }

    let provider: Provider
    let openAIKey: String
    let sttModel: String
    let llmModel: String

    /// `true` only when a non-empty key is present; the pipeline uses this to
    /// decide whether to call the network or fall back to saving the raw audio.
    var hasCredentials: Bool { !openAIKey.isEmpty }

    static let current: APIConfiguration = load()

    private static func load() -> APIConfiguration {
        let info = Bundle.main.infoDictionary ?? [:]
        let providerRaw = string(info["LLMProvider"]) ?? "openai"
        return APIConfiguration(
            provider: Provider(rawValue: providerRaw) ?? .openai,
            openAIKey: string(info["OpenAIAPIKey"]) ?? "",
            sttModel: string(info["OpenAISTTModel"]) ?? "whisper-1",
            llmModel: string(info["OpenAILLMModel"]) ?? "gpt-4o-mini"
        )
    }

    private static func string(_ value: Any?) -> String? {
        guard let raw = value as? String else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // Treat an unreplaced "$(...)" template or empty string as "not set".
        if trimmed.isEmpty || trimmed.hasPrefix("$(") { return nil }
        return trimmed
    }
}
