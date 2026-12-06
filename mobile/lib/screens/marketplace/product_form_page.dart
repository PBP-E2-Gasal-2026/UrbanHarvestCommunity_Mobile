import "dart:typed_data";

import "package:image_picker/image_picker.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";

import "../../models/product.dart";
import "../../utils/api.dart";
import "../../widgets/market_theme.dart";
import "location_picker_page.dart";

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
  final _picker = ImagePicker();
  XFile? _mainPhoto;
  Uint8List? _mainBytes;
  final List<XFile> _extraPhotos = [];
  final List<Uint8List> _extraBytes = [];
  final Set<int> _removeIds = {};
  bool _isActive = true;
  bool _clearImage = false;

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
      _isActive = p.isActive;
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

  bool get _hasOldPhoto => _isEdit && !_clearImage && widget.product!.imageUrl.isNotEmpty;

  Future<void> _pickMain() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _mainPhoto = file;
      _mainBytes = bytes;
    });
  }

  Future<void> _pickLocation() async {
    final lat = double.tryParse(_latitude.text);
    final lng = double.tryParse(_longitude.text);
    final point = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (context) => LocationPickerPage(initial: lat != null && lng != null ? LatLng(lat, lng) : null),
      ),
    );
    if (point == null) return;
    setState(() {
      _latitude.text = point.latitude.toStringAsFixed(6);
      _longitude.text = point.longitude.toStringAsFixed(6);
    });
  }

  Future<void> _pickExtras() async {
    final files = await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 85);
    for (final file in files) {
      final bytes = await file.readAsBytes();
      setState(() {
        _extraPhotos.add(file);
        _extraBytes.add(bytes);
      });
    }
  }

  Future<void> _save() async {
    final validForm = _formKey.currentState!.validate();
    if (_mainPhoto == null && _imageUrl.text.trim().isEmpty && !_hasOldPhoto) {
      showMessage(context, "Tambahkan foto utama dari galeri atau isi URL foto.", error: true);
      return;
    }
    if (!validForm) return;
    setState(() => _saving = true);

    final data = <String, dynamic>{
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
      "is_active": _isActive ? "true" : "false",
    };
    if (_clearImage && _mainPhoto == null) data["image-clear"] = "on";

    try {
      final files = <String, List<XFile>>{"extra_images": _extraPhotos};
      if (_mainPhoto != null) files["image"] = [_mainPhoto!];
      if (_removeIds.isNotEmpty) data["remove_images"] = _removeIds.toList();
      if (_isEdit) {
        await Api.multipart("PATCH", "/marketplace/api/my-products/${widget.product!.id}/", data, files);
      } else {
        await Api.multipart("POST", "/marketplace/api/my-products/", data, files);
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
    if (value == null || value.trim().isEmpty) return null;
    if (!value.trim().startsWith("http")) return "URL harus diawali http.";
    return null;
  }

  Widget _photoBox({Uint8List? bytes, String? url, double size = 150, VoidCallback? onTap, Widget? badge}) {
    Widget child;
    if (bytes != null) {
      child = Image.memory(bytes, fit: BoxFit.cover);
    } else if (url != null && url.isNotEmpty) {
      child = Image.network(url, fit: BoxFit.cover, errorBuilder: (context, error, stack) => const SizedBox());
    } else {
      child = const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_a_photo_outlined, color: MarketColors.muted),
          SizedBox(height: 6),
          Text("Pilih foto", style: TextStyle(color: MarketColors.muted, fontSize: 12)),
        ],
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Stack(fit: StackFit.expand, children: [child, ?badge]),
      ),
    );
  }

  Widget _removeBadge(VoidCallback onTap, {bool undo = false}) {
    return Positioned(
      top: 4,
      right: 4,
      child: GestureDetector(
        onTap: onTap,
        child: CircleAvatar(
          radius: 13,
          backgroundColor: Colors.black87,
          child: Icon(undo ? Icons.undo : Icons.close, size: 16, color: Colors.white),
        ),
      ),
    );
  }

  Widget _photoSection() {
    final oldPhotos = widget.product?.images ?? [];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Foto utama", style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          _photoBox(
            bytes: _mainBytes,
            url: _hasOldPhoto ? Api.imageUrl(widget.product!.imageUrl) : null,
            onTap: _pickMain,
          ),
          const SizedBox(height: 6),
          Text(
            _mainPhoto == null ? "Ketuk untuk memilih dari galeri. JPG/PNG/WebP, maks 2 MB." : _mainPhoto!.name,
            style: const TextStyle(color: MarketColors.muted, fontSize: 12),
          ),
          if (_isEdit &&
              widget.product!.imageUrl.isNotEmpty &&
              !widget.product!.imageUrl.startsWith("http") &&
              _mainPhoto == null)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text("Hapus foto utama"),
              value: _clearImage,
              onChanged: (value) => setState(() => _clearImage = value ?? false),
            ),
          const SizedBox(height: 16),
          const Text("Foto tambahan", style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...oldPhotos.map((photo) {
                final removed = _removeIds.contains(photo.id);
                return Opacity(
                  opacity: removed ? 0.35 : 1,
                  child: _photoBox(
                    url: Api.imageUrl(photo.url),
                    size: 80,
                    badge: _removeBadge(
                      () => setState(() => removed ? _removeIds.remove(photo.id) : _removeIds.add(photo.id)),
                      undo: removed,
                    ),
                  ),
                );
              }),
              ...List.generate(
                _extraBytes.length,
                (i) => _photoBox(
                  bytes: _extraBytes[i],
                  size: 80,
                  badge: _removeBadge(
                    () => setState(() {
                      _extraPhotos.removeAt(i);
                      _extraBytes.removeAt(i);
                    }),
                  ),
                ),
              ),
              _photoBox(size: 80, onTap: _pickExtras),
            ],
          ),
        ],
      ),
    );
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
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(flexibleSpace: const GlassBlur(), title: Text(_isEdit ? "Edit Produk" : "Tambah Produk")),
        bottomNavigationBar: GlassBar(
          child: ElevatedButton(onPressed: _saving ? null : _save, child: Text(_saving ? "Menyimpan..." : "Simpan")),
        ),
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
                  items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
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
              _photoSection(),
              _field(
                _imageUrl,
                "Atau URL foto utama (opsional)",
                hint: "https://...",
                type: TextInputType.url,
                validator: _photo,
              ),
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
                  Expanded(
                    child: _field(_stock, "Stok", type: TextInputType.number, validator: _number),
                  ),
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
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: OutlinedButton.icon(
                  onPressed: _pickLocation,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(_latitude.text.isEmpty ? "Tandai titik di peta" : "Ubah titik di peta"),
                ),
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
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Tampilkan di katalog"),
                subtitle: const Text(
                  "Matikan untuk menyimpan sebagai arsip.",
                  style: TextStyle(color: MarketColors.muted, fontSize: 12),
                ),
                value: _isActive,
                activeThumbColor: MarketColors.brandSoft,
                onChanged: (value) => setState(() => _isActive = value),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
