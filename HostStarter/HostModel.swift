import Foundation
import Darwin
import Network
import SwiftUI
import UniformTypeIdentifiers

@MainActor final class HostModel: ObservableObject {
    @Published var isRunning = false
    @Published var selectedName: String?
    @Published var selectedKind: String?
    @Published var port = 8080
    @Published var localURL = ""
    @Published var errorMessage: String?
    @Published var showError = false
    @Published var allowDirectoryListing = true
    @Published var launchOnOpen = false

    private var listener: NWListener?
    private var rootURL: URL?
    private let queue = DispatchQueue(label: "hoststarter.http", qos: .userInitiated)

    var canStart: Bool { rootURL != nil && !isRunning }

    func importHTML(_ source: URL) {
        do {
            let access = source.startAccessingSecurityScopedResource()
            defer { if access { source.stopAccessingSecurityScopedResource() } }
            let target = try freshWebsiteDirectory()
            let destination = target.appendingPathComponent("index.html")
            try FileManager.default.copyItem(at: source, to: destination)
            rootURL = target; selectedName = source.lastPathComponent; selectedKind = "Archivo HTML"
            errorMessage = nil
        } catch { report("No se pudo importar el HTML: \(error.localizedDescription)") }
    }

    func importFolder(_ source: URL) {
        do {
            let access = source.startAccessingSecurityScopedResource()
            defer { if access { source.stopAccessingSecurityScopedResource() } }
            let target = try freshWebsiteDirectory()
            let items = try FileManager.default.contentsOfDirectory(at: source, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            for item in items { try FileManager.default.copyItem(at: item, to: target.appendingPathComponent(item.lastPathComponent)) }
            rootURL = target; selectedName = source.lastPathComponent; selectedKind = "Carpeta"
            errorMessage = nil
        } catch { report("No se pudo importar la carpeta: \(error.localizedDescription)") }
    }

    private func freshWebsiteDirectory() throws -> URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let target = base.appendingPathComponent("HostStarterSite", isDirectory: true)
        if FileManager.default.fileExists(atPath: target.path) { try FileManager.default.removeItem(at: target) }
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        return target
    }

    func start() {
        guard let rootURL else { report("Primero importá un archivo HTML o una carpeta."); return }
        guard (1024...65535).contains(port) else { report("Elegí un puerto entre 1024 y 65535."); return }
        do {
            let params = NWParameters.tcp
            params.allowLocalEndpointReuse = true
            let newListener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: UInt16(port))!)
            newListener.newConnectionHandler = { [weak self] connection in
                connection.start(queue: self?.queue ?? .global())
                self?.serve(connection, root: rootURL)
            }
            newListener.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    switch state {
                    case .ready:
                        self?.isRunning = true
                        self?.localURL = "http://\(Self.wifiAddress()):\(self?.port ?? 8080)"
                    case .failed(let error): self?.isRunning = false; self?.report("No se pudo iniciar: \(error.localizedDescription)")
                    case .cancelled: self?.isRunning = false
                    default: break
                    }
                }
            }
            listener = newListener
            newListener.start(queue: queue)
        } catch { report("No se pudo abrir el puerto: \(error.localizedDescription)") }
    }

    func stop() { listener?.cancel(); listener = nil; isRunning = false; localURL = "" }

    nonisolated private func serve(_ connection: NWConnection, root: URL) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, _, error in
            guard let self, let data, error == nil,
                  let request = String(data: data, encoding: .utf8),
                  let firstLine = request.components(separatedBy: "\r\n").first else { connection.cancel(); return }
            let parts = firstLine.split(separator: " ")
            guard parts.count >= 2, parts[0] == "GET" || parts[0] == "HEAD" else {
                Self.respond(connection, status: "405 Method Not Allowed", body: Data("Method Not Allowed".utf8), mime: "text/plain; charset=utf-8"); return
            }
            let rawPath = String(parts[1]).components(separatedBy: "?").first ?? "/"
            let decoded = rawPath.removingPercentEncoding ?? "/"
            let relative = decoded.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let requested = root.appendingPathComponent(relative).standardizedFileURL
            guard requested.path == root.path || requested.path.hasPrefix(root.path + "/") else {
                Self.respond(connection, status: "403 Forbidden", body: Data("Forbidden".utf8), mime: "text/plain"); return
            }
            var isDir: ObjCBool = false
            var file = requested
            if FileManager.default.fileExists(atPath: file.path, isDirectory: &isDir), isDir.boolValue { file.appendPathComponent("index.html") }
            if FileManager.default.fileExists(atPath: file.path), let body = try? Data(contentsOf: file) {
                Self.respond(connection, status: "200 OK", body: body, mime: Self.mimeType(file.pathExtension), headOnly: parts[0] == "HEAD")
            } else {
                Self.respond(connection, status: "404 Not Found", body: Data("404 - Not Found".utf8), mime: "text/plain; charset=utf-8")
            }
        }
    }

    nonisolated private static func respond(_ c: NWConnection,, status: String, body: Data, mime: String, headOnly: Bool = false) {
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(mime)\r\nContent-Length: \(body.count)\r\nConnection: close\r\nAccess-Control-Allow-Origin: *\r\n\r\n"
        var response = Data(header.utf8); if !headOnly { response.append(body) }
        c.send(content: response, completion: .contentProcessed { _ in c.cancel() })
    }

    nonisolated private static func mimeType(_ ext: String) -> String {
        switch ext.lowercased() {
        case "html", "htm": return "text/html; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "js": return "application/javascript; charset=utf-8"
        case "json": return "application/json"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "svg": return "image/svg+xml"
        case "gif": return "image/gif"
        case "webp": return "image/webp"
        case "ico": return "image/x-icon"
        case "txt": return "text/plain; charset=utf-8"
        case "mp4": return "video/mp4"
        case "mp3": return "audio/mpeg"
        default: return "application/octet-stream"
        }
    }

    private static func wifiAddress() -> String {
        var address = "127.0.0.1"
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return address }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let interface = ptr.pointee
            let name = String(cString: interface.ifa_name)
            if interface.ifa_addr.pointee.sa_family == UInt8(AF_INET), name == "en0" {
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
                address = String(cString: host); break
            }
        }
        return address
    }
    private func report(_ message: String) { errorMessage = message; showError = true }
}
