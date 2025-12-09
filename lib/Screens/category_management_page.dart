// lib/Screens/category_management_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_iconpicker/flutter_iconpicker.dart';
import 'package:flutter_iconpicker/Models/configuration.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart'; // Vẫn giữ lại

import 'package:dacn_app/model/category.dart';

// MỚI: Danh sách các icon mặc định để người dùng chọn
final List<IconData> defaultIcons = [
  Icons.fastfood_outlined,
  Icons.directions_bus_outlined,
  Icons.home_outlined,
  Icons.movie_outlined,
  Icons.attach_money,
  Icons.shopping_cart_outlined,
  Icons.health_and_safety_outlined,
  Icons.school_outlined,
  Icons.pets_outlined,
  Icons.card_giftcard_outlined,
  Icons.phone_android_outlined,
  Icons.local_cafe_outlined,
  Icons.flight_takeoff_outlined,
  Icons.fitness_center_outlined,
  Icons.category_outlined,
];

class CategoryManagementPage extends StatefulWidget {
  const CategoryManagementPage({super.key});

  @override
  State<CategoryManagementPage> createState() => _CategoryManagementPageState();
}

class _CategoryManagementPageState extends State<CategoryManagementPage> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  String? _userId;

  @override
  void initState() {
    super.initState();
    final user = _auth.currentUser;
    if (user != null) {
      _userId = user.uid;
    }
  }

  // Hàm lấy CollectionReference (giữ nguyên)
  CollectionReference _getCategoriesRef() {
    if (_userId == null) {
      throw Exception('Người dùng chưa đăng nhập');
    }
    return _firestore.collection('users').doc(_userId).collection('categories');
  }

  // Hàm tạo Category từ Firestore (giữ nguyên)
  Category _categoryFromSnapshot(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Category(
      id: doc.id,
      title: data['title'] ?? 'Lỗi Tên',
      color: Color(data['colorValue'] ?? 0xFFBDBDBD),
      icon: IconData(
        data['iconCodePoint'] ?? Icons.error.codePoint,
        fontFamily: data['iconFontFamily'] ?? 'MaterialIcons',
      ),
    );
  }

  // === HÀM DIALOG ĐÃ ĐƯỢC VIẾT LẠI HOÀN TOÀN ===
  void _showCategoryDialog({Category? existingCategory}) {
    final formKey = GlobalKey<FormState>();
    String title = existingCategory?.title ?? '';

    Color tempColor = existingCategory?.color ?? Colors.blue;
    IconData tempIcon = existingCategory?.icon ?? Icons.category_outlined;

    showDialog(
      context: context,
      builder: (ctx) {
        // Sử dụng StatefulBuilder để dialog tự cập nhật khi chọn màu/icon
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            // Hàm chọn Màu (Giữ nguyên)
            void pickColor() {
              showDialog(
                context: dialogContext,
                builder: (colorCtx) => AlertDialog(
                  title: const Text('Chọn màu sắc'),
                  content: SingleChildScrollView(
                    child: BlockPicker(
                      pickerColor: tempColor,
                      onColorChanged: (color) {
                        // Cập nhật state của dialog bên ngoài
                        setDialogState(() {
                          tempColor = color;
                        });
                      },
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(colorCtx).pop(),
                      child: const Text('Xong'),
                    ),
                  ],
                ),
              );
            }

            // Hàm Lưu (Giữ nguyên)
            void saveCategory() async {
              if (formKey.currentState!.validate()) {
                formKey.currentState!.save();

                final newCategoryData = {
                  'title': title,
                  'colorValue': tempColor.value,
                  'iconCodePoint': tempIcon.codePoint,
                  'iconFontFamily': tempIcon.fontFamily,
                };

                try {
                  final ref = _getCategoriesRef();
                  if (existingCategory != null) {
                    await ref.doc(existingCategory.id).update(newCategoryData);
                  } else {
                    await ref.add(newCategoryData);
                  }

                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop(); // Đóng dialog
                } catch (e) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(
                    dialogContext,
                  ).showSnackBar(SnackBar(content: Text('Lỗi khi lưu: $e')));
                }
              }
            }

            // Giao diện Dialog MỚI
            return AlertDialog(
              title: Text(
                existingCategory == null ? 'Danh mục Mới' : 'Sửa Danh mục',
              ),
              // Sử dụng Column và SingleChildScrollView cho toàn bộ nội dung
              // để tránh lỗi tràn khi bàn phím hiện lên
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // --- Phần Nhập Tên ---
                      TextFormField(
                        initialValue: title,
                        decoration: const InputDecoration(
                          labelText: 'Tên danh mục',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Tên không được để trống';
                          }
                          return null;
                        },
                        onSaved: (value) => title = value!.trim(),
                      ),
                      const SizedBox(height: 16),

                      // --- Phần Chọn Màu ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Màu sắc'),
                          GestureDetector(
                            onTap: pickColor,
                            child: CircleAvatar(backgroundColor: tempColor),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // --- PHẦN CHỌN ICON MỚI (GridView) ---
                      const Text('Chọn biểu tượng'),
                      const SizedBox(height: 8),
                      Container(
                        height: 200, // Giới hạn chiều cao
                        width: double.maxFinite,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: GridView.builder(
                          itemCount: defaultIcons.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 5, // 5 icon trên 1 hàng
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                              ),
                          itemBuilder: (context, index) {
                            final icon = defaultIcons[index];
                            // Đánh dấu icon đang được chọn
                            final isSelected =
                                (icon.codePoint == tempIcon.codePoint);

                            return InkWell(
                              onTap: () {
                                setDialogState(() {
                                  tempIcon = icon;
                                });
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? tempColor.withOpacity(0.3)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: isSelected
                                      ? Border.all(color: tempColor, width: 2)
                                      : Border.all(color: Colors.transparent),
                                ),
                                child: Icon(
                                  icon,
                                  color: isSelected
                                      ? tempColor
                                      : Colors.grey.shade700,
                                  size: 30,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () async {
                          IconPickerIcon? iconResult = await showIconPicker(
                            context,
                            configuration: SinglePickerConfiguration(
                              iconPackModes: [
                                IconPack.material,
                                IconPack.cupertino,
                              ],
                              title: const Text('Chọn biểu tượng'),
                              closeChild: const Text('Đóng'),
                              searchHintText: 'Tìm kiếm (tiếng Anh)...',
                              noResultsText: 'Không tìm thấy',
                            ),
                          );
                          if (iconResult != null) {
                            setDialogState(() {
                              tempIcon = iconResult.data;
                            });
                          }
                        },
                        icon: const Icon(Icons.search),
                        label: const Text('Tìm thêm biểu tượng khác'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: saveCategory,
                  child: const Text('Lưu'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Hàm Xóa (Giữ nguyên)
  Future<void> _deleteCategory(String categoryId) async {
    final localContext = context;
    try {
      await _getCategoriesRef().doc(categoryId).delete();
      if (!localContext.mounted) return;
      ScaffoldMessenger.of(localContext).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa danh mục'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!localContext.mounted) return;
      ScaffoldMessenger.of(localContext).showSnackBar(
        SnackBar(content: Text('Lỗi khi xóa: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // Hàm Build (Giữ nguyên)
  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quản lý Danh mục')),
        body: const Center(child: Text('Bạn chưa đăng nhập.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý Danh mục')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getCategoriesRef().orderBy('title').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Đã xảy ra lỗi: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Chưa có danh mục nào.'));
          }

          final categories = snapshot.data!.docs;

          return ListView.builder(
            itemCount: categories.length,
            itemBuilder: (ctx, index) {
              final categoryDoc = categories[index];
              final category = _categoryFromSnapshot(categoryDoc);

              final bool isDeletable = categoryDoc.id != 'c6'; // c6 = Khác

              return Dismissible(
                key: Key(categoryDoc.id),
                direction: isDeletable
                    ? DismissDirection.endToStart
                    : DismissDirection.none,
                onDismissed: (_) {
                  if (isDeletable) _deleteCategory(categoryDoc.id);
                },
                background: Container(
                  color: Colors.red.shade700,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: category.color,
                    child: Icon(category.icon, color: Colors.white),
                  ),
                  title: Text(category.title),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () {
                    _showCategoryDialog(existingCategory: category);
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showCategoryDialog();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
