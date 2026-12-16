import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ContentView: View {
    @EnvironmentObject private var model: HostModel
    @State private var showHTMLPicker = false
    @State private var showFolderPicker = false
    @State private var showSettings = false

    private let bg = Color(red: 0.035, green: 0.035, blue: 0.075)
    private let violet = Color(red: 0.39, green: 0.20, blue: 0.98)

    var body: some View {
        ZStack {
            LinearGradient(colors: [bg, Color(red: 0.055, green: 0.035, blue: 0.13), bg], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            Circle().fill(violet.opacity(0.16)).frame(width: 300).blur(radius: 90).offset(x: 190, y: -360)
            Circle().fill(Color.blue.opacity(0.12)).frame(width: 260).blur(radius: 90).offset(x: -170, y: 420)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    statusCard
                    contentCard
                    if model.selectedName != nil { selectedCard }
                    if model.isRunning { addressCard }
                    controlButtons
                    Text("HostStarter · Servidor HTTP local").font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.32)).padding(.top, 2)
                }.padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 28)
            }
        }
        .fileImporter(isPresented: $showHTMLPicker, allowedContentTypes: [.html], allowsMultipleSelection: false) { result in
            switch result { case .success(let urls): if let url = urls.first { model.importHTML(url) }; case .failure(let error): model.errorMessage = error.localizedDescription; model.showError = true }
        }
        .fileImporter(isPresented: $showFolderPicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
            switch result { case .success(let urls): if let url = urls.first { model.importFolder(url) }; case .failure(let error): model.errorMessage = error.localizedDescription; model.showError = true }
        }
        .sheet(isPresented: $showSettings) { SettingsView().environmentObject(model).presentationDetents([.medium, .large]).presentationDragIndicator(.visible) }
        .alert("HostStarter", isPresented: $model.showError) { Button("OK", role: .cancel) {} } message: { Text(model.errorMessage ?? "Ocurrió un error.") }
    }

    private var header: some View {
        HStack(spacing: 14) {
            ZStack { RoundedRectangle(cornerRadius: 19).fill(LinearGradient(colors: [violet, Color.blue.opacity(0.9)], startPoint: .topLeading, endPoint: .bottomTrailing)); Image(systemName: "server.rack").font(.system(size: 30, weight: .semibold)).foregroundStyle(.white) }.frame(width: 66, height: 66).shadow(color: violet.opacity(0.35), radius: 16)
            VStack(alignment: .leading, spacing: 4) { Text("HostStarter").font(.system(size: 27, weight: .bold, design: .rounded)).foregroundStyle(.white); Text("Tu servidor local, en segundos").font(.system(size: 13)).foregroundStyle(.white.opacity(0.62)) }
            Spacer(minLength: 4)
            Button { showSettings = true } label: { Image(systemName: "gearshape.fill").font(.system(size: 20)).foregroundStyle(.white.opacity(0.9)).frame(width: 48, height: 48).background(.white.opacity(0.08), in: Circle()).overlay(Circle().stroke(.white.opacity(0.08))) }
        }.padding(.top, 8)
    }

    private var statusCard: some View {
        HStack(spacing: 14) {
            Circle().fill(model.isRunning ? Color.green : Color.red).frame(width: 14, height: 14).shadow(color: (model.isRunning ? Color.green : Color.red).opacity(0.8), radius: 9)
            VStack(alignment: .leading, spacing: 5) {
                Text(model.isRunning ? "Servidor activo" : "Servidor detenido").font(.system(size: 18, weight: .bold)).foregroundStyle(model.isRunning ? Color.green : Color.red)
                Text(model.isRunning ? "Disponible en tu red Wi-Fi" : "Seleccioná un HTML o una carpeta para comenzar").font(.system(size: 12)).foregroundStyle(.white.opacity(0.62)).lineLimit(2)
            }
            Spacer()
            Image(systemName: "wifi").font(.system(size: 25, weight: .medium)).foregroundStyle(.white.opacity(0.58))
        }.padding(20).background(RoundedRectangle(cornerRadius: 25).fill(.white.opacity(0.055)).overlay(RoundedRectangle(cornerRadius: 25).stroke(violet.opacity(0.6), lineWidth: 1.2)))
    }

    private var contentCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            Label("Seleccioná tu contenido", systemImage: "folder.fill").font(.system(size: 17, weight: .bold)).foregroundStyle(.white).padding(.bottom, 2)
            Button { showHTMLPicker = true } label: { choiceRow(icon: "doc.text", title: "Archivo HTML", subtitle: "Tocá para importar un archivo .html", highlighted: true) }.disabled(model.isRunning)
            Button { showFolderPicker = true } label: { choiceRow(icon: "folder.fill", title: "Carpeta", subtitle: "Elegí la carpeta y tocá Abrir", highlighted: false) }.disabled(model.isRunning)
        }.padding(17).background(RoundedRectangle(cornerRadius: 25).fill(.white.opacity(0.045)).overlay(RoundedRectangle(cornerRadius: 25).stroke(.white.opacity(0.09), lineWidth: 1)))
    }

    private func choiceRow(icon: String, title: String, subtitle: String, highlighted: Bool) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon).font(.system(size: 24, weight: .medium)).foregroundStyle(highlighted ? Color(red: 0.68, green: 0.56, blue: 1) : .white.opacity(0.9)).frame(width: 36)
            VStack(alignment: .leading, spacing: 5) { Text(title).font(.system(size: 16, weight: .semibold)).foregroundStyle(.white); Text(subtitle).font(.system(size: 12)).foregroundStyle(.white.opacity(0.58)) }
            Spacer(); Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white.opacity(0.72))
        }.padding(16).background(RoundedRectangle(cornerRadius: 20).fill(highlighted ? violet.opacity(0.13) : .white.opacity(0.045)).overlay(RoundedRectangle(cornerRadius: 20).stroke(highlighted ? violet : .white.opacity(0.10), lineWidth: highlighted ? 1.5 : 1)))
    }

    private var selectedCard: some View {
        HStack(spacing: 12) {
            Image(systemName: model.selectedKind == "Carpeta" ? "folder.fill" : "doc.html.fill").font(.system(size: 22)).foregroundStyle(Color.green)
            VStack(alignment: .leading, spacing: 3) { Text("Contenido seleccionado").font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.55)); Text(model.selectedName ?? "").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).lineLimit(1) }
            Spacer()
            if !model.isRunning { Button("Cambiar") { model.selectedName = nil; model.selectedKind = nil } .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(red: 0.70, green: 0.60, blue: 1)) }
        }.padding(16).background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.05)))
    }

    private var addressCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "network").font(.system(size: 21)).foregroundStyle(violet)
            VStack(alignment: .leading, spacing: 4) {
                Text("Dirección local").font(.system(size: 12)).foregroundStyle(.white.opacity(0.58))
                Text(model.localURL).font(.system(size: 14, weight: .semibold, design: .monospaced)).foregroundStyle(.white).textSelection(.enabled).lineLimit(1).minimumScaleFactor(0.75)
            }
            Spacer()
            Button { UIPasteboard.general.string = model.localURL } label: { Image(systemName: "doc.on.doc").foregroundStyle(.white.opacity(0.75)).padding(8) }
        }.padding(17).background(RoundedRectangle(cornerRadius: 19).fill(.white.opacity(0.05)).overlay(RoundedRectangle(cornerRadius: 19).stroke(.white.opacity(0.10))))
    }

    private var controlButtons: some View {
        HStack(spacing: 12) {
            Button { model.start() } label: { Label("Iniciar servidor", systemImage: "play.fill").font(.system(size: 14, weight: .bold)).frame(maxWidth: .infinity).frame(height: 62).foregroundStyle(.white).background(LinearGradient(colors: [Color(red: 0.02, green: 0.66, blue: 0.32), Color(red: 0.02, green: 0.43, blue: 0.23)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 19)).overlay(RoundedRectangle(cornerRadius: 19).stroke(Color.green.opacity(0.8), lineWidth: 1.2)) }.disabled(!model.canStart).opacity(model.canStart ? 1 : 0.38)
            Button { model.stop() } label: { Label("Detener servidor", systemImage: "stop.fill").font(.system(size: 14, weight: .bold)).frame(maxWidth: .infinity).frame(height: 62).foregroundStyle(.white).background(LinearGradient(colors: [Color(red: 0.78, green: 0.10, blue: 0.20), Color(red: 0.48, green: 0.04, blue: 0.12)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 19)).overlay(RoundedRectangle(cornerRadius: 19).stroke(Color.red.opacity(0.8), lineWidth: 1.2)) }.disabled(!model.isRunning).opacity(model.isRunning ? 1 : 0.38)
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var model: HostModel
    @Environment(\.dismiss) private var dismiss
    @State private var portText = ""
    var body: some View {
        NavigationStack {
            Form {
                Section("Servidor") {
                    HStack { Text("Puerto"); Spacer(); TextField("8080", text: $portText).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 100).disabled(model.isRunning) }
                    Text("Puerto predeterminado: 8080. Usá un valor entre 1024 y 65535.").font(.footnote).foregroundStyle(.secondary)
                }
                Section("Red") {
                    LabeledContent("Acceso", value: "Red Wi-Fi local")
                    LabeledContent("Protocolo", value: "HTTP")
                    LabeledContent("Estado", value: model.isRunning ? "Activo" : "Detenido")
                }
                Section { Text("El iPhone y el dispositivo que visita el sitio deben estar conectados a la misma red Wi-Fi. iOS puede suspender la app al pasar a segundo plano o bloquear la pantalla.").font(.footnote).foregroundStyle(.secondary) }
            }
            .navigationTitle("Configuración").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Guardar") { if let value = Int(portText), (1024...65535).contains(value) { model.port = value; dismiss() } else { model.errorMessage = "El puerto debe estar entre 1024 y 65535."; model.showError = true } } } }
            .onAppear { portText = String(model.port) }
        }.preferredColorScheme(.dark)
    }
}
