import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../root/bottom_nav_screen.dart';

class AppLockScreen extends StatefulWidget {
  final String correctPin;
  final bool isSetup;

  const AppLockScreen({super.key, required this.correctPin, this.isSetup = false});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String _entered = '';
  String? _error;
  String? _firstPin; // used during setup confirmation

  void _onKey(String digit) {
    if (_entered.length >= 4) return;
    setState(() {
      _entered += digit;
      _error = null;
    });
    if (_entered.length == 4) _verify();
  }

  void _onDelete() {
    if (_entered.isEmpty) return;
    setState(() => _entered = _entered.substring(0, _entered.length - 1));
  }

  void _verify() {
    if (widget.isSetup) {
      if (_firstPin == null) {
        setState(() {
          _firstPin = _entered;
          _entered = '';
        });
        return;
      }
      if (_entered == _firstPin) {
        Navigator.pop(context, _entered);
      } else {
        setState(() {
          _error = 'PINs do not match. Try again.';
          _entered = '';
          _firstPin = null;
        });
      }
    } else {
      if (_entered == widget.correctPin) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const BottomNavScreen()),
        );
      } else {
        setState(() {
          _error = 'Incorrect PIN. Try again.';
          _entered = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = widget.isSetup
        ? (_firstPin == null ? 'Set PIN' : 'Confirm PIN')
        : 'Enter PIN';
    final subtitle = widget.isSetup
        ? (_firstPin == null ? 'Choose a 4-digit PIN' : 'Re-enter your PIN to confirm')
        : 'Enter your 4-digit PIN to unlock';

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_rounded, size: 48, color: AppColors.primary),
              ),
              const SizedBox(height: 24),
              Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
              const SizedBox(height: 40),

              // PIN dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final filled = i < _entered.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? AppColors.primary : Colors.transparent,
                      border: Border.all(
                        color: filled ? AppColors.primary : AppColors.textSecondary,
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),

              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
              ],

              const SizedBox(height: 40),

              // Keypad
              SizedBox(
                width: 280,
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    ...['1','2','3','4','5','6','7','8','9'].map((d) => _KeyButton(label: d, onTap: () => _onKey(d))),
                    const SizedBox(),
                    _KeyButton(label: '0', onTap: () => _onKey('0')),
                    _KeyButton(
                      icon: Icons.backspace_outlined,
                      onTap: _onDelete,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  const _KeyButton({this.label, this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.bgCardDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: label != null
              ? Text(label!, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600))
              : Icon(icon, size: 22, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
