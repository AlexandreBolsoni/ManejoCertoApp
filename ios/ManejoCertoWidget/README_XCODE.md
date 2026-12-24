# Finalização da Extensão iOS WidgetKit (macOS / Xcode)

Os fontes SwiftUI da extensão já estão prontos nesta pasta e compartilham o mesmo contrato `WidgetSnapshotV1` (`mc_widget_snapshot_v1`) usado no Android.

Como este workspace está em Windows, a compilação, vínculo no `.xcodeproj` e assinatura exigem um Mac com Xcode:

1. Abra `ios/Runner.xcworkspace` no Xcode.
2. Menu **File → New → Target → Widget Extension**, nome `ManejoCertoWidget` (Bundle ID `br.app.manejocerto.manejoCerto.ManejoCertoWidget`).
3. Substitua os arquivos gerados pelos arquivos desta pasta (`ManejoCertoWidget.swift`, `ManejoCertoWidgetBundle.swift`, `Info.plist`, `ManejoCertoWidget.entitlements`).
4. Em **Signing & Capabilities** tanto do target `Runner` quanto de `ManejoCertoWidget`, ative **App Groups** e marque `group.br.app.manejocerto.manejoCerto`.
5. No Flutter (`HomeWidgetBridge`), chame `HomeWidget.setAppGroupId('group.br.app.manejocerto.manejoCerto')` ao rodar no iOS e adicione o arquivo `ios/Runner/GoogleService-Info.plist` (ignorado pelo Git).
6. Para push APNs via FCM: envie a chave `.p8` (Apple Developer) no Firebase Console → Cloud Messaging → Apple app configuration.
