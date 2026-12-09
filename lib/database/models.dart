class Product {
  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.code,
    required this.stock,
    required this.price,
    required this.cost,
    this.minStock = 10,
    this.imageUrl,
    this.supplierId,
    this.location = 'Estante A1',
    this.description = '',
  });

  final String id;
  String name;
  String category;
  String code;
  int stock;
  int minStock;
  double price;
  double cost;
  String? imageUrl;
  String? supplierId;
  String location;
  String description;

  bool get low => stock <= minStock;
  double get margin => price <= 0 ? 0 : (price - cost) / price * 100;
  double get profitPerUnit => price - cost;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'code': code,
        'stock': stock,
        'minStock': minStock,
        'price': price,
        'cost': cost,
        'imageUrl': imageUrl,
        'supplierId': supplierId,
        'location': location,
        'description': description,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        code: j['code'] as String,
        stock: (j['stock'] as num).toInt(),
        minStock: (j['minStock'] as num?)?.toInt() ?? 10,
        price: (j['price'] as num).toDouble(),
        cost: (j['cost'] as num?)?.toDouble() ?? 0,
        imageUrl: j['imageUrl'] as String?,
        supplierId: j['supplierId'] as String?,
        location: j['location'] as String? ?? 'Estante A1',
        description: j['description'] as String? ?? '',
      );
}

class Supplier {
  Supplier({required this.id, required this.name, this.phone = '', this.ruc = '', this.email = '', this.category = 'Otros', this.address = '', this.contact = ''});

  final String id;
  String name;
  String phone;
  String ruc;
  String email;
  String category;
  String address;
  String contact;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone, 'ruc': ruc, 'email': email, 'category': category, 'address': address, 'contact': contact};

  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String? ?? '',
        ruc: j['ruc'] as String? ?? '',
        email: j['email'] as String? ?? '',
        category: j['category'] as String? ?? 'Otros',
        address: j['address'] as String? ?? '',
        contact: j['contact'] as String? ?? '',
      );
}

class SaleItem {
  SaleItem({required this.productId, required this.name, required this.price, required this.qty, this.cost = 0});
  final String productId;
  final String name;
  final double price;
  final int qty;
  final double cost;
  double get subtotal => price * qty;
  double get profit => (price - cost) * qty;

  Map<String, dynamic> toJson() => {'productId': productId, 'name': name, 'price': price, 'qty': qty, 'cost': cost};
  factory SaleItem.fromJson(Map<String, dynamic> j) => SaleItem(
        productId: j['productId'] as String,
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        qty: (j['qty'] as num).toInt(),
        cost: (j['cost'] as num?)?.toDouble() ?? 0,
      );
}

class Sale {
  Sale({
    required this.id,
    required this.number,
    required this.date,
    required this.items,
    required this.method,
    required this.total,
    required this.received,
    required this.user,
    this.docType = 'boleta',
    this.customerName = '',
    this.customerDoc = '',
  });

  final String id;
  final String number;
  final DateTime date;
  final List<SaleItem> items;
  final String method; // efectivo | yape
  final double total;
  final double received;
  final String user;
  final String docType; // boleta | factura
  final String customerName;
  final String customerDoc;

  double get change => method == 'efectivo' ? (received - total).clamp(0.0, double.infinity).toDouble() : 0.0;
  double get profit => items.fold(0.0, (s, i) => s + i.profit);
  int get units => items.fold(0, (s, i) => s + i.qty);
  bool get isFactura => docType == 'factura';

  /// Los precios incluyen IGV (18%).
  double get base => total / 1.18;
  double get igv => total - base;

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'date': date.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'method': method,
        'total': total,
        'received': received,
        'user': user,
        'docType': docType,
        'customerName': customerName,
        'customerDoc': customerDoc,
      };

  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
        id: j['id'] as String,
        number: j['number'] as String,
        date: DateTime.parse(j['date'] as String),
        items: (j['items'] as List).map((e) => SaleItem.fromJson(e as Map<String, dynamic>)).toList(),
        method: j['method'] as String,
        total: (j['total'] as num).toDouble(),
        received: (j['received'] as num).toDouble(),
        user: j['user'] as String? ?? '',
        docType: j['docType'] as String? ?? 'boleta',
        customerName: j['customerName'] as String? ?? '',
        customerDoc: j['customerDoc'] as String? ?? '',
      );
}

class Movement {
  Movement({required this.id, required this.date, required this.productId, required this.productName, required this.qty, required this.type, this.note = '', this.supplierId, this.unitCost = 0});

  final String id;
  final DateTime date;
  final String productId;
  final String productName;
  final int qty; // con signo
  final String type; // entrada | venta | ajuste
  final String note;
  final String? supplierId;
  final double unitCost;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'productId': productId,
        'productName': productName,
        'qty': qty,
        'type': type,
        'note': note,
        'supplierId': supplierId,
        'unitCost': unitCost,
      };

  factory Movement.fromJson(Map<String, dynamic> j) => Movement(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        productId: j['productId'] as String,
        productName: j['productName'] as String,
        qty: (j['qty'] as num).toInt(),
        type: j['type'] as String,
        note: j['note'] as String? ?? '',
        supplierId: j['supplierId'] as String?,
        unitCost: (j['unitCost'] as num?)?.toDouble() ?? 0,
      );
}

class Account {
  Account({required this.username, required this.hash, this.role = 'admin', this.name = '', this.supplierId});
  final String username;
  final String hash;
  final String role; // admin | proveedor
  final String name;
  final String? supplierId; // ficha de proveedor vinculada (solo rol proveedor)

  bool get isAdmin => role == 'admin';
  bool get isSupplier => role == 'proveedor';
  String get display => name.trim().isEmpty ? username : name.trim();
  String get roleLabel => isAdmin ? 'Administrador' : 'Proveedor';

  Map<String, dynamic> toJson() => {'username': username, 'hash': hash, 'role': role, 'name': name, 'supplierId': supplierId};
  factory Account.fromJson(Map<String, dynamic> j) => Account(
        username: j['username'] as String,
        hash: j['hash'] as String,
        role: j['role'] as String? ?? 'admin',
        name: j['name'] as String? ?? '',
        supplierId: j['supplierId'] as String?,
      );
}

class Settings {
  Settings({
    this.business = 'Bodega Valentino',
    this.ruc = '',
    this.address = '',
    this.phone = '',
    this.yape = '',
    this.yapeHolder = '',
    this.yapeLimit = 26750,
  });

  String business;
  String ruc;
  String address;
  String phone;
  String yape;
  String yapeHolder;
  double yapeLimit;

  Map<String, dynamic> toJson() => {'business': business, 'ruc': ruc, 'address': address, 'phone': phone, 'yape': yape, 'yapeHolder': yapeHolder, 'yapeLimit': yapeLimit};
  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        business: j['business'] as String? ?? 'Bodega Valentino',
        ruc: j['ruc'] as String? ?? '',
        address: j['address'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        yape: j['yape'] as String? ?? '',
        yapeHolder: j['yapeHolder'] as String? ?? '',
        yapeLimit: (j['yapeLimit'] as num?)?.toDouble() ?? 26750,
      );
}

class EntryLine {
  EntryLine(this.product, this.qty, this.unitCost);
  final Product product;
  int qty;
  double unitCost;
}
