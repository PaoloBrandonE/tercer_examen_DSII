# Bitácora de prompts — Wallet UNSAAC RC 2

> **Plantilla.** Registra aquí cada ejecución relevante. El informe incluye una
> versión resumida; conserva esta bitácora en el repositorio para trazabilidad.
> No pegues secretos ni datos personales.

| ID | Fecha | Herramienta / modelo | Hito | Prompt (resumen) | Respuesta de la IA (síntesis) | Decisión (aceptado / corregido / rechazado) | Verificación |
|---|---|---|---|---|---|---|---|
| P0 | | | Exploración | | | | |
| P1 | | | Plan | | | | |
| P2 | 29/12/2026 | Codex | H1 | Guía p. 29 y solicitud de Fase 1. Editar vía repositorio y gestionar errores sin cambiar contratos. | MovementsBloc usa el stream y centraliza escrituras. Tres pruebas propias. | Revisión humana pendiente | H1 6/6, base 33/33, analyze limpio. Suite 44/79, 35 fallos de H2–H4. |
| P2-R1 | 29/12/2026 | Codex | H1 | Diagnóstico dentro de la misma interacción, sin prompt independiente. El widget no terminaba al cerrar el bloc. | BlocProvider gestiona el cierre y el test verifica isClosed. | Revisión humana pendiente | movements_extra_test.dart 3/3. Ver evidencias H1, 09. |
| P3 | 29/12/2026 | Codex | H2 | Guía §4.3 y solicitud Fase 2. Restaurar sesión, traducir errores y proteger rutas. | Escucha única, control de envíos y guardián centralizado. Pruebas con demo y doble. | Revisión humana pendiente | H2 12/12, propias H2 4/4, H1 6/6, base 37/37, análisis limpio, 56/83 y 77,14 %. |
| P4 | 29/12/2026 | DeepSeek | H3 | Implementar CRUD reactivo sobre `users/{uid}/transactions` (snapshots por `date` descendente, id como documento, batch) y `firestore.rules` por propietario con validación, sin cambiar contratos. | Repositorio con `watchSummary/add/update/remove/clear`, reglas de mínimo privilegio y 5 pruebas propias. | Aceptado | H3 10/10, propias 5/5, base+propias 42/42, analyze limpio, suite 71/88, cobertura 77,44 %. |
| P5 | 29/12/2026 | DeepSeek | H4 | Cliente REST resiliente: clasificar timeout, HTTP≠200, conexión y JSON; reintento del clima. | `fetchCurrent` clasifica errores de dominio y `WeatherRetryRequested` reutiliza `_fetch`. | Aceptado | H4 clima 7/7 (6 repo + 1 bloc), propias 3/3, analyze limpio. |
| P6 | 29/12/2026 | DeepSeek | H4 | Cálculo del panel (filtros, categorías, serie mensual) y gráficas PieChart/BarChart. | `DashboardCalculator` completo; `CategoryChart` y `MonthlyChart` con estados vacíos. | Aceptado | H4 panel 11/11, propias 4/4, suite 95/95, cobertura 80,01 %. |
| P7 | 29/12/2026 | DeepSeek | H5 | Calidad: pruebas, cobertura, seguridad y rendimiento. | Suite 98/98 (22 propias), cobertura 81,15 %, escaneo de secretos limpio, revisión de rendimiento documentada. | Aceptado | analyze limpio, test 98/98, cobertura 81,15 %. |
| P8 | 29/12/2026 | DeepSeek | H5 | Release: manifest, firma condicional, artefactos y documentación. | INTERNET en main, key.properties.example, signingConfigs condicional, docs y checklist completados. | Aceptado | `flutter build apk` y `appbundle` OK (53,5 MB). |
| P9 | | | Cierre | | | | |
| R1 | | | Corrección | | | | |
| R2 | | | Corrección | | | | |

## Notas de iteración

- **Fallo detectado:**
- **Cómo se diagnosticó:**
- **Prompt de reparación usado:**
- **Prueba de regresión agregada:**
- **Aprendizaje:**
