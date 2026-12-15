import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../theme/app_theme.dart';
import '../../widgets/wave_header.dart';
import '../../widgets/country_code_field.dart';
import '../../widgets/square_crop_dialog.dart';
import '../../services/app_data_service.dart';
import '../main_shell.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameController = TextEditingController();
  String _countryCode = '+91';
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _detailController = TextEditingController();
  final _locationController = TextEditingController();
  String _selectedStatus = 'Studying';
  bool _obscurePassword = true;
  bool _loading = false;
  Uint8List? _avatarBytes;

  Future<void> _pickAndCropPhoto() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 100);
    if (picked == null) return;
    final rawBytes = await picked.readAsBytes();
    if (!mounted) return;
    final croppedBytes = await showSquareCropDialog(context, rawBytes);
    if (croppedBytes != null) {
      setState(() => _avatarBytes = croppedBytes);
    }
  }

  Future<void> _handleSignUp() async {
    setState(() => _loading = true);
    final error = await AppDataService.instance.signUpWithPhone(
      name: _nameController.text,
      countryCode: _countryCode,
      phone: _phoneController.text,
      password: _passwordController.text,
      status: _selectedStatus,
      detail: _detailController.text,
      location: _locationController.text,
      avatarBytes: _avatarBytes,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = ThemeController.instance;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WaveHeader(height: size.height * 0.24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Create Account',
                      style:
                          TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Container(
                      margin: const EdgeInsets.only(top: 6),
                      height: 3,
                      width: 45,
                      color: theme.primary),
                  const SizedBox(height: 16),
                  Center(
                    child: GestureDetector(
                      onTap: _pickAndCropPhoto,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: theme.primary.withOpacity(0.15),
                            backgroundImage: _avatarBytes != null
                                ? MemoryImage(_avatarBytes!)
                                : null,
                            child: _avatarBytes == null
                                ? Icon(Icons.person,
                                    size: 46, color: theme.primary)
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: theme.primary,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.camera_alt,
                                  size: 16, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Name',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  CountryCodeField(
                    selectedCode: _countryCode,
                    onCodeChanged: (v) => setState(() => _countryCode = v),
                    controller: _phoneController,
                    hintText: 'Phone Number',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _locationController,
                    decoration: InputDecoration(
                      hintText: 'Location',
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border:
                              Border.all(color: Colors.grey.withOpacity(0.5)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedStatus,
                            items: const [
                              DropdownMenuItem(
                                  value: 'Studying', child: Text('Studying')),
                              DropdownMenuItem(
                                  value: 'Working', child: Text('Working')),
                            ],
                            onChanged: (val) => setState(
                                () => _selectedStatus = val ?? 'Studying'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _detailController,
                          decoration: InputDecoration(
                            hintText: _selectedStatus == 'Studying'
                                ? 'What are you studying?'
                                : 'What is your job?',
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      hintText: 'Password (min 6 chars)',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _loading ? null : _handleSignUp,
                      child: _loading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Create Account',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Already have an account? "),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Text('Sign in',
                            style: TextStyle(
                                color: theme.primary,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
