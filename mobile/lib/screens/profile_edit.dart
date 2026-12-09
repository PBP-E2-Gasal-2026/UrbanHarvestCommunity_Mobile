import "package:image_picker/image_picker.dart";
import "package:material_ui/material_ui.dart";

import "../models/user_profile.dart";
import "../utils/api.dart";
import "../widgets/market_theme.dart";

class ProfileEditPage extends StatefulWidget {
  final UserProfile profile;

  const ProfileEditPage({super.key, required this.profile});

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bioController;
  late final TextEditingController _locationController;
  late final TextEditingController _communityController;
  XFile? _newPhoto; 
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _bioController = TextEditingController(text: widget.profile.bio);
    _locationController = TextEditingController(text: widget.profile.location);
    _communityController = TextEditingController(
      text: widget.profile.community,
    );
  }

  @override
  void dispose() {
    _bioController.dispose();
    _locationController.dispose();
    _communityController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth:
          1024, // perkecil foto 
      imageQuality: 85,
    );
    if (photo != null) {
      setState(() => _newPhoto = photo);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      
      await Api.multipart(
        "PATCH",
        "/auth/api/profile/",
        {
          "bio": _bioController.text.trim(),
          "location": _locationController.text.trim(),
          "community": _communityController.text.trim(),
        },
        {
          if (_newPhoto != null) "photo": [_newPhoto!],
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profil berhasil disimpan.")),
      );
      Navigator.pop(
        context,
        true,
      ); 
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Edit profil",
                  style: TextStyle(
                    fontFamily: "PlayfairDisplay",
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Username: ${widget.profile.username}",
                  style: const TextStyle(color: MarketColors.muted),
                ),
                const SizedBox(height: 24),
                _label("Foto profil"),
                OutlinedButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.photo_outlined),
                  label: Text(
                    _newPhoto == null ? "Pilih foto" : _newPhoto!.name,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Foto berupa gambar, maksimal 2 MB.",
                  style: TextStyle(color: MarketColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 20),
                _label("Bio"),
                TextFormField(controller: _bioController, maxLines: 4),
                const SizedBox(height: 20),
                _label("Lokasi"),
                TextFormField(controller: _locationController, maxLength: 150),
                const SizedBox(height: 8),
                _label("Komunitas"),
                TextFormField(controller: _communityController, maxLength: 150),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text("Simpan"),
                    ),
                    const SizedBox(width: 12),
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
