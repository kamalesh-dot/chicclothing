import 'dart:io';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../engine/colors.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';

/// Add or edit one clothing item.
class ItemEditScreen extends StatefulWidget {
  const ItemEditScreen({
    super.key,
    this.item,
    this.newPhotoPath,
    this.presetCategory,
    this.presetColor,
    this.wishlistSlotId,
    this.progressLabel,
  });

  final Item? item;

  /// Temporary photo path (camera / gallery) for a new item.
  final String? newPhotoPath;
  final String? presetCategory;
  final String? presetColor;

  /// When adding something from the shopping list, remove it from the wishlist on save.
  final String? wishlistSlotId;
  final String? progressLabel;

  @override
  State<ItemEditScreen> createState() => _ItemEditScreenState();
}

class _ItemEditScreenState extends State<ItemEditScreen> {
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _price = TextEditingController();
  final _notes = TextEditingController();
  late String _category;
  late String _color;
  String _pattern = 'Solid';
  int _formality = 2;
  Set<String> _seasons = {};
  Set<String> _styles = {};
  bool _favorite = false;
  String? _existingPhoto;
  String? _newPhoto;
  bool _detecting = false;
  String? _detectedNote;

  bool get _isNew => widget.item == null;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    if (it != null) {
      _name.text = it.name;
      _brand.text = it.brand;
      _price.text = it.price == 0 ? '' : it.price.round().toString();
      _notes.text = it.notes;
      _category = it.category;
      _color = it.colorName;
      _pattern = it.pattern;
      _formality = it.formality;
      _seasons = {...it.seasons};
      _styles = {...it.styles};
      _favorite = it.favorite;
      _existingPhoto = it.photo;
    } else {
      _category = widget.presetCategory ?? 'T-shirt';
      _color = widget.presetColor ?? 'Black';
      _applyDefaults();
      if (widget.newPhotoPath != null) {
        _newPhoto = widget.newPhotoPath;
        if (widget.presetColor == null) _detect(widget.newPhotoPath!);
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _price.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _applyDefaults() {
    final c = catByName(_category);
    _formality = c.formality;
    _seasons = c.seasons.toSet();
    _styles = c.styles.toSet();
  }

  Future<void> _detect(String path) async {
    setState(() => _detecting = true);
    final name = await detectColorName(path);
    if (!mounted) return;
    setState(() {
      _detecting = false;
      if (name != null) {
        _color = name;
        _detectedNote = 'Colour detected from the photo. Change it if it is not right.';
      }
    });
  }

  Future<void> _replacePhoto(bool camera) async {
    String? path;
    if (camera) {
      path = await Store.takePhoto();
    } else {
      final list = await Store.pickFromGallery(multiple: false);
      path = list.isEmpty ? null : list.first;
    }
    if (path == null) return;
    setState(() => _newPhoto = path);
    _detect(path);
  }

  Future<void> _pickCategory() async {
    final r = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (ctx, controller) => ListView(controller: controller, children: [
          for (final slot in slotOrder) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text(slotLabels[slot]!.toUpperCase(), style: const TextStyle(color: kAccent, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            for (final c in catsForSlot(slot))
              ListTile(
                leading: Text(c.emoji, style: const TextStyle(fontSize: 22)),
                title: Text(c.name),
                trailing: c.name == _category ? const Icon(Icons.check, color: kAccent) : null,
                onTap: () => Navigator.pop(ctx, c.name),
              ),
          ],
        ]),
      ),
    );
    if (r != null && r != _category) {
      setState(() {
        _category = r;
        _applyDefaults();
      });
    }
  }

  Future<void> _save() async {
    String? photo = _existingPhoto;
    if (_newPhoto != null) {
      photo = await Store.I.importPhoto(_newPhoto!);
      if (_existingPhoto != null) await Store.I.deletePhotoFile(_existingPhoto);
    }
    final price = double.tryParse(_price.text.trim()) ?? 0;
    final it = widget.item ?? Item(id: newId(), name: '', category: _category, colorName: _color);
    it.name = _name.text.trim();
    it.category = _category;
    it.colorName = _color;
    it.pattern = _pattern;
    it.formality = _formality;
    it.seasons = _seasons;
    it.styles = _styles;
    it.photo = photo;
    it.brand = _brand.text.trim();
    it.price = price;
    it.notes = _notes.text.trim();
    it.favorite = _favorite;
    Store.I.upsertItem(it);
    final slotId = widget.wishlistSlotId;
    if (slotId != null && Store.I.wishlist.contains(slotId)) Store.I.toggleWishlist(slotId);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final photoFile = _newPhoto != null
        ? File(_newPhoto!)
        : (widget.item != null ? Store.I.photoFile(widget.item!) : null);
    final cat = catByName(_category);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? (widget.progressLabel == null ? 'Add clothing' : 'Add clothing (${widget.progressLabel})') : 'Edit item'),
        actions: [
          IconButton(
            icon: Icon(_favorite ? Icons.favorite : Icons.favorite_border, color: _favorite ? kRed : null),
            onPressed: () => setState(() => _favorite = !_favorite),
          ),
          if (!_isNew)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(context, 'Delete this item and any saved outfits that use it?')) {
                  await Store.I.deleteItem(widget.item!);
                  if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                }
              },
            ),
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Photo
        Container(
          height: 220,
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            if (photoFile != null)
              Image.file(photoFile, fit: BoxFit.cover)
            else
              Container(color: colorOf(_color), alignment: Alignment.center, child: Text(cat.emoji, style: const TextStyle(fontSize: 64))),
            if (_detecting) const Center(child: CircularProgressIndicator()),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: const Text('Camera'),
              onPressed: () => _replacePhoto(true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text('Gallery'),
              onPressed: () => _replacePhoto(false),
            ),
          ),
        ]),
        if (_detectedNote != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_detectedNote!, style: const TextStyle(color: kMuted, fontSize: 12))),
        const FieldLabel('NAME (OPTIONAL)'),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: '$_color $_category'),
        ),
        const FieldLabel('CATEGORY'),
        OutlinedButton(
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
          onPressed: _pickCategory,
          child: Row(children: [
            Text(cat.emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(child: Text('$_category · ${slotSingular[cat.slot]}')),
            const Icon(Icons.expand_more),
          ]),
        ),
        const FieldLabel('COLOUR'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final c in colorDefs)
            GestureDetector(
              onTap: () => setState(() => _color = c.name),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Color(c.value),
                  shape: BoxShape.circle,
                  border: Border.all(color: _color == c.name ? kAccent : kBorder, width: _color == c.name ? 3 : 1),
                ),
                child: _color == c.name ? Icon(Icons.check, size: 18, color: Color(c.value).computeLuminance() > 0.5 ? Colors.black : Colors.white) : null,
              ),
            ),
        ]),
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(_color, style: const TextStyle(color: kMuted))),
        const FieldLabel('PATTERN'),
        Wrap(spacing: 8, children: [
          for (final p in patterns) ChoiceChip(label: Text(p), selected: _pattern == p, onSelected: (_) => setState(() => _pattern = p)),
        ]),
        const FieldLabel('FORMALITY'),
        Row(children: [
          Expanded(
            child: Slider(
              value: _formality.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: formalityLabels[_formality],
              onChanged: (v) => setState(() => _formality = v.round()),
            ),
          ),
          SizedBox(width: 96, child: Text(formalityLabels[_formality] ?? '', style: const TextStyle(color: kAccent, fontWeight: FontWeight.w600))),
        ]),
        const FieldLabel('WEATHER'),
        Wrap(spacing: 8, children: [
          for (final s in allSeasons)
            FilterChip(
              label: Text('${seasonEmoji[s]} ${seasonLabels[s]}'),
              selected: _seasons.contains(s),
              onSelected: (v) => setState(() => v ? _seasons.add(s) : _seasons.remove(s)),
            ),
        ]),
        if (cat.slot != 'accessory') ...[
          const FieldLabel('STYLES'),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final s in allStyles)
              FilterChip(
                label: Text(s),
                selected: _styles.contains(s),
                onSelected: (v) => setState(() => v ? _styles.add(s) : _styles.remove(s)),
              ),
          ]),
        ],
        const FieldLabel('BRAND AND PRICE (OPTIONAL)'),
        Row(children: [
          Expanded(flex: 3, child: TextField(controller: _brand, decoration: const InputDecoration(hintText: 'Brand'))),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextField(controller: _price, keyboardType: TextInputType.number, decoration: const InputDecoration(prefixText: '₹ ', hintText: 'Price')),
          ),
        ]),
        const FieldLabel('NOTES'),
        TextField(controller: _notes, minLines: 2, maxLines: 5, decoration: const InputDecoration(hintText: 'Fit, fabric, care…')),
        const SizedBox(height: 40),
      ]),
    );
  }
}
