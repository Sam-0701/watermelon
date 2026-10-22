import Foundation
import AppKit

// MARK: - FolderAccessManager

/// Manages security-scoped bookmarks for folder access (M5).
///
/// **Architecture (from Tangerine RE):**
/// Tangerine uses `com.apple.security.files.bookmarks.app-scope` and
/// `com.apple.security.files.user-selected.read-write` entitlements.
/// The onboarding screen requests Home Folder access via `NSOpenPanel`,
/// then persists the grant as a security-scoped bookmark in UserDefaults.
final class FolderAccessManager {

    private let bookmarkKey = "com.watermelon.folderBookmark"

    // MARK: – Access Check

    /// Whether we have a valid stored bookmark.
    var hasBookmarkedAccess: Bool {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else {
            return false
        }
        // Try to resolve the bookmark to verify it's still valid
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: data,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            if isStale {
                // Bookmark is stale — re-save
                saveBookmark(for: url)
            }
            return true
        } catch {
            return false
        }
    }

    // MARK: – Save Bookmark

    /// Save a security-scoped bookmark for the given URL.
    func saveBookmark(for url: URL) {
        do {
            let bookmarkData = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(bookmarkData, forKey: bookmarkKey)
        } catch {
            print("⚠️ Failed to save bookmark: \(error.localizedDescription)")
        }
    }

    // MARK: – Access Scoped Resource

    /// Start accessing the security-scoped resource.
    /// Returns the URL if access was granted, `nil` otherwise.
    func startAccessing() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else {
            return nil
        }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: data,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            guard url.startAccessingSecurityScopedResource() else {
                return nil
            }
            return url
        } catch {
            return nil
        }
    }

    /// Stop accessing the security-scoped resource.
    func stopAccessing(_ url: URL) {
        url.stopAccessingSecurityScopedResource()
    }

    // MARK: – Clear

    /// Remove stored bookmark (for testing / reset).
    func clearBookmark() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
    }
}
