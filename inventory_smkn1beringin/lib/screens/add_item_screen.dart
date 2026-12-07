import 'package:flutter/material.dart';
import '../models/item_model.dart';

class AddItemPage extends StatefulWidget {
  final Function(TaskItem) onSave;

  const AddItemPage({super.key, required this.onSave});

  @override
  State<AddItemPage> createState() => _AddItemPageState();
}

class _AddItemPageState extends State<AddItemPage> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final descriptionController = TextEditingController();

  String selectedCategory = 'Tugas';

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void saveItem() {
    if (!_formKey.currentState!.validate()) return;

    final newItem = TaskItem(
      name: nameController.text.trim(),
      category: selectedCategory,
      status: 'Pending',
      description: descriptionController.text.trim(),
    );

    widget.onSave(newItem);

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data berhasil ditambahkan dengan status Pending!'),
        backgroundColor: Color(0xFFFF69B4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Item')),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFF7FA), Color(0xFFFFE0ED), Color(0xFFF3E5F5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.add_box_rounded,
                  size: 75,
                  color: Color(0xFFFF69B4),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Tambah Tugas & Inventory',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFAD3675),
                  ),
                ),

                const SizedBox(height: 25),

                // NAMA ITEM
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Item',
                    hintText: 'Masukkan nama tugas atau barang',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama item wajib diisi.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // KATEGORI
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Tugas', child: Text('Tugas')),
                    DropdownMenuItem(
                      value: 'Inventory',
                      child: Text('Inventory'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedCategory = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 18),

                // STATUS OTOMATIS, TIDAK BISA DIUBAH USER
                TextFormField(
                  initialValue: 'Pending',
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Status',
                    prefixIcon: Icon(
                      Icons.hourglass_empty_rounded,
                      color: Color(0xFFFF69B4),
                    ),
                    suffixIcon: Icon(Icons.lock_outline, color: Colors.grey),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Color(0xFFFFE0ED),
                    helperText: 'Status hanya dapat diubah oleh Admin.',
                  ),
                ),

                const SizedBox(height: 18),

                // DESKRIPSI
                TextFormField(
                  controller: descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    hintText: 'Jelaskan detail tugas atau barang',
                    prefixIcon: Icon(Icons.description_outlined),
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Deskripsi wajib diisi.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 25),

                // SIMPAN
                ElevatedButton.icon(
                  onPressed: saveItem,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Simpan Item'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF69B4),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
