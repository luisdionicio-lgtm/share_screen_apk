# ScreenLink 1.1 — solo en el celular

Envía videos desde Android al receptor Google Cast / Chromecast integrado de la TV. **No hay que instalar ScreenLink en la TV.** Requiere una TV con Google Cast habilitado; tener Android por sí solo no garantiza esa función.

## Uso

1. Enciende la TV y conecta el celular y la TV al mismo Wi-Fi.
2. En ScreenLink abre **Buscar televisores → Seleccionar TV · Google Cast**.
3. Elige un video del celular o introduce un enlace directo compatible (MP4, WebM, HLS, DASH según soporte de la TV).
4. Controla reproducción/pausa y desconexión desde ScreenLink.
5. Para duplicar tu pantalla pulsa **Screen Mirroring**: abre la función de transmisión de Android. Selecciona allí la TV y abre la app que deseas mostrar. La sesión de duplicación pertenece a Android; ScreenLink no la captura ni controla.
6. Para YouTube y otras apps compatibles usa su propio botón Cast. No se admite pegar la URL de una página como si fuera un archivo de video.

Si el celular no ofrece duplicación a Google Cast en sus ajustes, Google Home puede ofrecerla. No se garantiza selección de una sola app, contenido DRM, todos los televisores, 60 FPS sostenidos ni retraso cero.

## Arquitectura actual

- Flutter: interfaz, estado y servidor de video local con rangos HTTP para búsqueda/reproducción.
- SDK oficial Android Google Cast 22.3.1 y Default Media Receiver integrado: selector, sesión y controles.
- Selector oficial de archivos Android (sin permiso general para leer toda la galería).
- El video local se comparte por una URL temporal aleatoria en la red Wi-Fi; el archivo cacheado se libera al desconectar/cambiar contenido.
- La TV debe poder acceder al enlace. Google Cast y Google Play Services pueden necesitar Internet para inicializar/cargar su receptor; no se promete operación totalmente offline.

El motor WebRTC y receptor ScreenLink 1.0 se conservan como código previo, **fuera de la navegación de la versión 1.1**. Sus pruebas históricas no validan Google Cast. iPhone está fuera de esta fase.

## Desarrollo y entrega

Flutter 3.47.5 / Dart 3.13.4, Java 17 y Android SDK 36.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Firma privada fuera del repositorio: [docs/RELEASE.md](docs/RELEASE.md). Cambio de arquitectura, fuentes y validación: [docs/CAST.md](docs/CAST.md). La validación 1.0 se conserva en docs/VALIDACION.md como registro histórico y no certifica la versión 1.1.
