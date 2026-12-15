import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/global_menu.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/country_code_field.dart';
import '../../widgets/square_crop_dialog.dart';
import '../../widgets/smart_media_widgets.dart';
import '../../widgets/full_screen_viewers.dart';
import '../auth/login_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _loadingUser = false;

  @override
  void initState() {
    super.initState();
    _ensureUserLoaded();
  }

  Future<void> _ensureUserLoaded() async {
    if (AppDataService.instance.currentUser == null) {
      setState(() => _loadingUser = true);
      await AppDataService.instance.loadCurrentUser();
      if (mounted) setState(() => _loadingUser = false);
    }
  }

  // Req 2: Logout confirmation popup with Cancel and Delete/Logout option
  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout from your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AppDataService.instance.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  void _openEditProfileScreen(AppUser user) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditProfileScreen(user: user)),
    ).then((_) => setState(() {}));
  }

  Widget _buildOwnMediaGrid(List<MemoryMediaPost> items, String emptyMsg) {
    if (items.isEmpty) {
      return Center(
          child: Text(emptyMsg, style: const TextStyle(color: Colors.grey)));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 1,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return GestureDetector(
          onTap: () => FullScreenMediaViewer.open(
            context,
            url: item.mediaUrl,
            mediaType: item.mediaType,
            onDelete: () async {
              await AppDataService.instance.deleteMemory(item.id);
            },
          ),
          child: Container(
            color: Colors.black12,
            child: item.mediaType == 'video'
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: Colors.black87),
                      const Center(
                          child: Icon(Icons.play_circle_outline,
                              color: Colors.white, size: 36)),
                    ],
                  )
                : SmartImageWidget(url: item.mediaUrl, fit: BoxFit.cover),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;
    final user = AppDataService.instance.currentUser;

    if (user == null) {
      if (_loadingUser) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Profile',
              style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: theme.primary,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load profile details.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _ensureUserLoaded,
                child: const Text('Retry'),
              ),
              TextButton(
                onPressed: () async {
                  await AppDataService.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
                child: const Text('Sign In Again'),
              ),
            ],
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Profile',
              style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: theme.primary,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: _confirmLogout,
            ),
            const GlobalThreeDotMenu(),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => FullScreenProfilePhotoPage.open(
                      context,
                      name: user.name,
                      photoBase64: user.photoBase64,
                    ),
                    child: UserAvatar(
                        name: user.name,
                        photoBase64: user.photoBase64,
                        radius: 44),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(user.fullPhone,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        Text(user.location,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        Text(user.detail,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.withOpacity(0.22),
                    foregroundColor:
                        Theme.of(context).textTheme.bodyLarge?.color,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _openEditProfileScreen(user),
                  child: const Text('Edit Profile',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TabBar(
              indicatorColor: theme.accent,
              labelColor: theme.accent,
              unselectedLabelColor: Colors.grey,
              tabs: const [
                Tab(icon: Icon(Icons.grid_on)),
                Tab(icon: Icon(Icons.photo_outlined)),
                Tab(icon: Icon(Icons.video_library_outlined)),
              ],
            ),
            Expanded(
              child: StreamBuilder<List<MemoryMediaPost>>(
                stream: AppDataService.instance.streamMemories(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final myPosts = (snapshot.data ?? [])
                      .where((p) => p.authorUid == user.uid)
                      .toList();
                  final photosOnly =
                      myPosts.where((p) => p.mediaType == 'image').toList();
                  final videosOnly =
                      myPosts.where((p) => p.mediaType == 'video').toList();

                  return TabBarView(
                    children: [
                      _buildOwnMediaGrid(myPosts, 'No posts found'),
                      _buildOwnMediaGrid(photosOnly, 'No photos found'),
                      _buildOwnMediaGrid(videosOnly, 'No videos found'),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  final AppUser user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _locCtrl;
  late TextEditingController _detailCtrl;
  late String _status;
  late String _photoBase64;

  // Edit Mobile Number state (Req 7 & 8)
  bool _showMobileEditor = false;
  final _verifyPassCtrl = TextEditingController();
  bool _obscureMobileVerifyPass = true;
  bool _verifyingMobilePass = false;
  bool _passwordVerified = false;
  String _newCountryCode = '+91';
  final _newPhoneCtrl = TextEditingController();

  // Edit Password state (Req 9)
  bool _showPasswordEditor = false;
  final _oldPassCtrl = TextEditingController();
  bool _obscureOldPass = true;
  bool _verifyingOldPass = false;
  bool _oldPasswordVerified = false;
  final _newPassCtrl = TextEditingController();
  bool _obscureNewPass = true;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _locCtrl = TextEditingController(text: widget.user.location);
    _detailCtrl = TextEditingController(text: widget.user.detail);
    _status = widget.user.status;
    _photoBase64 = widget.user.photoBase64;
    _newCountryCode = widget.user.countryCode;
  }

  Future<void> _changePhoto() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 100);
    if (picked == null) return;
    final rawBytes = await picked.readAsBytes();
    if (!mounted) return;
    final croppedBytes = await showSquareCropDialog(context, rawBytes);
    if (croppedBytes != null) {
      setState(() => _photoBase64 = base64Encode(croppedBytes));
    }
  }

  Future<void> _saveProfileChanges() async {
    setState(() => _saving = true);
    widget.user.name = _nameCtrl.text.trim();
    widget.user.location = _locCtrl.text.trim();
    widget.user.status = _status;
    widget.user.detail = _detailCtrl.text.trim();
    widget.user.photoBase64 = _photoBase64;
    await AppDataService.instance.updateUserProfile(widget.user);
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context);
  }

  Future<void> _verifyPasswordForMobile() async {
    if (_verifyPassCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your valid password first.')),
      );
      return;
    }
    setState(() => _verifyingMobilePass = true);
    final ok = await AppDataService.instance
        .verifyCurrentPassword(_verifyPassCtrl.text);
    if (!mounted) return;
    setState(() {
      _verifyingMobilePass = false;
      _passwordVerified = ok;
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect password. Please try again.')),
      );
    }
  }

  Future<void> _saveNewMobileNumber() async {
    setState(() => _saving = true);
    final err = await AppDataService.instance.changeMobileNumber(
      currentPassword: _verifyPassCtrl.text,
      newCountryCode: _newCountryCode,
      newPhone: _newPhoneCtrl.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Mobile number updated in Profile & Login! Old number is removed.')),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _verifyOldPasswordForChange() async {
    if (_oldPassCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your current password first.')),
      );
      return;
    }
    setState(() => _verifyingOldPass = true);
    final ok =
        await AppDataService.instance.verifyCurrentPassword(_oldPassCtrl.text);
    if (!mounted) return;
    setState(() {
      _verifyingOldPass = false;
      _oldPasswordVerified = ok;
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Incorrect current password. Please try again.')),
      );
    }
  }

  Future<void> _saveNewPassword() async {
    setState(() => _saving = true);
    final err = await AppDataService.instance.changeUserPassword(
      currentPassword: _oldPassCtrl.text,
      newPassword: _newPassCtrl.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Password updated! Use your new password on your next login.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        title: const Text('Edit Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check, color: Colors.white),
            onPressed: _saving ? null : _saveProfileChanges,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GestureDetector(
              onTap: _changePhoto,
              child: Column(
                children: [
                  UserAvatar(
                      name: widget.user.name,
                      photoBase64: _photoBase64,
                      radius: 44),
                  const SizedBox(height: 8),
                  Text('Change profile photo',
                      style: TextStyle(
                          color: theme.accent, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _locCtrl,
            decoration: const InputDecoration(labelText: 'Location'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _status,
            decoration: const InputDecoration(labelText: 'Studying / Working'),
            items: const [
              DropdownMenuItem(value: 'Studying', child: Text('Studying')),
              DropdownMenuItem(value: 'Working', child: Text('Working')),
            ],
            onChanged: (v) => setState(() => _status = v ?? 'Studying'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _detailCtrl,
            decoration: InputDecoration(
              labelText: _status == 'Studying'
                  ? 'What are you studying?'
                  : 'What is your job?',
            ),
          ),
          const SizedBox(height: 28),
          const Divider(),

          // Section 1: Edit Mobile Number (Req 7 & 8)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.phone_android, color: theme.accent),
            title: Text('Edit Mobile Number',
                style: TextStyle(
                    color: theme.accent, fontWeight: FontWeight.bold)),
            trailing:
                Icon(_showMobileEditor ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => _showMobileEditor = !_showMobileEditor),
          ),
          if (_showMobileEditor) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _verifyPassCtrl,
              obscureText: _obscureMobileVerifyPass,
              decoration: InputDecoration(
                hintText: 'Enter your password',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(_obscureMobileVerifyPass
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setState(() =>
                          _obscureMobileVerifyPass = !_obscureMobileVerifyPass),
                    ),
                    TextButton(
                      onPressed: _verifyingMobilePass
                          ? null
                          : _verifyPasswordForMobile,
                      child: _verifyingMobilePass
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_passwordVerified ? 'Verified ✓' : 'Verify'),
                    ),
                  ],
                ),
              ),
            ),
            if (_passwordVerified) ...[
              const SizedBox(height: 14),
              CountryCodeField(
                selectedCode: _newCountryCode,
                onCodeChanged: (v) => setState(() => _newCountryCode = v),
                controller: _newPhoneCtrl,
                hintText: 'Enter New Mobile Number',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: Colors.white),
                  onPressed: _saving ? null : _saveNewMobileNumber,
                  child: const Text('Save New Mobile Number',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],

          const SizedBox(height: 10),
          const Divider(),

          // Section 2: Edit Password (Req 9)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.lock_reset, color: theme.accent),
            title: Text('Edit Password',
                style: TextStyle(
                    color: theme.accent, fontWeight: FontWeight.bold)),
            trailing: Icon(
                _showPasswordEditor ? Icons.expand_less : Icons.expand_more),
            onTap: () =>
                setState(() => _showPasswordEditor = !_showPasswordEditor),
          ),
          if (_showPasswordEditor) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _oldPassCtrl,
              obscureText: _obscureOldPass,
              decoration: InputDecoration(
                hintText: 'Enter old password',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(_obscureOldPass
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () =>
                          setState(() => _obscureOldPass = !_obscureOldPass),
                    ),
                    TextButton(
                      onPressed: _verifyingOldPass
                          ? null
                          : _verifyOldPasswordForChange,
                      child: _verifyingOldPass
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(
                              _oldPasswordVerified ? 'Verified ✓' : 'Verify'),
                    ),
                  ],
                ),
              ),
            ),
            if (_oldPasswordVerified) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _newPassCtrl,
                obscureText: _obscureNewPass,
                decoration: InputDecoration(
                  hintText: 'Enter new password (min 6 chars)',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureNewPass
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () =>
                        setState(() => _obscureNewPass = !_obscureNewPass),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: Colors.white),
                  onPressed: _saving ? null : _saveNewPassword,
                  child: const Text('Save New Password',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
