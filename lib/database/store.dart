import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

String _hash(String pass) =>
    sha256.convert(utf8.encode('valentino::$pass')).toString();
String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

const weekdayNames = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo'
];
const weekdayShort = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const monthShort = [
  'Ene',
  'Feb',
  'Mar',
  'Abr',
  'May',
  'Jun',
  'Jul',
  'Ago',
  'Sep',
  'Oct',
  'Nov',
  'Dic'
];

typedef Bucket = ({
  String label,
  DateTime start,
  double total,
  double profit,
  int count
});

class Cart extends ChangeNotifier {
  final Map<String, int> qty = {};

  int get count => qty.values.fold(0, (a, b) => a + b);
  bool get isEmpty => qty.isEmpty;

  double get total => qty.entries
      .fold(0.0, (sum, e) => sum + (Store.i.byId(e.key)?.price ?? 0) * e.value);

  /// Devuelve false si no hay stock suficiente.
  bool add(Product p, [int n = 1]) {
    final current = qty[p.id] ?? 0;
    if (current + n > p.stock) return false;
    qty[p.id] = current + n;
    notifyListeners();
    return true;
  }

  void setQty(Product p, int n) {
    if (n <= 0) {
      qty.remove(p.id);
    } else {
      qty[p.id] = n > p.stock ? p.stock : n;
    }
    notifyListeners();
  }

  void remove(String id) {
    qty.remove(id);
    notifyListeners();
  }

  void clear() {
    qty.clear();
    notifyListeners();
  }
}

class Store extends ChangeNotifier {
  Store._();
  static final Store i = Store._();

  // v3: base limpia (sin datos de demostración).
  static const _dataKey = 'valentino_data_v3';
  static const _backupDataKey = 'valentino_data_backup_v3';
  static const _sessionKey = 'valentino_session_v3';
  static final _databaseUri = Uri.https(
      'bodegavalentino-default-rtdb.firebaseio.com', '/valentino.json');

  final products = <Product>[];
  final suppliers = <Supplier>[];
  final sales = <Sale>[];
  final movements = <Movement>[];
  final accounts = <Account>[];
  final cart = Cart();
  Settings settings = Settings();
  Account? current;
  SharedPreferences? _prefs;
  String cloudStatus = 'Conectando';
  Future<void> _cloudQueue = Future<void>.value();
  Future<void> _commitQueue = Future<void>.value();
  final _cloudClient = http.Client();
  StreamSubscription<String>? _cloudEvents;
  Timer? _cloudRetry;
  final _eventData = StringBuffer();
  String _eventName = '';
  int _revision = 0;
  bool _watchingCloud = false;
  bool _connectingCloud = false;

  bool get isAdmin => current?.isAdmin ?? false;
  bool get isSupplier => current?.isSupplier ?? false;
  bool get hasAdmin => accounts.any((account) => account.isAdmin);
  Supplier? get mySupplier => supplierById(current?.supplierId);
  List<Product> get myProducts => isSupplier
      ? products.where((p) => p.supplierId == current?.supplierId).toList()
      : <Product>[];
  List<Movement> get myEntries => isSupplier
      ? movements
          .where(
              (m) => m.type == 'entrada' && m.supplierId == current?.supplierId)
          .toList()
      : <Movement>[];

  // ---------------------------------------------------------------- init

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_dataKey);
    final backup = _prefs!.getString(_backupDataKey);
    late Map<String, dynamic> localData;
    String? localSnapshot;

    if (raw != null) {
      try {
        localData = _decodeSnapshot(raw);
        localSnapshot = jsonEncode(localData);
      } catch (_) {
        if (backup == null) rethrow;
        localData = _decodeSnapshot(backup);
        localSnapshot = jsonEncode(localData);
        await _prefs!.setString(_dataKey, localSnapshot);
        cloudStatus = 'Respaldo local recuperado';
      }
    } else if (backup != null) {
      localData = _decodeSnapshot(backup);
      localSnapshot = jsonEncode(localData);
      await _prefs!.setString(_dataKey, localSnapshot);
      cloudStatus = 'Respaldo local recuperado';
    } else {
      _seed();
      localData = _serialize();
      localSnapshot = jsonEncode(localData);
      await _prefs!.setString(_dataKey, localSnapshot);
    }
    _load(localData);
    final session = _prefs!.getString(_sessionKey);
    if (session != null) {
      current = accounts.where((a) => a.username == session).firstOrNull;
    }
    await _loadCloud(localSnapshot);
    _watchCloud();
  }

  Map<String, dynamic> _decodeSnapshot(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('La copia local no es un objeto JSON');
    }
    for (final key in ['products', 'suppliers', 'sales', 'movements']) {
      if (decoded[key] != null && decoded[key] is! List) {
        throw FormatException('La colección $key no es válida');
      }
    }
    if (decoded['accounts'] != null && decoded['accounts'] is! List) {
      throw const FormatException('La colección accounts no es válida');
    }
    if (decoded['settings'] != null &&
        decoded['settings'] is! Map<String, dynamic>) {
      throw const FormatException('Los ajustes locales no son válidos');
    }
    return {
      'products': decoded['products'] ?? <dynamic>[],
      'suppliers': decoded['suppliers'] ?? <dynamic>[],
      'sales': decoded['sales'] ?? <dynamic>[],
      'movements': decoded['movements'] ?? <dynamic>[],
      'accounts': decoded['accounts'] ?? <dynamic>[],
      'settings': decoded['settings'] ?? <String, dynamic>{},
    };
  }

  int _recordCount(Map<String, dynamic> data) =>
      ['products', 'suppliers', 'sales', 'movements'].fold<int>(
          0, (count, key) => count + (data[key] as List).length);

  bool _settingsAreDefault(Map<String, dynamic> data) =>
      jsonEncode(Settings.fromJson(data['settings'] as Map<String, dynamic>)
          .toJson()) ==
      jsonEncode(Settings().toJson());

  /// Todo en cero, sin credenciales predeterminadas.
  void _seed() {
    products.clear();
    suppliers.clear();
    sales.clear();
    movements.clear();
    accounts.clear();
    settings = Settings();
  }

  /// Borra productos, proveedores, ventas y movimientos (conserva ajustes y cuenta).
  void resetData() {
    products.clear();
    suppliers.clear();
    sales.clear();
    movements.clear();
    cart.clear();
    // Los proveedores desaparecen, así que sus cuentas también.
    accounts.removeWhere((a) => a.isSupplier);
    _commit();
  }

  void _load(Map<String, dynamic> j) {
    products
      ..clear()
      ..addAll((j['products'] as List)
          .map((e) => Product.fromJson(e as Map<String, dynamic>)));
    suppliers
      ..clear()
      ..addAll((j['suppliers'] as List)
          .map((e) => Supplier.fromJson(e as Map<String, dynamic>)));
    sales
      ..clear()
      ..addAll((j['sales'] as List)
          .map((e) => Sale.fromJson(e as Map<String, dynamic>)));
    movements
      ..clear()
      ..addAll((j['movements'] as List)
          .map((e) => Movement.fromJson(e as Map<String, dynamic>)));
    accounts
      ..clear()
      ..addAll((j['accounts'] as List)
          .map((e) => Account.fromJson(e as Map<String, dynamic>)));
    settings = Settings.fromJson(j['settings'] as Map<String, dynamic>? ?? {});
  }

  Map<String, dynamic> _serialize() => {
        'products': products.map((e) => e.toJson()).toList(),
        'suppliers': suppliers.map((e) => e.toJson()).toList(),
        'sales': sales.map((e) => e.toJson()).toList(),
        'movements': movements.map((e) => e.toJson()).toList(),
        'accounts': accounts.map((e) => e.toJson()).toList(),
        'settings': settings.toJson(),
      };

  Map<String, dynamic> _cloudData(Map<String, dynamic> data) => {
        'products': data['products'],
        'suppliers': data['suppliers'],
        'sales': data['sales'],
        'movements': data['movements'],
        'settings': data['settings'],
      };

  Future<void> _saveLocal({String? snapshot}) async {
    final encoded = snapshot ?? jsonEncode(_serialize());
    final current = _prefs?.getString(_dataKey);
    if (current != null) {
      try {
        _decodeSnapshot(current);
        if (current != encoded) {
          await _prefs?.setString(_backupDataKey, current);
        }
      } catch (_) {
        // Keep the last known-good backup when the primary snapshot is damaged.
      }
    }
    await _prefs?.setString(_dataKey, encoded);
  }

  Future<void> _loadCloud(String? localData) async {
    try {
      final response =
          await http.get(_databaseUri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        cloudStatus = 'Solo en este dispositivo';
        return;
      }
      final remote = jsonDecode(response.body);
      if (remote == null) {
        cloudStatus = 'Inicializando nube';
        await _syncCloud(_cloudData(_serialize()), _revision);
        return;
      }
      if (remote is! Map<String, dynamic> ||
          remote['products'] is! List ||
          remote['suppliers'] is! List ||
          remote['sales'] is! List ||
          remote['movements'] is! List ||
          remote['settings'] is! Map<String, dynamic>) {
        cloudStatus = 'Datos remotos no compatibles';
        return;
      }

      final local = localData == null ? null : _decodeSnapshot(localData);
      if (local != null &&
          (_recordCount(local) > _recordCount(remote) ||
              (_recordCount(remote) == 0 &&
                  !_settingsAreDefault(local) &&
                  _settingsAreDefault(remote)))) {
        cloudStatus = 'Protegiendo datos locales';
        await _syncCloud(_cloudData(local), _revision);
        return;
      }

      final localAccounts =
          accounts.map((account) => account.toJson()).toList();
      _load({...remote, 'accounts': localAccounts});
      await _saveLocal();
      cloudStatus = 'Sincronizado';
    } catch (_) {
      if (localData != null) {
        _load(_decodeSnapshot(localData));
      }
      cloudStatus = 'Solo en este dispositivo';
    }
  }

  Future<void> _syncCloud(Map<String, dynamic> data, int revision) {
    final snapshot = jsonEncode(data);
    _cloudQueue = _cloudQueue.then((_) async {
      if (revision == _revision) {
        cloudStatus = 'Sincronizando';
        notifyListeners();
      }
      try {
        final response = await _cloudClient
            .put(_databaseUri,
                headers: {'Content-Type': 'application/json'}, body: snapshot)
            .timeout(const Duration(seconds: 8));
        if (revision == _revision) {
          cloudStatus = response.statusCode >= 200 && response.statusCode < 300
              ? 'Sincronizado'
              : 'Solo en este dispositivo';
        }
      } catch (_) {
        if (revision == _revision) cloudStatus = 'Solo en este dispositivo';
      }
      if (revision == _revision) {
        notifyListeners();
      }
    });
    return _cloudQueue;
  }

  void _commit() {
    final revision = ++_revision;
    final data = _serialize();
    cloudStatus = 'Pendiente de sincronizar';
    _commitQueue = _commitQueue.then((_) async {
      try {
        final snapshot = jsonEncode(data);
        await _saveLocal(snapshot: snapshot);
        await _syncCloud(_cloudData(data), revision);
      } catch (_) {
        if (revision == _revision) cloudStatus = 'Solo en este dispositivo';
      }
      if (revision == _revision) notifyListeners();
    });
    notifyListeners();
  }

  void _watchCloud() {
    if (_watchingCloud) return;
    _watchingCloud = true;
    _connectCloudStream();
  }

  Future<void> _connectCloudStream() async {
    if (!_watchingCloud || _connectingCloud) return;
    _connectingCloud = true;
    try {
      final request = http.Request('GET', _databaseUri)
        ..headers['Accept'] = 'text/event-stream';
      final response =
          await _cloudClient.send(request).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw StateError('Firebase stream unavailable');
      }
      _cloudEvents = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            _handleCloudLine,
            onError: (Object _) => _scheduleCloudReconnect(),
            onDone: _scheduleCloudReconnect,
            cancelOnError: true,
          );
    } catch (_) {
      _scheduleCloudReconnect();
    } finally {
      _connectingCloud = false;
    }
  }

  void _scheduleCloudReconnect() {
    if (!_watchingCloud || _cloudRetry != null) return;
    _cloudEvents?.cancel();
    _cloudEvents = null;
    _cloudRetry = Timer(const Duration(seconds: 4), () {
      _cloudRetry = null;
      _connectCloudStream();
    });
  }

  void _handleCloudLine(String line) {
    if (line.isEmpty) {
      if (_eventName == 'put') _applyCloudEvent(_eventData.toString());
      _eventName = '';
      _eventData.clear();
    } else if (line.startsWith('event:')) {
      _eventName = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      _eventData.write(line.substring(5).trimLeft());
    }
  }

  void _applyCloudEvent(String raw) {
    if (cloudStatus != 'Sincronizado') return;
    try {
      final event = jsonDecode(raw) as Map<String, dynamic>;
      if (event['path'] != '/' || event['data'] is! Map<String, dynamic>) {
        return;
      }
      final remote = event['data'] as Map<String, dynamic>;
      if (remote['products'] is! List ||
          remote['suppliers'] is! List ||
          remote['sales'] is! List ||
          remote['movements'] is! List ||
          remote['settings'] is! Map<String, dynamic>) {
        return;
      }
      final localAccounts =
          accounts.map((account) => account.toJson()).toList();
      _load({...remote, 'accounts': localAccounts});
      unawaited(_saveLocal());
      notifyListeners();
    } catch (_) {
      cloudStatus = 'Datos remotos no compatibles';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- auth

  String? login(String user, String pass) {
    final name = user.trim().toLowerCase();
    final account = accounts
        .where((a) => a.username == name && a.hash == _hash(pass))
        .firstOrNull;
    if (account == null) return 'Usuario o contraseña incorrectos';
    current = account;
    _prefs?.setString(_sessionKey, account.username);
    notifyListeners();
    return null;
  }

  void logout() {
    current = null;
    cart.clear();
    _prefs?.remove(_sessionKey);
    notifyListeners();
  }

  String? changePassword(String oldPass, String newPass) {
    final me = current;
    if (me == null || me.hash != _hash(oldPass)) {
      return 'La contraseña actual no coincide';
    }
    if (newPass.length < 6) {
      return 'La nueva contraseña debe tener al menos 6 caracteres';
    }
    final index = accounts.indexWhere((a) => a.username == me.username);
    final updated = Account(
        username: me.username,
        hash: _hash(newPass),
        role: me.role,
        name: me.name,
        supplierId: me.supplierId);
    accounts[index] = updated;
    current = updated;
    _commit();
    return null;
  }

  /// Crea una cuenta y abre sesión. `role`: 'admin' o 'proveedor'.
  /// - Administrador: exige la contraseña de un administrador existente (autorización).
  /// - Proveedor: crea automáticamente su ficha de proveedor y queda vinculado a ella.
  String? register({
    required String role,
    required String name,
    required String username,
    required String password,
    String adminPassword = '',
    String company = '',
    String phone = '',
    String ruc = '',
  }) {
    if (role != 'admin' && role != 'proveedor') {
      return 'Tipo de cuenta no válido';
    }
    if (!hasAdmin && role == 'proveedor') {
      return 'Crea primero una cuenta de administrador';
    }
    final u = username.trim().toLowerCase();
    if (name.trim().isEmpty) return 'Escribe tu nombre completo';
    if (!RegExp(r'^[a-z0-9._]{3,20}$').hasMatch(u)) {
      return 'Usuario de 3 a 20 caracteres: letras, números, punto o guion bajo';
    }
    if (accounts.any((a) => a.username == u)) {
      return 'Ese usuario ya existe, elige otro';
    }
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    String? supplierId;
    if (role == 'admin') {
      if (hasAdmin) {
        final authorized =
            accounts.any((a) => a.isAdmin && a.hash == _hash(adminPassword));
        if (!authorized) {
          return 'La contraseña de autorización del administrador no es correcta';
        }
      }
    } else {
      if (company.trim().isEmpty) return 'Escribe el nombre de tu empresa';
      if (phone.trim().length < 6) {
        return 'Escribe un teléfono / WhatsApp de contacto';
      }
      final supplier = Supplier(
          id: _newId(),
          name: company.trim(),
          phone: phone.trim(),
          ruc: ruc.trim(),
          contact: name.trim());
      suppliers.add(supplier);
      supplierId = supplier.id;
    }
    final account = Account(
        username: u,
        hash: _hash(password),
        role: role == 'admin' ? 'admin' : 'proveedor',
        name: name.trim(),
        supplierId: supplierId);
    accounts.add(account);
    current = account;
    _prefs?.setString(_sessionKey, account.username);
    _commit();
    return null;
  }

  String? deleteAccount(Account a) {
    if (a.username == current?.username) {
      return 'No puedes eliminar tu propia cuenta';
    }
    if (a.isAdmin && accounts.where((x) => x.isAdmin).length <= 1) {
      return 'Debe quedar al menos un administrador';
    }
    accounts.removeWhere((x) => x.username == a.username);
    _commit();
    return null;
  }

  // ---------------------------------------------------------------- lookups

  Product? byId(String id) => products.where((p) => p.id == id).firstOrNull;
  Product? byCode(String code) =>
      products.where((p) => p.code == code.trim()).firstOrNull;
  Supplier? supplierById(String? id) =>
      id == null ? null : suppliers.where((s) => s.id == id).firstOrNull;

  // ---------------------------------------------------------------- products

  void upsertProduct(Product p) {
    final index = products.indexWhere((e) => e.id == p.id);
    if (index == -1) {
      products.add(p);
      if (p.stock > 0) {
        movements.insert(
            0,
            Movement(
                id: _newId(),
                date: DateTime.now(),
                productId: p.id,
                productName: p.name,
                qty: p.stock,
                type: 'entrada',
                note: 'Stock inicial',
                supplierId: p.supplierId,
                unitCost: p.cost));
      }
    } else {
      products[index] = p;
    }
    _commit();
  }

  String newId() => _newId();

  void deleteProduct(Product p) {
    products.removeWhere((e) => e.id == p.id);
    cart.qty.remove(p.id);
    _commit();
  }

  bool codeTaken(String code, {String? exceptId}) =>
      products.any((p) => p.code == code.trim() && p.id != exceptId);

  // ---------------------------------------------------------------- stock

  void addEntry(
      {required List<EntryLine> lines, String? supplierId, String note = ''}) {
    for (final line in lines) {
      final p = line.product;
      p.stock += line.qty;
      if (line.unitCost > 0) p.cost = line.unitCost;
      if (supplierId != null) p.supplierId = supplierId;
      movements.insert(
          0,
          Movement(
              id: _newId(),
              date: DateTime.now(),
              productId: p.id,
              productName: p.name,
              qty: line.qty,
              type: 'entrada',
              note: note,
              supplierId: supplierId,
              unitCost: line.unitCost));
    }
    _commit();
  }

  void adjustStock(Product p, int newStock, String note) {
    final delta = newStock - p.stock;
    if (delta == 0) return;
    p.stock = newStock;
    movements.insert(
        0,
        Movement(
            id: _newId(),
            date: DateTime.now(),
            productId: p.id,
            productName: p.name,
            qty: delta,
            type: 'ajuste',
            note: note.isEmpty ? 'Ajuste de inventario' : note));
    _commit();
  }

  // ---------------------------------------------------------------- sales

  bool yapeFits(double amount) => yapeMonth + amount <= settings.yapeLimit;

  Sale? checkout(
      {required String method,
      required double received,
      String docType = 'boleta',
      String customerName = '',
      String customerDoc = ''}) {
    if (cart.isEmpty) return null;
    final items = <SaleItem>[];
    for (final e in cart.qty.entries) {
      final p = byId(e.key);
      if (p == null || e.value > p.stock) return null;
      items.add(SaleItem(
          productId: p.id,
          name: p.name,
          price: p.price,
          qty: e.value,
          cost: p.cost));
    }
    final total = items.fold<double>(0, (s, i) => s + i.subtotal);
    if (method == 'yape' && !yapeFits(total)) return null;
    final now = DateTime.now();
    final serie = docType == 'factura' ? 'F001' : 'B001';
    final seq = sales.where((s) => s.docType == docType).length + 1;
    final sale = Sale(
      id: _newId(),
      number: '$serie-${seq.toString().padLeft(6, '0')}',
      date: now,
      items: items,
      method: method,
      total: total,
      received: method == 'efectivo' ? received : total,
      user: current?.username ?? '',
      docType: docType,
      customerName: customerName.trim(),
      customerDoc: customerDoc.trim(),
    );
    for (final item in items) {
      final p = byId(item.productId)!;
      p.stock -= item.qty;
      movements.insert(
          0,
          Movement(
              id: _newId(),
              date: now,
              productId: p.id,
              productName: p.name,
              qty: -item.qty,
              type: 'venta',
              note: sale.number));
    }
    sales.insert(0, sale);
    if (movements.length > 3000) movements.removeRange(3000, movements.length);
    cart.clear();
    _commit();
    return sale;
  }

  // ---------------------------------------------------------------- suppliers

  void upsertSupplier(Supplier s) {
    final index = suppliers.indexWhere((e) => e.id == s.id);
    if (index == -1) {
      suppliers.add(s);
    } else {
      suppliers[index] = s;
    }
    _commit();
  }

  void deleteSupplier(Supplier s) {
    suppliers.removeWhere((e) => e.id == s.id);
    for (final p in products.where((p) => p.supplierId == s.id)) {
      p.supplierId = null;
    }
    accounts.removeWhere((a) => a.supplierId == s.id);
    _commit();
  }

  double purchasesFrom(String supplierId) => movements
      .where((m) => m.type == 'entrada' && m.supplierId == supplierId)
      .fold(0.0, (s, m) => s + m.qty * m.unitCost);

  // ---------------------------------------------------------------- settings

  void saveSettings(Settings s) {
    settings = s;
    _commit();
  }

  // ---------------------------------------------------------------- stats

  int get totalUnits => products.fold(0, (s, p) => s + p.stock);
  double get inventoryCost =>
      products.fold(0.0, (s, p) => s + p.stock * p.cost);
  double get inventoryRetail =>
      products.fold(0.0, (s, p) => s + p.stock * p.price);
  List<Product> get lowStock => (products.where((p) => p.low).toList()
    ..sort((a, b) => a.stock.compareTo(b.stock)));

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  static DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime get weekStart {
    final today = dayOf(DateTime.now());
    return today.subtract(Duration(days: today.weekday - 1));
  }

  double sumTotal(Iterable<Sale> list) => list.fold(0.0, (s, e) => s + e.total);
  double sumProfit(Iterable<Sale> list) =>
      list.fold(0.0, (s, e) => s + e.profit);
  double sumMethod(Iterable<Sale> list, String method) =>
      list.where((s) => s.method == method).fold(0.0, (s, e) => s + e.total);

  List<Sale> get salesToday =>
      sales.where((s) => sameDay(s.date, DateTime.now())).toList();
  List<Sale> get salesThisMonth {
    final n = DateTime.now();
    return sales
        .where((s) => s.date.year == n.year && s.date.month == n.month)
        .toList();
  }

  List<Sale> get salesThisYear =>
      sales.where((s) => s.date.year == DateTime.now().year).toList();
  List<Sale> get salesThisWeek {
    final start = weekStart;
    return sales.where((s) => !s.date.isBefore(start)).toList();
  }

  double get totalToday => sumTotal(salesToday);
  double get yapeMonth => sumMethod(salesThisMonth, 'yape');
  double get cashMonth => sumMethod(salesThisMonth, 'efectivo');

  /// Barras del gráfico: 'semana' (lun-dom), 'mes' (días) o 'anio' (meses).
  List<Bucket> buckets(String period) {
    final now = DateTime.now();
    Bucket make(String label, DateTime start, Iterable<Sale> list) => (
          label: label,
          start: start,
          total: sumTotal(list),
          profit: sumProfit(list),
          count: list.length
        );
    if (period == 'anio') {
      return List.generate(12, (m) {
        final list = sales
            .where((s) => s.date.year == now.year && s.date.month == m + 1);
        return make(monthShort[m], DateTime(now.year, m + 1), list);
      });
    }
    if (period == 'mes') {
      final days = DateUtils.getDaysInMonth(now.year, now.month);
      return List.generate(days, (d) {
        final day = DateTime(now.year, now.month, d + 1);
        return make('${d + 1}', day, sales.where((s) => sameDay(s.date, day)));
      });
    }
    final start = weekStart;
    return List.generate(7, (i) {
      final day = start.add(Duration(days: i));
      return make(
          weekdayShort[i], day, sales.where((s) => sameDay(s.date, day)));
    });
  }

  List<Sale> salesForPeriod(String period) => switch (period) {
        'anio' => salesThisYear,
        'mes' => salesThisMonth,
        _ => salesThisWeek,
      };

  /// Ventas agrupadas por día (más reciente primero).
  List<({DateTime day, List<Sale> sales})> groupByDay(Iterable<Sale> list) {
    final map = <DateTime, List<Sale>>{};
    for (final s in list) {
      map.putIfAbsent(dayOf(s.date), () => []).add(s);
    }
    final keys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final k in keys) (day: k, sales: map[k]!)];
  }

  List<({String name, int qty, double revenue})> topProducts(
      Iterable<Sale> list,
      {int limit = 6}) {
    final qty = <String, int>{};
    final revenue = <String, double>{};
    for (final s in list) {
      for (final item in s.items) {
        qty[item.name] = (qty[item.name] ?? 0) + item.qty;
        revenue[item.name] = (revenue[item.name] ?? 0) + item.subtotal;
      }
    }
    final result = qty.entries
        .map((e) => (name: e.key, qty: e.value, revenue: revenue[e.key] ?? 0))
        .toList()
      ..sort((a, b) => b.qty.compareTo(a.qty));
    return result.take(limit).toList();
  }
}
