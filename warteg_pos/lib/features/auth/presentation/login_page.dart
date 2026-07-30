import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/big_button.dart';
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
    if (_pin.length >= 4) {
      // auto attempt optional — keep manual Masuk for seniors
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(),
                  Icon(Icons.storefront_rounded, size: 72, color: cs.primary),
                  const SizedBox(height: 12),
                  Text(AppConstants.appName,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('Masuk dengan PIN Kasir', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(6, (i) {
                      final filled = i < _pin.length;
                      return Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled ? cs.primary : cs.outlineVariant,
                        ),
                      );
                    }),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: cs.error, fontSize: 16)),
                  ],
                  const SizedBox(height: 24),
                  Expanded(
                    flex: 3,
                    child: GridView.count(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: [
                        for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '⌫'])
                          _PinKey(
                            label: d,
                            onTap: () {
                              if (d == 'C') {
                                setState(() => _pin = '');
                              } else if (d == '⌫') {
                                if (_pin.isNotEmpty) {
                                  setState(() => _pin = _pin.substring(0, _pin.length - 1));
                                }
                              } else {
                                _tap(d);
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                  BigButton(
                    label: _busy ? 'Memeriksa...' : 'Masuk',
                    onPressed: _busy ? null : _submit,
                    icon: Icons.login,
                  ),
                  const SizedBox(height: 8),
                  Text('Demo: Owner 1234 · Kasir 1111 · Supervisor 0000',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppConstants.minTouchTarget + 16,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(label),
      ),
    );
  }
}
