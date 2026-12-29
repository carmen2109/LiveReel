# Instalar LiveReel en tu iPhone desde Windows (gratis)

Son 3 partes. La primera vez se tarda unos 30-45 minutos, casi todo
esperando. Después, la app se renueva sola en tu Wi-Fi.

**Importante:** tus contraseñas de GitHub y de Apple se escriben solo en
las páginas y programas oficiales. No me las pases por el chat. Si en
algún paso te sale algo distinto a lo que dice aquí, haz una captura y
pásamela antes de seguir.

Necesitas: tu iPhone, el cable, tu ordenador Windows y estar en la
misma Wi-Fi.

---

## Parte 1 — Subir la app a GitHub para que se compile en la nube

GitHub es una web gratuita donde se guarda el código. Al subirlo, un
Mac en la nube compila LiveReel y te deja descargar el archivo
instalable (se llama `LiveReel.ipa`).

1. Entra en **github.com** y crea una cuenta gratuita con tu correo
   (botón *Sign up*). Confirma el correo que te envíen.
2. Instala **GitHub Desktop** desde **desktop.github.com**
   (botón *Download for Windows*). Ábrelo e inicia sesión con tu
   cuenta de GitHub.
3. Descomprime el ZIP de LiveReel en tu ordenador (clic derecho →
   *Extraer todo*). Te quedará una carpeta llamada `LiveReel`.
4. En GitHub Desktop: menú **File → New repository…**
   - *Name:* `LiveReel`
   - *Local path:* la carpeta donde quieras guardarlo, por ejemplo
     Documentos.
   - Pulsa **Create repository**.
5. Pulsa **Publish repository** (arriba). **Desmarca** la casilla
   *Keep this code private*: el repositorio tiene que ser público para
   que la compilación en la nube sea gratis. El código no lleva datos
   personales tuyos. Pulsa **Publish repository** otra vez.
6. En GitHub Desktop pulsa **Show in Explorer**: se abre la carpeta del
   repositorio. Copia dentro **todo el contenido** de la carpeta
   `LiveReel` que descomprimiste (las carpetas `LiveReel`,
   `LiveReel.xcodeproj`, `.github` y los archivos `README.md` y
   `GUIA-WINDOWS.md`). Si no ves la carpeta `.github`, activa en el
   Explorador *Vista → Mostrar → Elementos ocultos*.
7. Vuelve a GitHub Desktop: verás la lista de archivos nuevos. Abajo a
   la izquierda escribe en *Summary*: `LiveReel primera versión` y
   pulsa **Commit to main**. Después pulsa **Push origin** (arriba).
8. Entra en **github.com**, abre tu repositorio `LiveReel` y pulsa la
   pestaña **Actions**. Verás un proceso llamado *Compilar LiveReel*
   en marcha (círculo amarillo). Tarda unos minutos; cuando salga el
   ✅ verde, entra en ese proceso y abajo, en *Artifacts*, descarga
   **LiveReel-IPA**. Es un ZIP que dentro lleva `LiveReel.ipa`:
   descomprímelo.
   - Si sale una ❌ roja, no toques nada: haz captura y pásamela.

## Parte 2 — Instalar AltStore en tu iPhone

AltStore es el programa que instala LiveReel en tu iPhone firmándola
con tu cuenta gratuita de Apple.

1. En el Windows, instala **iTunes** desde la Microsoft Store.
2. Descarga **AltServer para Windows** desde **altstore.io**
   (apartado *AltStore Classic*). Descomprime el ZIP y ejecuta
   `Setup.exe`.
3. Busca **AltServer** en el buscador de Windows y ábrelo con
   *Ejecutar como administrador*. Si pregunta por la red, permite el
   acceso a redes privadas. Aparecerá un icono junto al reloj.
4. Conecta el iPhone por cable, desbloquéalo y pulsa **Confiar** si te
   lo pide.
5. Abre iTunes, inicia sesión con tu cuenta de Apple, selecciona tu
   iPhone y activa **Sincronizar con este iPhone vía Wi-Fi**. Aplica
   los cambios.
6. Haz clic en el icono de AltServer (junto al reloj) →
   **Install AltStore** → tu iPhone. Escribe tu correo y contraseña de
   Apple cuando lo pida (van solo a Apple). Espera a que avise de que
   AltStore se ha instalado. Si no aparece el icono en el iPhone,
   reinícialo.
7. En el iPhone: **Ajustes → General → VPN y gestión de dispositivos**
   → toca tu cuenta de Apple → **Confiar**.
8. En el iPhone: **Ajustes → Privacidad y seguridad → Modo de
   desarrollador** → actívalo y reinicia cuando lo pida.

## Parte 3 — Instalar LiveReel

1. Pasa el archivo `LiveReel.ipa` a tu iPhone: por ejemplo, súbelo a
   iCloud Drive desde el Windows (icloud.com) o envíatelo por correo y
   guárdalo en la app **Archivos** del iPhone.
2. Abre **AltStore** en el iPhone, entra con tu cuenta de Apple si lo
   pide, ve a **My Apps**, pulsa **+** y elige `LiveReel.ipa`.
3. Espera a que termine: aparecerá el icono de **LiveReel** en tu
   pantalla de inicio. Ábrela y crea tu primer vídeo.

## Cada semana (automático)

Las apps firmadas con la cuenta gratuita caducan a los 7 días.
AltStore las renueva solo si el iPhone y el Windows están en la misma
Wi-Fi y AltServer está abierto en el ordenador. Deja AltServer abierto
cuando uses el ordenador en casa y no tendrás que hacer nada. Si algún
día LiveReel no abre, abre AltStore y pulsa **Refresh All** estando en
esa Wi-Fi.
