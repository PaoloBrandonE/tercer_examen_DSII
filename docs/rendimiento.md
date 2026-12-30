# Informe breve de rendimiento — Wallet UNSAAC RC 2

> Corte de H5. La actualización de F6 y F7 consta al final.

## 1. Entorno de medición

| Elemento | Valor |
|---|---|
| Dispositivo / emulador | No disponible en el laboratorio (solo Windows/Chrome/Edge) |
| Versión de Android | SDK 36.1.0 (licencias parcialmente pendientes; sin dispositivo) |
| Flutter / Dart | 3.44.9 / 3.12.2 |
| Modo (debug / profile / release) | release (compilación de artefactos) |
| Fecha de medición | 29/12/2026 |

> No se realizaron mediciones de DevTools en modo profile porque no hay
> dispositivo ni emulador Android. Se documenta la revisión estática y los
> artefactos de release compilados; no se inventan métricas.

## 2. Revisión estática de puntos de rendimiento

| Punto | Estado | Decisión |
|---|---|---|
| Reconstrucciones innecesarias | OK | `BlocBuilder` limitado a la tarjeta de clima y al cuerpo del panel; los blocs se crean por sesión |
| Uso de `const` y widgets ligeros | OK | Widgets de presentación son `StatelessWidget`; listas con `FittedBox`/`Wrap` |
| Listas con `ListView.builder` | N/A | El volumen de movimientos del alcance (10–30) no lo exige; se usa `ListView` simple |
| Cálculo del panel fuera del `build` | OK | `DashboardCalculator` es puro y se llama una vez por `MovementsReady` |
| Animaciones de gráficas | OK | `BarTouchData(enabled:false)` y sin animaciones costosas; `PieChart`/`BarChart` estáticos |
| Tamaño del APK/AAB | 53,5 MB | Incluye Firebase y fl_chart; aceptable para el alcance |

## 3. Hallazgos y correcciones

| N.º | Hallazgo | Evidencia | Cambio aplicado |
|---|---|---|---|
| 1 | `WeatherBloc` reintentaba duplicando lógica | diff H4 | `WeatherRetryRequested` reutiliza `_fetch` |
| 2 | `DashboardCalculator` sin filtros (recalculaba todo) | pruebas H4 | Filtro previo a la suma; agrupación ordenada |
| 3 | Firma de release con debug por defecto | `build.gradle.kts` | Firma condicional (debug solo de respaldo) |

## 4. Pruebas de rendimiento

```bash
flutter analyze          # sin observaciones
flutter test --coverage  # 100/100 · 81,98 % de líneas
flutter build apk --release       # app-release.apk (53,52 MiB)
flutter build appbundle --release # app-release.aab (53,46 MiB)
```

## 5. Conclusión

- Principal cuello de botella: no medible sin dispositivo; la compilación
  release es el principal recurso observado.
- Impacto de las correcciones: flujos reactivos sin suscripciones duplicadas y
  cálculo del panel puro y único por estado.
- Limitaciones de la medición: sin DevTools/emulador; las afirmaciones se basan
  en revisión de código y en artefactos compilados, no en perfiles.


## 6. Medición aislada del cálculo

`flutter test tool/benchmark_panel.dart` procesa 1000 egresos distribuidos en doce meses y comprueba el saldo en cada pasada. En Windows, tras diez pasadas de calentamiento, cien muestras dieron una mediana de 455,5 µs y un percentil 95 de 1073 µs. Solo se cronometra DashboardCalculator.calculate. El recorrido demo verifica las gráficas y el filtro. Los tiempos de renderizado, memoria y red requieren perfilado en Android.

## Actualización de F6 y F7 · 29/12/2026

Se instaló el APK demo en un OPPO CPH2639 con Android 16. ADB registró una apertura en frío de 3025 ms, una muestra de 94 514 kB de PSS y dos fotogramas tardíos entre 40 observados por Android. No son mediciones del motor de Flutter en DevTools. Se probó el aislamiento en el emulador de Firestore. La comprobación remota con dos cuentas y la firma de distribución no se realizaron. El APK usa Android Debug.
