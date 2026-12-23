// ignore_for_file: constant_identifier_names

import 'dart:convert';

List<Product> productFromJson(String str) =>
    List<Product>.from(json.decode(str).map((x) => Product.fromJson(x)));

String productToJson(List<Product> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class Product {
  final int id;
  final String title;
  final double price;
  final String description;
  final Category category;
  final String image;
  final Rating rating;
  final List<String> sizes;
  final List<String> colors;

  Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.image,
    required this.rating,
    this.sizes = const ['S', 'M', 'L', 'XL'],
    this.colors = const ['Black', 'White', 'Grey'],
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json["id"] ?? 0,
        title: json["title"] ?? '',
        price: (json["price"] as num?)?.toDouble() ?? 0.0,
        description: json["description"] ?? '',
        category: categoryValues.map[json["category"]?.toString().toLowerCase()] ?? Category.ELECTRONICS,
        image: json["image"] ?? '',
        rating: json["rating"] == null
            ? Rating(rate: 0.0, count: 0)
            : Rating.fromJson(json["rating"]),
        sizes: (json["sizes"] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const ['S', 'M', 'L', 'XL'],
        colors: (json["colors"] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const ['Black', 'White', 'Grey'],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "price": price,
        "description": description,
        "category": categoryValues.reverse[category],
        "image": image,
        "rating": rating.toJson(),
        "sizes": sizes,
        "colors": colors,
      };

  String get categoryLabel {
    switch (category) {
      case Category.SNEAKERS:
        return 'Sneakers';
      case Category.WATCHES:
        return 'Watches';
      case Category.STREETWEAR:
        return 'Streetwear';
      case Category.HOODIES:
        return 'Hoodies';
      case Category.MEN_S_CLOTHING:
        return "Men's";
      case Category.WOMEN_S_CLOTHING:
        return "Women's";
      case Category.ELECTRONICS:
        return 'Electronics';
      case Category.JEWELERY:
        return 'Jewelery';
    }
  }
}

enum Category {
  ELECTRONICS,
  JEWELERY,
  MEN_S_CLOTHING,
  WOMEN_S_CLOTHING,
  SNEAKERS,
  WATCHES,
  STREETWEAR,
  HOODIES,
}

final categoryValues = EnumValues({
  "electronics": Category.ELECTRONICS,
  "jewelery": Category.JEWELERY,
  "men's clothing": Category.MEN_S_CLOTHING,
  "women's clothing": Category.WOMEN_S_CLOTHING,
  "sneakers": Category.SNEAKERS,
  "watches": Category.WATCHES,
  "streetwear": Category.STREETWEAR,
  "hoodies": Category.HOODIES,
});

class Rating {
  final double rate;
  final int count;

  Rating({
    required this.rate,
    required this.count,
  });

  factory Rating.fromJson(Map<String, dynamic> json) => Rating(
        rate: (json["rate"] as num?)?.toDouble() ?? 0.0,
        count: json["count"] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        "rate": rate,
        "count": count,
      };
}

class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;

  EnumValues(this.map);

  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}
