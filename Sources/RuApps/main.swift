import SwiftUI
import AppKit
import Foundation
import UniformTypeIdentifiers

struct Phone: Identifiable, Hashable { let id: String; let name: String }
struct CatalogApp: Codable, Identifiable {
 let id: String; let name: String; let category: String
 let description: String; let sourceURL: String; let distribution: String; let note: String
}

@MainActor final class Model: ObservableObject {
 @Published var devices:[Phone]=[]
 @Published var selectedID=""
 @Published var ipa:URL?
 @Published var apps:[CatalogApp]=[]
 @Published var status="Подключите iPhone кабелем USB и нажмите «Обновить»."
 @Published var busy=false

 func refresh() {
  Task {
   busy=true; defer { busy=false }
   do {
    let out=try await Self.command(["devicectl","list","devices"])
    devices=Self.parse(out)
    if !devices.contains(where:{$0.id==selectedID}) { selectedID=devices.first?.id ?? "" }
    status=devices.isEmpty ? "iPhone не найден. Разблокируйте его и подтвердите доверие этому Mac." : "Найдено устройств: \(devices.count). Выберите iPhone."
   } catch { status="Ошибка devicectl: \(error.localizedDescription). Проверьте Xcode и USB-подключение." }
  }
 }
 func load() {
  Task {
   do {
    let url=URL(string:"https://raw.githubusercontent.com/Mister100M/RuApps/main/Catalog/apps.json")!
    let (data,_)=try await URLSession.shared.data(from:url)
    apps=try JSONDecoder().decode([CatalogApp].self,from:data)
   } catch { status="Каталог недоступен: \(error.localizedDescription)" }
  }
 }
 func choose() {
  let p=NSOpenPanel(); p.title="Выберите IPA"; p.allowedContentTypes=[UTType(filenameExtension:"ipa") ?? .data]
  p.allowsMultipleSelection=false; p.canChooseDirectories=false
  if p.runModal() == .OK { ipa=p.url; status="Выбран файл: \(p.url?.lastPathComponent ?? "")" }
 }
 func install() {
  guard !selectedID.isEmpty, let file=ipa else { status="Выберите iPhone и IPA."; return }
  let a=NSAlert(); a.messageText="Установить приложение?"
  a.informativeText="IPA будет передан Apple devicectl. Установка возможна только для совместимого и корректно подписанного пакета. Защита Apple не обходится."
  a.alertStyle = .warning; a.addButton(withTitle:"Установить"); a.addButton(withTitle:"Отмена")
  guard a.runModal() == .alertFirstButtonReturn else { return }
  Task {
   busy=true; defer { busy=false }
   do {
    let out=try await Self.command(["devicectl","device","install","app","--device",selectedID,file.path])
    status="Apple devicectl завершил команду. \(out)"
   } catch { status="Установка не выполнена: \(error.localizedDescription). Проверьте подпись, совместимость и доверие устройства." }
  }
 }
 func open(_ app:CatalogApp) { if let u=URL(string:app.sourceURL) { NSWorkspace.shared.open(u) } }
 static func command(_ args:[String]) async throws -> String {
  try await Task.detached {
   let p=Process(); p.executableURL=URL(fileURLWithPath:"/usr/bin/xcrun"); p.arguments=args
   let o=Pipe(), e=Pipe(); p.standardOutput=o; p.standardError=e
   try p.run(); let od=o.fileHandleForReading.readDataToEndOfFile()
   let ed=e.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
   let out=String(data:od,encoding:.utf8) ?? ""; let err=String(data:ed,encoding:.utf8) ?? ""
   guard p.terminationStatus==0 else { throw NSError(domain:"RuApps",code:Int(p.terminationStatus),userInfo:[NSLocalizedDescriptionKey:err.isEmpty ? out:err]) }
   return out
  }.value
 }
 static func parse(_ text:String)->[Phone] {
  let pattern=#"(?i)([0-9a-f]{8}-[0-9a-f-]{20,})"#
  guard let r=try? NSRegularExpression(pattern:pattern) else{return []}
  let s=text as NSString; var list:[Phone]=[]
  for m in r.matches(in:text,range:NSRange(location:0,length:s.length)) {
   let id=s.substring(with:m.range(at:1)); let before=s.substring(to:m.range.location)
   let name=before.components(separatedBy:.newlines).last?.trimmingCharacters(in:.whitespaces) ?? "iPhone"
   if !list.contains(where:{$0.id==id}) { list.append(Phone(id:id,name:name.isEmpty ? "iPhone":name)) }
  }
  return list
 }
}

struct ContentView:View {
 @StateObject var model=Model()
 @State var search=""
 var shown:[CatalogApp] { search.isEmpty ? model.apps:model.apps.filter{$0.name.localizedCaseInsensitiveContains(search) || $0.category.localizedCaseInsensitiveContains(search)} }
 var body:some View {
  VStack(alignment:.leading,spacing:15) {
   HStack {
    Image(systemName:"iphone.gen3.radiowaves.left.and.right").font(.system(size:34)).foregroundStyle(.blue)
    VStack(alignment:.leading){Text("RuApps").font(.largeTitle.bold());Text("iPhone App Manager").foregroundStyle(.secondary)}
    Spacer(); Button("Обновить устройства",systemImage:"arrow.clockwise"){model.refresh()}.disabled(model.busy)
   }
   GroupBox("Подключённый iPhone") {
    HStack {
     Picker("Устройство",selection:$model.selectedID) {
      if model.devices.isEmpty { Text("Устройства не найдены").tag("") }
      ForEach(model.devices){d in Text("\(d.name) · \(d.id.prefix(8))").tag(d.id)}
     }.frame(maxWidth:.infinity)
     Text("\(model.devices.count) найдено").foregroundStyle(.secondary)
    }.padding(4)
   }
   GroupBox("Установка IPA") {
    VStack(alignment:.leading,spacing:9) {
     HStack { Image(systemName:"doc.zipper"); Text(model.ipa?.lastPathComponent ?? "IPA не выбран").lineLimit(1); Spacer(); Button("Выбрать IPA…"){model.choose()} }
     Button("Установить на выбранный iPhone",systemImage:"arrow.down.to.line"){model.install()}
      .disabled(model.busy || model.selectedID.isEmpty || model.ipa == nil)
     Text("Только совместимые IPA с действительной подписью. Ограничения Apple не обходятся.")
      .font(.caption).foregroundStyle(.secondary)
    }.padding(4)
   }
   GroupBox("Каталог приложений") {
    VStack(alignment:.leading) {
     TextField("Поиск приложения…",text:$search)
     if model.apps.isEmpty {
      Text("Каталог загружается из GitHub. Для банковских приложений доступны только официальные источники.")
       .foregroundStyle(.secondary).padding(.vertical,12)
     } else {
      List(shown){app in
       HStack(alignment:.top) {
        VStack(alignment:.leading,spacing:4) {
         Text(app.name).font(.headline); Text("\(app.category) · \(app.distribution)").font(.caption).foregroundStyle(.secondary)
         Text(app.description); Text(app.note).font(.caption).foregroundStyle(.secondary)
        }
        Spacer(); Button("Источник"){model.open(app)}
       }.padding(.vertical,3)
      }.frame(minHeight:170)
     }
    }.padding(4)
   }
   Text(model.status).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
   Spacer()
   HStack { Text("RuApps · установка средствами Apple"); Spacer(); Link("Документация Apple",destination:URL(string:"https://developer.apple.com/documentation/xcode/interacting-with-devices-using-the-command-line")!) }.font(.caption).foregroundStyle(.secondary)
  }.padding(22).frame(minWidth:760,minHeight:680).onAppear{model.load();model.refresh()}
 }
}
@main struct RuAppsApp:App {
 var body:some Scene { WindowGroup { ContentView().preferredColorScheme(.dark) }.windowStyle(.titleBar) }
}
