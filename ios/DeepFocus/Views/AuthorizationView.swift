import FamilyControls
import SwiftUI

struct AuthorizationView: View {
    @Environment(AppModel.self) private var model
    @State private var isRequesting = false
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "moon.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.indigo)

            VStack(spacing: 8) {
                Text("DeepFocus")
                    .font(.largeTitle.bold())
                Text("Block distracting apps automatically whenever an iOS Focus is on.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 12) {
                Label("Uses Screen Time to restrict the apps you choose.", systemImage: "hourglass")
                Label("Your app selection never leaves this device.", systemImage: "lock.shield")
                Label("Connects to Focus through Focus Filters.", systemImage: "moon")
            }
            .font(.subheadline)
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))

            if model.authorizationStatus == .denied {
                Text("Screen Time access was denied. Allow it again to continue.")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            Button {
                isRequesting = true
                Task {
                    await model.requestAuthorization()
                    isRequesting = false
                }
            } label: {
                Group {
                    if isRequesting {
                        ProgressView()
                    } else {
                        Text("Allow Screen Time Access")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isRequesting)

            Button("Not now", action: onSkip)
                .font(.subheadline)
        }
        .padding(24)
    }
}
