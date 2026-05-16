import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'change_password.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final supabase = Supabase.instance.client;

  final TextEditingController nameController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController otpController = TextEditingController();

  String profilePic = "";

  String originalEmail = "";

  bool isLoading = true;

  bool waitingForOtp = false;

  @override
  void initState() {
    super.initState();
    loadParentData();
  }

  /// LOAD PARENT DATA
  Future<void> loadParentData() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        setState(() {
          isLoading = false;
        });

        return;
      }

      final res = await supabase
          .from('parent')
          .select()
          .eq('parent_id', user.id)
          .maybeSingle();

      if (res == null) {
        setState(() {
          isLoading = false;
        });

        return;
      }

      if (!mounted) return;

      setState(() {
        nameController.text = res['parent_name'] ?? '';

        emailController.text = res['parent_email'] ?? '';

        originalEmail = res['parent_email'] ?? '';

        profilePic = res['parent_pic'] ?? '';

        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading profile: $e");

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  /// PICK PROFILE IMAGE
  Future<void> pickProfileImage() async {
    try {
      final picker = ImagePicker();

      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image == null) return;

      final bytes = await image.readAsBytes();

      final user = supabase.auth.currentUser;

      if (user == null) return;

      final extension = image.name.split('.').last;

      final fileName =
          "parent_avatar/${user.id}_${DateTime.now().millisecondsSinceEpoch}.$extension";

      /// UPLOAD TO STORAGE
      await supabase.storage
          .from('avatars')
          .uploadBinary(
            fileName,

            bytes,

            fileOptions: const FileOptions(upsert: true),
          );

      /// GET PUBLIC URL
      final imageUrl = supabase.storage.from('avatars').getPublicUrl(fileName);

      /// UPDATE DATABASE
      await supabase
          .from('parent')
          .update({'parent_pic': imageUrl})
          .eq('parent_id', user.id);

      /// UPDATE UI
      setState(() {
        profilePic = imageUrl;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Profile picture updated")));
    } catch (e) {
      debugPrint("Image upload error: $e");
    }
  }

  /// SAVE CHANGES
  Future<void> saveChanges() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) return;

      final newEmail = emailController.text.trim();

      /// EMAIL CHANGED
      if (newEmail != originalEmail) {
        /// SEND OTP
        await supabase.auth.signInWithOtp(email: originalEmail);

        setState(() {
          waitingForOtp = true;
        });

        /// OTP DIALOG
        showDialog(
          context: context,

          barrierDismissible: false,

          builder: (context) {
            return Dialog(
              backgroundColor: const Color(0xFFA9CDE3),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),

              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    /// TITLE
                    const Text(
                      "Verify Email",

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        fontSize: 32,

                        fontWeight: FontWeight.bold,

                        color: Colors.black,
                      ),
                    ),

                    const SizedBox(height: 16),

                    /// DESCRIPTION
                    Text(
                      "Enter the OTP sent to\n$originalEmail",

                      textAlign: TextAlign.center,

                      style: const TextStyle(fontSize: 18),
                    ),

                    const SizedBox(height: 30),

                    /// OTP FIELD
                    TextField(
                      controller: otpController,

                      keyboardType: TextInputType.number,

                      decoration: InputDecoration(
                        labelText: "OTP",

                        hintText: "Enter code",

                        filled: true,

                        fillColor: const Color(0xFFD9E4F5),

                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),

                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),

                          borderSide: BorderSide.none,
                        ),

                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),

                          borderSide: const BorderSide(
                            color: Color(0xFFF9CF45),
                            width: 2,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    /// BUTTONS
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,

                      children: [
                        /// CANCEL
                        SizedBox(
                          width: 120,
                          height: 50,

                          child: ElevatedButton(
                            onPressed: () {
                              otpController.clear();

                              setState(() {
                                waitingForOtp = false;
                              });

                              Navigator.pop(context);
                            },

                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),

                            child: const Text(
                              "Cancel",

                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        /// VERIFY
                        SizedBox(
                          width: 120,
                          height: 50,

                          child: ElevatedButton(
                            onPressed: () async {
                              final code = otpController.text.trim();

                              try {
                                final response = await supabase.auth.verifyOTP(
                                  email: originalEmail,

                                  token: code,

                                  type: OtpType.email,
                                );

                                /// WRONG OTP
                                if (response.session == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Wrong OTP code"),
                                    ),
                                  );

                                  return;
                                }

                                /// UPDATE DATABASE
                                await supabase
                                    .from('parent')
                                    .update({
                                      'parent_name': nameController.text,

                                      'parent_email': newEmail,
                                    })
                                    .eq('parent_id', user.id);

                                /// UPDATE UI
                                setState(() {
                                  originalEmail = newEmail;

                                  waitingForOtp = false;
                                });

                                if (!mounted) {
                                  return;
                                }

                                Navigator.pop(context);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Email updated successfully"),
                                  ),
                                );
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Wrong OTP code"),
                                  ),
                                );
                              }
                            },

                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9CF45),

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),

                            child: const Text(
                              "Verify",

                              style: TextStyle(
                                color: Colors.black,

                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );

        return;
      }

      /// ONLY NAME UPDATED
      await supabase
          .from('parent')
          .update({'parent_name': nameController.text})
          .eq('parent_id', user.id);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Profile updated")));
    } catch (e) {
      debugPrint("Error saving profile: $e");
    }
  }

  @override
  void dispose() {
    nameController.dispose();

    emailController.dispose();

    otpController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFA9CDE3),

      appBar: AppBar(
        backgroundColor: const Color(0xFFA9CDE3),

        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),

          onPressed: () => Navigator.pop(context),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              /// TITLE
              const Center(
                child: Text(
                  "Edit Profile",

                  style: TextStyle(
                    fontSize: 42,

                    fontWeight: FontWeight.bold,

                    color: Colors.black,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              /// PROFILE IMAGE
              Center(
                child: GestureDetector(
                  onTap: pickProfileImage,

                  child: Stack(
                    alignment: Alignment.bottomRight,

                    children: [
                      CircleAvatar(
                        radius: 50,

                        backgroundImage: profilePic.isNotEmpty
                            ? NetworkImage(profilePic)
                            : null,

                        child: profilePic.isEmpty
                            ? const Icon(Icons.person, size: 50)
                            : null,
                      ),

                      Container(
                        padding: const EdgeInsets.all(6),

                        decoration: const BoxDecoration(
                          color: Color(0xFFF9CF45),

                          shape: BoxShape.circle,
                        ),

                        child: const Icon(
                          Icons.edit,

                          size: 18,

                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 25),

              /// CURRENT EMAIL
              Center(
                child: Column(
                  children: [
                    const Text(
                      "Current Email",

                      style: TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.bold,

                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),

                      decoration: BoxDecoration(
                        color: const Color(0xFFD9E4F5),

                        borderRadius: BorderRadius.circular(25),
                      ),

                      child: Text(
                        originalEmail,

                        style: const TextStyle(
                          fontSize: 16,

                          color: Colors.black87,

                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              /// NAME FIELD
              TextField(
                controller: nameController,

                decoration: InputDecoration(
                  labelText: 'Full Name',

                  hintText: "Enter full name",

                  filled: true,

                  fillColor: const Color(0xFFD9E4F5),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),

                    borderSide: BorderSide.none,
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),

                    borderSide: const BorderSide(
                      color: Color(0xFFF9CF45),
                      width: 2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              /// EMAIL FIELD
              TextField(
                controller: emailController,

                decoration: InputDecoration(
                  labelText: 'New Email Address',

                  hintText: "Enter new email",

                  filled: true,

                  fillColor: const Color(0xFFD9E4F5),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),

                    borderSide: BorderSide.none,
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),

                    borderSide: const BorderSide(
                      color: Color(0xFFF9CF45),
                      width: 2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 35),

              /// SAVE BUTTON
              Center(
                child: SizedBox(
                  width: 300,
                  height: 55,

                  child: ElevatedButton(
                    onPressed: saveChanges,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF9CF45),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),

                    child: const Text(
                      "Save Changes",

                      style: TextStyle(
                        color: Colors.black,

                        fontSize: 24,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              /// CHANGE PASSWORD
              Center(
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (context) => const ChangePasswordPage(),
                      ),
                    );
                  },

                  child: const Text(
                    "Change Password?",

                    style: TextStyle(
                      fontSize: 18,

                      fontWeight: FontWeight.bold,

                      color: Colors.black87,

                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
