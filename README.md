# 🚗 Rueda Seguro

**Rueda Seguro** es una aplicación móvil desarrollada con **Flutter** y **Node.js**, diseñada para fomentar la seguridad vial y el mantenimiento preventivo de los vehículos.  
Permite a los usuarios verificar el estado de su vehículo mediante un checklist interactivo, reportar accidentes o peligros en la vía y recibir recordatorios automáticos sobre ítems pendientes de revisión.

---

## 🌟 Características principales

- ✅ **Checklist interactivo:**  
  Evalúa el estado de los componentes del vehículo antes de conducir.

- 🆘 **Reportes de incidentes:**  
  Envía reportes con foto, ubicación GPS y descripción de eventos o peligros en carretera.

- 🔔 **Recordatorios inteligentes:**  
  Muestra los ítems marcados como “No” o “Sin revisar” y permite actualizarlos.

- 📍 **Geolocalización integrada:**  
  Detecta automáticamente la ubicación del reporte para mayor precisión.

- 📸 **Carga de imágenes:**  
  Soporte para cámara o galería al enviar reportes.

- 🔐 **Autenticación básica:**  
  Acceso mediante pantalla de inicio de sesión y control de sesión.

---

## 🧩 Arquitectura

- **Frontend:** Flutter (Material Design, Clean Architecture)
- **Backend:** Node.js + Express + SQLite
- **Comunicación:** API RESTful
- **Persistencia local (opcional):** SharedPreferences / SQLite

---

## 🛠️ Estructura del proyecto

```plaintext
lib/
├── config.dart                # Configuración global de la app (URL base del backend)
├── theme/app_theme.dart       # Estilos y paleta de colores
├── ui/
│   ├── screens/
│   │   ├── login_screen.dart
│   │   ├── checklist_screen.dart
│   │   ├── report_screen.dart
│   │   ├── recordatorios_screen.dart
│   └── widgets/               # Componentes reutilizables
└── app.dart                   # Configuración principal (rutas, tema, etc.)