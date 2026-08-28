import Foundation

struct SettingsItem: Hashable {
    
    let id: UUID
    var title: String
    
    init(title: String) {
        self.id = UUID()
        self.title = title
    }
}
