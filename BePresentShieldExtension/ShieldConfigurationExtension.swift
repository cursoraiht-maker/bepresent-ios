import ManagedSettings
import ManagedSettingsUI
import UIKit

class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        buildMindfulShield(appName: application.localizedDisplayName ?? "This App")
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        buildMindfulShield(appName: application.localizedDisplayName ?? "This App")
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        buildMindfulShield(appName: webDomain.domain ?? "This Website")
    }

    private func buildMindfulShield(appName: String) -> ShieldConfiguration {
        let subtitleText = buildSubtitle(appName: appName)
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: UIColor.systemIndigo.withAlphaComponent(0.25),
            icon: UIImage(systemName: "sparkles"),
            title: ShieldConfiguration.Label(
                text: "BePresent: Time's Up",
                color: .white
            ),
            subtitle: ShieldConfiguration.Label(
                text: subtitleText,
                color: .lightGray
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "Stay Present",
                color: .white
            ),
            primaryButtonBackgroundColor: .systemIndigo
        )
    }

    private func buildSubtitle(appName: String) -> String {
        let defaults = UserDefaults(suiteName: "group.com.bepresent.clone.app")
        let endTimestamp = defaults?.double(forKey: "BePresent.ActiveSessionEndTime") ?? 0
        if endTimestamp > Date().timeIntervalSince1970 {
            let remaining = Int(endTimestamp - Date().timeIntervalSince1970)
            let mins = remaining / 60
            let secs = remaining % 60
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            let endTimeStr = formatter.string(from: Date(timeIntervalSince1970: endTimestamp))
            return "\(appName) unlocks in \(String(format: "%02d:%02d", mins, secs)) (at \(endTimeStr))."
        }
        return "You've reached your limit for \(appName). Open BePresent Dev and tap Unlock to reset."
    }
}
