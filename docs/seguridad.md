# Revisión de seguridad — Wallet UNSAAC RC 2

> Corte de H5. La actualización de F6 y F7 consta al final.

## 1. Alcance y modelo de amenazas

- Activos: datos financieros del usuario, credenciales de acceso y configuración
  de Firebase.
- Actores: usuario autenticado, usuario anónimo, cliente con la app modificada.
- Fuera de alcance: seguridad del dispositivo físico, ingeniería inversa
  avanzada y ataques a la infraestructura de Google.

## 2. Autenticación y sesión

| Control | Evidencia | Resultado |
|---|---|---|
| Registro/inicio con correo y contraseña | `hito2_auth_router_test.dart` | 12/12 |
| Restauración de sesión al reiniciar | `AuthStarted` → `authStateChanges` (H2) | Verificado en doble |
| Cierre de sesión limpia el estado | `auth_session_test.dart` | 4/4 |
| Rutas privadas bloqueadas sin sesión | `authRedirect` + `GoRouter` | Verificado |
| Errores sin filtrar detalles internos | `AuthErrorMapper` (9 códigos + fallback) | Verificado |

## 3. Reglas de Cloud Firestore

```text
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/transactions/{txId} {
      function isOwner() {
        return request.auth != null && request.auth.uid == uid;
      }
      function hasValidShape() {
        return request.resource.data.title is string
            && request.resource.data.category is string
            && request.resource.data.amount is number
            && request.resource.data.type in ['income', 'expense']
            && request.resource.data.date is timestamp;
      }
      allow read: if isOwner();
      allow create: if isOwner() && hasValidShape();
      allow update: if isOwner() && hasValidShape();
      allow delete: if isOwner();
    }
  }
}
```

Pruebas de aislamiento realizadas:

| Caso | Usuario A | Usuario B | Resultado esperado | Evidencia |
|---|---|---|---|---|
| Leer colección propia | Sí | — | Permitido | `hito3_firestore_repository_test.dart` (8/8) |
| Leer colección ajena | — | Sí | Denegado (permiso) | Emulador de Firestore |
| Crear en ruta ajena | — | Sí | Denegado (regla por uid) | `hito3_rules_test.dart` (2/2) |
| Cliente sin sesión | — | — | Denegado | `WalletDataException` + regla `request.auth != null` |

## 4. Secretos y configuración

| Archivo | ¿Versionado? | Justificación |
|---|---|---|
| `lib/firebase_options.dart` | Sí | Solo `String.fromEnvironment`; sin valores reales |
| `android/app/google-services.json` | No | Excluido en `.gitignore` |
| `android/key.properties` | No | Excluido en `.gitignore` |
| `*.jks` / `*.keystore` | No | Excluido en `.gitignore` |
| `android/key.properties.example` | Sí | Plantilla sin valores |

Comandos de verificación ejecutados:

```bash
git ls-files | grep -E 'key\.properties|\.jks|google-services|serviceAccount'
# -> solo lib/firebase_options.dart (plantilla, sin valores)
grep -RInE 'AIza[0-9A-Za-z_-]{25,}|BEGIN (RSA |EC )?PRIVATE KEY' lib android docs
# -> sin coincidencias
```

## 5. OWASP MASVS (revisión académica)

| Control MASVS | Aplica | Evidencia / decisión |
|---|---|---|
| AUT-1: autenticación consistente | Sí | Firebase Auth (correo/contraseña) |
| AUT-2: gestión de sesiones | Sí | Restauración y cierre; rutas protegidas |
| NET-1: TLS y comunicación segura | Sí | Open-Meteo y Firebase usan HTTPS |
| NET-2: configuración de red | Sí | `android.permission.INTERNET` solo en manifiesto principal |
| STORAGE-1: almacenamiento de credenciales | Sí | Se delega en Firebase Auth (sin claves propias) |
| STORAGE-2: datos sensibles | Sí | No se persisten datos financieros en local |
| PRIVACY-1: minimización de datos | Sí | Solo título, categoría, monto, tipo y fecha |
| RESILIENCE-1: manejo de errores | Sí | Errores de dominio con mensajes neutros |
| CODE-1: calidad y análisis estático | Sí | `flutter analyze` sin observaciones |
| PLATFORM-1: configuración de plataforma | Sí | Firma condicional y `applicationId` correcto |

## 6. Hallazgos

| N.º | Hallazgo | Riesgo | Acción tomada | Estado |
|---|---|---|---|---|
| 1 | Reglas abiertas en la base (`if true`, comodín) | Alto | Reemplazadas por mínimo privilegio (H3) | Resuelto |
| 2 | Release firmado con claves de debug por defecto | Medio | Firma condicional con `key.properties`; debug solo de respaldo | Mitigado |
| 3 | Sin verificación real en dispositivo Android | Medio | Documentado como limitación de laboratorio | Pendiente |

## 7. Conclusión

- Nivel de riesgo residual: **bajo** para el alcance académico.
- Limitaciones pendientes. Sin Android para probar aislamiento real
  y firma de release con claves propias (se usa debug como respaldo).
- Comprobación técnica por IA. Revisión del estudiante pendiente.


El emulador de Firestore ejecutó 22 controles. El propietario pudo crear, leer, listar, editar y borrar. Se denegaron esas cinco operaciones a otra cuenta y al cliente sin sesión. También se denegaron siete escrituras inválidas. Las pruebas con dobles no ejecutan reglas. No se modificó la nube.

Se inspeccionaron nombres y patrones en el historial. Las coincidencias de Gradle leen propiedades externas. El script docente también examina archivos ignorados y detectó la copia local de google-services.json. Tras conservarla fuera del árbol pasó sin fallos. Los registros nuevos se filtraron. Los originales locales requieren revisión antes de compartirlos.

## Actualización de F6 y F7 · 29/12/2026

Se instaló el APK demo en un OPPO CPH2639 con Android 16. ADB registró una apertura en frío de 3025 ms, una muestra de 94 514 kB de PSS y dos fotogramas tardíos entre 40 observados por Android. No son mediciones del motor de Flutter en DevTools. Se probó el aislamiento en el emulador de Firestore. La comprobación remota con dos cuentas y la firma de distribución no se realizaron. El APK usa Android Debug.
