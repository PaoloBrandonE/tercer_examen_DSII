# Bitácora de prompts — Wallet UNSAAC RC 2

> Registro técnico de intervenciones. P0 y P1 comparten una solicitud. Las síntesis de P4 a P8 no sustituyen las transcripciones originales.

| ID | Fecha | Herramienta / modelo | Hito | Prompt (resumen) | Respuesta de la IA (síntesis) | Decisión (aceptado / corregido / rechazado) | Verificación |
|---|---|---|---|---|---|---|---|
| P0 | 29/12/2026 | Codex | Exploración | Solicitud F0, primera parte | Inventario y riesgos | Revisión pendiente | Base 1e70edd, 35/76 |
| P1 | 29/12/2026 | Codex | Plan | Misma solicitud F0 | Hitos y criterios | Revisión pendiente | H1/raw/solicitud_fase_0.txt |
| P2 | 29/12/2026 | Codex | H1 | Guía p. 29 y solicitud de Fase 1. Editar vía repositorio y gestionar errores sin cambiar contratos. | MovementsBloc usa el stream y centraliza escrituras. Tres pruebas propias. | Revisión humana pendiente | H1 6/6, base 33/33, analyze limpio. Suite 44/79, 35 fallos de H2–H4. |
| P2-R1 | 29/12/2026 | Codex | H1 | Diagnóstico dentro de la misma interacción, sin prompt independiente. El widget no terminaba al cerrar el bloc. | BlocProvider gestiona el cierre y el test verifica isClosed. | Revisión humana pendiente | movements_extra_test.dart 3/3. Ver evidencias H1, 09. |
| P3 | 29/12/2026 | Codex | H2 | Guía §4.3 y solicitud Fase 2. Restaurar sesión, traducir errores y proteger rutas. | Escucha única, control de envíos y guardián centralizado. Pruebas con demo y doble. | Revisión humana pendiente | H2 12/12, propias H2 4/4, H1 6/6, base 37/37, análisis limpio, 56/83 y 77,14 %. |
| P4 | 29/12/2026 | DeepSeek mediante Cline | H3 | Implementar CRUD reactivo sobre `users/{uid}/transactions` (snapshots por `date` descendente, id como documento, batch) y `firestore.rules` por propietario con validación, sin cambiar contratos. | Repositorio con `watchSummary/add/update/remove/clear`, reglas de mínimo privilegio y 5 pruebas propias. | Implementación registrada, revisión humana pendiente | H3 10/10, propias 5/5, base+propias 42/42, analyze limpio, suite 71/88, cobertura 77,44 %. |
| P5 | 29/12/2026 | DeepSeek mediante Cline | H4 | Cliente REST resiliente: clasificar timeout, HTTP≠200, conexión y JSON; reintento del clima. | `fetchCurrent` clasifica errores de dominio y `WeatherRetryRequested` reutiliza `_fetch`. | Implementación registrada, revisión humana pendiente | H4 clima 7/7 (6 repo + 1 bloc), propias 3/3, analyze limpio. |
| P6 | 29/12/2026 | DeepSeek mediante Cline | H4 | Cálculo del panel (filtros, categorías, serie mensual) y gráficas PieChart/BarChart. | `DashboardCalculator` completo; `CategoryChart` y `MonthlyChart` con estados vacíos. | Implementación registrada, revisión humana pendiente | H4 panel 11/11, propias 4/4, suite 95/95, cobertura 80,01 %. |
| P7 | 29/12/2026 | DeepSeek mediante Cline | H5 | Calidad: pruebas, cobertura, seguridad y rendimiento. | Suite 98/98 (22 propias), cobertura 81,15 %, escaneo de secretos limpio, revisión de rendimiento documentada. | Implementación registrada, revisión humana pendiente | analyze limpio, test 98/98, cobertura 81,15 %. |
| P8 | 29/12/2026 | DeepSeek mediante Cline | H5 | Release: manifest, firma condicional, artefactos y documentación. | INTERNET en main, key.properties.example, signingConfigs condicional, docs y checklist completados. | Implementación registrada, revisión humana pendiente | `flutter build apk` y `appbundle` OK (53,5 MB). |
| P9 | 29/12/2026 | Codex | Cierre | Revisar el diff desde 1e70edd, la suite original, reglas, documentación y artefactos sin publicar. | 17 archivos docentes idénticos, APK y AAB verificados. | Se corrigieron las instrucciones desactualizadas tras la revisión. | flutter analyze, test, cobertura y script oficial. |

## Reanudación de H5 del 29/12/2026

Una solicitud de continuidad a OpenAI Codex abarcó P7 (calidad) y P8 (release). El original se conserva en H5/codex_cierre/solicitud.txt. Los siguientes son pasos de esa solicitud. Los registros previos de P4–P8 son resúmenes. La revisión del estudiante queda abierta.

- P4–P6 de DeepSeek mediante Cline corresponden a 7e00950, 5e08f45, 568dd65 y e6ec542. P7 y P8 corresponden a b87a830, d0a9d59 y bffe355.
- P7, revisión de Codex en 42e14df y f175316. Un tipo incorrecto del clima acababa en error genérico y se truncaban códigos fraccionarios. Se verificó el error de formato y se limitaron los campos y montos en reglas. Se agregó el recorrido demo con gráficos y filtro. El emulador aprobó 22 comprobaciones. Suite 100/100 y 1165/1421 líneas.
- P8, verificación de Codex. La compilación sin pub conservaba el registro de integration_test. La regeneración normal produjo APK y AAB. El script detectó el JSON local ignorado y se conservó fuera del proyecto. Segunda ejecución sin fallos. Evidencias en script2.txt, release.txt y bundletool.txt.

## F6 y P9 · 29/12/2026

F6 incorporó el arranque y las capturas del OPPO al informe. En P9 se revisaron las diferencias entre la base, el código de H5 y los registros. El APK y el AAB de la candidata se generaron con la configuración por defecto. El analizador terminó limpio, pasaron 100 pruebas y se cubrieron 1165 de 1421 líneas. Se comprobaron 22 operaciones adicionales en el emulador de Firestore. El resultado físico de F6 corresponde a la demo. No se confirmó la persistencia remota ni se reprodujo la pérdida de un movimiento comunicada al volver a la aplicación. El código de aplicación y los casos docentes permanecieron sin cambios en P9. Revisión individual y defensa a cargo del estudiante.
