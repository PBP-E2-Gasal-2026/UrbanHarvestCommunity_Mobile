import "package:material_ui/material_ui.dart";

import "../models/user_profile.dart";
import "../utils/api.dart";
import "../widgets/market_theme.dart";

class MerchantEditPage extends StatefulWidget {
  
  final Merchant? merchant;

  const MerchantEditPage({super.key, this.merchant});

  @override
  State<MerchantEditPage> createState() => _MerchantEditPageState();
}

class _MerchantEditPageState extends State<MerchantEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _contactController;
  late bool _showLocation;
  late bool _showContact;
  bool _isSaving = false;

  bool get _isNew => widget.merchant == null;

  @override
  void initState() {
    super.initState();
    final merchant = widget.merchant;
    _nameController = TextEditingController(text: merchant?.name ?? "");
    _descriptionController = TextEditingController(
      text: merchant?.description ?? "",
    );
    _locationController = TextEditingController(text: merchant?.location ?? "");
    _contactController = TextEditingController(text: merchant?.contact ?? "");
    
    _showLocation = merchant?.showLocation ?? true;
    _showContact = merchant?.showContact ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
    
      await Api.patch("/auth/api/merchant/", {
        "name": _nameController.text.trim(),
        "description": _descriptionController.text.trim(),
        "location": _locationController.text.trim(),
        "show_location": _showLocation,
        "contact": _contactController.text.trim(),
        "show_contact": _showContact,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profil merchant berhasil disimpan.")),
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak dapat terhubung ke server.")),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "MERCHANT",
                      style: TextStyle(
                        color: MarketColors.brandSoft,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isNew ? "Buat merchant" : "Edit merchant",
                      style: const TextStyle(
                        fontFamily: "PlayfairDisplay",
                        fontSize: 32,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Lokasi dan kontak hanya tampil ke publik jika kamu mencentang "
                      "pilihannya. Kamu tetap bisa melihat keduanya di profilmu.",
                      style: TextStyle(color: MarketColors.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 24),
                    _label("Nama merchant"),
                    TextFormField(
                      controller: _nameController,
                      maxLength: 150,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Nama merchant tidak boleh kosong.";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    _label("Deskripsi"),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 20),
                    _label("Lokasi"),
                    TextFormField(
                      controller: _locationController,
                      maxLength: 150,
                    ),
                    CheckboxListTile(
                      value: _showLocation,
                      onChanged: (value) =>
                          setState(() => _showLocation = value ?? false),
                      title: const Text("Tampilkan lokasi ke publik"),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 12),
                    _label("Kontak"),
                    TextFormField(
                      controller: _contactController,
                      maxLength: 150,
                    ),
                    CheckboxListTile(
                      value: _showContact,
                      onChanged: (value) =>
                          setState(() => _showContact = value ?? false),
                      title: const Text("Tampilkan kontak ke publik"),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ElevatedButton(
                          onPressed: _isSaving ? null : _save,
                          child: const Text("Simpan"),
                        ),
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Batal"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: MarketColors.brandSoft,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
