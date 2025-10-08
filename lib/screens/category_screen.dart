import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/category_provider.dart';
import '../utils/constants.dart';

class CategoryScreen extends StatefulWidget {
  static const route = '/categories';
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Add new category',
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () async {
                    final value = _controller.text.trim();
                    if (value.isEmpty) return;
                    await categories.addCategory(value);
                    _controller.clear();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: categories.categories.length,
              itemBuilder: (_, i) {
                final name = categories.categories[i];
                final isDefault = i <  defaultCategories.length;
                return ListTile(
                  title: Text(name),
                  trailing: isDefault
                      ? const SizedBox.shrink()
                      : IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => categories.removeCategory(name),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
