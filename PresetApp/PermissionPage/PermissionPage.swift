import SwiftUI

final class PermissionPage: UIHostingController<PermissionPage.View> {
    init() {
        super.init(rootView: View(model: Model()))
        title = "Permission"
    }

    @objc required dynamic init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
