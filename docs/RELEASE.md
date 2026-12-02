# APK y distribución

La firma release utiliza `android/key.properties` (ignorado por Git) y un almacén privado fuera del repositorio: `~/.screenlink-signing/screenlink-release.jks`.

**Respalda de forma privada el almacén y key.properties.** Son necesarios para que futuras versiones puedan actualizar la app instalada. No deben incluirse en GitHub, el APK ni MediaFire.

En otro equipo, crea tu propio almacén con keytool y configura storeFile, storePassword, keyAlias, keyPassword en android/key.properties. Un clon sin claves puede compilar debug; release exige configuración explícita y nunca usa automáticamente claves debug.

Validación:

```sh
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release
# Usa tu ruta al Android SDK:
apksigner verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Emisor y receptor utilizan el mismo APK: en Android TV/Google TV inicia automáticamente como receptor, muestra IP/puerto/PIN y anuncia `_screenlink._tcp`. También puede usarse manualmente el botón de modo receptor en otro Android. No se requiere cuenta ni servicio en Internet.

Antes de subir a MediaFire: prueba el APK release en un televisor físico, control remoto/D-pad, pantalla completa, rotación del celular, audio de apps permitidas, pausa/reanudación, detener desde Android y una sesión prolongada. No prometer compatibilidad universal, 4K, 60 FPS sostenidos ni latencia cero.

El archivo APK es candidato para pruebas mientras la matriz de televisores no esté validada. Publicar un APK no valida por sí mismo la transmisión.
