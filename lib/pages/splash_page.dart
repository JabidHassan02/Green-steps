//splash_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/auth');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 240,
            maxHeight: 240,
          ),
          child: SvgPicture.network(
            'https://efg73hxkkpa.exactdn.com/wp-content/uploads/2023/08/Greensteps_Logo.svg',
            fit: BoxFit.contain,
            placeholderBuilder: (context) => const SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            semanticsLabel: 'GreenSteps Logo',
          ),
        ),
      ),
      backgroundColor: Colors.white,
    );
  }
}
