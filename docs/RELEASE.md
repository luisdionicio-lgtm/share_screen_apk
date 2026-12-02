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

Versión 1.1: el APK se instala solo en el celular. La TV usa Google Cast integrado. La duplicación de pantalla se inicia con los ajustes de transmisión de Android. Ver docs/CAST.md; las instrucciones de receptor WebRTC de 1.0 son históricas y quedan fuera del flujo actual.

Antes de subir a MediaFire: prueba selección Google Cast y reproducción/pausa de un video local y por enlace en un televisor físico. Para duplicación, prueba la función de transmisión del sistema. No prometer compatibilidad universal, 4K, 60 FPS sostenidos ni latencia cero.

El archivo APK es candidato para pruebas mientras la matriz de televisores no esté validada. Publicar un APK no valida por sí mismo la transmisión.
