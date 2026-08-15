import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct PileListView: View {
    var store: PileStore
    var error: String
    var onOpen: (String) -> Void
    var onNew: () -> Void

    @State var confirmId: String?
    @State var showMailFallback = false
    @State var emailCopied = false
    @Environment(\.openURL) var openURL

    static let supportEmail = "pile.driver.log@gmail.com"
    static let privacyPolicyURL = URL(string: "https://jvanzura24.github.io/pile-driving-log/privacy.html")!

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("FIELD LOG")
                        .font(.system(size: 12, weight: .bold))
                        .platformKerning(1.5)
                        .foregroundStyle(Theme.accent)
                    Text("Pile Driving")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(Theme.text)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)

                if !error.isEmpty {
                    Text(error)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.warn)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.hex(0x3A1F1F))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                }

                Button(action: onNew) {
                    HStack(spacing: 8) {
                        Text("+").font(.system(size: 20, weight: .bold))
                        Text("New Pile").font(.system(size: 17, weight: .bold))
                    }
                    .foregroundStyle(Theme.accentText)
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(Theme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 16)

                if store.index.isEmpty {
                    Text("No piles logged yet.\nTap \"New Pile\" to start a driving record.")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.textFaint)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                } else {
                    VStack(spacing: 10) {
                        ForEach(store.index.sorted { $0.createdAt > $1.createdAt }) { meta in
                            pileCard(meta)
                        }
                    }
                    .padding(.horizontal, 20)
                }

                Text("Saved on this device")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textFaint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)

                Button {
                    sendSupportEmail()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: emailCopied ? "checkmark" : "envelope")
                            .font(.system(size: 12))
                        Text(emailCopied ? "Email address copied ✓" : "Report / Request")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(emailCopied ? Theme.good : Theme.textDim)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 14)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

                Link("Privacy Policy", destination: Self.privacyPolicyURL)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textDim)
                    .padding(.top, 12)
            }
#if os(Android)
            .padding(.bottom, 88)
#else
            .padding(.bottom, 24)
#endif
        }
        .background(Theme.bg)
        .alert("No email app found", isPresented: $showMailFallback) {
            Button("Copy email") { copySupportEmail() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Send your report or request to \(Self.supportEmail)")
        }
    }

    // MARK: - Support email

    func sendSupportEmail() {
        guard let url = supportEmailURL else { return }
        openURL(url) { accepted in
            if !accepted { showMailFallback = true }
        }
    }

    func copySupportEmail() {
        PlatformSupport.copyToClipboard(Self.supportEmail)
        emailCopied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { emailCopied = false }
    }

    /// Pre-addressed support email, opened in the user's default mail app.
    var supportEmailURL: URL? {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let body = "\n\n—\nApp version: \(version)\n\(PlatformSupport.supportEmailPlatformLine)"
        var comps = URLComponents()
        comps.scheme = "mailto"
        comps.path = Self.supportEmail
        comps.queryItems = [
            URLQueryItem(name: "subject", value: "Pile Driving Log — Report / Request"),
            URLQueryItem(name: "body", value: body),
        ]
        return comps.url
    }

    func pileCard(_ meta: PileMeta) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                onOpen(meta.id)
            } label: {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(meta.structure.isEmpty ? "Untitled structure" : meta.structure) · Bent \(meta.bridgeBent.isEmpty ? "—" : meta.bridgeBent)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.text)
                            .multilineTextAlignment(.leading)
                        Text("Pile \(meta.pileNumber.isEmpty ? "—" : meta.pileNumber)")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.textDim)
                        Text(meta.location.isEmpty ? "No location set" : meta.location)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textFaint)
                            .padding(.top, 2)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 8) {
                        Text(meta.finished ? "FINISHED" : "IN PROGRESS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(meta.finished ? Theme.good : Theme.accent)
                            .padding(.vertical, 3)
                            .padding(.horizontal, 8)
                            .background((meta.finished ? Theme.good : Theme.accent).opacity(0.15))
                            .clipShape(Capsule())
                        Text("\(meta.footCount) ft logged")
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(Theme.textDim)
                    }
                }
            }
            .buttonStyle(.plain)

            HStack {
                Spacer()
                if confirmId == meta.id {
                    HStack(spacing: 8) {
                        Button("Cancel") { confirmId = nil }
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.textDim)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line))
                        Button("Delete") {
                            store.delete(id: meta.id)
                            confirmId = nil
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.hex(0xFF8080))
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .background(Color.hex(0x3A1F1F))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button("Delete") { confirmId = meta.id }
                        .buttonStyle(.plain)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textFaint)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 6)
                }
            }
            .padding(.top, 10)
        }
        .padding(14)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
    }
}
