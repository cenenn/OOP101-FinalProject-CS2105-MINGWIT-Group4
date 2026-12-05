import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fish_school.dart';
import 'store.dart';
import 'ui.dart';
import 'home.dart';
import 'push.dart';
import 'intro.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final d = CoastStore(await SharedPreferences.getInstance());
  runApp(Mingwit(d));
  unawaited(
    CoastPush.init().catchError((Object e) {
      debugPrint('Push unavailable: ${e.runtimeType}');
    }),
  );
}

class Mingwit extends StatefulWidget {
  final CoastStore d;
  const Mingwit(this.d, {super.key});
  @override
  State<Mingwit> createState() => _MingwitState();
}

class _MingwitState extends State<Mingwit> {
  bool _animationDone = false, _sessionReady = false;
  bool _wasSigned = false;
  String? _startupError;
  GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.d.addListener(_sessionChanged);
    unawaited(_checkSession());
  }

  void _sessionChanged() {
    if (_wasSigned != widget.d.signed) {
      _wasSigned = widget.d.signed;
      // Drop any detail routes on logout/expiry. Back cannot reveal private
      // screens, a previous login form, or the intro.
      if (_animationDone && _sessionReady && mounted) {
        setState(() => _navigatorKey = GlobalKey<NavigatorState>());
      }
    }
  }

  Future<void> _checkSession() async {
    setState(() {
      _startupError = null;
      _sessionReady = false;
    });
    try {
      await widget.d.init();
      if (mounted) setState(() => _sessionReady = true);
    } catch (_) {
      if (mounted)
        setState(
          () => _startupError =
              'We couldn’t verify your session. Check your connection and try again.',
        );
    }
  }

  @override
  void dispose() {
    widget.d.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: widget.d,
    builder: (c, _) => MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'MINGWIT',
      supportedLocales: const [Locale('fil'), Locale('en')],
      locale: Locale(widget.d.en ? 'en' : 'fil'),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'DM Sans',
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: palm,
          primary: palm,
          surface: cream,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          foregroundColor: ink,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: palm,
            foregroundColor: Colors.white,
          ),
        ),
      ),
      // Fade the introductory screen into the appropriate destination.
      // This doesn't add a startup delay: the intro still waits for d.init().
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 550),
        reverseDuration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeInOutCubic,
        switchOutCurve: Curves.easeInOutCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.018),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: !_animationDone || !_sessionReady
            ? KeyedSubtree(
                key: const ValueKey('launch'),
                child: LaunchIntro(
                  onComplete: () => setState(() => _animationDone = true),
                  waiting:
                      _animationDone && !_sessionReady && _startupError == null,
                  error: _animationDone ? _startupError : null,
                  onRetry: _checkSession,
                ),
              )
            : widget.d.signed
            ? KeyedSubtree(
                key: const ValueKey('authenticated'),
                child: Home(widget.d),
              )
            : KeyedSubtree(
                key: const ValueKey('welcome'),
                child: Welcome(widget.d),
              ),
      ),
    ),
  );
}

class Welcome extends StatefulWidget {
  final CoastStore d;

  const Welcome(this.d, {super.key});

  @override
  State<Welcome> createState() => _WelcomeState();
}

const List<String> _batangasMunicipalities = [
  'Agoncillo',
  'Alitagtag',
  'Balayan',
  'Balete',
  'Batangas City',
  'Bauan',
  'Calaca',
  'Calatagan',
  'Cuenca',
  'Ibaan',
  'Laurel',
  'Lemery',
  'Lian',
  'Lipa City',
  'Lobo',
  'Mabini',
  'Malvar',
  'Mataasnakahoy',
  'Nasugbu',
  'Padre Garcia',
  'Rosario',
  'San Jose',
  'San Juan',
  'San Luis',
  'San Nicolas',
  'San Pascual',
  'Santa Teresita',
  'Santo Tomas',
  'Taal',
  'Talisay',
  'Tanauan City',
  'Taysan',
  'Tingloy',
  'Tuy',
];

class SheetCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final depth = (size.width * 0.15).clamp(0.0, 64.0).toDouble();
    path.moveTo(0, 0);
    path.cubicTo(
      size.width * 0.10,
      depth * 0.65,
      size.width * 0.20,
      depth,
      size.width * 0.30,
      depth,
    );
    path.lineTo(size.width * 0.84, depth);
    path.quadraticBezierTo(size.width * 0.97, depth, size.width, depth * 1.8);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class _WelcomeState extends State<Welcome> {
  final mail = TextEditingController();
  final pass = TextEditingController();
  final confirmPass = TextEditingController();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final barangay = TextEditingController();
  String? selectedMunicipality;

  bool register = false, working = false;
  bool showPass = false, showConfirmPass = false;
  String error = '';
  CoastStore get d => widget.d;

  @override
  void dispose() {
    mail.dispose();
    pass.dispose();
    confirmPass.dispose();
    firstName.dispose();
    lastName.dispose();
    barangay.dispose();
    super.dispose();
  }

  Future<void> enter() async {
    if (register) {
      if (pass.text != confirmPass.text) {
        setState(
          () => error = d.t(
            'Hindi magkatugma ang password',
            'Passwords do not match',
          ),
        );
        return;
      }
      if (pass.text.length < 10) {
        setState(
          () => error = d.t(
            'Hindi bababa sa 10 karakter ang password',
            'Password must be at least 10 characters',
          ),
        );
        return;
      }
    }
    setState(() {
      working = true;
      error = '';
    });
    try {
      await d.enter(
        mail.text,
        pass.text,
        register: register,
        firstName: firstName.text,
        lastName: lastName.text,
        municipality: selectedMunicipality,
        barangay: barangay.text,
      );
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Widget _buildLabel(String labelText) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Text(
        labelText.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xff272824),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  static const _pillDecoration = ShapeDecoration(
    color: Color(0xfffff9f3),
    shape: StadiumBorder(),
  );

  double get _fieldHeight =>
      (register ? 36.0 : 42.0) +
      (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(
        0.0,
        double.infinity,
      );

  Widget _buildPillField({
    required TextEditingController controller,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
  }) {
    return Container(
      height: _fieldHeight,
      decoration: _pillDecoration,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscureText,
              keyboardType: keyboardType,
              textAlign: TextAlign.left,
              textAlignVertical: TextAlignVertical.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: Color(0xff272824),
              ),
              decoration: const InputDecoration(
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          if (suffixIcon != null) SizedBox(width: 40, child: suffixIcon),
        ],
      ),
    );
  }

  Widget _buildPillDropdown({
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: _fieldHeight,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: _pillDecoration,
      alignment: Alignment.center,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: Color(0xff272824),
            size: 20,
          ),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xff272824),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  void _selectForm(bool signUp) {
    if (working || register == signUp) return;
    FocusScope.of(context).unfocus();
    setState(() {
      register = signUp;
      showPass = false;
      showConfirmPass = false;
      error = '';
    });
  }

  Widget _buildFormTab(String label, {required bool signUp}) {
    final selected = register == signUp;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: ElevatedButton(
          onPressed: working ? null : () => _selectForm(signUp),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 44),
            backgroundColor: selected
                ? const Color(0xff2e4928)
                : const Color(0xffc9cfa3),
            foregroundColor: Colors.white,
            elevation: 3,
            shape: const StadiumBorder(),
          ),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleBar() {
    return Row(
      children: [
        _buildFormTab('SIGN UP', signUp: true),
        const SizedBox(width: 14),
        _buildFormTab('LOGIN', signUp: false),
      ],
    );
  }

  Widget _buildActionButton() {
    final label = register
        ? d.t('CREATE ACCOUNT', 'CREATE ACCOUNT')
        : d.t('LOG IN', 'LOG IN');
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: working ? null : () => enter(),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xff7ca1d9),
          foregroundColor: Colors.white,
          elevation: 4,
          shadowColor: const Color(0x667ca1d9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: working
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
      ),
    );
  }

  Widget _buildFooterLink() {
    final prefix = register ? 'ALREADY HAVE AN ACCOUNT? ' : 'NEW TO MINGWIT? ';
    final action = register ? d.t('LOGIN', 'LOGIN') : d.t('SIGN UP', 'SIGN UP');

    return Center(
      child: GestureDetector(
        onTap: working ? null : () => _selectForm(!register),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xff284424),
              letterSpacing: 0.5,
            ),
            children: [
              TextSpan(text: prefix),
              TextSpan(
                text: action,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForgotPassword() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () {
          notice(
            context,
            d.t(
              'Kumuha ng tulong sa password sa admin',
              'Contact admin to reset password',
            ),
          );
        },
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          d.t('FORGOT PASSWORD?', 'FORGOT PASSWORD?'),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xff284424),
            decoration: TextDecoration.underline,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    const charcoal = Color(0xff272824);
    const creamBg = Color(0xfff6e8d9);
    final width = MediaQuery.sizeOf(c).width;
    final sideInset = (width * 0.087).clamp(16.0, 40.0).toDouble();
    final curveDepth = (width * 0.15).clamp(0.0, 64.0).toDouble();

    return Scaffold(
      backgroundColor: charcoal,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
              child: Row(
                children: [
                  Image.asset('assets/mascot.png', width: 32),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'MINGWIT',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => d.language(!d.en),
                    child: Text(
                      d.en ? 'Filipino' : 'English',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(flex: 3, child: const FishSchool()),
            Expanded(
              flex: 5,
              child: ClipPath(
                clipper: SheetCurveClipper(),
                child: Container(
                  color: creamBg,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      sideInset,
                      curveDepth + 24,
                      sideInset,
                      28 + MediaQuery.paddingOf(c).bottom,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildToggleBar(),
                            const SizedBox(height: 20),
                            if (register) ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel(
                                          d.t('First Name', 'FIRST NAME'),
                                        ),
                                        _buildPillField(controller: firstName),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel(
                                          d.t('Last Name', 'LAST NAME'),
                                        ),
                                        _buildPillField(controller: lastName),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildLabel(
                                d.t('Email Address', 'EMAIL ADDRESS'),
                              ),
                              _buildPillField(
                                controller: mail,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel(
                                          d.t(
                                            'Municipality/City (Batangas)',
                                            'MUNICIPALITY/CITY (BATANGAS)',
                                          ),
                                        ),
                                        _buildPillDropdown(
                                          value: selectedMunicipality,
                                          items: _batangasMunicipalities,
                                          onChanged: (val) => setState(
                                            () => selectedMunicipality = val,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel(
                                          d.t(
                                            'Barangay (Optional)',
                                            'BARANGAY (OPTIONAL)',
                                          ),
                                        ),
                                        _buildPillField(controller: barangay),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel(
                                          d.t('Password', 'PASSWORD'),
                                        ),
                                        _buildPillField(
                                          controller: pass,
                                          obscureText: !showPass,
                                          suffixIcon: IconButton(
                                            onPressed: () => setState(
                                              () => showPass = !showPass,
                                            ),
                                            icon: Icon(
                                              showPass
                                                  ? Icons.visibility_outlined
                                                  : Icons
                                                        .visibility_off_outlined,
                                              size: 18,
                                              color: const Color(0xff272824),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel(
                                          d.t(
                                            'Confirm Password',
                                            'CONFIRM PASSWORD',
                                          ),
                                        ),
                                        _buildPillField(
                                          controller: confirmPass,
                                          obscureText: !showConfirmPass,
                                          suffixIcon: IconButton(
                                            onPressed: () => setState(
                                              () => showConfirmPass =
                                                  !showConfirmPass,
                                            ),
                                            icon: Icon(
                                              showConfirmPass
                                                  ? Icons.visibility_outlined
                                                  : Icons
                                                        .visibility_off_outlined,
                                              size: 18,
                                              color: const Color(0xff272824),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              _buildLabel(
                                d.t('Email Address', 'EMAIL ADDRESS'),
                              ),
                              _buildPillField(
                                controller: mail,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 18),
                              _buildLabel(d.t('Password', 'PASSWORD')),
                              _buildPillField(
                                controller: pass,
                                obscureText: !showPass,
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => showPass = !showPass),
                                  icon: Icon(
                                    showPass
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                    color: const Color(0xff272824),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              _buildForgotPassword(),
                            ],
                            SizedBox(height: register ? 20 : 34),
                            FractionallySizedBox(
                              widthFactor: 0.82,
                              child: _buildActionButton(),
                            ),
                            const SizedBox(height: 16),
                            _buildFooterLink(),
                            if (error.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                error,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (true) ...[
                              const SizedBox(height: 16),
                              const Divider(color: Color(0x22000000)),
                              Center(
                                child: TextButton(
                                  onPressed: working
                                      ? null
                                      : () => d.enterDemo(reviewer: true),
                                  child: Text(
                                    d.t(
                                      'Subukan bilang tagasuri',
                                      'Try as Admin (Demo)',
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xff284424),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
