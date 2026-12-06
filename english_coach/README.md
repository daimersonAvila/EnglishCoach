# English Coach (A2 → C1) — Flutter + Gemini

App personal para Android: lecciones con método comunicativo, conversación con
personajes (texto y voz) y test para pasar de nivel. Todo el progreso se guarda
solo en el celular.

## Arquitectura

Hexagonal (puertos y adaptadores) en el núcleo + MVVM en la interfaz.

```
lib/
  core/            config (API key), tema, textos ES/EN
  domain/          models, curriculum (temas A2-C1 y personajes),
                   ports (interfaces), usecases   <- no depende de Flutter ni Gemini
  adapters/        GeminiAdapter, SpeechAdapter (STT+TTS), StorageAdapter
  presentation/
    viewmodels/    App, Lesson, Chat, Test (ChangeNotifier)
    views/         Home, Lesson, Chat, Test, Settings
    widgets/       TutorAvatar, QuestionView, ...
  main.dart        conecta adaptadores -> casos de uso -> UI
```

## 1. Tu API key de Gemini

Opción A: abre `lib/core/app_config.dart` y reemplaza `PEGA_AQUI_TU_API_KEY`.
Opción B: déjala y escríbela dentro de la app en Ajustes (se guarda en el celular).

Consíguela en https://aistudio.google.com/apikey

## 2. Crear las carpetas de Android (una sola vez)

Necesitas Flutter SDK instalado (`flutter doctor` sin errores).
Dentro de esta carpeta ejecuta:

```
flutter create --org com.tuNombre --project-name english_coach --platforms android .
flutter pub get
```

Verifica que `lib/main.dart` siga siendo el de este proyecto (si `flutter create`
lo reemplazó por el contador de ejemplo, restáuralo desde el zip). Borra
`test/widget_test.dart` si te da error.

## 3. Permisos de Android

Abre `android/app/src/main/AndroidManifest.xml` y dentro de `<manifest>`,
ANTES de `<application>`, pega:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.BLUETOOTH"/>
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
<queries>
    <intent><action android:name="android.speech.RecognitionService"/></intent>
    <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>
</queries>
```

Si Gradle se queja de la versión mínima, en `android/app/build.gradle(.kts)` usa `minSdk = 21` (o superior).

## 4. Imágenes de los personajes

Carpeta: `assets/images/characters/` — lee `LEEME.txt` ahí. Nombres exactos:

| Personaje  | Archivos |
|------------|----------|
| Emma       | emma_neutral.png, emma_talking.png, emma_happy.png, emma_thinking.png |
| Jack       | jack_neutral.png, jack_talking.png, jack_happy.png, jack_thinking.png |
| Sofia      | sofia_neutral.png, sofia_talking.png, sofia_happy.png, sofia_thinking.png |
| Tom        | tom_neutral.png, tom_talking.png, tom_happy.png, tom_thinking.png |
| Ms. Carter | carter_neutral.png, carter_talking.png, carter_happy.png, carter_thinking.png |

PNG cuadrado 1024x1024. Sin imagen, la app muestra un círculo con la inicial,
así que puedes empezar con solo las `*_neutral.png`.

## 5. Probar e instalar en el celular

Con depuración USB activada en el teléfono:

```
flutter run
```

Para generar el instalador:

```
flutter build apk --release
```

El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.
Cópialo al celular y ábrelo (permite "instalar apps de orígenes desconocidos").

## Cómo funciona

- Cada tema genera con Gemini una lección: texto de lectura, regla (ES o EN según
  el botón), vocabulario y 6 ejercicios. Se guarda en caché local.
- Con ≥ 60% en los ejercicios el tema queda completado.
- Conversación: eliges personaje, el tutor habla (TTS), tú escribes o hablas (STT),
  y recibes correcciones en español. El botón del reporte final genera un resumen.
- Al completar todos los temas de un nivel se habilita el test de 10 preguntas;
  con ≥ 70% se desbloquea el siguiente nivel.
- Botón ES/EN cambia la interfaz; el ícono de luna/sol cambia entre tema claro y oscuro.

## Nota de seguridad

Si pegas la API key en `app_config.dart`, queda dentro del APK. Úsala solo en tu
teléfono, no compartas el APK ni subas este proyecto a un repositorio público.

---

# Versión web (Vercel / Render)

El mismo código funciona en web (Chrome o Edge para el micrófono). No hay que cambiar nada del código.

## Crear la plataforma web (una sola vez)

```
flutter create --platforms web .
flutter run -d chrome        # probar localmente
flutter build web --release  # genera build/web
```

## IMPORTANTE: la API key en la web

Todo lo que va dentro de una web publicada es público. Si pegas tu key en
`app_config.dart` y despliegas, cualquiera puede copiarla desde el navegador.
Para la versión web deja `PEGA_AQUI_TU_API_KEY` y escribe tu key en
**Ajustes** dentro de la app: se guarda solo en el navegador de ese dispositivo.
En Google AI Studio puedes además limitar la key y ponerle un tope de uso.

## Desplegar en Vercel (recomendado)

Vercel no trae Flutter, por eso se compila en tu PC y se sube la carpeta ya construida.

1. Instala Node.js y luego `npm i -g vercel` y `vercel login`.
2. Ejecuta `deploy\deploy_vercel.bat` (Windows) o `./deploy/deploy_vercel.sh`.
3. La primera vez responde las preguntas (proyecto nuevo, sin framework). Te da una URL https.

## Desplegar en Render (alternativa)

Render Static Site publica una carpeta de un repositorio Git. Opciones:
sube `build/web` a un repo aparte y crea un Static Site con "Publish Directory" = `.`
y sin comando de build, y agrega una regla Rewrite `/*` -> `/index.html`.
Hay que volver a subir la carpeta cada vez que cambies algo.

## Limitaciones en web

- El reconocimiento de voz depende del navegador (Chrome/Edge sí; Firefox no) y exige https.
- La voz del tutor y los acentos dependen de las voces instaladas en el dispositivo.
- El progreso se guarda en el navegador: si borras datos del sitio, se pierde.
