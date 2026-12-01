# CronoAlabanza

Aplicación móvil minimalista desarrollada en **Flutter** para programar los cronogramas mensuales del ministerio de alabanza dominical (cultos de **8:00 AM** y **10:00 AM**), evitar la sobrecarga del equipo y exportar el documento PDF con el formato oficial de la iglesia.

## Descargar APK (Android)

Ve a la sección de [**Releases**](../../releases) de este repositorio y descarga el archivo **`CronoAlabanza-v1.1.0-signed.apk`** para instalarlo directamente en tu dispositivo Android.

## Funcionalidades principales

- **Importar desde texto (WhatsApp)**: pega un cronograma en texto plano o con asteriscos de WhatsApp (`*06* EN AMBOS ALABANZA ADA`, `*13* ( *8:00am* ) ...`), detecta automáticamente los roles e instrumentos de servidores ya registrados, sugiere vinculaciones para nombres similares y permite registrar servidores nuevos o cambiar cualquier rol (ej. Pianista, Voz Principal, Voces de Apoyo) en un toque.

- **Registro único de servidores**: guarda cada integrante una sola vez con soporte multi-rol (instrumentos específicos como Pianista, Baterista, Bajista, Guitarrista, etc., Voz Principal y Voces de Apoyo).
- **Cronograma mensual automático**: calcula los 4 o 5 domingos reales de cada mes con cultos independientes a las **8:00 AM** y **10:00 AM**, atajo de copia rápida y sugerencia automática de equipo equilibrado.
- **Modalidades especiales**: soporta cultos regulares, `ALABANZA ADA`, `ALABANZA A CARGO DEL PASTOR`, `Equipo de Alabanza General` (con Voces de Apoyo para ayunos) y eventos especiales personalizados.
- **Estadísticas y prevención de sobrecarga**: contabiliza tanto cultos individuales como domingos distintos servidos, detecta rachas de domingos seguidos (incluso cruzando cambio de mes) y recomienda compañeros descansados del mismo rol o instrumento.
- **Exportación fiel a PDF**: genera hojas tamaño Carta con el bloque `NOTA:` editable y la tabla `PROGRAMACIÓN [MES]` a dos columnas, adaptándose automáticamente a 4 o 5 domingos en una sola página (o múltiples meses en un solo PDF).
- **100% offline**: almacenamiento local en el dispositivo con exportación e importación de respaldo en JSON.

## Desarrollo local

```powershell
flutter pub get
flutter test
flutter run
```

### Firma de lanzamiento (Android)

1. Copia `android/key.properties.example` a `android/key.properties`.
2. Coloca tu keystore en `android/app/upload-keystore.jks` y completa tus credenciales locales (nunca subas `key.properties` ni `*.jks` al repositorio).
3. Compila con:
   ```powershell
   flutter build apk --release
   ```
