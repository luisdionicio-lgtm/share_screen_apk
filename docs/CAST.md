# Corrección 1.1: no instalar app en la TV

La versión 1.0 necesitaba un receptor WebRTC propio instalado en la TV. Por corrección explícita del usuario, 1.1 usa el receptor integrado de Google Cast para video y ofrece acceso a la duplicación del sistema Android. La TV no necesita instalar ScreenLink.

## Implementado

- CastOptionsProvider y CastBridge con SDK oficial Google Cast 22.3.1 y Default Media Receiver.
- Selector real de rutas/dispositivos del SDK, sin IP/PIN de ScreenLink ni televisores simulados.
- Estado de sesión y reproducción leído desde RemoteMediaClient; errores devueltos por el receptor.
- Video por URL HTTP(S), HLS/DASH y selección local mediante ACTION_OPEN_DOCUMENT.
- Servidor de archivo local con soporte GET/HEAD/OPTIONS, rangos simples y URL aleatoria de 192 bits. Solo expone el archivo elegido.
- Pausa/reproducción y desconexión del video en la TV.
- Screen Mirroring abre ACTION_CAST_SETTINGS. No anuncia la captura WebRTC previa como compatible con el receptor integrado. No controla ni inventa estado de una sesión que pertenece a Android.
- Inicio, configuración y ayuda actualizados; sin modo receptor ni autoarranque TV en la navegación.

SDK 23.0.0 traía mediarouter beta que exige compileSdk 37; se eligió 22.3.1 para el toolchain estable instalado (SDK 36 / AGP 9.1). Se preservan los contratos anteriores como código legado, no como camino de conexión de esta versión.

## Fuentes oficiales consultadas

- https://developers.google.com/cast/docs/overview — arquitectura, receptores y formatos.
- https://developers.google.com/cast/docs/android_sender/integrate — integración Android.
- https://developers.google.com/cast/docs/registration — Default Media Receiver no requiere registro propio.
- https://developers.google.com/cast/docs/media — codecs y formatos según dispositivo.
- https://developer.android.com/reference/android/provider/Settings#ACTION_CAST_SETTINGS — acceso a ajustes de transmisión del sistema.

## Validación

Siete pruebas automatizadas aprobadas: navegación, persistencia/validación de interfaz heredada, carga Cast solo con sesión y URL válidas, rangos de video, HEAD y token incorrecto.

- `flutter analyze`: sin incidencias. `flutter test`: siete pruebas aprobadas.
- `flutter build apk --release`: correcto; 88.495.016 bytes.
- Firma release propia verificada con apksigner (v2), sin cambio de clave respecto a 1.0.
- Actualización instalada en el Motorola: versión 1.1.0, versionCode 2, paquete com.luisdionicio.screenlink.
- Inicio abre sin requisito de app receptora ni excepciones AndroidRuntime/Flutter observadas.
- Selector nativo Google Cast verificado en el celular: muestra «Enviar a / Buscando dispositivos…». No se inventaron dispositivos ni conexiones.
- Screen Mirroring abre los ajustes reales «Enviar pantalla» del Motorola; Android muestra también el acceso a Smart Connect para Miracast/Chromecast.
- APK actualizado en `/sdcard/Download/ScreenLink.apk`.
- SHA-256: `b161ba3568558f4d40aa34c9323dfe7a0b2ae68d243c1ca13dabc02faaf7e3ad`.
- Commit funcional: `7d5ac41`, enviado a main en el repositorio oficial.

La reproducción y el emparejamiento Cast con TV física no se probaron: esa prueba la realizará el usuario. El selector de archivo y sus controles Cast fueron implementados pero la ruta completa de carga hacia una TV permanece pendiente de esa validación.

No hay una TV conectada en este entorno. El usuario realizará descubrimiento, conexión, reproducción y duplicación en su TV. Las pruebas audiovisuales WebRTC de la versión 1.0 no se presentan como pruebas de Cast.

## Límites

- Android TV sin Google Cast habilitado/certificado puede no aparecer.
- Redes de invitados, VPN, aislamiento de clientes y formatos no admitidos pueden impedir reproducción.
- El SDK de videos no equivale a duplicación de pantalla: esta última se delega de forma explícita a Android/Google Home cuando esté disponible.
- No existe captura universal de una sola app hacia el receptor predeterminado.
- No se promete operación totalmente offline, contenido protegido ni latencia cero.

## Actualización local 1.1.1

Se añadió el acceso «Compartir pantalla a Brave · red local» dentro de Conectar con tu TV. El celular sirve una página receptora temporal con URL aleatoria y señalización WebSocket local; MediaProjection y WebRTC envían video de pantalla completa con consentimiento. Incluye pausa, reanudación, detener y pantalla completa en el navegador. No incluye audio en este modo. No usa STUN/TURN ni un servidor externo.

Se añadieron controles Cast para avanzar/retroceder diez segundos y detener video. Análisis y siete pruebas existentes aprobados; no cubren transmisión real hacia Brave. El entorno de este chat no tiene acceso a navegadores locales y Brave de computadora no figura entre las apps disponibles, por lo que no se afirma validación de extremo a extremo.

## Funciones locales 1.2.0

- Alternativa de una sola app mediante el selector oficial en Android 14+; el usuario debe elegir «Una aplicación» en ese selector. El interruptor habilita la elección, no fuerza por sí solo la selección del sistema.
- Temporizador de finalización de captura: cinco, quince o treinta minutos desde el inicio, o sin límite. Se cancela al detener la sesión.
- Copiar la dirección temporal al portapapeles del celular para abrirla en el receptor.
- Persisten pausa, reanudación y detener. Este modo sigue siendo de video sin audio.

Análisis sin incidencias y siete pruebas existentes aprobadas. Esas pruebas no certifican la selección de app, el temporizador durante captura real ni la recepción en Brave. La validación de navegador sigue pendiente por la restricción de acceso del entorno.

## Brave y TV 1.2.1

Se añadió «Mostrar Brave en la TV», un flujo explícito de dos pasos: abrir transmisión de Android y, tras volver, abrir Brave instalado en el celular. Cada paso requiere la acción del usuario. No se inventa conexión ni se abre automáticamente contenido privado. El estado de la duplicación debe comprobarse en Android/TV.

La pantalla advierte que esta ruta puede duplicar toda la pantalla. Capturar únicamente Brave sigue disponible mediante el selector de una app del modo navegador local; no se anuncia esa captura como compatible con Google Cast. No hay prueba física de TV ni prueba de lanzamiento Brave en la interfaz de este entorno.

## Selector de apps 1.2.2

El flujo TV permite elegir actividades de aplicaciones instaladas que Android expone en el perfil actual con MAIN/LAUNCHER. La lista real se ordena por nombre y permite cancelar; abrir una app retirada o bloqueada devuelve error. No se solicita QUERY_ALL_PACKAGES. Se mantiene acceso específico a Brave por compatibilidad con el código anterior.

El selector abre la app tras la conexión de pantalla que el usuario realiza en Android. No verifica esa conexión ni transforma duplicación completa de TV en captura aislada. El modo navegador local conserva el selector oficial de una sola app de Android 14+. Apps protegidas pueden no capturarse. Compilación y pruebas de la app se ejecutan; la interacción real del selector y TV siguen pendientes de validación.
