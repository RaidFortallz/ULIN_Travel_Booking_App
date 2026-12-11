import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/app_snackbar.dart';
import 'package:ulin/core/constants/custom_widgets/error_text.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/di/injection.dart';
import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/core/utils/formatters.dart';
import 'package:ulin/features/admin/domain/entities/destination_draft.dart';
import 'package:ulin/features/admin/presentation/cubit/create_destination_cubit.dart';
import 'package:ulin/features/admin/presentation/widgets/admin_widgets.dart';

const List<String> _categories = [
  'mountain',
  'temple',
  'beach',
  'lake',
  'nature',
  'culture',
  'city',
];

const List<String> _allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
const int _maxPhotos = 10;
const int _maxFacilities = 12;

class AddDestinationPage extends StatefulWidget {
  const AddDestinationPage({super.key});

  @override
  State<AddDestinationPage> createState() => _AddDestinationPageState();
}

class _AddDestinationPageState extends State<AddDestinationPage> {
  final CreateDestinationCubit _cubit = getIt<CreateDestinationCubit>();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _name = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _province = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _rating = TextEditingController();
  final TextEditingController _latitude = TextEditingController();
  final TextEditingController _longitude = TextEditingController();
  final TextEditingController _facilityInput = TextEditingController();

  late final List<TextEditingController> _controllers;

  String? _category;
  final List<String> _facilities = [];
  XFile? _cover;
  final List<XFile> _photos = [];
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _controllers = [
      _name,
      _city,
      _province,
      _description,
      _price,
      _rating,
      _latitude,
      _longitude,
    ];
    for (final controller in _controllers) {
      controller.addListener(_refresh);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    _facilityInput.dispose();
    _cubit.close();
    super.dispose();
  }

  String? get _nameError => _submitted && _name.text.trim().isEmpty
      ? 'Please enter the destination name'
      : null;

  String? get _cityError => _submitted && _city.text.trim().isEmpty
      ? 'Please enter the city'
      : null;

  String? get _provinceError => _submitted && _province.text.trim().isEmpty
      ? 'Please enter the province'
      : null;

  String? get _categoryError =>
      _submitted && _category == null ? 'Please choose a category' : null;

  String? get _descriptionError =>
      _submitted && _description.text.trim().length < 20
      ? 'Description must be at least 20 characters'
      : null;

  String? get _coverError =>
      _submitted && _cover == null ? 'Please choose a cover image' : null;

  String? get _priceError {
    final text = _price.text.trim();
    if (!_submitted || text.isEmpty) return null;

    final value = int.tryParse(text);
    return (value == null || value < 0) ? 'Enter a valid price in Rupiah' : null;
  }

  String? get _ratingError {
    final text = _rating.text.trim();
    if (!_submitted || text.isEmpty) return null;

    final value = double.tryParse(text.replaceAll(',', '.'));
    return (value == null || value < 0 || value > 5)
        ? 'Rating must be between 0 and 5'
        : null;
  }

  String? _coordinateError(
    TextEditingController controller,
    double min,
    double max,
    String label,
  ) {
    final text = controller.text.trim();
    if (!_submitted || text.isEmpty) return null;

    final value = double.tryParse(text.replaceAll(',', '.'));
    return (value == null || value < min || value > max)
        ? '$label must be between $min and $max'
        : null;
  }

  bool _isAllowed(String path) {
    return _allowedExtensions.contains(path.split('.').last.toLowerCase());
  }

  Future<void> _pickCover() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );

    if (picked == null || !mounted) return;

    if (!_isAllowed(picked.path)) {
      showAppSnackBar(context, 'Use JPG, JPEG, PNG, or WEBP images.');
      return;
    }

    setState(() => _cover = picked);
  }

  Future<void> _pickPhotos() async {
    final remaining = _maxPhotos - _photos.length;

    if (remaining <= 0) {
      showAppSnackBar(context, 'You can add up to $_maxPhotos gallery photos.');
      return;
    }

    final picked = await _picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );

    if (picked.isEmpty || !mounted) return;

    final valid = picked.where((file) => _isAllowed(file.path)).toList();

    setState(() => _photos.addAll(valid.take(remaining)));

    if (valid.length < picked.length || valid.length > remaining) {
      showAppSnackBar(
        context,
        'Some images were skipped (unsupported format or over the limit of $_maxPhotos).',
      );
    }
  }

  void _addFacility() {
    final value = _facilityInput.text.trim();
    if (value.isEmpty) return;

    final exists = _facilities.any((f) => f.toLowerCase() == value.toLowerCase());

    if (!exists && _facilities.length < _maxFacilities) {
      setState(() => _facilities.add(value));
    }

    _facilityInput.clear();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);

    final errors = [
      _nameError,
      _cityError,
      _provinceError,
      _categoryError,
      _descriptionError,
      _priceError,
      _ratingError,
      _coordinateError(_latitude, -90, 90, 'Latitude'),
      _coordinateError(_longitude, -180, 180, 'Longitude'),
      _coverError,
    ];

    if (errors.any((error) => error != null)) {
      showAppSnackBar(context, 'Please complete the highlighted fields.');
      return;
    }

    final price = _price.text.trim();
    final rating = _rating.text.trim();
    final latitude = _latitude.text.trim();
    final longitude = _longitude.text.trim();

    _cubit.create(
      DestinationDraft(
        name: _name.text.trim(),
        city: _city.text.trim(),
        province: _province.text.trim(),
        category: _category!,
        description: _description.text.trim(),
        ticketPrice: price.isEmpty ? null : int.parse(price),
        rating: rating.isEmpty ? null : double.parse(rating.replaceAll(',', '.')),
        latitude: latitude.isEmpty
            ? null
            : double.parse(latitude.replaceAll(',', '.')),
        longitude: longitude.isEmpty
            ? null
            : double.parse(longitude.replaceAll(',', '.')),
        facilities: List.of(_facilities),
        coverPath: _cover!.path,
        photoPaths: _photos.map((file) => file.path).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CreateDestinationCubit, RequestState<Object>>(
      bloc: _cubit,
      listenWhen: (p, c) => p.status != c.status,
      listener: (context, state) async {
        if (state.status == RequestStatus.success) {
          await showAppSuccessSnackbar(context, 'Destination saved.');
          if (!context.mounted) return;
          context.pop(true);
        } else if (state.status == RequestStatus.failure) {
          showAppSnackBar(context, state.message ?? 'Something went wrong.');
        }
      },
      child: Scaffold(
        backgroundColor: WarnaApp.wrBody,
        appBar: AppBar(
          backgroundColor: WarnaApp.wrBody,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: WarnaApp.wrGreen3,
            ),
          ),
          title: TextCustom(
            'Add Destination',
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              children: [
                AdminCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle(
                        'Basic info',
                        icon: Icons.info_outline_rounded,
                      ),
                      const SizedBox(height: 14),
                      AdminTextField(
                        controller: _name,
                        label: 'Name',
                        hint: 'e.g. Mount Bromo',
                        icon: Icons.place_outlined,
                        textInputAction: TextInputAction.next,
                        errorText: _nameError,
                      ),
                      const SizedBox(height: 14),
                      AdminTextField(
                        controller: _city,
                        label: 'City',
                        hint: 'e.g. Probolinggo',
                        icon: Icons.location_city_rounded,
                        textInputAction: TextInputAction.next,
                        errorText: _cityError,
                      ),
                      const SizedBox(height: 14),
                      AdminTextField(
                        controller: _province,
                        label: 'Province',
                        hint: 'e.g. East Java',
                        icon: Icons.map_outlined,
                        textInputAction: TextInputAction.next,
                        errorText: _provinceError,
                      ),
                      const SizedBox(height: 14),
                      TextCustom(
                        'Category',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: WarnaApp.wrGreen3,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final category in _categories)
                            _CategoryChip(
                              label: capitalize(category),
                              selected: _category == category,
                              onTap: () => setState(() => _category = category),
                            ),
                        ],
                      ),
                      if (_categoryError != null) ...[
                        const SizedBox(height: 6),
                        ErrorText(_categoryError!),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                AdminCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle(
                        'Details',
                        icon: Icons.description_outlined,
                      ),
                      const SizedBox(height: 14),
                      AdminTextField(
                        controller: _description,
                        label: 'Description',
                        hint: 'Describe this destination (min. 20 characters)',
                        maxLines: 5,
                        keyboardType: TextInputType.multiline,
                        errorText: _descriptionError,
                      ),
                      const SizedBox(height: 14),
                      AdminTextField(
                        controller: _price,
                        label: 'Ticket price (Rp)',
                        hint: 'Leave empty if free',
                        icon: Icons.payments_outlined,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        errorText: _priceError,
                      ),
                      const SizedBox(height: 14),
                      AdminTextField(
                        controller: _rating,
                        label: 'Rating (optional)',
                        hint: '0 - 5',
                        icon: Icons.star_outline_rounded,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        errorText: _ratingError,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AdminTextField(
                              controller: _latitude,
                              label: 'Latitude',
                              hint: '-7.9425',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                              textInputAction: TextInputAction.next,
                              errorText: _coordinateError(
                                _latitude,
                                -90,
                                90,
                                'Latitude',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AdminTextField(
                              controller: _longitude,
                              label: 'Longitude',
                              hint: '112.9530',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                              errorText: _coordinateError(
                                _longitude,
                                -180,
                                180,
                                'Longitude',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                AdminCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle(
                        'Facilities',
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      const SizedBox(height: 14),
                      AdminTextField(
                        controller: _facilityInput,
                        label: 'Add a facility',
                        hint: 'e.g. Parking',
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addFacility(),
                        suffix: IconButton(
                          onPressed: _addFacility,
                          icon: Icon(
                            Icons.add_circle_rounded,
                            color: WarnaApp.wrGreen3,
                          ),
                        ),
                      ),
                      if (_facilities.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final facility in _facilities)
                              _FacilityChip(
                                label: facility,
                                onRemove: () =>
                                    setState(() => _facilities.remove(facility)),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                AdminCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle(
                        'Photos',
                        icon: Icons.photo_library_outlined,
                      ),
                      const SizedBox(height: 14),

                      Row(
                        children: [
                          TextCustom(
                            '1. Cover',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          const Spacer(),
                          AdminButton(
                            label: _cover == null ? 'Choose' : 'Change',
                            icon: Icons.image_outlined,
                            outlined: true,
                            width: 120,
                            height: 40,
                            onTap: _pickCover,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: _pickCover,
                        child: Container(
                          width: double.infinity,
                          height: 170,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: WarnaApp.wrGreen3.withValues(alpha: 0.06),
                            border: Border.all(
                              color: WarnaApp.wrGreen3.withValues(alpha: 0.3),
                            ),
                          ),
                          child: _cover == null
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 34,
                                      color: WarnaApp.wrGreen3,
                                    ),
                                    const SizedBox(height: 6),
                                    TextCustom(
                                      'No cover selected',
                                      fontSize: 12,
                                      color: WarnaApp.wrBlack.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ],
                                )
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.file(
                                    File(_cover!.path),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                        ),
                      ),
                      if (_coverError != null) ...[
                        const SizedBox(height: 6),
                        ErrorText(_coverError!),
                      ],

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          TextCustom(
                            '2. Gallery',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          const SizedBox(width: 6),
                          TextCustom(
                            '(${_photos.length}/$_maxPhotos)',
                            fontSize: 12,
                            color: WarnaApp.wrBlack.withValues(alpha: 0.5),
                          ),
                          const Spacer(),
                          AdminButton(
                            label: 'Choose',
                            icon: Icons.photo_library_outlined,
                            outlined: true,
                            width: 120,
                            height: 40,
                            onTap: _pickPhotos,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_photos.isEmpty)
                        TextCustom(
                          'Optional. Add up to $_maxPhotos photos.',
                          fontSize: 12,
                          color: WarnaApp.wrBlack.withValues(alpha: 0.5),
                        )
                      else
                        SizedBox(
                          height: 84,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _photos.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final photo = _photos[index];

                              return _RemovableThumb(
                                path: photo.path,
                                onRemove: () =>
                                    setState(() => _photos.removeAt(index)),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                BlocBuilder<CreateDestinationCubit, RequestState<Object>>(
                  bloc: _cubit,
                  builder: (context, state) {
                    return AdminButton(
                      label: 'Save destination',
                      icon: Icons.check_rounded,
                      isLoading:
                          state.isLoading || state.status == RequestStatus.success,
                      onTap: _submit,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected ? WarnaApp.wrGreen3 : WarnaApp.wrWhite,
          border: Border.all(
            color: WarnaApp.wrGreen3.withValues(alpha: selected ? 1 : 0.35),
          ),
        ),
        child: TextCustom(
          label,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: selected ? WarnaApp.wrWhite : WarnaApp.wrGreen3,
        ),
      ),
    );
  }
}

class _FacilityChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _FacilityChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 6, top: 6, bottom: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: WarnaApp.wrGreen3.withValues(alpha: 0.1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextCustom(
            label,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: WarnaApp.wrGreen3,
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              Icons.close_rounded,
              size: 16,
              color: WarnaApp.wrGreen3,
            ),
          ),
        ],
      ),
    );
  }
}

class _RemovableThumb extends StatelessWidget {
  final String path;
  final VoidCallback onRemove;

  const _RemovableThumb({required this.path, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(File(path), fit: BoxFit.cover),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: WarnaApp.wrBlack.withValues(alpha: 0.6),
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: WarnaApp.wrWhite,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}