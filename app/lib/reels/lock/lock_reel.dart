import 'package:flutter/cupertino.dart';

import '../../shared/film_keyboard.dart';
import '../../shared/status_bar.dart';
import '../../shared/type.dart';
import 'password_lock.dart';

/// Choosing a password. A weak one breaks the lock, a strong one snaps it shut.
class LockReel extends StatefulWidget {
  const LockReel({super.key});
  @override
  State<LockReel> createState() => _LockReelState();
}

class _LockReelState extends State<LockReel> {
  final password = TextEditingController(), focus = FocusNode(), lock = GlobalKey<PasswordLockState>();
  bool weak = false, saved = false, hidden = false;

  @override
  void initState() {
    super.initState();
    password.addListener(() {
      if (password.text.isNotEmpty) weak = false;
      setState(() {});
    });
  }

  @override
  void dispose() {
    password.dispose();
    focus.dispose();
    super.dispose();
  }

  void _save() {
    if (isStrong(password.text)) {
      focus.unfocus();
      setState(() => saved = true);
    } else {
      lock.currentState!.breakOpen();
      setState(() => weak = true);
      password.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = password.text, strong = isStrong(p);
    final keyboard = saved ? 0.0 : (filming ? FilmKeyboard.height : MediaQuery.viewInsetsOf(context).bottom);
    final (head, color) = saved
        ? ('Locked. Nice one', _good)
        : weak
        ? ('Too easy to guess', const Color(0xFFD42A1B))
        : ('Choose a password', _ink);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      color: saved ? const Color(0xFFD6F6E1) : const Color(0xFFFFEBD9),
      child: Stack(
        children: [
          Positioned(
            left: 24,
            right: 24,
            top: 78,
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  reverseDuration: const Duration(milliseconds: 60),
                  child: Text(head, key: ValueKey(head), style: title(40, color)),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOutCubic,
                  child: SizedBox(height: saved ? 96 : 14, width: double.infinity),
                ),
                PasswordLock(key: lock, controller: password, size: 262),
                const SizedBox(height: 18),
                Container(
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: weak ? const Color(0xFFD42A1B) : (strong ? _good : const Color(0x33401400)),
                      width: 2.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoTextField(
                          controller: password,
                          focusNode: focus,
                          autofocus: true,
                          obscureText: hidden,
                          readOnly: saved,
                          decoration: null,
                          padding: const EdgeInsets.only(left: 20),
                          placeholder: 'Password',
                          placeholderStyle: body(22, const Color(0xFF8A7466)),
                          style: body(23, _ink, 600),
                          cursorColor: _ink,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.newPassword],
                          onSubmitted: (_) => _save(),
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => hidden = !hidden),
                        child: SizedBox(
                          width: 58,
                          height: 58,
                          child: Icon(
                            hidden ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                            color: _ink,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final (i, r) in passwordRules.indexed) ...[
                      if (i > 0) const SizedBox(width: 7),
                      Expanded(child: _rule(r.$1, r.$2(p))),
                    ],
                  ],
                ),
              ],
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeInOutCubic,
            left: 24,
            right: 24,
            bottom: keyboard + (keyboard > 0 ? 14 : 48),
            child: GestureDetector(
              onTap: saved ? null : _save,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: strong ? _good : _ink,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  saved ? 'Continue' : 'Save password',
                  style: body(20, const Color(0xFFFFFFFF), 700),
                ),
              ),
            ),
          ),
          if (filming) ...[
            AnimatedPositioned(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeInCubic,
              left: 0,
              right: 0,
              bottom: saved ? -FilmKeyboard.height : 0,
              child: FilmKeyboard(text: password),
            ),
            const Align(alignment: Alignment.topCenter, child: FilmStatusBar(_ink)),
          ],
        ],
      ),
    );
  }

  Widget _rule(String text, bool ok) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    height: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: ok ? _good : const Color(0x14401400),
      borderRadius: BorderRadius.circular(19),
    ),
    child: Text(text, style: body(15.5, ok ? const Color(0xFFFFFFFF) : const Color(0xFF6B4A38), 700)),
  );
}

const _ink = Color(0xFF2A1006), _good = Color(0xFF0C8A4E);
