# Valentino · Inventario, ventas y proveedores (Flutter multiplataforma)

Android · iOS · Web · Windows · macOS · Linux

## Aplicación web

Cada actualización de `main` compila y publica la aplicación en [GitHub Pages](https://pierxzzz.github.io/BodegaValentino/). El primer despliegue puede tardar unos minutos y requiere que GitHub Actions pueda habilitar Pages en el repositorio.

## Puesta en marcha

```bash
flutter create . --project-name valentino --org pe.valentino   # genera android/, ios/, web/...
flutter pub get
flutter run
```

Para ejecutar en web con el mismo almacenamiento del navegador en cada compilación, usa siempre el mismo puerto:

```bash
flutter run -d chrome --web-port 7357
```

## Permisos (escáner e imágenes)

**Android** – `android/app/src/main/AndroidManifest.xml`, dentro de `<manifest>`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<queries>
  <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
  <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>
</queries>
```
`minSdkVersion` 23 o superior en `android/app/build.gradle`.

**iOS** – `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Valentino usa la cámara para escanear códigos de barras y QR.</string>
<key>LSApplicationQueriesSchemes</key>
<array><string>tel</string><string>https</string></array>
```

**macOS**: activa `com.apple.security.device.camera` y `com.apple.security.network.client` en los `.entitlements`.
**Windows / Linux**: sin cámara; el escáner permite escribir el código o usar un lector USB.

## Organización del código Dart

```text
lib/
  main.dart                     Punto de entrada
  database/                     Modelos, almacenamiento local y Firebase
  services/                     Consultas a servicios externos
  shared/                       Tema, componentes y escáner reutilizable
  features/
    auth/                        Inicio de sesión y registro
    dashboard/                   Panel y resumen
    inventory/                   Inventario y catálogo
    sales/                       Carrito, cobro y comprobantes
    reports/                     Reportes y estadísticas
    suppliers/                   Gestión y portal de proveedores
    warehouse/                   Almacén y movimientos
```

## Acceso y tipos de cuenta

En la primera ejecución, crea una cuenta de administrador con un usuario y una contraseña propios. No hay credenciales predeterminadas. Si ya usabas una instalación anterior, cambia la contraseña guardada antes de actualizar. Después puedes **Ingresar** o **Registrarte** eligiendo el tipo de cuenta:

- **Administrador**: acceso total (ventas, inventario, almacén, reportes, proveedores, ajustes y usuarios). Para crear administradores adicionales se pide la contraseña de un administrador existente.
- **Proveedor**: se registra con su empresa y teléfono/WhatsApp; el sistema crea su ficha de proveedor automáticamente. Solo ve **Inicio** y **Mis productos** (stock, mínimo y cuánto reponer). No ve precios de venta, ganancias, ventas ni Yape.

El administrador gestiona las cuentas en **Ajustes → Usuarios y accesos**. Al borrar un proveedor se borra también su acceso.

## Empieza en cero

La base inicia vacía: sin productos, proveedores ni ventas. Primer uso recomendado:

1. **Ajustes (⚙)**: nombre de la bodega, RUC, dirección, teléfono, número de Yape y límite mensual.
2. **Proveedores**: registra a cada proveedor (teléfono con código de país, ej. +51999…).
3. **Inventario → Escanear**: registra productos leyendo su código de barras.
4. **Ventas**: empieza a vender.

Para volver a cero en cualquier momento: Ajustes → *Reiniciar datos en cero*.

## Yape

- Añade tu QR a `assets/qr/yape_qr.png` para mostrarlo durante el cobro; ese archivo está excluido de Git y debe configurarse localmente. Toca el QR para ampliarlo. Plin fue retirado: solo hay Efectivo y Yape.
- El titular que se muestra se configura en Ajustes.
- Tu QR de Yape no lleva el monto: el cliente debe escribirlo. La pantalla muestra el total exacto y permite copiarlo. Para generar QR dinámicos con importe precargado hace falta habilitar una integración oficial de cobros Yape; no se debe sustituir por un QR inventado.
- La app no confirma el pago sola: verifica en tu app de Yape que llegó y pulsa *Ya recibí el Yape*.
- **Límite mensual**: por defecto S/ 26 750 (5 UIT según lo indicado). La barra cambia de verde a amarillo y rojo, y **bloquea cobros por Yape que superen el tope**; se reinicia cada mes. Ajusta el valor en Ajustes si tu límite cambia.

## Flujo de venta

Agregar productos (toque, escáner continuo o lector USB) → **Cobrar** → elegir **Boleta** o **Factura** (la factura exige RUC y razón social y detalla Op. gravada e IGV 18 %) → **Efectivo** (vuelto y montos rápidos) o **Yape** (QR) → confirmar. La venta se registra sola, descuenta stock y muestra el comprobante (empresa, RUC, serie y número, fecha, hora, cliente, productos, total, tipo de pago, vuelto y «Venta exitosa»). Se puede copiar para enviar por WhatsApp.

> El comprobante es de **control interno**. No reemplaza la emisión electrónica autorizada por SUNAT; para eso hace falta integrarse con un facturador electrónico (OSE/PSE).

## Secciones

- **Resumen**: ventas y ganancia de hoy y del mes, stock bajo, cobros por método, barra de Yape, gráfico lunes-domingo, más vendidos.
- **Inventario**: búsqueda sin tildes por nombre, descripción, categoría, código, estante o proveedor; categorías con colores (incluye Mascotas, Panadería, Golosinas, etc.); margen, estante, costo, sumar stock, ajustar por conteo, editar y eliminar.
- **Semáforo de stock**: verde (disponible) · amarillo (bajo) · naranja (crítico, la mitad del mínimo o menos) · rojo (agotado).
- **Ventas**: catálogo con imagen, descripción y stock; carrito; cobro.
- **Reportes**: semana (lun-dom), mes (día a día) y año (por mes) con ventas y ganancia; efectivo vs Yape; más vendidos; historial día por día con acceso a cada comprobante.
- **Almacén**: valor del inventario, stock por categoría, alertas de reposición, historial de movimientos, entradas de mercadería por escáner.
- **Proveedores**: llamada y WhatsApp directos, productos con costo, venta y margen, total comprado, atajo para registrar una entrada.

Los datos se guardan en el dispositivo (`shared_preferences`) con la misma clave entre ejecuciones de `flutter run`; cada guardado conserva además una copia local de recuperación. Al iniciar, una copia local con más registros no se reemplaza por una respuesta remota vacía o incompleta. En web, el almacenamiento pertenece al origen del navegador, por eso hay que conservar el mismo puerto.

Los datos se sincronizan en Firebase Realtime Database en `/valentino` cuando las reglas permiten lectura y escritura. Cada cambio se guarda localmente de inmediato, se envía a Firebase en orden y la pantalla indica si está pendiente, sincronizando o confirmado. La app también escucha cambios del nodo `/valentino` para actualizar las pantallas abiertas en otros dispositivos.

Estructura JSON sincronizada:

```text
/valentino
  products[]   id, name, category, code, stock, minStock, price, cost,
               imageUrl, supplierId, location, description
  suppliers[]  id, name, phone, ruc, email, category, address, contact
  sales[]      id, number, date, items[], method, total, received, user,
               docType, customerName, customerDoc
  movements[]  id, date, productId, productName, qty, type, note,
               supplierId, unitCost
  settings     business, ruc, address, phone, yape, yapeHolder, yapeLimit
```

Las cuentas y contraseñas permanecen locales y no se suben. Si no hay conexión o Firebase rechaza la operación, la app sigue trabajando con la copia local. Configura reglas de acceso seguras antes de usar datos reales; no abras la base públicamente.
