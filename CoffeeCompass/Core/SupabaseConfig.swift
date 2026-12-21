import Foundation
import Supabase

enum SupabaseConfig {
    /// Project URL из панели Supabase, например https://abcdxyz.supabase.co
    static let urlString = "https://YOUR-PROJECT-ID.supabase.co"
    /// Публичный (publishable) ключ. Секретные ключи сюда вставлять нельзя.
    static let publishableKey = "YOUR_SUPABASE_PUBLISHABLE_KEY"

    static var url: URL { URL(string: urlString)! }

    static let client = SupabaseClient(supabaseURL: url, supabaseKey: publishableKey)

    /// Пока значения не заполнены, приложение работает на моковых данных.
    static var isConfigured: Bool {
        !urlString.contains("YOUR-PROJECT")
            && !publishableKey.hasPrefix("YOUR_")
            && URL(string: urlString)?.host != nil
    }
}
