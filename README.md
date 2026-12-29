# LiveReel — tu app de vídeos con fotos y Live Photos

App nativa de iPhone (SwiftUI, iOS 17 o posterior) pensada para Carmen.

## Qué hace

1. Eliges varias fotos de tu galería, en el orden que quieras.
2. En cada foto que sea Live, eliges con un interruptor **Foto** o **Live**.
   No tienes que guardar antes el vídeo de la Live Photo: la app extrae el
   movimiento directamente de la galería.
3. La app recorta cada trozo sola (recorte centrado en el instante de la
   foto), con los segundos por foto que elijas: 0,5 / 1 / 1,5 / 2 / 3 s,
   o el movimiento Live completo si activas esa opción.
4. Puedes reordenar las fotos, quitar las que no quieras y elegir formato:
   vertical 9:16 (Reels/TikTok), retrato 4:5 o cuadrado 1:1.
5. Añades una canción desde tus archivos. La app la recorta o la repite
   hasta cubrir el vídeo y le hace un fundido al final.
   - Si prefieres una canción del catálogo de Instagram o TikTok, crea el
     vídeo sin música y añádela allí al publicarlo (ese catálogo no se
     puede meter dentro de otra app por licencias).
   - Sin música, se oye el sonido original de las Live Photos.
6. Pulsas **Crear vídeo**, lo ves en la app y lo guardas en Fotos o lo
   compartes directamente.

Todo el montaje ocurre en tu iPhone: tus fotos no salen del dispositivo.

## Cómo instalarla en tu iPhone

Necesitas un Mac con Xcode (gratis en la Mac App Store). No hace falta
pagar nada para probarla en tu propio iPhone.

1. Descomprime este ZIP en el Mac.
2. Abre `LiveReel.xcodeproj` con Xcode.
3. En Xcode, ve a **Settings → Apple Accounts** e inicia sesión con tu
   cuenta de Apple. Aparecerá como *Personal Team*.
4. Selecciona el proyecto **LiveReel** → pestaña **Signing & Capabilities**
   → marca *Automatically manage signing* y elige tu *Personal Team*.
   - Si Xcode se queja del identificador, cambia
     `com.carmen.livereel` por otro parecido, por ejemplo
     `com.carmen.livereel2`.
5. Conecta tu iPhone al Mac con cable, desbloquéalo y acepta «Confiar».
   La primera vez, iPhone te pedirá activar el **Modo de desarrollador**
   en Ajustes → Privacidad y seguridad → Modo de desarrollador.
6. Arriba en Xcode, elige tu iPhone como destino y pulsa el botón ▶️
   (*Run*). La app se instala y se abre en tu móvil.

### Lo que debes saber de la cuenta gratuita

- Con la cuenta gratuita de Apple, la app instalada **deja de abrirse a
  los 7 días**. No pierdes nada: vuelves a pulsar ▶️ en Xcode con el
  iPhone conectado y sigue funcionando otra semana.
- Si algún día quieres que dure un año sin reinstalar, o publicarla en la
  App Store / enviarla por TestFlight, hace falta el Apple Developer
  Program (99 USD/año).

## Estructura del proyecto

- `LiveReel/ContentView.swift` — la pantalla principal.
- `LiveReel/PhotoPicker.swift` — selector de galería y extracción del
  vídeo de cada Live Photo.
- `LiveReel/VideoBuilder.swift` — recorte automático, montaje, música y
  exportación del MP4 final.
- `LiveReel/Models.swift` — tipos básicos (foto/Live, formatos).

## Ideas para la siguiente versión

- Texto sobre el vídeo y transiciones entre fotos.
- Ajuste de duración foto a foto.
- Sincronizar los cortes con el ritmo de la música.
- Biblioteca de música libre de derechos dentro de la app.

## Si no tienes Mac

La app se puede compilar en un Mac en la nube (GitHub Actions) con el
archivo `.github/workflows/build-ipa.yml` que ya viene en el proyecto:
subes el proyecto a un repositorio de GitHub, ejecutas el flujo
«Compilar LiveReel» y descargas el archivo `LiveReel.ipa`.

Para instalar ese IPA en tu iPhone hay dos vías:

### Vía gratuita (con un ordenador Windows)

1. Instala AltServer (altstore.io) en el Windows y AltStore en tu iPhone,
   siguiendo su guía. Necesitas cable la primera vez y tu cuenta gratuita
   de Apple.
2. En AltStore, añade el archivo `LiveReel.ipa` y se instala firmado con
   tu cuenta.
3. La app caduca a los 7 días, pero AltStore la renueva solo cuando el
   iPhone y el Windows están en la misma Wi-Fi con AltServer abierto.

### Vía cómoda sin ordenador (de pago)

Con el Apple Developer Program (98,99 €/año en España) la app se puede
enviar a tu iPhone por TestFlight, la app de pruebas de Apple, y cada
versión dura 90 días. Es la vía para publicar en la App Store; para una
app solo para ti, valora si te compensa el precio anual.
