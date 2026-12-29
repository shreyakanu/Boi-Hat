import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/upload_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/books_provider.dart';
import 'auth_sheet.dart';

class PostAdScreen extends StatefulWidget {
  final VoidCallback onPostSuccess;

  const PostAdScreen({super.key, required this.onPostSuccess});

  @override
  State<PostAdScreen> createState() => _PostAdScreenState();
}

class _PostAdScreenState extends State<PostAdScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _titleEnController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _originalPriceController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  final List<File> _selectedPhotos = [];

  String _condition = 'good';
  String? _selectedCategoryId;
  bool _isRare = false;
  bool _isSubmitting = false;
  double _uploadProgress = 0;
  String? _photoError;

  static const int _maxPhotos = 8;
  int get _minRequiredPhotos => _isRare ? 5 : 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final booksProvider = Provider.of<BooksProvider>(context, listen: false);
      if (booksProvider.categories.isEmpty && !booksProvider.isLoading) {
        booksProvider.fetchHomeFeed();
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleEnController.dispose();
    _authorController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final remaining = _maxPhotos - _selectedPhotos.length;
    if (remaining <= 0) {
      setState(() => _photoError = 'সর্বোচ্চ $_maxPhotosটি ছবি যোগ করা যাবে।');
      return;
    }
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 90);
      if (picked.isEmpty) return;
      final toAdd = picked.take(remaining).map((x) => File(x.path)).toList();
      setState(() {
        _selectedPhotos.addAll(toAdd);
        _photoError = null;
      });
      if (picked.length > remaining && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('সর্বোচ্চ ৮টি ছবি নির্বাচন করা যাবে।')),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _photoError = 'গ্যালারি থেকে ছবি নির্বাচন করা যায়নি।');
      }
    }
  }

  Future<void> _pickFromCamera() async {
    if (_selectedPhotos.length >= _maxPhotos) {
      setState(() => _photoError = 'সর্বোচ্চ $_maxPhotosটি ছবি যোগ করা যাবে।');
      return;
    }
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );
      if (picked == null) return;
      setState(() {
        _selectedPhotos.add(File(picked.path));
        _photoError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _photoError = 'ক্যামেরা চালু করা যায়নি। অনুমতি চেক করুন।',
        );
      }
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _selectedPhotos.removeAt(index);
      if (_selectedPhotos.length >= _minRequiredPhotos) {
        _photoError = null;
      }
    });
  }

  String _friendlyErrorMessage(Object error) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('401') ||
        raw.contains('unauthorized') ||
        raw.contains('লগইন')) {
      return 'সেশন শেষ হয়েছে। অনুগ্রহ করে আবার সাইন ইন করুন।';
    }
    if (raw.contains('413') ||
        raw.contains('too large') ||
        raw.contains('৫ মেগাবাইট')) {
      return 'ছবির সাইজ ৫ মেগাবাইটের বেশি হতে পারবে না।';
    }
    if (raw.contains('503') ||
        raw.contains('cloudinary') ||
        raw.contains('unavailable')) {
      return 'ছবি আপলোড সার্ভিস সাময়িকভাবে ব্যস্ত আছে। একটু পর চেষ্টা করুন।';
    }
    if (raw.contains('socket') ||
        raw.contains('timeout') ||
        raw.contains('network') ||
        raw.contains('সংযোগ')) {
      return 'ইন্টারনেট সংযোগ চেক করে আবার চেষ্টা করুন।';
    }
    if (raw.contains('minimum') && raw.contains('5')) {
      return 'দুর্লভ বইয়ের জন্য কমপক্ষে ৫টি ছবি দিতে হবে।';
    }
    if (raw.contains('minimum') || raw.contains('images')) {
      return 'কমপক্ষে ৩টি বইয়ের ছবি যোগ করুন।';
    }
    if (raw.contains('category')) {
      return 'সঠিক ক্যাটাগরি নির্বাচন করুন।';
    }
    if (raw.contains('condition')) {
      return 'বইয়ের সঠিক অবস্থা নির্বাচন করুন।';
    }
    return 'বিজ্ঞাপন প্রকাশ করা যায়নি। সব তথ্য সঠিকভাবে দিয়ে আবার চেষ্টা করুন।';
  }

  Future<void> _handleSubmit() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      AuthSheet.show(context);
      return;
    }

    final isFormValid = _formKey.currentState?.validate() ?? false;
    if (_selectedPhotos.length < _minRequiredPhotos) {
      setState(() {
        _photoError = _isRare
            ? 'দুর্লভ বইয়ের জন্য কমপক্ষে ৫টি ছবি যোগ করুন।'
            : 'কমপক্ষে ৩টি বইয়ের ছবি যোগ করুন।';
      });
      return;
    }
    if (!isFormValid) return;

    final price = double.tryParse(_priceController.text.trim()) ?? 0;
    final origPrice = double.tryParse(_originalPriceController.text.trim());
    final titleBn = _titleController.text.trim();
    final titleEn = _titleEnController.text.trim().isNotEmpty
        ? _titleEnController.text.trim()
        : titleBn;

    setState(() {
      _isSubmitting = true;
      _uploadProgress = 0.05;
      _photoError = null;
    });

    try {
      final uploaded = await UploadHelper.uploadImages(
        _selectedPhotos,
        folder: 'boihat/books',
        onProgress: (p) {
          if (mounted) setState(() => _uploadProgress = p);
        },
      );

      final imageUrls = uploaded
          .map((u) => u.url)
          .where((u) => u.isNotEmpty)
          .toList();
      if (imageUrls.length < _minRequiredPhotos) {
        throw Exception('images upload incomplete');
      }

      final payload = <String, dynamic>{
        'title_bn': titleBn,
        'title_en': titleEn,
        'author_name': _authorController.text.trim(),
        'category_ids': [_selectedCategoryId!],
        'price': price,
        'condition': _condition,
        'description': _descriptionController.text.trim(),
        'is_rare': _isRare,
        'images': imageUrls,
      };
      if (origPrice != null && origPrice > 0) {
        payload['original_price'] = origPrice;
      }

      if (!mounted) return;
      final booksProvider = Provider.of<BooksProvider>(context, listen: false);
      await booksProvider.postBook(payload);

      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _uploadProgress = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('বইটির বিজ্ঞাপন সফলভাবে পোস্ট করা হয়েছে!'),
            backgroundColor: AppTheme.primary,
          ),
        );
        widget.onPostSuccess();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _uploadProgress = 0;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_friendlyErrorMessage(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final booksProvider = Provider.of<BooksProvider>(context);

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('বই বিক্রি করুন')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 64,
                  color: AppTheme.primary,
                ),
                const SizedBox(height: 16),
                const Text(
                  'বিজ্ঞাপন দিতে সাইন ইন করুন',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'আপনার পুরনো বই বিক্রি করতে সাইন ইন করতে হবে।',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => AuthSheet.show(context),
                  child: const Text('সাইন ইন / রেজিস্ট্রেশন করুন'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final categories = booksProvider.categories;
    final dropdownValue = categories.any((c) => c.id == _selectedCategoryId)
        ? _selectedCategoryId
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('বই বিক্রি করুন (বিজ্ঞাপন পোস্ট)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title (Bangla)
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'বইয়ের নাম *',
                  hintText: 'যেমন: চাঁদের পাহাড়, সঞ্চয়িতা',
                  prefixIcon: Icon(Icons.book, color: AppTheme.primary),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'বইয়ের নাম লিখুন'
                    : null,
              ),
              const SizedBox(height: 16),

              // Title (English optional)
              TextFormField(
                controller: _titleEnController,
                decoration: const InputDecoration(
                  labelText: 'বইয়ের ইংরেজি নাম (ঐচ্ছিক)',
                  hintText: 'যেমন: Chander Pahar',
                  prefixIcon: Icon(
                    Icons.translate,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Author
              TextFormField(
                controller: _authorController,
                decoration: const InputDecoration(
                  labelText: 'লেখকের নাম *',
                  hintText: 'যেমন: বিভূতিভূষণ বন্দ্যোপাধ্যায়',
                  prefixIcon: Icon(Icons.person, color: AppTheme.primary),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'লেখকের নাম লিখুন'
                    : null,
              ),
              const SizedBox(height: 16),

              // Category Dropdown (Required)
              DropdownButtonFormField<String>(
                initialValue: dropdownValue,
                decoration: const InputDecoration(
                  labelText: 'বিষয় বা ক্যাটাগরি *',
                  prefixIcon: Icon(Icons.category, color: AppTheme.primary),
                ),
                items: categories.map((c) {
                  return DropdownMenuItem(value: c.id, child: Text(c.nameBn));
                }).toList(),
                validator: (val) => val == null || val.isEmpty
                    ? 'একটি ক্যাটাগরি নির্বাচন করুন'
                    : null,
                onChanged: (val) => setState(() => _selectedCategoryId = val),
              ),
              const SizedBox(height: 16),

              // Condition Chips (lowercase enum values)
              const Text(
                'বইয়ের অবস্থা (Condition) *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('নতুন'),
                    selected: _condition == 'new',
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: (_) => setState(() => _condition = 'new'),
                  ),
                  ChoiceChip(
                    label: const Text('নতুন মতো'),
                    selected: _condition == 'like_new',
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: (_) => setState(() => _condition = 'like_new'),
                  ),
                  ChoiceChip(
                    label: const Text('ভালো'),
                    selected: _condition == 'good',
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: (_) => setState(() => _condition = 'good'),
                  ),
                  ChoiceChip(
                    label: const Text('মোটামুটি'),
                    selected: _condition == 'acceptable',
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: (_) =>
                        setState(() => _condition = 'acceptable'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Price & Original Price
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      decoration: const InputDecoration(
                        labelText: 'বিক্রয় মূল্য (৳) *',
                        prefixIcon: Icon(
                          Icons.attach_money,
                          color: AppTheme.primary,
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'মূল্য দিন';
                        }
                        final parsed = double.tryParse(val.trim());
                        if (parsed == null || parsed < 1) {
                          return 'সঠিক সংখ্যা দিন';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _originalPriceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'গায়ের দাম (৳)',
                        prefixIcon: Icon(
                          Icons.price_change_outlined,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Rare Book Switch
              SwitchListTile(
                title: const Text(
                  'এটি কি দুর্লভ বা অ্যান্টিক বই?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: const Text(
                  'দুর্লভ বইয়ের ক্ষেত্রে কমপক্ষে ৫টি ছবি (প্রচ্ছদ, বাঁধাই ও পাতা) দিতে হবে।',
                  style: TextStyle(fontSize: 11),
                ),
                value: _isRare,
                activeThumbColor: AppTheme.accent,
                onChanged: (val) => setState(() {
                  _isRare = val;
                  if (_selectedPhotos.length >= _minRequiredPhotos) {
                    _photoError = null;
                  }
                }),
              ),
              const SizedBox(height: 12),

              // Photo Picker Section (Gallery + Camera, min 3 or 5 for rare, max 8)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'বইয়ের ছবি * (কমপক্ষে $_minRequiredPhotosটি, সর্বোচ্চ $_maxPhotosটি)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    '${_selectedPhotos.length}/$_maxPhotos',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _selectedPhotos.length >= _minRequiredPhotos
                          ? AppTheme.primary
                          : Colors.red.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _pickFromGallery,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('গ্যালারি'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _pickFromCamera,
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('ক্যামেরা'),
                    ),
                  ),
                ],
              ),
              if (_photoError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _photoError!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                ),
              ],
              if (_selectedPhotos.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedPhotos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      return Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              _selectedPhotos[index],
                              width: 84,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: _isSubmitting
                                  ? null
                                  : () => _removePhoto(index),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.black87,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Description (Required)
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'বিস্তারিত বিবরণ *',
                  hintText: 'বইয়ের ভেতরের কোনো দাগ, পাতা ছেঁড়া বা বিশেষ কোনো তথ্য থাকলে লিখুন...',
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'বইয়ের বিস্তারিত বিবরণ লিখুন'
                    : null,
              ),
              const SizedBox(height: 24),

              if (_isSubmitting && _uploadProgress > 0) ...[
                LinearProgressIndicator(
                  value: _uploadProgress,
                  color: AppTheme.primary,
                ),
                const SizedBox(height: 12),
              ],

              // Submit Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'বিজ্ঞাপন প্রকাশ করুন',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
