# ScreenLink

Emisor de pantalla Android y receptor para Android TV / Google TV mediante WebRTC en la misma red local Wi-Fi. No requiere servidor externo, cuenta, STUN ni TURN. La TV necesita ScreenLink en modo receptor; no es un emisor universal de Chromecast, Miracast o AirPlay.

## Uso

1. Instala el mismo APK en el celular Android y la TV Android/Google TV.
2. Conecta ambos al mismo router (la TV también puede estar por Ethernet).
3. Abre ScreenLink en la TV: inicia como receptor y muestra PIN, IP y puerto.
4. En el celular pulsa Buscar televisores, selecciona la TV e introduce el PIN.
5. Elige pantalla completa o AppCast y autoriza la captura en Android.
6. Usa los controles para pausar, reanudar, silenciar o detener.

Si el descubrimiento no funciona, introduce IP y puerto. Redes de invitados, aislamiento de clientes, VPN y algunos routers pueden impedir la conexión local. Usa una red de confianza: la señalización de emparejamiento es WebSocket local con PIN y límites de intentos; el contenido audiovisual utiliza DTLS-SRTP. No es una solución de señalización autenticada para redes hostiles.

## Capacidades y límites

- MediaProjection y servicio en primer plano; consentimiento en cada nueva captura.
- AppCast: selector oficial Android 14+. Android controla las aplicaciones disponibles; la app no conoce su nombre por privacidad.
- Audio de reproducción: Android 10+ con permiso y apps que permiten AudioPlaybackCapture. No elude DRM; algunas apps producen pantalla negra o silencio.
- Micrófono opcional como alternativa al audio interno.
- WebRTC con codificadores del dispositivo, control de bitrate y límites de 720p/1080p y 30/60 FPS. La resolución preserva el formato del celular. Los límites no garantizan calidad ni FPS sostenidos.
- Estadísticas efectivas de resolución, FPS, Mbps y RTT de red. RTT no es latencia de extremo a extremo; cero retraso no es posible.
- Reintento ICE cuando la señalización sigue disponible. Si Android revoca la captura o se pierde la sesión, se requiere iniciar y autorizar otra vez.
- Captura con pantalla bloqueada no garantizada. Evita apagar o bloquear el celular al transmitir.
- iOS se conserva como plataforma futura. Emisión iPhone completa pendiente de ReplayKit/Broadcast Upload Extension, firma y pruebas físicas.
- 4K no habilitado sin validar hardware y red.

## Desarrollo

Flutter 3.47.5 / Dart 3.13.4, Android SDK 36 y Java 17. Dependencias fijadas por pubspec.lock. Los cambios de audio del plugin están documentados en [docs/DEPENDENCIAS.md](docs/DEPENDENCIAS.md).

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Firma release y distribución: [docs/RELEASE.md](docs/RELEASE.md). Estado de pruebas reales: [docs/VALIDACION.md](docs/VALIDACION.md).

## Receptores de diagnóstico

Opcional, Python 3.10+:

```sh
python -m venv .venv
.venv/bin/pip install -r tools/requirements.txt
.venv/bin/python tools/lan_receiver.py
# Para validar el receptor Android con video sintético silencioso:
.venv/bin/python tools/lan_sender.py IP PUERTO PIN
```

El receptor de diagnóstico anuncia DNS-SD, muestra un PIN temporal, recibe fotogramas y cuenta muestras de audio. No sustituye la certificación de una TV física. Las herramientas están destinadas a una red local de pruebas.
