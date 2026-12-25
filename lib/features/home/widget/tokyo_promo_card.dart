import 'package:gap/gap.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:material_ui/material_ui.dart';

const _botUrl = 'https://t.me/TokyoVpnsBot';
const _channelUrl = 'https://t.me/TokyoVpns';

/// The Tokyo Vpn banner on the home page: the name, a link to the bot where configs are sold and a
/// link to the news channel.
class TokyoPromoCard extends StatelessWidget {
  const TokyoPromoCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [scheme.primaryContainer, scheme.surfaceContainerHigh],
          ),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ClipOval(child: Image.asset('assets/images/tokyo_logo.png', width: 38, height: 38)),
                  const Gap(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tokyo Vpn', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          'Premium VPN Solutions',
                          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Gap(12),
              const _PromoButton(
                emoji: '🤖',
                text: 'برای خرید کانفیگ V2Ray وارد ربات شوید!',
                hint: 'ضربه بزنید  ·  @TokyoVpnsBot',
                filled: true,
                url: _botUrl,
              ),
              const Gap(8),
              const _PromoButton(
                emoji: '📢',
                text: 'برای اطلاع‌رسانی از برنامه وارد کانال شوید!',
                hint: 'ضربه بزنید  ·  @TokyoVpns',
                filled: false,
                url: _channelUrl,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoButton extends StatelessWidget {
  const _PromoButton({
    required this.emoji,
    required this.text,
    required this.hint,
    required this.filled,
    required this.url,
  });

  final String emoji;
  final String text;
  final String hint;
  final bool filled;
  final String url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = filled ? scheme.onPrimary : scheme.onSurface;
    final sub = filled ? scheme.onPrimary.withValues(alpha: 0.8) : scheme.onSurfaceVariant;
    return Material(
      color: filled ? scheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      shape: filled
          ? null
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: scheme.outline.withValues(alpha: 0.6)),
            ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => UriUtils.tryLaunch(Uri.parse(url)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(text, style: textTheme.bodyMedium?.copyWith(color: fg, fontWeight: FontWeight.w600)),
                    const Gap(2),
                    Text(hint, style: textTheme.bodySmall?.copyWith(color: sub)),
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
