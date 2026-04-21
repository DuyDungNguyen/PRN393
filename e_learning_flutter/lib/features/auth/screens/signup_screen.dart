import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/services/study_api_service.dart';
import '../../../core/theme/learning_ui.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final StudyApiService _studyApiService = StudyApiService();

  int step = 1;
  String selectedRole = 'student';
  int goal = 10;
  String? focusedKey;

  final TextEditingController monthController = TextEditingController();
  final TextEditingController dayController = TextEditingController();
  final TextEditingController yearController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController userController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final FocusNode monthFocus = FocusNode();
  final FocusNode dayFocus = FocusNode();
  final FocusNode yearFocus = FocusNode();
  final FocusNode emailFocus = FocusNode();
  final FocusNode userFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();

  final List<_RoleItem> roles = const [
    _RoleItem(
      id: 'student',
      title: 'Hoc sinh',
      subtitle: 'Tieu hoc den THPT',
      roleName: 'Student',
      icon: Icons.school_outlined,
    ),
    _RoleItem(
      id: 'university',
      title: 'Sinh vien Dai hoc',
      subtitle: 'Cao dang, Dai hoc',
      roleName: 'University',
      icon: Icons.account_balance_outlined,
    ),
    _RoleItem(
      id: 'teacher',
      title: 'Giao vien',
      subtitle: 'Tao lop hoc cua ban',
      roleName: 'Teacher',
      icon: Icons.cast_for_education_outlined,
    ),
    _RoleItem(
      id: 'other',
      title: 'Di lam / Khac',
      subtitle: 'Tu hoc ca nhan',
      roleName: 'Other',
      icon: Icons.work_outline,
    ),
  ];

  final List<int> goals = const [5, 10, 15, 20];

  @override
  void initState() {
    super.initState();
    _bindFocus(monthFocus, 'month');
    _bindFocus(dayFocus, 'day');
    _bindFocus(yearFocus, 'year');
    _bindFocus(emailFocus, 'email');
    _bindFocus(userFocus, 'user');
    _bindFocus(passwordFocus, 'password');
  }

  @override
  void dispose() {
    monthController.dispose();
    dayController.dispose();
    yearController.dispose();
    emailController.dispose();
    userController.dispose();
    passwordController.dispose();

    monthFocus.dispose();
    dayFocus.dispose();
    yearFocus.dispose();
    emailFocus.dispose();
    userFocus.dispose();
    passwordFocus.dispose();
    super.dispose();
  }

  void _bindFocus(FocusNode node, String key) {
    node.addListener(() {
      if (!mounted) {
        return;
      }
      setState(() {
        focusedKey = node.hasFocus ? key : null;
      });
    });
  }

  Future<void> handleNext() async {
    if (step == 1) {
      if (!_validateStep1()) {
        return;
      }
      setState(() => step = 2);
      return;
    }

    if (step == 2) {
      setState(() => step = 3);
      return;
    }

    FocusScope.of(context).unfocus();

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.signup(
      username: userController.text.trim(),
      email: emailController.text.trim(),
      password: passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      _showMessage(
        authProvider.errorMessage ?? 'Dang ky that bai. Vui long thu lai.',
      );
      return;
    }

    try {
      await _studyApiService.updateProfile(targetDailyWords: goal);
    } catch (_) {
      // The account was created successfully even if the profile sync is not ready yet.
    }

    if (!mounted) {
      return;
    }

    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  bool _validateStep1() {
    final month = int.tryParse(monthController.text.trim());
    final day = int.tryParse(dayController.text.trim());
    final year = int.tryParse(yearController.text.trim());
    final currentYear = DateTime.now().year;

    if (month == null || day == null || year == null) {
      _showMessage('Vui long nhap day du ngay sinh.');
      return false;
    }

    if (month < 1 || month > 12) {
      _showMessage('Thang sinh khong hop le.');
      return false;
    }

    if (day < 1 || day > 31) {
      _showMessage('Ngay sinh khong hop le.');
      return false;
    }

    if (year < 1900 || year > currentYear) {
      _showMessage('Nam sinh khong hop le.');
      return false;
    }

    final email = emailController.text.trim();
    final username = userController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || username.isEmpty || password.isEmpty) {
      _showMessage('Vui long nhap day du email, ten dang nhap va mat khau.');
      return false;
    }

    if (!email.contains('@')) {
      _showMessage('Email khong hop le.');
      return false;
    }

    if (password.length < 6) {
      _showMessage('Mat khau phai co it nhat 6 ky tu.');
      return false;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isLoading = authProvider.isLoading;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (step == 1) _buildStep1(isLoading),
                      if (step == 2) _buildStep2(),
                      if (step == 3) _buildStep3(),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : handleNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isLoading
                                ? const Color(0xFF9BA7FF)
                                : LearningPalette.blue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  step < 3 ? 'Tiep theo' : 'Tao tai khoan',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      if (authProvider.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFDA4AF)),
                          ),
                          child: Text(
                            authProvider.errorMessage!,
                            style: const TextStyle(
                              color: Color(0xFF9F1239),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (step == 1) ...[
                        const SizedBox(height: 14),
                        RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.6,
                              color: LearningPalette.gray,
                            ),
                            children: [
                              TextSpan(
                                text: 'Bang cach dang ky, ban dong y voi ',
                              ),
                              TextSpan(
                                text: 'Dieu khoan dich vu',
                                style: TextStyle(
                                  color: LearningPalette.blue,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(text: ' va '),
                              TextSpan(
                                text: 'Chinh sach bao mat',
                                style: TextStyle(
                                  color: LearningPalette.blue,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(text: ' cua chung toi.'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Da co tai khoan?',
                              style: TextStyle(
                                fontSize: 13,
                                color: LearningPalette.gray,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pushReplacementNamed(
                                  context,
                                  AppRoutes.login,
                                );
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: LearningPalette.blue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                minimumSize: const Size(0, 0),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Dang nhap',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (step > 1) {
                setState(() => step -= 1);
              } else {
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              }
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2FF),
                borderRadius: BorderRadius.circular(21),
              ),
              child: const Icon(
                Icons.arrow_back,
                size: 18,
                color: LearningPalette.dark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: List.generate(3, (index) {
                final currentStep = index + 1;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: EdgeInsets.only(right: currentStep < 3 ? 8 : 0),
                    height: 4,
                    decoration: BoxDecoration(
                      color: currentStep <= step
                          ? LearningPalette.blue
                          : LearningPalette.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$step / 3',
            style: const TextStyle(
              fontSize: 12,
              color: LearningPalette.gray,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1(bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tao tai khoan',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: LearningPalette.dark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tham gia cung hang trieu hoc vien dang xay dung bo the va tiep tuc tien do moi ngay.',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: LearningPalette.gray,
          ),
        ),
        const SizedBox(height: 24),
        const _FieldLabel('Ngay sinh'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildSmallInput(
                controller: monthController,
                placeholder: 'Thang',
                focusNode: monthFocus,
                fieldKey: 'month',
                enabled: !isLoading,
                maxLength: 2,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSmallInput(
                controller: dayController,
                placeholder: 'Ngay',
                focusNode: dayFocus,
                fieldKey: 'day',
                enabled: !isLoading,
                maxLength: 2,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: _buildSmallInput(
                controller: yearController,
                placeholder: 'Nam',
                focusNode: yearFocus,
                fieldKey: 'year',
                enabled: !isLoading,
                maxLength: 4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const _FieldLabel('Dia chi email'),
        const SizedBox(height: 8),
        _buildTextField(
          controller: emailController,
          focusNode: emailFocus,
          fieldKey: 'email',
          hintText: 'email@example.com',
          keyboardType: TextInputType.emailAddress,
          obscureText: false,
          enabled: !isLoading,
        ),
        const SizedBox(height: 16),
        const _FieldLabel('Ten nguoi dung'),
        const SizedBox(height: 8),
        _buildTextField(
          controller: userController,
          focusNode: userFocus,
          fieldKey: 'user',
          hintText: 'ten_cua_ban',
          keyboardType: TextInputType.text,
          obscureText: false,
          enabled: !isLoading,
        ),
        const SizedBox(height: 16),
        const _FieldLabel('Mat khau'),
        const SizedBox(height: 8),
        _buildTextField(
          controller: passwordController,
          focusNode: passwordFocus,
          fieldKey: 'password',
          hintText: '6 ky tu tro len',
          keyboardType: TextInputType.visiblePassword,
          obscureText: true,
          enabled: !isLoading,
          onSubmitted: (_) => handleNext(),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ban la ai?',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: LearningPalette.dark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Chung toi se dieu chinh trai nghiem hoc theo nhom nguoi dung phu hop hon.',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: LearningPalette.gray,
          ),
        ),
        const SizedBox(height: 20),
        Column(
          children: roles.map((role) {
            final isSelected = selectedRole == role.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => selectedRole = role.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFF0F2FF) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? LearningPalette.blue
                          : LearningPalette.border,
                      width: 2,
                    ),
                    boxShadow: isSelected
                        ? const [
                            BoxShadow(
                              color: Color.fromRGBO(66, 85, 255, 0.13),
                              blurRadius: 18,
                              offset: Offset(0, 6),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? LearningPalette.blue.withValues(alpha: 0.12)
                              : LearningPalette.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          role.icon,
                          color: isSelected
                              ? LearningPalette.blue
                              : LearningPalette.dark,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              role.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? LearningPalette.blue
                                    : LearningPalette.dark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              role.subtitle,
                              style: const TextStyle(
                                fontSize: 12,
                                color: LearningPalette.gray,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Role: ${role.roleName}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? LearningPalette.blue
                                    : LearningPalette.gray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? LearningPalette.blue
                              : LearningPalette.border,
                          shape: BoxShape.circle,
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                size: 13,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    final selectedRoleData = roles.firstWhere(
      (role) => role.id == selectedRole,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dat muc tieu hang ngay',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: LearningPalette.dark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Ban muon hoc bao nhieu tu moi ngay? Muc tieu nay se duoc luu vao profile sau khi tao tai khoan.',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: LearningPalette.gray,
          ),
        ),
        const SizedBox(height: 24),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: goals.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.95,
          ),
          itemBuilder: (context, index) {
            final option = goals[index];
            final isSelected = goal == option;

            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => goal = option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFF0F2FF) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? LearningPalette.blue
                        : LearningPalette.border,
                    width: 2,
                  ),
                  boxShadow: isSelected
                      ? const [
                          BoxShadow(
                            color: Color.fromRGBO(66, 85, 255, 0.13),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$option',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: isSelected
                            ? LearningPalette.blue
                            : LearningPalette.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'tu / ngay',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? LearningPalette.blue
                            : LearningPalette.gray,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _goalDescription(option),
                      style: const TextStyle(
                        fontSize: 11,
                        color: LearningPalette.gray,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: LearningPalette.blue,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF9E6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LearningPalette.yellow, width: 1.5),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lightbulb_outline,
                size: 22,
                color: LearningPalette.gold,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: LearningPalette.dark,
                    ),
                    children: [
                      const TextSpan(text: 'Hoc '),
                      TextSpan(
                        text: '$goal tu moi ngay',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(
                        text:
                            ' deu dan se de duy tri tri nho va giu nhip hoc ben vung hon.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F2FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFC7CFFE), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: LearningPalette.blue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(selectedRoleData.icon, color: LearningPalette.blue),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Vai tro da chon',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: LearningPalette.dark,
                      ),
                    ),
                    Text(
                      selectedRoleData.title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: LearningPalette.blue,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => step = 2),
                style: TextButton.styleFrom(
                  foregroundColor: LearningPalette.blue,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Thay doi',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSmallInput({
    required TextEditingController controller,
    required String placeholder,
    required FocusNode focusNode,
    required String fieldKey,
    required int maxLength,
    bool enabled = true,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      maxLength: maxLength,
      keyboardType: TextInputType.number,
      buildCounter:
          (
            BuildContext context, {
            required int currentLength,
            required bool isFocused,
            required int? maxLength,
          }) {
            return null;
          },
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: LearningPalette.dark,
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: const TextStyle(color: Color(0xFF98A1B3), fontSize: 14),
        filled: true,
        fillColor: _fillColor(fieldKey),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _borderColor(fieldKey), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LearningPalette.blue, width: 2),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String fieldKey,
    required String hintText,
    required TextInputType keyboardType,
    required bool obscureText,
    bool enabled = true,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      obscureText: obscureText,
      enabled: enabled,
      autocorrect: false,
      enableSuggestions: !obscureText,
      textInputAction: obscureText
          ? TextInputAction.done
          : TextInputAction.next,
      onSubmitted: onSubmitted,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: LearningPalette.dark,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0xFF98A1B3), fontSize: 14),
        filled: true,
        fillColor: _fillColor(fieldKey),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _borderColor(fieldKey), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LearningPalette.blue, width: 2),
        ),
      ),
    );
  }

  Color _borderColor(String key) {
    return focusedKey == key ? LearningPalette.blue : const Color(0xFFD9DBE9);
  }

  Color _fillColor(String key) {
    return focusedKey == key
        ? const Color(0xFFF0F2FF)
        : const Color(0xFFFAFAFA);
  }

  String _goalDescription(int option) {
    switch (option) {
      case 5:
        return 'Nhe nhang';
      case 10:
        return 'Can bang';
      case 15:
        return 'Cham chi';
      default:
        return 'But pha';
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: LearningPalette.dark,
      ),
    );
  }
}

class _RoleItem {
  const _RoleItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.roleName,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final String roleName;
  final IconData icon;
}
