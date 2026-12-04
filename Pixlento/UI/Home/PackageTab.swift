import SwiftUI

struct PackageTab: View {
    let folder: FolderEntity
    let onRefresh: () async -> Void
    let onOpenRenew: () -> Void

    var body: some View {
        RefreshableTabContent(onRefresh: onRefresh) {
            GlassCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Twój pakiet")
                            .font(AppFont.labelLarge)
                            .mutedText()
                        Spacer()
                        StatusPill(active: folder.subscriptionActive)
                    }
                    Text(folder.packageName)
                        .font(AppFont.headlineSmall)
                        .padding(.top, 8)
                    if folder.subscriptionActive {
                        Text(Format.daysRemaining(folder.daysRemaining))
                            .font(AppFont.displayMedium)
                            .foregroundStyle(Palette.accent)
                            .glow()
                            .padding(.top, 24)
                        Text(Format.daysLabel(folder.daysRemaining))
                            .font(AppFont.bodyLarge)
                            .mutedText()
                    } else {
                        Text("Wybierz pakiet, żeby korzystać z analityki swoich breloków.")
                            .font(AppFont.bodyMedium)
                            .mutedText()
                            .padding(.top, 8)
                        GlassButton(action: onOpenRenew) {
                            Text("Wybierz pakiet")
                        }
                        .padding(.top, 24)
                    }
                }
                .padding(24)
            }
            if folder.subscriptionActive {
                GlassButton(filled: false, action: onOpenRenew) {
                    Text("Przedłuż pakiet")
                }
            }
            SyncedLabel(syncedAt: folder.lastSyncedAt)
        }
    }
}
