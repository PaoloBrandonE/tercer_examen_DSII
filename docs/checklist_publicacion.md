# Checklist de publicación — Wallet UNSAAC RC 2

## 1. Versión y configuración

- [x] `pubspec.yaml` declara `version: 2.0.0+2` (versionCode 2).
- [x] `applicationId` es `pe.edu.unsaac.wallet_unsaac`.
- [x] `minSdk`/`targetSdk`/`compileSdk` delegados en Flutter (SDK 36.1.0).
- [x] `android.permission.INTERNET` en el manifiesto principal (no solo debug).
- [x] Compilación release: `flutter build apk` y `flutter build appbundle` OK.
- [x] Inicio demo en OPPO CPH2639 con Android 16.

## 2. Firma y AAB

- [x] `android/key.properties.example` documenta las variables necesarias.
- [ ] Firma propia ausente. Los dos artefactos usan Android Debug.
- [x] `android/app/build.gradle.kts` configura `signingConfigs.release` y lo usa
      en `buildTypes.release` de forma condicional (debug como respaldo).
- [x] `.gitignore` excluye `key.properties`, `*.jks`, `*.keystore`,
      `google-services.json` y archivos de entorno.
- [x] `flutter build appbundle --release` genera `app-release.aab` (53,46 MiB).
- [x] AAB validado por bundletool 1.18.3. Instalación pendiente.

## 3. Firebase y seguridad

- [x] Reglas de `firestore.rules` escritas; aislamiento probado con dobles
      (`fake_cloud_firestore`) y prueba estática de reglas. Emulador local de Firestore con 22 controles aprobados.
- [x] Sin reglas globales `allow read, write: if true` ni comodines.
- [x] Sin `google-services.json`, cuentas de servicio, contraseñas ni claves
      privadas en el repositorio.
- [x] Claves de Firebase tratadas como públicas; autorización en reglas y Auth.
- [x] Cierre de sesión limpia el estado y redirige al login (verificado).
- [x] `flutter analyze` sin observaciones.

## 4. Contenido de tienda (si aplica)

- [ ] No aplica: no se publica en Google Play (alcance académico).

## 5. Evidencias para el informe

| Evidencia | Archivo o captura | Estado |
|---|---|---|
| `flutter analyze` | `documentacion_auditoria/evidencias/F7/analyze.txt` | Listo |
| `flutter test` | 100/100 · suite completa | Listo |
| Cobertura | 81,98 % (`lcov.info`) | Listo |
| Reglas probadas | `hito3_rules_test.dart` (2/2) + fake | Listo |
| AAB/APK | `build/app/outputs/...` (hash en release.txt) | Listo |
| Instalación en dispositivo | Anexo B, B5 y B6 | Demo comprobada |
| Revisión de seguridad | `docs/seguridad.md` | Listo |

## 6. Cierre

- [x] Script oficial --coverage con 0 fallos y un aviso por awk.

- [x] README actualizado con estado final, comandos y limitaciones.
- [x] `docs/seguridad.md` y `docs/rendimiento.md` completos.
- [ ] Tag `v2.0.0-rc2`: verificar localmente con git tag -n y git rev-parse HEAD.
- [x] DOCX y PDF preparados en F6. Firma individual por completar.
- [ ] Defensa individual: requiere exposición personal.
