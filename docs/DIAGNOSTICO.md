# Diagnóstico inicial — 1 diciembre 2026

Proyecto existente Flutter 3.47.5 / Dart 3.13.4, plantilla de contador.
Android, iOS, macOS y web conservados. Sin Git local; remoto oficial sin referencias.
Análisis sin incidencias y prueba del contador aprobada.
Android SDK 36, Java 17 y licencias disponibles. CocoaPods ausente: iOS pendiente de validación.
Motorola Edge 50 Fusion autorizado por ADB, Android API 36, dirección Wi-Fi 192.168.18.59.

## Implementación
1. Diseño y navegación Flutter modular.
2. Descubrimiento DNS-SD de receptores ScreenLink y conexión manual con PIN.
3. Captura autorizada Android y servicio en primer plano.
4. WebRTC punto a punto local, estadísticas reales y controles.
5. Receptor Android TV en modo receptor dentro del mismo APK.
6. Persistencia, pruebas, APK e instalación en celular.

La misma red debe permitir tráfico entre clientes. No se requiere Internet para el transporte.
Un televisor necesita un receptor ScreenLink; otros protocolos no son interoperables automáticamente.
AppCast usa el selector del sistema (Android 14+); contenido protegido puede quedar negro.
Audio interno requiere AudioPlaybackCapture; verificar implementación y restricciones antes de anunciarlo.
Las dependencias WebRTC multiplataforma y preferencias se preparan en la inicialización.
