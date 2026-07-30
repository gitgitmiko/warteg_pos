import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/big_button.dart';
import '../../../core/widgets/responsive_frame.dart';
import '../../../shared/providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  String _pin = '';
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    if (_pin.length < 4) {
      setState(() => _error = 'PIN minimal 4 digit');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final user = await ref.read(authRepoProvider).loginWithPin(_pin);
    if (!mounted) return;
    if (user == null) {
      setState(() {
        _busy = false;
        _error = 'PIN salah';
        _pin = '';
      });
      return;
    }
    final session = ref.read(sessionProvider);
    session.setUser(user);
    final shift = await ref.read(shiftRepoProvider).currentOpenShift();
    session.setShift(shift);
    await ref.read(authRepoProvider).writeAudit(
          userId: user.id,
          userName: user.name,
          action: 'login',
        );
    setState(() => _busy = false);
    if (!mounted) return;
    if (shift == null) {
      context.go('/open-shift');
    } else {
      context.go('/home/dashboard');
    }
  }

  void _tap(String d) {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += d;
      _error = null;
    });
  }

  void _onKey(String d) {
    if (d == 'C') {
      setState(() => _pin = '');
    } else if (d == '⌫') {
      if (_pin.isNotEmpty) {
        setState(() => _pin = _pin.substring(0, _pin.length - 1));
      }
    } else {
      _tap(d);
    }
  }

  Widget _buildKeypad(double keyHeight) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['C', '0', '⌫'],
    ];

    return Column(
      children: [
        for (final row in rows)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  for (final key in row)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: _PinKey(
                          label: key,
                          height: keyHeight,
                          onTap: () => _onKey(key),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final compact = Responsive.height(context) < 680;
    final keypadHeight = Responsive.pinKeypadHeight(context);
    final keyHeight = Responsive.pinKeyHeight(context, keypadHeight);

    return Scaffold(
      body: ResponsiveFormFrame(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront_rounded, size: context.isExpandedLayout ? 72 : 60, color: cs.primary),
            const SizedBox(height: 8),
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text('Masuk dengan PIN Kasir', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(6, (i) {
                final filled = i < _pin.length;
                return Container(
                  width: 16,
                  height: 16,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? cs.primary : cs.outlineVariant,
                  ),
                );
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: cs.error, fontSize: 15)),
            ],
            const SizedBox(height: 12),
            SizedBox(height: keypadHeight, child: _buildKeypad(keyHeight)),
            const SizedBox(height: 12),
            BigButton(
              label: _busy ? 'Memeriksa...' : 'Masuk',
              onPressed: _busy ? null : _submit,
              icon: Icons.login,
            ),
            if (!compact) ...[
              const SizedBox(height: 8),
              Text(
                'Demo: Owner 1234 · Kasir 1111 · Supervisor 0000',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.label, required this.height, required this.onTap});

  final String label;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          textStyle: TextStyle(
            fontSize: context.isExpandedLayout ? 26 : 22,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(label),
      ),
    );
  }
}
