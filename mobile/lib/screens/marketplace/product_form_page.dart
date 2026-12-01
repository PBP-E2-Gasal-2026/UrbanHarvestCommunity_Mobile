import "package:material_ui/material_ui.dart";
import "../../models/product.dart";
import "../../utils/api.dart";
import "../../widgets/market_theme.dart";

class ProductFormPage extends StatefulWidget {
  final Product? product;

  const ProductFormPage({super.key, this.product});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _imageUrl = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  final _minOrder = TextEditingController(text: "1");
  final _location = TextEditingController();
  final _pickupAddress = TextEditingController();
  final _pickupNotes = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();

  final List<String> _units = ["kg", "gram", "ikat", "pcs", "pack", "pot"];
  List<Category> _categories = [];
  int? _categoryId;
  String _unit = "kg";
  DateTime? _harvestedAt;
  bool _saving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    if (p != null) {
      _name.text = p.name;
      _description.text = p.description;
      _imageUrl.text = p.imageUrl.startsWith("http") ? p.imageUrl : "";
      _price.text = "${p.price}";
      _stock.text = "${p.stock}";
      _minOrder.text = "${p.minOrder}";
      _location.text = p.location;
      _pickupAddress.text = p.pickupAddress;
      _pickupNotes.text = p.pickupNotes;
      _latitude.text = p.latitude?.toString() ?? "";
      _longitude.text = p.longitude?.toString() ?? "";
      _categoryId = p.categoryId;
      _unit = p.unit;
      _harvestedAt = p.harvestedAt == null ? null : DateTime.tryParse(p.harvestedAt!);
    }
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final data = await Api.get("/marketplace/api/facets/");
      setState(() {
        _categories = (data["categories"] as List).map((e) => Category.fromJson(e)).toList();
      });
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _harvestedAt ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _harvestedAt = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final data = {
      "name": _name.text.trim(),
      "category": _categoryId,
      "description": _description.text.trim(),
      "image_url": _imageUrl.text.trim(),
      "price": int.parse(_price.text),
      "unit": _unit,
      "stock": int.parse(_stock.text),
      "min_order": int.parse(_minOrder.text),
      "harvested_at": _harvestedAt == null ? "" : _harvestedAt!.toIso8601String().substring(0, 10),
      "location": _location.text.trim(),
      "pickup_address": _pickupAddress.text.trim(),
      "pickup_notes": _pickupNotes.text.trim(),
      "latitude": _latitude.text.trim(),
      "longitude": _longitude.text.trim(),
    };

    try {
      if (_isEdit) {
        await Api.patch("/marketplace/api/my-products/${widget.product!.id}/", data);
      } else {
        await Api.post("/marketplace/api/my-products/", data);
      }
      if (!mounted) return;
      showMessage(context, _isEdit ? "Produk diperbarui." : "Produk ditambahkan.");
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return "Wajib diisi.";
    return null;
  }

  String? _minLength(String? value) {
    if (_required(value) != null) return "Wajib diisi.";
    if (value!.trim().length < 20) return "Deskripsi minimal 20 karakter.";
    return null;
  }

  String? _photo(String? value) {
    if (_isEdit && widget.product!.imageUrl.isNotEmpty && (value == null || value.trim().isEmpty)) return null;
    if (_required(value) != null) return "Tambahkan URL foto utama.";
    if (!value!.trim().startsWith("http")) return "URL harus diawali http.";
    return null;
  }

  String? _number(String? value) {
    if (_required(value) != null) return "Wajib diisi.";
    if (int.tryParse(value!) == null) return "Harus angka.";
    return null;
  }

  String? _decimal(String? value) {
    if (_required(value) != null) return "Wajib diisi.";
    if (double.tryParse(value!) == null) return "Format tidak valid.";
    return null;
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? type,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: type,
        validator: validator,
        decoration: InputDecoration(labelText: label, hintText: hint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: Scaffold(
        appBar: AppBar(title: Text(_isEdit ? "Edit Produk" : "Tambah Produk")),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(_name, "Nama produk", hint: "Contoh: Tomat Cherry Organik 500 gr", validator: _required),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DropdownButtonFormField<int>(
                  initialValue: _categoryId,
                  dropdownColor: MarketColors.surface2,
                  decoration: const InputDecoration(labelText: "Kategori"),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (value) => setState(() => _categoryId = value),
                  validator: (value) => value == null ? "Pilih kategori." : null,
                ),
              ),
              _field(
                _description,
                "Deskripsi",
                hint: "Ceritakan kondisi, cara tanam, dan keunggulan produk.",
                maxLines: 4,
                validator: _minLength,
              ),
              _field(_imageUrl, "URL foto utama", hint: "https://...", type: TextInputType.url, validator: _photo),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: _field(_price, "Harga (Rp)", type: TextInputType.number, validator: _number),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: DropdownButtonFormField<String>(
                        initialValue: _unit,
                        dropdownColor: MarketColors.surface2,
                        decoration: const InputDecoration(labelText: "Satuan"),
                        items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                        onChanged: (value) => setState(() => _unit = value!),
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _field(_stock, "Stok", type: TextInputType.number, validator: _number)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(_minOrder, "Minimal beli", type: TextInputType.number, validator: _number),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: "Tanggal panen (opsional)"),
                    child: Text(
                      _harvestedAt == null ? "Pilih tanggal" : _harvestedAt!.toIso8601String().substring(0, 10),
                    ),
                  ),
                ),
              ),
              _field(_location, "Kota / kecamatan", hint: "Contoh: Beji, Depok", validator: _required),
              _field(
                _pickupAddress,
                "Alamat titik pengambilan",
                hint: "Nama jalan, nomor, RT/RW, patokan",
                validator: _required,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      _latitude,
                      "Latitude",
                      hint: "-6.36",
                      type: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      validator: _decimal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      _longitude,
                      "Longitude",
                      hint: "106.82",
                      type: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      validator: _decimal,
                    ),
                  ),
                ],
              ),
              _field(
                _pickupNotes,
                "Catatan pengambilan (opsional)",
                hint: "Contoh: Senin–Sabtu 07.00–11.00, hubungi dulu",
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? "Menyimpan..." : "Simpan"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
