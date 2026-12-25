import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var certs: CertificateStore
    @Environment(\.dismiss) private var dismiss

    @State private var importingP12 = false
    @State private var pendingP12: Data?
    @State private var p12Password = ""
    @State private var showPasswordSheet = false
    @State private var importingWWDR = false
    @State private var teamField = ""
    @State private var passTypeField = ""

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    if certs.usingNyuchiIdentity {
                        Section {
                            Label("Passes are signed by Nyuchi", mzizi: .badgeCheck)
                                .foregroundStyle(Brand.successText)
                        } footer: {
                            Note("Nothing to set up: add your pass to Apple Wallet. Everything below is optional, for people who want to sign with their own Apple Developer certificate.")
                        }
                    }

                    Section {
                        if certs.identityImported {
                            Label("Pass signing identity imported", mzizi: .badgeCheck)
                                .foregroundStyle(Brand.successText)
                            if !certs.identityDescription.isEmpty {
                                Note(certs.identityDescription)
                            }
                            Button("Remove identity", role: .destructive) {
                                certs.removeIdentity()
                            }
                        } else {
                            if !certs.usingNyuchiIdentity {
                                Label("No signing identity yet", mzizi: .key)
                                    .foregroundStyle(Brand.warningText)
                            }
                            Button {
                                importingP12 = true
                            } label: {
                                Label("Import Pass Type ID certificate (.p12)", mzizi: .key)
                            }
                        }
                    } header: {
                        Text(certs.usingNyuchiIdentity ? "Your own certificate (optional)" : "Signing identity")
                    } footer: {
                        Note("Passes must be signed with a Pass Type ID certificate issued by Apple. Import the .p12 you exported from Keychain Access (private key included).")
                    }

                    Section("Identifiers") {
                        TextField("Team Identifier (10 characters)", text: $teamField)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        TextField("Pass Type Identifier (pass.com.you.id)", text: $passTypeField)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button("Save identifiers") {
                            certs.update(teamIdentifier: teamField, passTypeIdentifier: passTypeField)
                        }
                        .disabled(teamField.isEmpty || passTypeField.isEmpty)
                    }

                    Section {
                        Button {
                            importingWWDR = true
                        } label: {
                            Label("Import additional WWDR certificate (.cer)", mzizi: .award)
                        }
                    } header: {
                        Text("Apple WWDR intermediates")
                    } footer: {
                        Note("G4, G5 and G6 are bundled with the app and loaded automatically. Only import one if Apple has issued a newer generation.")
                    }

                    Section("How to get a Pass Type ID certificate") {
                        numberedStep(1, "Join the Apple Developer Program (US$99/year) at developer.apple.com — Pass Type IDs require the paid membership.")
                        numberedStep(2, "Certificates, Identifiers & Profiles → Identifiers → + → Pass Type IDs. Register e.g. pass.com.yourname.card.")
                        numberedStep(3, "Certificates → + → Pass Type ID Certificate → choose your identifier → download the .cer.")
                        numberedStep(4, "Double-click the .cer to add it to Keychain Access, select it, then File → Export Items as .p12 (set a password).")
                        numberedStep(5, "Import that .p12 here. Team ID and Pass Type Identifier fill in automatically.")
                    }

                    if let error = certs.lastError {
                        Section {
                            Text(error)
                                .foregroundStyle(Brand.errorText)
                        }
                    }

                    Section {
                        Label("Everything stays on this iPhone", mzizi: .shieldCheck)
                            .foregroundStyle(Brand.successText)
                        Note("No servers, no accounts, zero network requests. Your card, photo and signing certificate never leave the device.")
                    } header: {
                        Text("Privacy")
                    }

                    Section {
                        Note("Nyuchi Pass · Mzizi design system")
                    }
                }
                .mziziRows()
            }
            .mziziForm()
            .navigationTitle("Signing & Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                teamField = certs.config.teamIdentifier
                passTypeField = certs.config.passTypeIdentifier
            }
            .fileImporter(isPresented: $importingP12, allowedContentTypes: [.data]) { outcome in
                if case .success(let url) = outcome {
                    let secured = url.startAccessingSecurityScopedResource()
                    pendingP12 = try? Data(contentsOf: url)
                    if secured { url.stopAccessingSecurityScopedResource() }
                    if pendingP12 != nil {
                        p12Password = ""
                        showPasswordSheet = true
                    }
                }
            }
            .fileImporter(isPresented: $importingWWDR, allowedContentTypes: [.data]) { outcome in
                if case .success(let url) = outcome {
                    let secured = url.startAccessingSecurityScopedResource()
                    if let data = try? Data(contentsOf: url) {
                        certs.importExtraWWDR(data: data)
                    }
                    if secured { url.stopAccessingSecurityScopedResource() }
                }
            }
            .sheet(isPresented: $showPasswordSheet) {
                passwordSheet
                    .presentationDetents([.medium])
            }
        }
    }

    private var passwordSheet: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Export password", text: $p12Password)
                } header: {
                    Text(".p12 password")
                } footer: {
                    Note("The password protects your exported private key. It is stored in the iPhone keychain, never leaves the device, and is only used to load the signing identity.")
                }
            }
            .navigationTitle("Unlock identity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showPasswordSheet = false
                        pendingP12 = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        if let data = pendingP12 {
                            certs.importPKCS12(data: data, password: p12Password)
                        }
                        showPasswordSheet = false
                        pendingP12 = nil
                        // Refresh the identifier fields with anything auto-derived.
                        teamField = certs.config.teamIdentifier
                        passTypeField = certs.config.passTypeIdentifier
                    }
                    .disabled(p12Password.isEmpty)
                }
            }
        }
    }

    private func numberedStep(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: Floor.controlGap) {
            Text("\(n)")
                .font(.subheadline.weight(.bold))
                .frame(width: MziziSpacing.lg, height: MziziSpacing.lg)
                .background(Brand.container)
                .foregroundStyle(Brand.onContainer)
                .clipShape(Circle())
            Note(text)
        }
    }
}

