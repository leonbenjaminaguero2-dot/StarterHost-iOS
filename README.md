# HostStarter

Aplicación iOS nativa SwiftUI para servir un sitio web por HTTP dentro de la red local.

## Qué incluye
- Selección de un archivo HTML o de una carpeta desde el selector de Archivos de iOS.
- Importación local del contenido seleccionado.
- Servidor HTTP TCP mediante `Network.framework`.
- Puerto configurable (8080 por defecto).
- Indicador rojo cuando está detenido y verde cuando está activo.
- Dos botones fijos: Iniciar (verde) y Detener (rojo), habilitando únicamente la acción válida.
- Dirección local y botón para copiarla.
- Configuración de servidor.

## Crear la IPA desde GitHub Actions
1. Creá un repositorio vacío en GitHub llamado `HostStarter`.
2. Subí todos los archivos de este proyecto conservando las carpetas, incluida `.github/workflows/build-ipa.yml`.
3. Abrí la pestaña **Actions** y ejecutá **Build HostStarter IPA** (o hacé push a `main`).
4. Cuando termine, abrí la ejecución y descargá el artifact `HostStarter-unsigned-IPA`.
5. El archivo se llama `HostStarter-unsigned.ipa`. Es una IPA sin firma; SideStore/tu método de sideload debe firmarla para instalarla. No contiene certificados ni credenciales.

## Compatibilidad y límites reales
- El proyecto usa APIs estándar de iOS (`NWListener`, `NWConnection`, SwiftUI y el selector de documentos); no requiere JIT para compilar ni para su código de red.
- LiveContainer indica que ejecuta apps invitadas dentro del proceso/entorno de LiveContainer, pero también documenta limitaciones: los entitlements de la app invitada no se aplican al host y no todas las apps son compatibles. Por eso una compilación de GitHub no puede certificar que esta app funcione dentro de todas las versiones de LiveContainer; hace falta probarla en el dispositivo real.
- iOS suspende normalmente las apps al pasar a segundo plano. Apple solo permite ejecución prolongada mediante modos de background específicos (audio, ubicación, etc.) y no existe un modo genérico para mantener un servidor HTTP/TCP indefinidamente. No se añadió un modo falso ni reproducción de audio silenciosa para eludir esa política.
- La selección de carpeta copia su contenido a Documents/HostStarterSite; la página principal debe llamarse `index.html` y estar en la raíz de lo importado.
- Al elegir un único HTML, se copia como `index.html`; si la página depende de CSS, JS o imágenes locales, importá la carpeta completa para conservar rutas relativas.
- El servidor es HTTP dentro de la LAN/Wi-Fi, no publica el sitio en Internet.

## Prueba funcional en iPhone
1. Instalar la IPA firmada mediante SideStore.
2. Importar una carpeta con `index.html` y recursos.
3. Aceptar el permiso de Red local si iOS lo solicita.
4. Iniciar el servidor y abrir la URL desde otro dispositivo conectado a la misma Wi-Fi.
5. Comprobar por separado el comportamiento al cambiar de app y al bloquear el teléfono. El segundo caso puede ser interrumpido por iOS.
