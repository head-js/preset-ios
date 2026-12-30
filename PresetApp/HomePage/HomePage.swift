import SwiftUI

final class HomePage: UIHostingController<HomePage.View> {
    init(onGotoPermission: @escaping () -> Void) {
        super.init(rootView: View(onGotoPermission: onGotoPermission))
    }

    @objc required dynamic init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
