# Publicar en Google Play con GitHub Actions

El flujo `.github/workflows/android.yml` hace esto:

| Cuándo | Qué hace |
|---|---|
| Cada vez que se sube código | Un bot juega todos los modos para comprobar que no hay errores y compila el `.aab`. Lo deja en *Actions → (la ejecución) → Artifacts* durante 30 días. |
| Al pulsar *Run workflow* (en *Actions → Android*) | Lo mismo y además **sube la versión a Google Play** en la pista que elijas. |
| Al crear una etiqueta `v0.2.0` | Lo mismo, y sube a **prueba interna** con nombre de versión `0.2.0`. |

El número de versión (`versionCode`) sube solo: es el número de ejecución del flujo. Tu clave y tus contraseñas se guardan como **secretos cifrados de GitHub**; nadie las ve, ni siquiera quien edita el repositorio.

Mientras no configures los secretos, el flujo igual compila, pero firma con una clave temporal: ese `.aab` sirve para probar que todo compila, **no** para Google Play.

---

## Paso 1. La clave de subida (una sola vez)

Si aún no la tienes, créala en tu computadora (necesitas Java instalado; viene con Android Studio):

```bash
keytool -genkeypair -v -keystore dulceria-upload.keystore -alias dulceria -keyalg RSA -keysize 2048 -validity 10000
```

Usa **la misma contraseña** para el almacén y para la clave (Godot lo exige). Guarda el archivo y la contraseña en un lugar seguro y con copia: sin ellos no podrás actualizar la app (Google permite recuperarla, pero es un trámite).

## Paso 2. La primera versión, a mano (una sola vez)

Google no deja que una herramienta automática cree la app ni suba su primera versión.

1. En [Play Console](https://play.google.com/console), *Crear app*. Elige el nombre, idioma, "Juego" y "Gratis".
2. Decide el **nombre del paquete** (por ejemplo `com.tunombre.dulceria`). No se puede cambiar después.
3. Consigue un primer `.aab` firmado con tu clave. Dos opciones:
   - **Con este flujo:** termina el paso 4 (secretos y la variable `ANDROID_PACKAGE`), ejecuta el flujo una vez desde *Actions → Android → Run workflow* y descarga el `.aab` de *Artifacts*. La subida automática fallará porque la app aún no tiene versiones; es normal esta primera vez.
   - **Desde tu computadora con Godot:** sigue la sección "Publicar en Google Play" del `README.md`.
4. En Play Console, *Prueba → Prueba interna → Crear versión*, sube el `.aab` y guarda. Acepta la **Firma de apps de Google Play** cuando lo pida.

## Paso 3. La cuenta de servicio (para que GitHub pueda subir)

1. En [Google Cloud Console](https://console.cloud.google.com/), crea un proyecto (o usa uno existente) y activa la **Google Play Android Developer API** (*APIs y servicios → Biblioteca*).
2. *IAM y administración → Cuentas de servicio → Crear cuenta de servicio*. No necesita roles de Google Cloud.
3. Entra a la cuenta creada → *Claves → Agregar clave → JSON*. Se descarga un archivo `.json`: es una credencial, trátala como una contraseña.
4. En Play Console, *Usuarios y permisos → Invitar usuarios*, pega el correo de la cuenta de servicio (termina en `iam.gserviceaccount.com`). En *Permisos de la app* agrega Dulcería con: **Publicar en pistas de prueba** (y **Publicar en producción** si quieres publicar desde GitHub), y **Ver información de la app**.

Los permisos pueden tardar unos minutos (a veces hasta un día) en activarse.

## Paso 4. Guardar todo en GitHub

En el repositorio: *Settings → Secrets and variables → Actions*.

**Secrets** (pestaña *Secrets → New repository secret*):

| Nombre | Valor |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | El archivo `.keystore` convertido a texto (ver abajo) |
| `ANDROID_KEYSTORE_ALIAS` | El alias, p. ej. `dulceria` |
| `ANDROID_KEYSTORE_PASSWORD` | La contraseña de la clave |
| `PLAY_SERVICE_ACCOUNT_JSON` | Todo el contenido del archivo `.json` de la cuenta de servicio |

Para convertir la clave a texto:

- macOS o Linux: `base64 -i dulceria-upload.keystore | pbcopy` (macOS) o `base64 -w0 dulceria-upload.keystore` (Linux), y pega el resultado.
- Windows (PowerShell): `[Convert]::ToBase64String([IO.File]::ReadAllBytes("dulceria-upload.keystore")) | Set-Clipboard`

**Variables** (pestaña *Variables → New repository variable*):

| Nombre | Valor |
|---|---|
| `ANDROID_PACKAGE` | Tu nombre de paquete, p. ej. `com.tunombre.dulceria` |
| `VERSION_CODE_OFFSET` | (Opcional) Si ya subiste versiones con un `versionCode` alto, pon aquí un número para sumarle |

## Paso 5. Publicar una versión

- **A prueba interna o cerrada:** *Actions → Android → Run workflow*, elige la pista y pulsa *Run workflow*.
  - `internal` = prueba interna (hasta 100 testers, sin revisión de Google).
  - `alpha` = prueba cerrada (la que exige Google a cuentas personales nuevas: 12 testers durante 14 días).
  - `beta` = prueba abierta. `production` = producción.
  - Estado `draft` deja la versión como borrador para revisarla y lanzarla tú en Play Console.
- **Con una etiqueta:** en *Releases → Draft a new release*, crea la etiqueta `v0.2.0` y publícala; sube a prueba interna.

Cuando termine, la versión aparece en Play Console en la pista elegida.

## Si algo falla

- **"Package not found" o "The caller does not have permission":** la app todavía no tiene una primera versión subida a mano (paso 2), el nombre de paquete no coincide con `ANDROID_PACKAGE`, o los permisos de la cuenta de servicio aún no se activaron.
- **"APK specifies a version code that has already been used":** pon en `VERSION_CODE_OFFSET` un número mayor que el último `versionCode` que subiste.
- **"The Android App Bundle was signed with the wrong key":** el secreto `ANDROID_KEYSTORE_BASE64` no corresponde a la clave de subida registrada en Play Console.
- **Errores al exportar:** abre la ejecución en *Actions*, paso *Exportar el .aab*; el registro de Godot y Gradle está ahí.
