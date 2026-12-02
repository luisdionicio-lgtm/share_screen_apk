# Validación — 1 diciembre 2026

## Entorno

Flutter 3.47.5, Dart 3.13.4, Android SDK 36, Java 17. Motorola Edge 50 Fusion real, Android 16 / API 36, conectado por USB para instalación. Tráfico audiovisual por Wi-Fi local entre 192.168.18.59 y 192.168.18.117. Sin STUN/TURN ni servidor público.

## Comprobado en dispositivo (debug)

| Prueba | Resultado |
| --- | --- |
| Instalación y apertura | Correctas, sin excepciones de Flutter/AndroidRuntime observadas |
| DNS-SD `_screenlink._tcp` | Descubrió automáticamente receptor diagnóstico en Mac |
| Emparejamiento PIN | Conectado con PIN del receptor |
| Consentimiento MediaProjection | Diálogo oficial Android; pantalla completa autorizada |
| Captura y envío de video | Receptor decodificó 720 × 1600; más de 1.300 fotogramas recibidos |
| Captura interna de audio | AudioPlaybackCapture 48 kHz mono; más de 3.700 bloques recibidos |
| Audio no silencioso | Página local con tono controlado; pico PCM recibido 13.305. Página cerrada al finalizar |
| Captura fuera de ScreenLink | Chrome con animación de prueba en primer plano, ScreenLink con servicio foreground |
| Pausa y reanudación | Estado y controles respondieron en el celular |
| Interrupción del receptor | Sesión finalizada y mensaje real de desconexión |
| Receptor nativo Android | Video sintético silencioso decodificado y visible en Motorola; emisor diagnóstico conectado, 1.344 fotogramas generados en 45 s |
| RTT de red | 4–5 ms observado, sin confundirlo con latencia total de imagen |

## Pruebas automatizadas

`flutter analyze`: sin incidencias en código de la app. La copia de terceros tiene configuración y licencia propias y se excluye del análisis de la app.

`flutter test`: tres pruebas aprobadas: navegación en pantalla estrecha, persistencia de ajustes, validación de PIN y paso de selección AppCast.

## Release

- `flutter clean` quedó esperando resolución de paquetes de Xcode; se canceló esa operación de iOS y se ejecutó limpieza Android con Gradle (`BUILD SUCCESSFUL`).
- `flutter pub get`, `flutter analyze` sin incidencias y tres pruebas aprobadas.
- `flutter build apk --release`: correcto, APK universal de 89.918.811 bytes.
- Identificador final: `com.luisdionicio.screenlink`, versión 1.0.0+1.
- Firma RSA 3072 propia: verificación apksigner correcta, esquema v2.
- Certificado SHA-256: `c6d17681bc544c408b03dcd856d16bb17d8ed00334a03659973f1542461b9b98`.
- APK SHA-256: `cad25f193faab6509bd01117f47ba90b60bd59389ddf818384622a3f7e9a789f`.
- Instalado y abierto en el Motorola. Pantalla Inicio y controles visibles; sin excepciones Flutter/AndroidRuntime observadas.
- Copia en el celular: `/sdcard/Download/ScreenLink.apk`; SHA-256 idéntico al APK del equipo.
- Se retiró la instalación debug de pruebas para dejar un solo ScreenLink.
- Servidores de prueba detenidos y página del tono cerrada.
- El usuario realizará la prueba en su TV: no se repitió transmisión audiovisual con el binario release y no se afirma validación en TV física.

## Pendiente antes de distribución pública

- TV Android/Google TV física: instalación, launcher, mando/D-pad, video y audio sostenidos.
- Matriz de fabricantes, SoC, redes y versiones Android.
- Sesión prolongada y cortes reales de Wi-Fi.
- AppCast con selección oficial de una app y revocación del permiso en release.
- 1080p/60 FPS sostenidos y sincronización audiovisual medidos según hardware.
- iPhone: fuera de la fase actual, requiere implementación ReplayKit.

No se afirma compatibilidad universal, latencia cero, 4K ni funcionamiento de contenido protegido.
