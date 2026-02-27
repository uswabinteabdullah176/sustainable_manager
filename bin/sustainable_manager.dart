import 'dart:io';
import 'dart:convert';

class Product {
  int id;
  String name;
  double price;
  int carbonScore;

  Product({
    required this.id, 
    required this.name, 
    required this.price, 
    required this.carbonScore
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'carbonScore': carbonScore,
  };

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      name: json['name'],
      price: json['price'],
      carbonScore: json['carbonScore'],
    );
  }

  @override
  String toString() => 'ID: $id | Name: $name | Price: \$$price | Carbon Score: $carbonScore';
}

void main() {
  List<Product> inventory = [];
  loadFromFile(inventory);

  bool isRunning = true;
  print('--- Sustainable Product Manager ---');

  while (isRunning) {
    print('\n1. Add Product');
    print('2. View All Products');
    print('3. Search Product');
    print('4. Delete Product');
    print('5. Exit & Save');
    stdout.write('Select an option: ');
    
    String? choice = stdin.readLineSync();

    switch (choice) {
      case '1':
        addProduct(inventory);
        break;
      case '2':
        viewProducts(inventory);
        break;
      case '3':
        searchProduct(inventory);
        break;
      case '4':
        deleteProduct(inventory);
        break;
      case '5':
        saveToFile(inventory);
        isRunning = false;
        print('Data saved. Exiting...');
        break;
      default:
        print('Invalid option.');
    }
  }
}

void addProduct(List<Product> inventory) {
  int? id;
  while (id == null) {
    stdout.write('Enter Product ID: ');
    id = int.tryParse(stdin.readLineSync()!);
    if (id == null) print('Error: Numeric ID required.');
  }

  stdout.write('Enter Product Name: ');
  String name = stdin.readLineSync()!;

  double? price;
  while (price == null) {
    stdout.write('Enter Price: ');
    price = double.tryParse(stdin.readLineSync()!);
    if (price == null) print('Error: Numeric price required.');
  }

  int? score;
  while (score == null || score < 1 || score > 100) {
    stdout.write('Enter Carbon Score (1-100): ');
    String? input = stdin.readLineSync();
    String sanitizedInput = input?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
    score = int.tryParse(sanitizedInput);
    if (score == null || score < 1 || score > 100) {
      print('Error: Enter a score between 1 and 100.');
    }
  }

  inventory.add(Product(id: id, name: name, price: price, carbonScore: score));
  print('Product added.');
}

void viewProducts(List<Product> inventory) {
  if (inventory.isEmpty) {
    print('Inventory is empty.');
  } else {
    print('\n--- Current Inventory ---');
    for (var p in inventory) {
      print(p);
    }
  }
}

void searchProduct(List<Product> inventory) {
  stdout.write('Enter product name to search: ');
  String query = stdin.readLineSync()?.toLowerCase() ?? '';

  var results = inventory.where((p) => p.name.toLowerCase().contains(query)).toList();

  if (results.isEmpty) {
    print('No matches found for "$query".');
  } else {
    print('\n--- Search Results ---');
    for (var p in results) {
      print(p);
    }
  }
}

void deleteProduct(List<Product> inventory) {
  stdout.write('Enter the ID of the product to delete: ');
  int? id = int.tryParse(stdin.readLineSync()!);

  if (id != null) {
    int initialCount = inventory.length;
    inventory.removeWhere((p) => p.id == id);
    if (inventory.length < initialCount) {
      print('Product ID $id deleted.');
    } else {
      print('Product ID $id not found.');
    }
  } else {
    print('Invalid ID format.');
  }
}

void saveToFile(List<Product> inventory) {
  final file = File('inventory.json');
  final jsonString = jsonEncode(inventory.map((e) => e.toJson()).toList());
  file.writeAsStringSync(jsonString);
}

void loadFromFile(List<Product> inventory) {
  final file = File('inventory.json');
  if (file.existsSync()) {
    try {
      final jsonString = file.readAsStringSync();
      final List<dynamic> jsonData = jsonDecode(jsonString);
      for (var item in jsonData) {
        inventory.add(Product.fromJson(item));
      }
      print('Data loaded from disk.');
    } catch (e) {
      print('Starting fresh session.');
    }
  }
}