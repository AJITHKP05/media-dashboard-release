import 'package:flutter/material.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/components/app_toast.dart';
import '../../../../core/di/injection.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/domain/repositories/ad_media_repository.dart';
import '../../../ads/domain/usecases/upload_ad_media_usecase.dart';
import '../../../ads/presentation/widgets/ad_visuals.dart';

/// Create / edit form for one document of the `ads` collection.
///
/// Returns the edited [AdEntity], or `null` if the admin cancelled.
class AdFormDialog extends StatefulWidget {
  final AdEntity? ad;

  /// Renders as a full page rather than a centred dialog. A landscape phone
  /// loses ~400px to the keyboard, which leaves a dialog too short to show even
  /// one field, so short screens get the whole window instead.
  final bool fullscreen;

  const AdFormDialog({super.key, this.ad, this.fullscreen = false});

  /// Height below which the centred dialog stops being usable.
  static const double _fullscreenBelowHeight = 560;

  static Future<AdEntity?> show(BuildContext context, {AdEntity? ad}) {
    if (MediaQuery.of(context).size.height < _fullscreenBelowHeight) {
      return Navigator.of(context).push<AdEntity>(
        MaterialPageRoute<AdEntity>(
          fullscreenDialog: true,
          builder: (_) => AdFormDialog(ad: ad, fullscreen: true),
        ),
      );
    }
    return showDialog<AdEntity>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdFormDialog(ad: ad),
    );
  }

  @override
  State<AdFormDialog> createState() => _AdFormDialogState();
}

class _AdFormDialogState extends State<AdFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _urlController;
  late final TextEditingController _locationController;
  late AdType _type;
  DateTime? _expiry;

  bool _isUploading = false;
  double _uploadProgressValue = 0;
  String? _uploadedFileName;

  bool get _isEditing => widget.ad != null;
  bool get _isTextAd => _type == AdType.text;

  @override
  void initState() {
    super.initState();
    final ad = widget.ad;
    _nameController = TextEditingController(text: ad?.name ?? '');
    _urlController = TextEditingController(text: ad?.url ?? '');
    _locationController = TextEditingController(text: ad?.location ?? '');
    _type = ad?.type ?? AdType.image;
    _expiry = ad?.expiry;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now.add(const Duration(days: 30)),
      // Past dates stay selectable so an admin can retire an ad immediately.
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      helpText: 'Select the expiry date',
    );
    if (picked != null) setState(() => _expiry = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      AdEntity(
        id: widget.ad?.id ?? '',
        name: _nameController.text.trim(),
        type: _type,
        url: _urlController.text.trim(),
        expiry: _expiry,
        location: _locationController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext buildContext) {
    if (widget.fullscreen) {
      return Scaffold(
        backgroundColor: AppColors.surfaceDark,
        // Everything scrolls together: with the keyboard up there is not
        // enough height to pin the actions without clipping the focused field.
        body: SafeArea(child: _body(scrollWholePage: true)),
      );
    }

    final media = MediaQuery.of(buildContext);
    // Everything the window has left once the keyboard and margins are taken.
    final maxHeight = media.size.height - media.viewInsets.bottom - 24;

    return Dialog(
      backgroundColor: AppColors.surfaceDark,
      // AlertDialog reserves fixed title/action bands, which on a landscape
      // phone with the keyboard up leaves the body no room at all. A plain
      // Dialog lets the body flex and scroll into whatever is left.
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.glassBorder),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 520, maxHeight: maxHeight),
        child: _body(),
      ),
    );
  }

  /// Header, scrolling form and pinned actions — identical in both containers.
  Widget _body({bool scrollWholePage = false}) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Row(
            children: [
              Icon(AdVisuals.iconFor(_type), color: AdVisuals.colorFor(_type)),
              const SizedBox(width: 10),
              Text(
                _isEditing ? 'Edit ad' : 'New ad',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        _FlexIf(
          flex: !scrollWholePage,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            // The outer page owns scrolling in full-screen mode.
            physics: scrollWholePage
                ? const NeverScrollableScrollPhysics()
                : null,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Name'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Diwali promo — Kochi store',
                      prefixIcon: Icon(
                        Icons.label_outline_rounded,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Give this ad a name so it can be managed'
                        : null,
                  ),
                  const SizedBox(height: 18),

                  _label('Type'),
                  const SizedBox(height: 8),
                  SegmentedButton<AdType>(
                    segments: AdType.values
                        .map(
                          (type) => ButtonSegment<AdType>(
                            value: type,
                            label: Text(type.label),
                            icon: Icon(AdVisuals.iconFor(type), size: 16),
                          ),
                        )
                        .toList(),
                    selected: {_type},
                    onSelectionChanged: (selection) =>
                        setState(() => _type = selection.first),
                  ),
                  const SizedBox(height: 18),

                  Row(
                    children: [
                      _label(_isTextAd ? 'Announcement text' : 'Media URL'),
                      const Spacer(),
                      if (!_isTextAd) _uploadButton(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_isUploading) ...[
                    _uploadProgress(),
                    const SizedBox(height: 10),
                  ],
                  TextFormField(
                    controller: _urlController,
                    maxLines: _isTextAd ? 4 : 2,
                    minLines: _isTextAd ? 3 : 1,
                    keyboardType: _isTextAd
                        ? TextInputType.multiline
                        : TextInputType.url,
                    decoration: InputDecoration(
                      hintText: _isTextAd
                          ? 'The message that scrolls along the dashboard ticker'
                          : _type == AdType.video
                          ? 'https://youtu.be/… or https://…/clip.mp4'
                          : 'https://…/banner.jpg',
                      prefixIcon: Icon(
                        _isTextAd ? Icons.notes_rounded : Icons.link_rounded,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    validator: (value) {
                      final text = (value ?? '').trim();
                      if (text.isEmpty) {
                        return _isTextAd
                            ? 'Enter the announcement text'
                            : 'Enter the media URL';
                      }
                      if (!_isTextAd) {
                        final uri = Uri.tryParse(text);
                        final valid =
                            uri != null &&
                            (uri.scheme == 'http' || uri.scheme == 'https') &&
                            uri.host.isNotEmpty;
                        if (!valid) return 'Enter a full http(s) URL';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  _label('Location'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Kochi, Kerala — or “All locations”',
                      prefixIcon: Icon(
                        Icons.place_outlined,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Enter a location'
                        : null,
                  ),
                  const SizedBox(height: 18),

                  _label('Expiry'),
                  const SizedBox(height: 8),
                  _expiryField(),
                ],
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textSecondaryDark),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(_isEditing ? 'Save changes' : 'Create ad'),
              ),
            ],
          ),
        ),
      ],
    );

    if (!scrollWholePage) return column;
    return SingleChildScrollView(child: column);
  }

  /// Picks a file and uploads it to Firebase Storage, dropping the resulting
  /// download URL straight into the URL field.
  Future<void> _pickAndUpload() async {
    final uploader = sl<UploadAdMediaUseCase>();
    if (!uploader.isAvailable) {
      AppToast.error(
        context,
        'Firebase is not configured on this build, so uploads are '
        'unavailable. Paste a URL instead.',
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgressValue = 0;
      _uploadedFileName = null;
    });

    try {
      final media = await uploader.pick(_type);
      if (media == null) {
        // Cancelled by the admin — not an error worth a toast.
        if (mounted) setState(() => _isUploading = false);
        return;
      }
      if (mounted) setState(() => _uploadedFileName = media.fileName);

      final url = await uploader.upload(
        media,
        type: _type,
        onProgress: (progress) {
          if (mounted) setState(() => _uploadProgressValue = progress);
        },
      );

      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _urlController.text = url;
      });
      // Clear a stale "enter the URL" validation error now that one exists.
      _formKey.currentState?.validate();
      AppToast.success(
        context,
        '${media.fileName} uploaded (${media.readableSize}).',
      );
    } on AdMediaException catch (e) {
      if (!mounted) return;
      setState(() => _isUploading = false);
      AppToast.error(context, e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploading = false);
      AppToast.error(context, 'Upload failed: $e');
    }
  }

  Widget _uploadButton() {
    return TextButton.icon(
      onPressed: _isUploading ? null : _pickAndUpload,
      icon: Icon(
        _type == AdType.video
            ? Icons.video_library_outlined
            : Icons.photo_library_outlined,
        size: 16,
      ),
      label: Text(
        _isUploading
            ? 'Uploading…'
            : 'Upload ${_type == AdType.video ? 'video' : 'image'}',
      ),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accentLight,
        disabledForegroundColor: AppColors.textMutedDark,
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _uploadProgress() {
    final percent = (_uploadProgressValue * 100)
        .clamp(0, 100)
        .toStringAsFixed(0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            // Indeterminate until the first progress event arrives.
            value: _uploadProgressValue > 0 ? _uploadProgressValue : null,
            minHeight: 5,
            backgroundColor: AppColors.surfaceDark,
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _uploadedFileName == null
              ? 'Preparing…'
              : 'Uploading $_uploadedFileName — $percent%',
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondaryDark,
          ),
        ),
      ],
    );
  }

  Widget _expiryField() {
    // Throwaway entity used only to render the live validity preview below the
    // date picker; the field values other than expiry are irrelevant.
    final ad = AdEntity(
      id: '',
      name: 'x',
      type: _type,
      url: 'x',
      expiry: _expiry,
      location: 'x',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickExpiry,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text(AdVisuals.formatDate(_expiry)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimaryDark,
                  side: const BorderSide(color: AppColors.glassBorder),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (_expiry != null) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Clear expiry (ad never expires)',
                onPressed: () => setState(() => _expiry = null),
                icon: const Icon(Icons.clear_rounded),
                color: AppColors.textSecondaryDark,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            AdStatusChip(
              status: ad.status,
              label: AdVisuals.expiryLabel(ad),
              compact: true,
            ),
            const SizedBox(width: 8),
            if (_expiry != null && ad.status == AdStatus.expired)
              const Expanded(
                child: Text(
                  'Expired ads are stored but never shown on the dashboard.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMutedDark,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _label(String text) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.0,
      color: AppColors.textSecondaryDark,
    ),
  );
}

/// `Flexible` only when the parent bounds the height. Inside a scroll view the
/// height is unbounded, where Flexible would assert.
class _FlexIf extends StatelessWidget {
  final bool flex;
  final Widget child;

  const _FlexIf({required this.flex, required this.child});

  @override
  Widget build(BuildContext context) => flex ? Flexible(child: child) : child;
}
