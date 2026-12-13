import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PayvexLoanApp());
}

class PayvexLoanApp extends StatelessWidget {
  const PayvexLoanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Payvex Loan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D6E4E),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      home: const AuthOrHomeGate(),
    );
  }
}

// ============================================================================
// DATA MODELS & LOCAL STORAGE
// ============================================================================

class CustomFormFieldConfig {
  final String id;
  String label;
  String placeholder;
  bool requiredField;

  CustomFormFieldConfig({
    required this.id,
    required this.label,
    required this.placeholder,
    this.requiredField = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'placeholder': placeholder,
        'requiredField': requiredField,
      };

  factory CustomFormFieldConfig.fromJson(Map<String, dynamic> json) {
    return CustomFormFieldConfig(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      placeholder: json['placeholder']?.toString() ?? '',
      requiredField: json['requiredField'] as bool? ?? true,
    );
  }
}

class UserAccount {
  final String name;
  final String phone;
  final String password;
  final String? referredBy;
  String? profileImagePath;
  String accountStatus; // Unverified, Waiting for approval, Approved, Rejected
  double baseLimit;
  int successfulReferrals;
  double referralBonusPerInvite;

  UserAccount({
    required this.name,
    required this.phone,
    required this.password,
    this.referredBy,
    this.profileImagePath,
    this.accountStatus = 'Unverified',
    this.baseLimit = 500.0,
    this.successfulReferrals = 0,
    this.referralBonusPerInvite = 100.0,
  });

  double get totalLimit =>
      baseLimit + (successfulReferrals * referralBonusPerInvite);

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'password': password,
        'referredBy': referredBy,
        'profileImagePath': profileImagePath,
        'accountStatus': accountStatus,
        'baseLimit': baseLimit,
        'successfulReferrals': successfulReferrals,
        'referralBonusPerInvite': referralBonusPerInvite,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      referredBy: json['referredBy']?.toString(),
      profileImagePath: json['profileImagePath']?.toString(),
      accountStatus: json['accountStatus']?.toString() ?? 'Unverified',
      baseLimit: (json['baseLimit'] as num?)?.toDouble() ?? 500.0,
      successfulReferrals: (json['successfulReferrals'] as num?)?.toInt() ?? 0,
      referralBonusPerInvite:
          (json['referralBonusPerInvite'] as num?)?.toDouble() ?? 100.0,
    );
  }
}

class LoanApplication {
  final String id;
  final String userPhone;
  final String submittedAt;
  String status; // Waiting for approval, Approved, Rejected

  // Step 1: Personal & Contact
  final String fullName;
  final String dob;
  final String gender;
  final String phone;
  final String email;
  final String country;
  final String city;
  final String postalCode;

  // Step 2: Employment, Income & Emergency Contact
  final String employmentStatus;
  final String monthlyIncome;
  final String emergencyName;
  final String emergencyPhone;
  final String emergencyRelation;

  // Step 3: Loan Details & Bank
  final double loanAmount;
  final int durationDays; // 14, 30, 60
  final String purpose;
  final String bankName;
  final String bankAccount;

  // Step 4: ID & Selfie paths
  final String idType;
  final String idFrontPath;
  final String idBackPath;
  final String selfiePath;

  // Step 5: Terms, PIN & Admin Custom Fields
  final bool agreedTerms;
  final String pin;
  final Map<String, String> customAnswers;

  LoanApplication({
    required this.id,
    required this.userPhone,
    required this.submittedAt,
    this.status = 'Waiting for approval',
    required this.fullName,
    required this.dob,
    required this.gender,
    required this.phone,
    required this.email,
    required this.country,
    required this.city,
    required this.postalCode,
    required this.employmentStatus,
    required this.monthlyIncome,
    required this.emergencyName,
    required this.emergencyPhone,
    required this.emergencyRelation,
    required this.loanAmount,
    required this.durationDays,
    required this.purpose,
    required this.bankName,
    required this.bankAccount,
    required this.idType,
    required this.idFrontPath,
    required this.idBackPath,
    required this.selfiePath,
    required this.agreedTerms,
    required this.pin,
    required this.customAnswers,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userPhone': userPhone,
        'submittedAt': submittedAt,
        'status': status,
        'fullName': fullName,
        'dob': dob,
        'gender': gender,
        'phone': phone,
        'email': email,
        'country': country,
        'city': city,
        'postalCode': postalCode,
        'employmentStatus': employmentStatus,
        'monthlyIncome': monthlyIncome,
        'emergencyName': emergencyName,
        'emergencyPhone': emergencyPhone,
        'emergencyRelation': emergencyRelation,
        'loanAmount': loanAmount,
        'durationDays': durationDays,
        'purpose': purpose,
        'bankName': bankName,
        'bankAccount': bankAccount,
        'idType': idType,
        'idFrontPath': idFrontPath,
        'idBackPath': idBackPath,
        'selfiePath': selfiePath,
        'agreedTerms': agreedTerms,
        'pin': pin,
        'customAnswers': customAnswers,
      };

  factory LoanApplication.fromJson(Map<String, dynamic> json) {
    final rawCustom = json['customAnswers'];
    final Map<String, String> parsedCustom = {};
    if (rawCustom is Map) {
      rawCustom.forEach((key, value) {
        parsedCustom[key.toString()] = value?.toString() ?? '';
      });
    }
    return LoanApplication(
      id: json['id']?.toString() ?? '',
      userPhone: json['userPhone']?.toString() ?? '',
      submittedAt: json['submittedAt']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Waiting for approval',
      fullName: json['fullName']?.toString() ?? '',
      dob: json['dob']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      postalCode: json['postalCode']?.toString() ?? '',
      employmentStatus: json['employmentStatus']?.toString() ?? '',
      monthlyIncome: json['monthlyIncome']?.toString() ?? '',
      emergencyName: json['emergencyName']?.toString() ?? '',
      emergencyPhone: json['emergencyPhone']?.toString() ?? '',
      emergencyRelation: json['emergencyRelation']?.toString() ?? '',
      loanAmount: (json['loanAmount'] as num?)?.toDouble() ?? 0,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 30,
      purpose: json['purpose']?.toString() ?? '',
      bankName: json['bankName']?.toString() ?? '',
      bankAccount: json['bankAccount']?.toString() ?? '',
      idType: json['idType']?.toString() ?? '',
      idFrontPath: json['idFrontPath']?.toString() ?? '',
      idBackPath: json['idBackPath']?.toString() ?? '',
      selfiePath: json['selfiePath']?.toString() ?? '',
      agreedTerms: json['agreedTerms'] as bool? ?? false,
      pin: json['pin']?.toString() ?? '',
      customAnswers: parsedCustom,
    );
  }
}

class LocalStorageService {
  static const String _keyUsers = 'payvex_users_v1';
  static const String _keyCurrentUserPhone = 'payvex_current_user_phone_v1';
  static const String _keyAdminLoggedIn = 'payvex_admin_logged_in_v1';
  static const String _keyLoans = 'payvex_loans_v1';
  static const String _keyReferralBaseUrl = 'payvex_referral_base_url_v1';
  static const String _keyCustomFields = 'payvex_custom_fields_v1';

  // Default admin credentials
  static const String adminEmailOrId = 'admin@payvex.loan';
  static const String adminPasscode = 'admin1234';

  static Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  static Future<String> getReferralBaseUrl() async {
    final p = await _prefs();
    return p.getString(_keyReferralBaseUrl) ??
        'https://payvexloan.app/invite?ref=';
  }

  static Future<void> setReferralBaseUrl(String url) async {
    final p = await _prefs();
    await p.setString(_keyReferralBaseUrl, url.trim());
  }

  static Future<List<CustomFormFieldConfig>> getCustomFields() async {
    final p = await _prefs();
    final raw = p.getString(_keyCustomFields);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => CustomFormFieldConfig.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveCustomFields(List<CustomFormFieldConfig> fields) async {
    final p = await _prefs();
    await p.setString(
      _keyCustomFields,
      jsonEncode(fields.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<UserAccount>> getUsers() async {
    final p = await _prefs();
    final raw = p.getString(_keyUsers);
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => UserAccount.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveUsers(List<UserAccount> users) async {
    final p = await _prefs();
    await p.setString(
      _keyUsers,
      jsonEncode(users.map((e) => e.toJson()).toList()),
    );
  }

  static Future<String?> getCurrentUserPhone() async {
    final p = await _prefs();
    return p.getString(_keyCurrentUserPhone);
  }

  static Future<void> setCurrentUserPhone(String? phone) async {
    final p = await _prefs();
    if (phone == null) {
      await p.remove(_keyCurrentUserPhone);
    } else {
      await p.setString(_keyCurrentUserPhone, phone);
    }
  }

  static Future<bool> isAdminLoggedIn() async {
    final p = await _prefs();
    return p.getBool(_keyAdminLoggedIn) ?? false;
  }

  static Future<void> setAdminLoggedIn(bool value) async {
    final p = await _prefs();
    await p.setBool(_keyAdminLoggedIn, value);
  }

  static Future<UserAccount?> getCurrentUser() async {
    final phone = await getCurrentUserPhone();
    if (phone == null || phone.isEmpty) return null;
    final users = await getUsers();
    try {
      return users.firstWhere((u) => u.phone == phone);
    } catch (_) {
      return null;
    }
  }

  static Future<void> upsertUser(UserAccount user) async {
    final users = await getUsers();
    final idx = users.indexWhere((u) => u.phone == user.phone);
    if (idx >= 0) {
      users[idx] = user;
    } else {
      users.add(user);
    }
    await saveUsers(users);
  }

  static Future<List<LoanApplication>> getLoans() async {
    final p = await _prefs();
    final raw = p.getString(_keyLoans);
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => LoanApplication.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveLoans(List<LoanApplication> loans) async {
    final p = await _prefs();
    await p.setString(
      _keyLoans,
      jsonEncode(loans.map((e) => e.toJson()).toList()),
    );
  }

  static Future<void> addLoan(LoanApplication loan) async {
    final loans = await getLoans();
    loans.insert(0, loan);
    await saveLoans(loans);
  }

  static Future<void> updateLoanStatus(String loanId, String newStatus) async {
    final loans = await getLoans();
    final idx = loans.indexWhere((l) => l.id == loanId);
    if (idx < 0) return;
    loans[idx].status = newStatus;
    await saveLoans(loans);

    // Sync user status & referral credit if approved
    final users = await getUsers();
    final uIdx = users.indexWhere((u) => u.phone == loans[idx].userPhone);
    if (uIdx >= 0) {
      users[uIdx].accountStatus = newStatus;
      if (newStatus == 'Approved' &&
          users[uIdx].referredBy != null &&
          users[uIdx].referredBy!.trim().isNotEmpty) {
        final refCode = users[uIdx].referredBy!.trim();
        final rIdx = users.indexWhere(
          (r) => r.phone == refCode || r.name.toLowerCase() == refCode.toLowerCase(),
        );
        if (rIdx >= 0 && rIdx != uIdx) {
          users[rIdx].successfulReferrals += 1;
        }
      }
      await saveUsers(users);
    }
  }
}

// ============================================================================
// AUTH GATE & LOGIN / SIGNUP / ADMIN LOGIN
// ============================================================================

class AuthOrHomeGate extends StatefulWidget {
  const AuthOrHomeGate({super.key});

  @override
  State<AuthOrHomeGate> createState() => _AuthOrHomeGateState();
}

class _AuthOrHomeGateState extends State<AuthOrHomeGate> {
  bool _loading = true;
  bool _isAdmin = false;
  UserAccount? _currentUser;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final isAdmin = await LocalStorageService.isAdminLoggedIn();
    final user = await LocalStorageService.getCurrentUser();
    if (!mounted) return;
    setState(() {
      _isAdmin = isAdmin;
      _currentUser = user;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_isAdmin) {
      return AdminDashboardScreen(
        onLogout: () async {
          await LocalStorageService.setAdminLoggedIn(false);
          await _checkSession();
        },
      );
    }
    if (_currentUser != null) {
      return MainUserShell(
        initialPhone: _currentUser!.phone,
        onSessionChanged: _checkSession,
      );
    }
    return AuthScreen(onAuthenticated: _checkSession);
  }
}

class AuthScreen extends StatefulWidget {
  final Future<void> Function() onAuthenticated;
  const AuthScreen({super.key, required this.onAuthenticated});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Login controllers
  final _loginPhoneCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();

  // Signup controllers
  final _regNameCtrl = TextEditingController();
  final _regPhoneCtrl = TextEditingController();
  final _regPassCtrl = TextEditingController();
  final _regRefCtrl = TextEditingController();

  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginPhoneCtrl.dispose();
    _loginPassCtrl.dispose();
    _regNameCtrl.dispose();
    _regPhoneCtrl.dispose();
    _regPassCtrl.dispose();
    _regRefCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() {
      _errorText = null;
      _submitting = true;
    });
    final phone = _loginPhoneCtrl.text.trim();
    final pass = _loginPassCtrl.text;

    if (phone.isEmpty || pass.isEmpty) {
      setState(() {
        _errorText = 'Please enter your phone number and password.';
        _submitting = false;
      });
      return;
    }

    final users = await LocalStorageService.getUsers();
    UserAccount? match;
    for (final u in users) {
      if (u.phone == phone && u.password == pass) {
        match = u;
        break;
      }
    }

    if (match == null) {
      setState(() {
        _errorText = 'Invalid phone number or password.';
        _submitting = false;
      });
      return;
    }

    await LocalStorageService.setCurrentUserPhone(match.phone);
    await widget.onAuthenticated();
    if (mounted) setState(() => _submitting = false);
  }

  Future<void> _handleSignup() async {
    setState(() {
      _errorText = null;
      _submitting = true;
    });
    final name = _regNameCtrl.text.trim();
    final phone = _regPhoneCtrl.text.trim();
    final pass = _regPassCtrl.text;
    final ref = _regRefCtrl.text.trim();

    if (name.isEmpty || phone.isEmpty || pass.length < 4) {
      setState(() {
        _errorText =
            'Enter your name, phone number, and password (at least 4 characters).';
        _submitting = false;
      });
      return;
    }

    final users = await LocalStorageService.getUsers();
    final exists = users.any((u) => u.phone == phone);
    if (exists) {
      setState(() {
        _errorText = 'An account with this phone number already exists.';
        _submitting = false;
      });
      return;
    }

    final newUser = UserAccount(
      name: name,
      phone: phone,
      password: pass,
      referredBy: ref.isEmpty ? null : ref,
      accountStatus: 'Unverified',
      baseLimit: 500.0,
      successfulReferrals: 0,
      referralBonusPerInvite: 100.0,
    );
    await LocalStorageService.upsertUser(newUser);
    await LocalStorageService.setCurrentUserPhone(newUser.phone);
    await widget.onAuthenticated();
    if (mounted) setState(() => _submitting = false);
  }

  Future<void> _showAdminLoginDialog() async {
    final idCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Admin Sign In'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Admin Email / ID',
                      hintText: LocalStorageService.adminEmailOrId,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Admin Password',
                      hintText: LocalStorageService.adminPasscode,
                    ),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      dialogError!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (idCtrl.text.trim() ==
                            LocalStorageService.adminEmailOrId &&
                        passCtrl.text == LocalStorageService.adminPasscode) {
                      await LocalStorageService.setAdminLoggedIn(true);
                      if (ctx.mounted) Navigator.pop(ctx);
                      await widget.onAuthenticated();
                    } else {
                      setDialogState(() {
                        dialogError = 'Invalid admin credentials.';
                      });
                    }
                  },
                  child: const Text('Sign In'),
                ),
              ],
            );
          },
        );
      },
    );

    idCtrl.dispose();
    passCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payvex Loan'),
        actions: [
          TextButton.icon(
            onPressed: _showAdminLoginDialog,
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: const Text('Admin'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Login'),
            Tab(text: 'Sign Up'),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: primary.withValues(alpha: 0.08),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fast & Simple Loans',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Start with a \$500 credit limit and grow it with successful referrals.',
                ),
              ],
            ),
          ),
          if (_errorText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                _errorText!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // LOGIN TAB
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _loginPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon: Icon(Icons.phone),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _loginPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: _submitting ? null : _handleLogin,
                          child: _submitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Login'),
                        ),
                      ),
                    ],
                  ),
                ),

                // SIGNUP TAB
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _regNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _regPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon: Icon(Icons.phone),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _regPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _regRefCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Referral Link or Code (Optional)',
                          prefixIcon: Icon(Icons.card_giftcard),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: _submitting ? null : _handleSignup,
                          child: _submitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Create Account'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// MAIN USER SHELL (HOME, LOANS LIST, PROFILE)
// ============================================================================

class MainUserShell extends StatefulWidget {
  final String initialPhone;
  final Future<void> Function() onSessionChanged;

  const MainUserShell({
    super.key,
    required this.initialPhone,
    required this.onSessionChanged,
  });

  @override
  State<MainUserShell> createState() => _MainUserShellState();
}

class _MainUserShellState extends State<MainUserShell> {
  int _navIndex = 0;
  UserAccount? _user;
  List<LoanApplication> _loans = [];
  String _referralBaseUrl = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reloadData();
  }

  Future<void> _reloadData() async {
    final user = await LocalStorageService.getCurrentUser();
    final allLoans = await LocalStorageService.getLoans();
    final refUrl = await LocalStorageService.getReferralBaseUrl();
    if (!mounted) return;
    setState(() {
      _user = user;
      _loans = user == null
          ? []
          : allLoans.where((l) => l.userPhone == user.phone).toList();
      _referralBaseUrl = refUrl;
      _loading = false;
    });
  }

  Future<void> _pickProfilePhoto() async {
    final user = _user;
    if (user == null) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result != null && result.files.single.path != null) {
      user.profileImagePath = result.files.single.path!;
      await LocalStorageService.upsertUser(user);
      await _reloadData();
    }
  }

  Future<void> _copyReferralLink() async {
    final user = _user;
    if (user == null) return;
    final link = '$_referralBaseUrl${Uri.encodeComponent(user.phone)}';
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Referral link copied: $link')),
    );
  }

  void _showLegalDialog(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await LocalStorageService.setCurrentUserPhone(null);
    await widget.onSessionChanged();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final user = _user;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Account not found.')),
      );
    }

    final pages = [
      _buildHomeTab(user),
      _buildLoansTab(),
      _buildProfileTab(user),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payvex Loan'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[_navIndex],
      floatingActionButton: _navIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LoanApplicationWizardScreen(user: user),
                  ),
                );
                if (created == true) {
                  await _reloadData();
                  if (mounted) setState(() => _navIndex = 1);
                }
              },
              icon: const Icon(Icons.request_quote),
              label: const Text('Apply for Loan'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (idx) => setState(() => _navIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Loans',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(UserAccount user) {
    final referralBonusTotal =
        user.successfulReferrals * user.referralBonusPerInvite;
    final hasImage = user.profileImagePath != null &&
        user.profileImagePath!.isNotEmpty &&
        File(user.profileImagePath!).existsSync();

    return RefreshIndicator(
      onRefresh: _reloadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _pickProfilePhoto,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundImage:
                          hasImage ? FileImage(File(user.profileImagePath!)) : null,
                      child: hasImage
                          ? null
                          : const Icon(Icons.person, size: 34),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: const Icon(
                          Icons.camera_alt,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, ${user.name}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Chip(
                      label: Text('Status: ${user.accountStatus}'),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your Credit Limit'),
                  const SizedBox(height: 6),
                  Text(
                    '\$${user.totalLimit.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Referral Limit Bonus:'),
                      Text(
                        '+\$${referralBonusTotal.toStringAsFixed(2)} (${user.successfulReferrals} invites)',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _copyReferralLink,
                      icon: const Icon(Icons.share),
                      label: const Text('Invite Friend & Copy Link'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Legal & Policies',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLegalDialog(
              'Privacy Policy',
              'Payvex Loan stores your application details, identification files, and app settings locally on your device for loan review and account security.',
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.gavel_outlined),
            title: const Text('Terms & Conditions'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLegalDialog(
              'Terms & Conditions',
              'By using Payvex Loan, you agree to provide accurate information and repay loans within the selected term (14, 30, or 60 days).',
            ),
          ),
          const SizedBox(height: 72),
        ],
      ),
    );
  }

  Widget _buildLoansTab() {
    if (_loans.isEmpty) {
      return const Center(
        child: Text('You have not submitted any loan applications yet.'),
      );
    }
    return RefreshIndicator(
      onRefresh: _reloadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _loans.length,
        itemBuilder: (context, index) {
          final loan = _loans[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(
                '\$${loan.loanAmount.toStringAsFixed(2)} • ${loan.durationDays} Days',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Purpose: ${loan.purpose}\nSubmitted: ${loan.submittedAt}',
              ),
              isThreeLine: true,
              trailing: Chip(label: Text(loan.status)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileTab(UserAccount user) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person),
                title: const Text('Full Name'),
                subtitle: Text(user.name),
              ),
              ListTile(
                leading: const Icon(Icons.phone),
                title: const Text('Phone Number'),
                subtitle: Text(user.phone),
              ),
              ListTile(
                leading: const Icon(Icons.verified_user),
                title: const Text('Account Status'),
                subtitle: Text(user.accountStatus),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _pickProfilePhoto,
          icon: const Icon(Icons.image),
          label: const Text('Change Profile Photo'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}

// ============================================================================
// 5-STEP LOAN APPLICATION WIZARD
// ============================================================================

class LoanApplicationWizardScreen extends StatefulWidget {
  final UserAccount user;
  const LoanApplicationWizardScreen({super.key, required this.user});

  @override
  State<LoanApplicationWizardScreen> createState() =>
      _LoanApplicationWizardScreenState();
}

class _LoanApplicationWizardScreenState
    extends State<LoanApplicationWizardScreen> {
  int _step = 0;
  List<CustomFormFieldConfig> _customFields = [];
  final Map<String, TextEditingController> _customCtrls = {};

  // Step 1
  late final TextEditingController _fullNameCtrl;
  final _dobCtrl = TextEditingController();
  String _gender = 'Male';
  late final TextEditingController _phoneCtrl;
  final _emailCtrl = TextEditingController();
  final _countryCtrl = TextEditingController(text: 'Kenya');
  final _cityCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();

  // Step 2
  String _employment = 'Employed';
  final _incomeCtrl = TextEditingController();
  final _emergencyNameCtrl = TextEditingController();
  final _emergencyPhoneCtrl = TextEditingController();
  final _emergencyRelationCtrl = TextEditingController();

  // Step 3
  late final TextEditingController _amountCtrl;
  int _durationDays = 30;
  final _purposeCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankAccountCtrl = TextEditingController();

  // Step 4
  String _idType = 'National ID';
  String? _idFrontPath;
  String? _idBackPath;
  String? _selfiePath;

  // Step 5
  bool _agreedTerms = false;
  final _pinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fullNameCtrl = TextEditingController(text: widget.user.name);
    _phoneCtrl = TextEditingController(text: widget.user.phone);
    _amountCtrl = TextEditingController(text: '200');
    _loadCustomFields();
  }

  Future<void> _loadCustomFields() async {
    final fields = await LocalStorageService.getCustomFields();
    if (!mounted) return;
    setState(() {
      _customFields = fields;
      for (final f in fields) {
        _customCtrls[f.id] = TextEditingController();
      }
    });
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _dobCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _countryCtrl.dispose();
    _cityCtrl.dispose();
    _postalCtrl.dispose();
    _incomeCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    _emergencyRelationCtrl.dispose();
    _amountCtrl.dispose();
    _purposeCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankAccountCtrl.dispose();
    _pinCtrl.dispose();
    for (final c in _customCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<String?> _pickImagePath() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    return res?.files.single.path;
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  bool _validateStep(int s) {
    if (s == 0) {
      if (_fullNameCtrl.text.trim().isEmpty ||
          _dobCtrl.text.trim().isEmpty ||
          _phoneCtrl.text.trim().isEmpty ||
          _emailCtrl.text.trim().isEmpty ||
          _countryCtrl.text.trim().isEmpty ||
          _cityCtrl.text.trim().isEmpty) {
        _showMsg('Please complete all required fields in Step 1.');
        return false;
      }
    } else if (s == 1) {
      if (_incomeCtrl.text.trim().isEmpty ||
          _emergencyNameCtrl.text.trim().isEmpty ||
          _emergencyPhoneCtrl.text.trim().isEmpty ||
          _emergencyRelationCtrl.text.trim().isEmpty) {
        _showMsg('Please fill in income and emergency contact details.');
        return false;
      }
    } else if (s == 2) {
      final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0;
      if (amt <= 0) {
        _showMsg('Please enter a valid loan amount.');
        return false;
      }
      if (amt > widget.user.totalLimit) {
        _showMsg(
          'Amount exceeds your credit limit of \$${widget.user.totalLimit.toStringAsFixed(2)}.',
        );
        return false;
      }
      if (_purposeCtrl.text.trim().isEmpty ||
          _bankNameCtrl.text.trim().isEmpty ||
          _bankAccountCtrl.text.trim().isEmpty) {
        _showMsg('Please enter loan purpose and bank account details.');
        return false;
      }
    } else if (s == 3) {
      if (_idFrontPath == null || _idBackPath == null || _selfiePath == null) {
        _showMsg('Please upload ID front, ID back, and a selfie.');
        return false;
      }
    } else if (s == 4) {
      if (!_agreedTerms) {
        _showMsg('Please accept the terms and conditions to continue.');
        return false;
      }
      final pin = _pinCtrl.text.trim();
      if (pin.length != 4 || int.tryParse(pin) == null) {
        _showMsg('Please enter a 4-digit PIN.');
        return false;
      }
      for (final f in _customFields) {
        final val = _customCtrls[f.id]?.text.trim() ?? '';
        if (f.requiredField && val.isEmpty) {
          _showMsg('Please complete: ${f.label}');
          return false;
        }
      }
    }
    return true;
  }

  Future<void> _submitApplication() async {
    if (!_validateStep(4)) return;

    final answers = <String, String>{};
    for (final f in _customFields) {
      answers[f.label] = _customCtrls[f.id]?.text.trim() ?? '';
    }

    final now = DateTime.now();
    final formattedDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final loan = LoanApplication(
      id: 'LN-${now.millisecondsSinceEpoch}',
      userPhone: widget.user.phone,
      submittedAt: formattedDate,
      status: 'Waiting for approval',
      fullName: _fullNameCtrl.text.trim(),
      dob: _dobCtrl.text.trim(),
      gender: _gender,
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      country: _countryCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      postalCode: _postalCtrl.text.trim(),
      employmentStatus: _employment,
      monthlyIncome: _incomeCtrl.text.trim(),
      emergencyName: _emergencyNameCtrl.text.trim(),
      emergencyPhone: _emergencyPhoneCtrl.text.trim(),
      emergencyRelation: _emergencyRelationCtrl.text.trim(),
      loanAmount: double.parse(_amountCtrl.text.trim()),
      durationDays: _durationDays,
      purpose: _purposeCtrl.text.trim(),
      bankName: _bankNameCtrl.text.trim(),
      bankAccount: _bankAccountCtrl.text.trim(),
      idType: _idType,
      idFrontPath: _idFrontPath!,
      idBackPath: _idBackPath!,
      selfiePath: _selfiePath!,
      agreedTerms: _agreedTerms,
      pin: _pinCtrl.text.trim(),
      customAnswers: answers,
    );

    await LocalStorageService.addLoan(loan);
    widget.user.accountStatus = 'Waiting for approval';
    await LocalStorageService.upsertUser(widget.user);

    if (!mounted) return;
    _showMsg('Loan application submitted successfully!');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      Step(
        title: const Text('Personal'),
        isActive: _step >= 0,
        content: Column(
          children: [
            TextField(
              controller: _fullNameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dobCtrl,
              decoration: const InputDecoration(
                labelText: 'Date of Birth',
                hintText: 'YYYY-MM-DD',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: const [
                DropdownMenuItem(value: 'Male', child: Text('Male')),
                DropdownMenuItem(value: 'Female', child: Text('Female')),
                DropdownMenuItem(value: 'Other', child: Text('Other')),
              ],
              onChanged: (v) => setState(() => _gender = v ?? 'Male'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _countryCtrl,
              decoration: const InputDecoration(labelText: 'Country'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _cityCtrl,
              decoration: const InputDecoration(labelText: 'City'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _postalCtrl,
              decoration: const InputDecoration(labelText: 'Postal Code'),
            ),
          ],
        ),
      ),
      Step(
        title: const Text('Work & Contact'),
        isActive: _step >= 1,
        content: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _employment,
              decoration:
                  const InputDecoration(labelText: 'Employment / Business'),
              items: const [
                DropdownMenuItem(value: 'Employed', child: Text('Employed')),
                DropdownMenuItem(
                  value: 'Business Owner',
                  child: Text('Business Owner'),
                ),
                DropdownMenuItem(
                  value: 'Self-Employed',
                  child: Text('Self-Employed'),
                ),
              ],
              onChanged: (v) => setState(() => _employment = v ?? 'Employed'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _incomeCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Monthly Income'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyNameCtrl,
              decoration:
                  const InputDecoration(labelText: 'Emergency Contact Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration:
                  const InputDecoration(labelText: 'Emergency Contact Phone'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyRelationCtrl,
              decoration:
                  const InputDecoration(labelText: 'Emergency Relationship'),
            ),
          ],
        ),
      ),
      Step(
        title: const Text('Loan & Bank'),
        isActive: _step >= 2,
        content: Column(
          children: [
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText:
                    'Loan Amount (Max: \$${widget.user.totalLimit.toStringAsFixed(0)})',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _durationDays,
              decoration: const InputDecoration(labelText: 'Loan Duration'),
              items: const [
                DropdownMenuItem(value: 14, child: Text('14 Days')),
                DropdownMenuItem(value: 30, child: Text('30 Days')),
                DropdownMenuItem(value: 60, child: Text('60 Days')),
              ],
              onChanged: (v) => setState(() => _durationDays = v ?? 30),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _purposeCtrl,
              decoration: const InputDecoration(labelText: 'Loan Purpose'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bankNameCtrl,
              decoration: const InputDecoration(labelText: 'Bank Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bankAccountCtrl,
              decoration: const InputDecoration(labelText: 'Bank Account Number'),
            ),
          ],
        ),
      ),
      Step(
        title: const Text('ID & Selfie'),
        isActive: _step >= 3,
        content: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _idType,
              decoration: const InputDecoration(labelText: 'ID Type'),
              items: const [
                DropdownMenuItem(
                  value: 'National ID',
                  child: Text('National ID'),
                ),
                DropdownMenuItem(value: 'Passport', child: Text('Passport')),
                DropdownMenuItem(
                  value: 'Driver License',
                  child: Text('Driver License'),
                ),
              ],
              onChanged: (v) => setState(() => _idType = v ?? 'National ID'),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ID Front'),
              subtitle: Text(_idFrontPath ?? 'Not selected'),
              trailing: OutlinedButton(
                onPressed: () async {
                  final p = await _pickImagePath();
                  if (p != null) setState(() => _idFrontPath = p);
                },
                child: const Text('Upload'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ID Back'),
              subtitle: Text(_idBackPath ?? 'Not selected'),
              trailing: OutlinedButton(
                onPressed: () async {
                  final p = await _pickImagePath();
                  if (p != null) setState(() => _idBackPath = p);
                },
                child: const Text('Upload'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Selfie'),
              subtitle: Text(_selfiePath ?? 'Not selected'),
              trailing: OutlinedButton(
                onPressed: () async {
                  final p = await _pickImagePath();
                  if (p != null) setState(() => _selfiePath = p);
                },
                child: const Text('Upload'),
              ),
            ),
          ],
        ),
      ),
      Step(
        title: const Text('PIN & Submit'),
        isActive: _step >= 4,
        content: Column(
          children: [
            TextField(
              controller: _pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: '4-Digit PIN',
              ),
            ),
            const SizedBox(height: 8),
            ..._customFields.map((f) {
              final ctrl = _customCtrls[f.id] ?? TextEditingController();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: ctrl,
                  decoration: InputDecoration(
                    labelText: f.label + (f.requiredField ? ' *' : ''),
                    hintText: f.placeholder,
                  ),
                ),
              );
            }),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _agreedTerms,
              onChanged: (v) => setState(() => _agreedTerms = v ?? false),
              title: const Text(
                'I agree to the Payvex Loan terms, conditions, and loan agreement.',
              ),
            ),
          ],
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Loan Application (5 Steps)')),
      body: Stepper(
        currentStep: _step,
        steps: steps,
        onStepContinue: () {
          if (!_validateStep(_step)) return;
          if (_step < steps.length - 1) {
            setState(() => _step += 1);
          } else {
            _submitApplication();
          }
        },
        onStepCancel: () {
          if (_step > 0) {
            setState(() => _step -= 1);
          } else {
            Navigator.pop(context);
          }
        },
        controlsBuilder: (context, details) {
          final isLast = _step == steps.length - 1;
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                FilledButton(
                  onPressed: details.onStepContinue,
                  child: Text(isLast ? 'Submit Application' : 'Continue'),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: details.onStepCancel,
                  child: Text(_step == 0 ? 'Cancel' : 'Back'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// ADMIN DASHBOARD
// ============================================================================

class AdminDashboardScreen extends StatefulWidget {
  final Future<void> Function() onLogout;
  const AdminDashboardScreen({super.key, required this.onLogout});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<LoanApplication> _loans = [];
  List<CustomFormFieldConfig> _customFields = [];
  final _refUrlCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }

  @override
  void dispose() {
    _refUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    final loans = await LocalStorageService.getLoans();
    final fields = await LocalStorageService.getCustomFields();
    final refUrl = await LocalStorageService.getReferralBaseUrl();
    if (!mounted) return;
    setState(() {
      _loans = loans;
      _customFields = fields;
      _refUrlCtrl.text = refUrl;
      _loading = false;
    });
  }

  Future<void> _saveReferralLink() async {
    await LocalStorageService.setReferralBaseUrl(_refUrlCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Referral link saved.')),
    );
  }

  Future<void> _openCustomFieldEditor({CustomFormFieldConfig? existing}) async {
    final labelCtrl = TextEditingController(text: existing?.label ?? '');
    final hintCtrl = TextEditingController(text: existing?.placeholder ?? '');
    bool requiredVal = existing?.requiredField ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Add Custom Field' : 'Edit Custom Field',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Field Label'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: hintCtrl,
                decoration: const InputDecoration(labelText: 'Placeholder / Hint'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: requiredVal,
                onChanged: (v) => setDialogState(() => requiredVal = v ?? true),
                title: const Text('Required field'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (labelCtrl.text.trim().isEmpty) return;
                final updated = List<CustomFormFieldConfig>.from(_customFields);
                if (existing == null) {
                  updated.add(
                    CustomFormFieldConfig(
                      id: 'CF-${DateTime.now().millisecondsSinceEpoch}',
                      label: labelCtrl.text.trim(),
                      placeholder: hintCtrl.text.trim(),
                      requiredField: requiredVal,
                    ),
                  );
                } else {
                  existing.label = labelCtrl.text.trim();
                  existing.placeholder = hintCtrl.text.trim();
                  existing.requiredField = requiredVal;
                }
                await LocalStorageService.saveCustomFields(updated);
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadAdminData();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    labelCtrl.dispose();
    hintCtrl.dispose();
  }

  void _showLoanDetails(LoanApplication loan) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Application ${loan.id}'),
        content: SingleChildScrollView(
          child: Text(
            'Applicant: ${loan.fullName}\n'
            'Phone: ${loan.phone} | Email: ${loan.email}\n'
            'DOB: ${loan.dob} | Gender: ${loan.gender}\n'
            'Location: ${loan.city}, ${loan.country} (${loan.postalCode})\n'
            'Employment: ${loan.employmentStatus} | Income: ${loan.monthlyIncome}\n'
            'Emergency: ${loan.emergencyName} (${loan.emergencyPhone}, ${loan.emergencyRelation})\n'
            'Loan: \$${loan.loanAmount.toStringAsFixed(2)} for ${loan.durationDays} days\n'
            'Purpose: ${loan.purpose}\n'
            'Bank: ${loan.bankName} - ${loan.bankAccount}\n'
            'ID Type: ${loan.idType}\n'
            'ID Front: ${loan.idFrontPath}\n'
            'ID Back: ${loan.idBackPath}\n'
            'Selfie: ${loan.selfiePath}\n'
            'PIN: ${loan.pin}\n'
            'Custom Fields: ${loan.customAnswers}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await LocalStorageService.updateLoanStatus(loan.id, 'Rejected');
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadAdminData();
            },
            child: const Text('Reject'),
          ),
          FilledButton(
            onPressed: () async {
              await LocalStorageService.updateLoanStatus(loan.id, 'Approved');
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadAdminData();
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAdminData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Referral Link Configuration',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _refUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Base Referral URL',
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _saveReferralLink,
                      child: const Text('Save Referral Link'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Custom Form Fields',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                IconButton(
                  onPressed: () => _openCustomFieldEditor(),
                  icon: const Icon(Icons.add_circle),
                ),
              ],
            ),
            ..._customFields.map(
              (f) => Card(
                child: ListTile(
                  title: Text(f.label),
                  subtitle: Text(
                    'Hint: ${f.placeholder.isEmpty ? "-" : f.placeholder} • ${f.requiredField ? "Required" : "Optional"}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _openCustomFieldEditor(existing: f),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () async {
                          final next = _customFields
                              .where((item) => item.id != f.id)
                              .toList();
                          await LocalStorageService.saveCustomFields(next);
                          await _loadAdminData();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'All Loan Applications',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            if (_loans.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No loan applications submitted yet.'),
                ),
              )
            else
              ..._loans.map(
                (loan) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      '${loan.fullName} — \$${loan.loanAmount.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Phone: ${loan.phone} • ${loan.durationDays} Days • ${loan.status}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showLoanDetails(loan),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
