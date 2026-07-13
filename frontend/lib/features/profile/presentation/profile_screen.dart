import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zimstay_finder/core/config/app_router.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/extensions/extensions.dart';
import 'package:zimstay_finder/core/utils/listing_parser.dart';
import 'package:zimstay_finder/domain/models/user_model.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/chat/presentation/chat_sheet.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';
import 'package:zimstay_finder/shared/widgets/listing_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const SizedBox();

    final tabs = <Widget>[
      if (!user.isOwner) const Tab(text: 'Favorites'),
      if (user.isOwner) const Tab(text: 'My Listings'),
      const Tab(text: 'Inquiries'),
      const Tab(text: 'Chats'),
      const Tab(text: 'Account'),
    ];
    final views = <Widget>[
      if (!user.isOwner) _FavoritesTab(userId: user.id),
      if (user.isOwner) _OwnerListingsTab(userId: user.id),
      _InquiriesTab(user: user),
      _ChatsTab(user: user),
      _AccountTab(user: user),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          bottom: TabBar(
            isScrollable: true,
            tabs: tabs,
          ),
          actions: [
            const HomeIconButton(),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
              onPressed: () async {
                await ref.read(authStateProvider.notifier).signOut();
                if (context.mounted) context.go(AppRouter.login);
              },
            ),
          ],
        ),
        body: TabBarView(children: views),
      ),
    );
  }
}

class _FavoritesTab extends ConsumerWidget {
  const _FavoritesTab({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<ListingModel>>(
      future: ref.read(listingRepositoryProvider).getFavorites(userId),
      builder: (context, snap) {
        final items = snap.data ?? [];
        if (items.isEmpty) {
          return const Center(child: Text('No favorites yet'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => ListingCard(
            listing: items[i],
            onTap: () => context.push('/listing/${items[i].id}'),
          ),
        );
      },
    );
  }
}

class _OwnerListingsTab extends ConsumerWidget {
  const _OwnerListingsTab({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder(
      future: ref.read(listingRepositoryProvider).getListings(),
      builder: (context, snap) {
        final mine =
            (snap.data ?? []).where((l) => l.ownerId == userId).toList();
        if (mine.isEmpty) {
          return const Center(child: Text('No listings'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: mine.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => ListingCard(
            listing: mine[i],
            onTap: () => context.push('/listing/${mine[i].id}'),
          ),
        );
      },
    );
  }
}

class _InquiriesTab extends ConsumerWidget {
  const _InquiriesTab({required this.user});
  final UserModel user;

  String get _key =>
      '${user.id}|${user.isOwner ? 'owner' : 'tenant'}|${user.email}|${user.name}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profileInquiriesProvider(_key));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Could not load inquiries: $e')),
      data: (items) {
        if (items.isEmpty) {
          return RefreshIndicator(
            onRefresh: () async => refreshProfileInbox(ref),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                Center(child: Text('No inquiries yet')),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => refreshProfileInbox(ref),
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) {
              final inq = items[i];
              return ListTile(
                leading: const Icon(Icons.mail),
                title: Text(inq.listingTitle),
                subtitle: Text(
                  user.isOwner
                      ? '${inq.agentName}: ${inq.message}'
                      : inq.message,
                ),
                trailing: Text(
                  inq.timestamp.formatted,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () async {
                  final listing = await ref
                      .read(listingRepositoryProvider)
                      .getListing(inq.listingId);
                  if (listing == null || !context.mounted) return;
                  await showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => ChatSheet(listing: listing),
                  );
                  refreshProfileInbox(ref);
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _ChatsTab extends ConsumerWidget {
  const _ChatsTab({required this.user});
  final UserModel user;

  String get _key => '${user.id}|${user.email}|${user.name}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profileChatThreadsProvider(_key));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Could not load chats: $e')),
      data: (threads) {
        if (threads.isEmpty) {
          return RefreshIndicator(
            onRefresh: () async => refreshProfileInbox(ref),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                Center(
                  child: Text(
                    'No chats yet. Send an inquiry from a listing.',
                  ),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => refreshProfileInbox(ref),
          child: ListView.builder(
            itemCount: threads.length,
            itemBuilder: (_, i) {
              final thread = threads[i];
              final listing = thread.listing;
              final last = thread.lastMessage;
              return ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(listing.title),
                subtitle: Text(
                  '${last.senderName}: ${last.message}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  last.timestamp.formatted,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () async {
                  await showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => ChatSheet(listing: listing),
                  );
                  refreshProfileInbox(ref);
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _AccountTab extends ConsumerWidget {
  const _AccountTab({required this.user});
  final UserModel user;

  Future<void> _editProfile(BuildContext context, WidgetRef ref) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditAccountSheet(user: user),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account details updated')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phoneLabel = user.phone.trim().isEmpty ? 'Not set' : user.phone;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: CircleAvatar(
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
            ),
          ),
          title: Text(user.name),
          subtitle: Text(user.email),
          trailing: FilledButton.tonalIcon(
            onPressed: () => _editProfile(context, ref),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit'),
          ),
        ),
        const Divider(),
        ListTile(
          leading: Icon(
            Icons.storage,
            color: EnvConfig.hasRestApi ? Colors.green : Colors.orange,
          ),
          title: const Text('Authentication'),
          subtitle: Text(
            EnvConfig.hasRestApi
                ? 'PostgreSQL (TypeORM API)'
                : 'Backend not connected',
          ),
        ),
        ListTile(title: const Text('Role'), trailing: Text(user.role.label)),
        ListTile(
          title: const Text('Phone'),
          subtitle: user.phone.trim().isEmpty
              ? const Text('Add a phone number so tenants can call you')
              : null,
          trailing: Text(
            phoneLabel,
            style: TextStyle(
              color: user.phone.trim().isEmpty
                  ? Theme.of(context).colorScheme.error
                  : null,
              fontWeight:
                  user.phone.trim().isEmpty ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          onTap: () => _editProfile(context, ref),
        ),
        ListTile(
          title: const Text('Location'),
          trailing: Text(user.location),
          onTap: () => _editProfile(context, ref),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _editProfile(context, ref),
          icon: const Icon(Icons.edit),
          label: Text(
            user.phone.trim().isEmpty
                ? 'Add phone number & edit details'
                : 'Edit name, phone or location',
          ),
        ),
        const SizedBox(height: 24),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('About ZimStay Finder'),
          subtitle: const Text('Purpose of the system and who it helps'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRouter.about),
        ),
      ],
    );
  }
}

/// Owns its text controllers so they are disposed with the sheet route —
/// not while the close animation is still running (which caused
/// `_dependents.isEmpty` crashes).
class _EditAccountSheet extends ConsumerStatefulWidget {
  const _EditAccountSheet({required this.user});

  final UserModel user;

  @override
  ConsumerState<_EditAccountSheet> createState() => _EditAccountSheetState();
}

class _EditAccountSheetState extends ConsumerState<_EditAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _locationController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _phoneController = TextEditingController(
      text: widget.user.phone.isEmpty ? '+263' : widget.user.phone,
    );
    _locationController = TextEditingController(text: widget.user.location);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      await ref.read(authStateProvider.notifier).updateProfile(
            name: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            location: _locationController.text.trim(),
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Edit account details',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Update your full name or phone number. '
              'Tenants use your phone to call about listings.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Full name is required';
                }
                if (v.trim().length < 2) return 'Enter your full name';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number *',
                hintText: '+26377...',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: ListingValidator.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Location',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(_saving ? 'Saving…' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
