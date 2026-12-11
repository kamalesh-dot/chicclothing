import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'item_detail.dart';
import 'item_edit.dart';
import 'settings_screen.dart';

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  String _slot = 'all';
  String _query = '';
  String _sort = 'new';

  Future<void> _add() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('Add clothes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            subtitle: const Text('Lay the item flat on a plain surface'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            subtitle: const Text('Pick many photos and add them one by one'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Add without a photo'),
            onTap: () => Navigator.pop(ctx, 'manual'),
          ),
        ]),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'manual') {
      await go(context, const ItemEditScreen());
      return;
    }
    List<String> paths = [];
    if (choice == 'camera') {
      final p = await Store.takePhoto();
      if (p != null) paths = [p];
    } else {
      paths = await Store.pickFromGallery();
    }
    for (var i = 0; i < paths.length; i++) {
      if (!mounted) return;
      await go<bool>(context, ItemEditScreen(newPhotoPath: paths[i], progressLabel: paths.length > 1 ? '${i + 1} of ${paths.length}' : null));
    }
  }

  List<Item> _filtered(List<Item> all) {
    var list = all.where((i) {
      if (_slot == 'traditional') {
        if (i.cat.groupLabel != 'Traditional wear') return false;
      } else if (_slot != 'all' && i.slot != _slot) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final hay = '${i.name} ${i.category} ${i.colorName} ${i.brand} ${i.pattern}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
    switch (_sort) {
      case 'worn':
        list.sort((a, b) => b.wornCount.compareTo(a.wornCount));
        break;
      case 'unworn':
        list.sort((a, b) => a.wornCount.compareTo(b.wornCount));
        break;
      case 'color':
        list.sort((a, b) => a.colorName.compareTo(b.colorName));
        break;
      default:
        list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        final all = Store.I.items;
        final list = _filtered(all);
        return Scaffold(
          appBar: AppBar(
            title: Text(all.isEmpty ? 'Wardrobe' : 'Wardrobe · ${all.length}'),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (v) => setState(() => _sort = v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'new', child: Text('Newest first')),
                  PopupMenuItem(value: 'worn', child: Text('Most worn')),
                  PopupMenuItem(value: 'unworn', child: Text('Least worn')),
                  PopupMenuItem(value: 'color', child: Text('By colour')),
                ],
              ),
              IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () => go(context, const SettingsScreen())),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _add,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Add clothes'),
          ),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search by name, colour, brand…',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
                for (final s in ['all', ...slotOrder, 'traditional'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s == 'all'
                          ? 'All'
                          : s == 'traditional'
                              ? 'Traditional (${all.where((i) => i.cat.groupLabel == 'Traditional wear').length})'
                              : '${slotLabels[s]} (${all.where((i) => i.slot == s).length})'),
                      selected: _slot == s,
                      onSelected: (_) => setState(() => _slot = s),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: all.isEmpty
                  ? EmptyState(
                      'Your wardrobe is empty.\nAdd photos of your clothes and the app will suggest outfits for college, office and more.',
                      icon: '🧥',
                      action: FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add_a_photo_outlined), label: const Text('Add your first item')),
                    )
                  : list.isEmpty
                      ? const EmptyState('Nothing matches your filter.', icon: '🔎')
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 100),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.72,
                          ),
                          itemCount: list.length,
                          itemBuilder: (context, i) => _ItemCard(list[i]),
                        ),
            ),
          ]),
        );
      },
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard(this.item);
  final Item item;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => go(context, ItemDetailScreen(itemId: item.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 1,
          child: Stack(fit: StackFit.expand, children: [
            ItemPhoto(item, emojiSize: 30),
            if (item.favorite) const Positioned(top: 6, right: 6, child: Icon(Icons.favorite, size: 16, color: kRed)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
          child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
          child: Text(
            item.wornCount == 0 ? item.category : '${item.category} · ${item.wornCount}×',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: kMuted),
          ),
        ),
      ]),
    );
  }
}
