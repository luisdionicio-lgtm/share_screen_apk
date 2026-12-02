# Extensión WebRTC para ScreenLink

`packages/flutter_webrtc` contiene flutter_webrtc 1.7.0 (licencia MIT incluida), sin su aplicación de ejemplo. Conserva implementaciones iOS/macOS/Windows/Linux del paquete original.

Cambios Android:
- PlaybackCapture.java: AudioPlaybackCapture de Android 10+ alimenta la entrada PCM externa de WebRTC. Solo USAGE_MEDIA/GAME/UNKNOWN y apps que autorizan captura. No elude DRM.
- MethodCallHandlerImpl: conecta AudioBufferCallback de webrtc-sdk 150.7871.09.
- GetUserMediaImpl: devuelve pista de audio de reproducción cuando audio=true y respeta altura/FPS solicitados en captura.
- OrientationAwareScreenCapturer: expone proyección a PlaybackCapture y libera el grabador al detener.

Se mantiene la licencia original. Las actualizaciones de upstream deben reconciliar estas modificaciones y repetir pruebas en dispositivos.

iOS conserva compilación futura, pero captura completa iPhone requiere Broadcast Upload Extension, App Group, firma Apple y pruebas reales. No está implementada ni anunciada como funcional.
