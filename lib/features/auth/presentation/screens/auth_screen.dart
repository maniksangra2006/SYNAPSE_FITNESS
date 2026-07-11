import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';

class AuthScreen extends ConsumerStatefulWidget {
  final bool initialIsLogin;
  const AuthScreen({Key? key, this.initialIsLogin = true}) : super(key: key);

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late bool isLogin;
  bool isRecoveringPassword = false;
  
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  final _otpController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    isLogin = widget.initialIsLogin;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  // Neon Green Color
  final Color neonGreen = const Color(0xFF39FF14);
  final Color darkBg = const Color(0xFF0F1210);
  final Color fieldBg = const Color(0xFF1A1D1A);
  final Color fieldBorder = const Color(0xFF2A2D2A);

  void _submitAuth() {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    if (isRecoveringPassword) {
      ref.read(authNotifierProvider.notifier).forgotPassword(email);
      return;
    }

    final password = _passwordController.text.trim();
    if (password.isEmpty) return;

    if (isLogin) {
      ref.read(authNotifierProvider.notifier).login(email, password);
    } else {
      final name = _nameController.text.trim();
      ref.read(authNotifierProvider.notifier).signup(email, password, name);
    }
  }

  void _submitOtp() {
    final otp = _otpController.text.trim();
    if (otp.isEmpty) return;

    final authState = ref.read(authNotifierProvider);
    if (authState.status == AuthStatus.forgotPasswordOtpSent) {
      final newPassword = _passwordController.text.trim();
      final confirmPassword = _confirmPasswordController.text.trim();
      if (newPassword.isEmpty || newPassword != confirmPassword) {
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Passwords do not match', style: GoogleFonts.rajdhani(color: Colors.black)),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      ref.read(authNotifierProvider.notifier).resetPassword(otp, newPassword);
    } else {
      ref.read(authNotifierProvider.notifier).verifyOtp(otp);
    }
  }

  Widget _buildLogo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: fieldBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: neonGreen.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: neonGreen.withOpacity(0.1),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: fieldBg,
              shape: BoxShape.circle,
              border: Border.all(color: neonGreen.withOpacity(0.4), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: neonGreen.withOpacity(0.15),
                  blurRadius: 12,
                  spreadRadius: 1,
                )
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/images/app_logo.png',
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SYNAPSE',
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: neonGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'NEURAL FITNESS AI',
                    style: GoogleFonts.orbitron(
                      color: neonGreen,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ],
          ),

        ],
      ),
    );
  }

  Widget _buildToggle() {
    return Container(
      height: 55,
      decoration: BoxDecoration(
        color: fieldBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: fieldBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => isLogin = true),
              child: Container(
                decoration: BoxDecoration(
                  color: isLogin ? neonGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: isLogin
                      ? [
                          BoxShadow(
                            color: neonGreen.withOpacity(0.3),
                            blurRadius: 15,
                            spreadRadius: 1,
                          )
                        ]
                      : [],
                ),
                alignment: Alignment.center,
                child: Text(
                  'LOGIN',
                  style: GoogleFonts.orbitron(
                    color: isLogin ? Colors.black : Colors.grey,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => isLogin = false),
              child: Container(
                decoration: BoxDecoration(
                  color: !isLogin ? neonGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: !isLogin
                      ? [
                          BoxShadow(
                            color: neonGreen.withOpacity(0.3),
                            blurRadius: 15,
                            spreadRadius: 1,
                          )
                        ]
                      : [],
                ),
                alignment: Alignment.center,
                child: Text(
                  'REGISTER',
                  style: GoogleFonts.orbitron(
                    color: !isLogin ? Colors.black : Colors.grey,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.orbitron(
            color: neonGreen,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: neonGreen.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Icon(icon, color: neonGreen, size: 20),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: isPassword && obscureText,
                  keyboardType: keyboardType,
                  style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: GoogleFonts.rajdhani(color: Colors.grey.shade700, fontSize: 16),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              if (isPassword)
                IconButton(
                  icon: Icon(
                    obscureText ? Icons.visibility_off : Icons.visibility,
                    color: Colors.grey,
                    size: 20,
                  ),
                  onPressed: onToggleVisibility,
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next.status == AuthStatus.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage ?? 'An error occurred', style: GoogleFonts.rajdhani(color: Colors.black)),
            backgroundColor: Colors.red,
          ),
        );
      } else if (next.status == AuthStatus.authenticated) {
        context.go('/dashboard');
      } else if (next.status == AuthStatus.passwordResetSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Password reset successfully! Please login.', style: GoogleFonts.rajdhani(color: Colors.black)),
            backgroundColor: neonGreen,
          ),
        );
        setState(() {
          isRecoveringPassword = false;
        });
        ref.read(authNotifierProvider.notifier).reset();
      }
    });

    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.status == AuthStatus.loading;
    final isOtpMode = authState.status == AuthStatus.otpSent;
    final isResetMode = authState.status == AuthStatus.forgotPasswordOtpSent;

    return Scaffold(
      backgroundColor: darkBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLogo(),
              const SizedBox(height: 40),
              
              if (isOtpMode || isResetMode) ...[
                Text(
                  isResetMode ? 'RESET PASSWORD' : 'OTP VERIFICATION',
                  style: GoogleFonts.orbitron(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isResetMode 
                      ? 'Enter the recovery code and your new access key'
                      : 'Enter the neural access key sent to your email',
                  style: GoogleFonts.rajdhani(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 32),
                
                _buildTextField(
                  label: isResetMode ? 'RECOVERY_CODE' : 'ACCESS_KEY_OTP',
                  hint: '123456',
                  icon: Icons.password,
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                ),
                
                if (isResetMode) ...[
                  const SizedBox(height: 24),
                  _buildTextField(
                    label: 'NEW_ACCESS_KEY',
                    hint: '........',
                    icon: Icons.key,
                    controller: _passwordController,
                    isPassword: true,
                    obscureText: _obscurePassword,
                    onToggleVisibility: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                  const SizedBox(height: 24),
                  _buildTextField(
                    label: 'VERIFY_NEW_KEY',
                    hint: 'Confirm access key',
                    icon: Icons.key,
                    controller: _confirmPasswordController,
                    isPassword: true,
                    obscureText: _obscureConfirmPassword,
                    onToggleVisibility: () {
                      setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
                    },
                  ),
                ],
                
                const SizedBox(height: 40),
                
                // Verify / Reset Button
                GestureDetector(
                  onTap: isLoading ? null : _submitOtp,
                  child: Container(
                    height: 55,
                    decoration: BoxDecoration(
                      color: neonGreen,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: neonGreen.withOpacity(0.4),
                          blurRadius: 15,
                          spreadRadius: 1,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Center(
                      child: isLoading 
                          ? const CircularProgressIndicator(color: Colors.black)
                          : Text(
                              isResetMode ? 'CONFIRM_RESET' : 'VERIFY_KEY',
                              style: GoogleFonts.orbitron(
                                color: Colors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    setState(() {
                      isRecoveringPassword = false;
                    });
                    ref.read(authNotifierProvider.notifier).reset();
                  },
                  child: Text(
                    'CANCEL / RETURN',
                    style: GoogleFonts.orbitron(
                      color: Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              ] else ...[
                if (!isRecoveringPassword) ...[
                  _buildToggle(),
                  const SizedBox(height: 40),
                ],
                Text(
                  isRecoveringPassword ? 'RECOVER SYSTEM ACCESS' : (isLogin ? 'SYSTEM ACCESS' : 'USER_REGISTRATION'),
                  style: GoogleFonts.orbitron(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isRecoveringPassword
                      ? 'Enter your identifier to receive a recovery code'
                      : (isLogin ? 'Continue neural training protocol' : 'Initialize neural fitness matrix'),
                  style: GoogleFonts.rajdhani(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 32),
                
                if (!isLogin && !isRecoveringPassword) ...[
                  _buildTextField(
                    label: 'USER_IDENTIFIER',
                    hint: 'Full name',
                    icon: Icons.notes,
                    controller: _nameController,
                  ),
                  const SizedBox(height: 24),
                ],
                
                _buildTextField(
                  label: 'EMAIL_ADDRESS',
                  hint: 'name@domain.com',
                  icon: Icons.alternate_email,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                
                if (!isRecoveringPassword) ...[
                  const SizedBox(height: 24),
                  _buildTextField(
                    label: 'ACCESS_KEY',
                    hint: '........',
                    icon: Icons.key,
                    controller: _passwordController,
                    isPassword: true,
                    obscureText: _obscurePassword,
                    onToggleVisibility: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                  
                  if (isLogin) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            isRecoveringPassword = true;
                          });
                        },
                        child: Text(
                          'RECOVER_ACCESS_KEY',
                          style: GoogleFonts.orbitron(
                            color: neonGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ] else ...[
                    const SizedBox(height: 24),
                    _buildTextField(
                      label: 'VERIFY_ACCESS_KEY',
                      hint: 'Confirm access key',
                      icon: Icons.key,
                      controller: _confirmPasswordController,
                      isPassword: true,
                      obscureText: _obscureConfirmPassword,
                      onToggleVisibility: () {
                        setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
                      },
                    ),
                    const SizedBox(height: 40),
                  ],
                ] else ...[
                  const SizedBox(height: 40),
                ],
                
                // Primary Action Button
                GestureDetector(
                  onTap: isLoading ? null : _submitAuth,
                  child: Container(
                    height: 55,
                    decoration: BoxDecoration(
                      color: neonGreen,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: neonGreen.withOpacity(0.4),
                          blurRadius: 15,
                          spreadRadius: 1,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Center(
                      child: isLoading 
                          ? const CircularProgressIndicator(color: Colors.black)
                          : Text(
                              isRecoveringPassword 
                                  ? 'SEND_RECOVERY_CODE' 
                                  : (isLogin ? 'INITIATE_LOGIN' : 'CREATE_PROFILE'),
                              style: GoogleFonts.orbitron(
                                color: Colors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                    ),
                  ),
                ),
                
                if (isRecoveringPassword) ...[
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        isRecoveringPassword = false;
                      });
                    },
                    child: Text(
                      'CANCEL / RETURN',
                      style: GoogleFonts.orbitron(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                ],
              ],
              
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
