# Expedition

<p align="center">
  <img src="assets/images/Logo.png" alt="Expedition Logo" width="180"/>
</p>

<p align="center">
  <strong>Gestión de Dispensers</strong><br>
  Aplicación móvil interna para la operación de carga y recepción de dispensers en camiones.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter&logoColor=white" alt="Flutter"/>
  <img src="https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white" alt="Dart"/>
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-green" alt="Platform"/>
  <img src="https://img.shields.io/badge/State%20Management-Riverpod-blue" alt="Riverpod"/>
</p>

---

## Descripción

**Expedition** es una app móvil diseñada para el equipo de taller/logística, enfocada en dos operaciones principales:

- **Salida** — Carga de dispensers en camiones de reparto. Escaneo por código de barras, validación contra ítems requeridos y confirmación de carga.
- **Entrada** — Recepción de dispensers que regresan del camión. Escaneo, marcado de estado (embolsado / no embolsado) y confirmación de entrada.

## Características

- Escaneo de códigos de barras en tiempo real con la cámara
- Gestión de repartos por fecha con filtros y búsqueda
- Progreso visual de carga con animaciones
- Modo edición para modificar cargas/entradas ya confirmadas
- Control de estado de embolsado por dispenser (módulo Entrada)
- Diseño Material 3 profesional con sistema de tokens de diseño
- Animaciones fluidas (stagger, fade, slide)
- Detección de duplicados al escanear

## Screenshots

| Home | Salida | Entrada |
|:----:|:------:|:-------:|
| Menú principal con acceso a Salida y Entrada | Lista de repartos con progreso de carga | Lista de entradas con estados |

## Arquitectura

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # MaterialApp configuration
├── core/
│   ├── theme/
│   │   └── app_theme.dart       # Design tokens, Material 3 theme
│   ├── constants/
│   │   └── api_constants.dart   # API endpoints
│   └── utils/
│       └── date_utils.dart      # Date formatting utilities
├── data/
│   ├── models/
│   │   ├── reparto.dart         # Reparto model (Salida)
│   │   ├── item_requerido.dart  # Required item model
│   │   ├── dispenser_escaneado.dart
│   │   ├── confirmacion_carga.dart
│   │   ├── entrada_reparto.dart # Entrada reparto model
│   │   └── dispenser_entrada.dart
│   └── services/
│       ├── reparto_service.dart # Salida API service
│       └── entrada_service.dart # Entrada API service
├── providers/
│   ├── repartos_provider.dart   # Salida state management
│   ├── carga_provider.dart      # Loading state (Salida)
│   └── entrada_provider.dart    # Entrada state management
├── screens/
│   ├── home_screen.dart         # Main menu
│   ├── repartos_list_screen.dart
│   ├── reparto_detail_screen.dart
│   └── entrada/
│       ├── entradas_list_screen.dart
│       └── entrada_detail_screen.dart
└── widgets/
    ├── scanner_modal.dart       # Barcode scanner modal
    ├── reparto_card.dart
    ├── progreso_carga.dart
    └── dispenser_escaneado_tile.dart
```

## Tech Stack

| Tecnología | Uso |
|---|---|
| **Flutter** ^3.10.4 | Framework UI multiplataforma |
| **Riverpod** ^2.6.1 | State management (StateNotifier + Provider.family) |
| **mobile_scanner** ^6.0.6 | Escaneo de códigos de barras |
| **http** ^1.3.0 | Cliente HTTP para API REST |
| **intl** ^0.20.2 | Formateo de fechas y localización |
| **Material 3** | Sistema de diseño con tokens personalizados |

## Instalación

### Prerrequisitos

- Flutter SDK ^3.10.4
- Dart SDK ^3.x
- Android Studio / Xcode (según plataforma)

### Setup

```bash
# Clonar el repositorio
git clone https://github.com/gonzalo-wi/expedition-mobile.git
cd expedition-mobile

# Instalar dependencias
flutter pub get

# Generar íconos de la app
dart run flutter_launcher_icons

# Ejecutar en modo debug
flutter run
```

### Build

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

## Configuración

La API base se configura en `lib/core/constants/api_constants.dart`. Actualmente el proyecto usa datos mock en los servicios para desarrollo.

## Licencia

Uso interno — Todos los derechos reservados.
