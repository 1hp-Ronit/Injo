import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _githubUrl = 'https://github.com/1hp-Ronit';
  static const _repoUrl = 'https://github.com/1hp-Ronit/Injo';

  String _mascotAsset(Brightness brightness) => brightness == Brightness.dark
      ? 'assets/images/injo_mascot_dark.png'
      : 'assets/images/injo_mascot_light.png';

  Future<void> _openLink(
    BuildContext context, {
    required String label,
    required String url,
  }) async {
    final uri = Uri.parse(url);
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open browser — copied $label link')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final mascotAsset = _mascotAsset(palette.brightness);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 24, 4),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Back',
                    child: IconButton(
                      onPressed: () => context.pop(),
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: palette.textPrimary,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    'About',
                    style: AppTypography.rowTitle(palette.textPrimary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
                child: Column(
                  children: [
                    // Portrait with calm double hairline ring.
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: palette.divider,
                          width: 1.2,
                        ),
                      ),
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.surfaceElevated,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/dev_avatar.jpg',
                            width: 104,
                            height: 104,
                            fit: BoxFit.cover,
                            semanticLabel: 'Ronit Kumar profile photo',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Ronit Kumar',
                      style: AppTypography.displayPrompt(
                        palette.textPrimary,
                        fontSize: 32,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '@1hp-Ronit · Pune, Maharashtra',
                      style: AppTypography.timestamp(palette.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Flutter & AI/ML dev · Building intelligent mobile apps · CS @ AIT Pune',
                      textAlign: TextAlign.center,
                      style: AppTypography.onboardingBody(
                        palette.textSecondary,
                      ).copyWith(fontSize: 15, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _TraitChip(label: 'Offline-first', palette: palette),
                        _TraitChip(label: 'No accounts', palette: palette),
                        _TraitChip(label: 'Free & open', palette: palette),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _LinkCard(
                      icon: Icons.person_outline_rounded,
                      title: 'GitHub',
                      subtitle: 'github.com/1hp-Ronit',
                      palette: palette,
                      onTap: () => _openLink(
                        context,
                        label: 'GitHub',
                        url: _githubUrl,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _LinkCard(
                      icon: Icons.code_rounded,
                      title: 'Source code',
                      subtitle: 'github.com/1hp-Ronit/Injo',
                      palette: palette,
                      onTap: () => _openLink(
                        context,
                        label: 'repository',
                        url: _repoUrl,
                      ),
                    ),
                    const SizedBox(height: 40),
                    Divider(height: 1, thickness: 1, color: palette.divider),
                    const SizedBox(height: 24),
                    Opacity(
                      opacity: 0.9,
                      child: Image.asset(
                        mascotAsset,
                        width: 44,
                        height: 44,
                        filterQuality: FilterQuality.medium,
                        semanticLabel: 'Injo mascot',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Injo 1.2.0',
                      style: AppTypography.rowTitle(palette.textPrimary)
                          .copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Quiet check-in journaling · Local & private',
                      style: AppTypography.helper(palette.textSecondary)
                          .copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TraitChip extends StatelessWidget {
  const _TraitChip({
    required this.label,
    required this.palette,
  });

  final String label;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.divider, width: 1),
      ),
      child: Text(
        label,
        style: AppTypography.helper(palette.textSecondary).copyWith(
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final InjoPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: 'Open $title',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: palette.surfaceElevated.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.divider, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.background,
                  border: Border.all(color: palette.divider, width: 1),
                ),
                child: Icon(icon, size: 19, color: palette.textPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.rowTitle(palette.textPrimary)
                          .copyWith(fontSize: 15.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.helper(palette.accent)
                          .copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.open_in_new_rounded,
                size: 16,
                color: palette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
