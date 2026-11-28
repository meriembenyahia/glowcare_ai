import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/localization/app_strings.dart';
import '../../core/services/ai_service.dart';
import '../../core/theme/widgets/app_colors.dart';
import '../../core/utils/text_format.dart';
import '../auth/auth_provider.dart';
import '../auth/login_screen.dart';
import '../dashboard/dashboard_data.dart';
import '../ingredients/ingredient_checker_screen.dart'
    show ChatMessage, kGreetingMessage;
import '../orders/orders_provider.dart';
import '../seller/reviews_provider.dart';
import '../shop/product.dart';
import '../shop/product_provider.dart';
import 'ai_settings_dialog.dart';

/// Beauty Lab chat. Customer mode is a skincare advisor; merchant mode is a
/// store operations assistant that answers from live sales/order data and
/// never slips into customer skincare advice.
class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({
    super.key,
    this.merchant = false,
    this.embedded = false,
  });

  /// Merchant assistant mode (seller dashboard).
  final bool merchant;

  /// Render inside the merchant console page instead of a full route.
  final bool embedded;

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

const String kMerchantGreetingMessage =
    'Hello! 👋 I am your GlowCare merchant assistant. Ask me about sales, '
    'orders, best sellers, reviews, customers, pricing or marketing — I answer '
    'from your live store data.';

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final List<ChatMessage> _messages;
  bool _isTyping = false;
  bool _hasKey = false;

  static const _quickPromptKeys = <String>[
    'Can I mix Retinol with Vitamin C?',
    'Best serum for dark spots & glow?',
    'Safe ingredients for sensitive skin?',
    'روتين حب الشباب والبشرة الدهنية؟',
  ];

  static const _merchantPromptKeys = <String>[
    'How are my sales today?',
    'Which products sell best?',
    'How many pending orders?',
    'Give me a marketing tip',
  ];

  @override
  void initState() {
    super.initState();
    _hasKey = AiService.instance.hasKey;
    _messages = [
      ChatMessage(
        text: '',
        isUser: false,
        time: DateTime.now(),
        translationKey:
            widget.merchant ? kMerchantGreetingMessage : kGreetingMessage,
      ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<String> _quickPrompts(AppStrings s) => (widget.merchant
          ? _merchantPromptKeys
          : _quickPromptKeys)
      .map((key) => s.t(key))
      .toList();

  Map<String, dynamic> _storeStats(List<Product> catalog) {
    final orders = ref.read(ordersProvider);
    final reviews = ref.read(reviewsProvider);
    final now = DateTime.now();

    final statusCounts = <String, int>{};
    for (final order in orders) {
      statusCounts[order.status] = (statusCounts[order.status] ?? 0) + 1;
    }
    final customers = orders
        .map((o) => o.phone.trim())
        .where((p) => p.isNotEmpty)
        .toSet()
        .length;
    final avgPrice = catalog.isEmpty
        ? 0.0
        : catalog.map((p) => p.price).reduce((a, b) => a + b) / catalog.length;
    final avgRating = reviews.isEmpty
        ? 0.0
        : reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;

    return {
      'totalRevenue': DashboardData.revenue(orders),
      'monthRevenue': DashboardData.monthlyRevenue(orders, now.year)[now.month - 1],
      'ordersTotal': orders.length,
      'statusCounts': statusCounts,
      'paymentCounts': DashboardData.paymentCounts(orders),
      'productsTotal': catalog.length,
      'avgPrice': avgPrice,
      'topProducts': DashboardData.trendingItems(orders, catalog)
          .map((t) => {'name': t.name, 'units': t.units, 'revenue': t.revenue})
          .toList(),
      'reviewsTotal': reviews.length,
      'avgRating': double.parse(avgRating.toStringAsFixed(1)),
      'customers': customers,
    };
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _openSettings() async {
    if (ref.read(authProvider) == AuthStatus.guest) {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }
    await AiSettingsDialog.show(context);
    if (!mounted) return;
    setState(() => _hasKey = AiService.instance.hasKey);
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _isTyping) return;

    final s = AppStrings.of(context);
    final localeCode = s.languageCode;
    final history = <Map<String, String>>[];
    final recent = _messages.where((m) => m.translationKey == null).toList();
    final start = recent.length > 6 ? recent.length - 6 : 0;
    for (var i = start; i < recent.length; i++) {
      history.add({
        'role': recent[i].isUser ? 'user' : 'assistant',
        'content': recent[i].text,
      });
    }

    final catalog = ref.read(productsProvider).value ?? const <Product>[];

    setState(() {
      _controller.clear();
      _messages.add(
        ChatMessage(text: text, isUser: true, time: DateTime.now()),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    String reply;
    try {
      reply = widget.merchant
          ? await AiService.instance.askMerchantAi(
              userMessage: text,
              conversationHistory: history,
              storeStats: _storeStats(catalog),
              localeCode: localeCode,
            )
          : await AiService.instance.askAi(
              userMessage: text,
              conversationHistory: history,
              catalog: catalog,
              localeCode: localeCode,
            );
    } catch (error) {
      reply = s.tf('Could not generate AI report: {error}', {
        'error': error.toString(),
      });
    }

    if (!mounted) return;
    setState(() {
      _isTyping = false;
      _messages.add(
        ChatMessage(text: reply, isUser: false, time: DateTime.now()),
      );
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final s = AppStrings.of(context);
    final isGuest = ref.watch(authProvider) == AuthStatus.guest;

    final chat = Column(
      children: [
        if (!_hasKey)
          InkWell(
            onTap: _openSettings,
            child: Container(
              width: double.infinity,
              color: colors.primary.withValues(alpha: 0.09),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 9,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 15,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isGuest
                          ? s.t('Sign in to connect a live AI provider')
                          : s.t(
                              'AI chat is running in Smart Local Mode. Tap to connect ChatGPT or Gemini.',
                            ),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 15),
                ],
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            itemCount: _messages.length + (_isTyping ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == _messages.length) {
                return _typingIndicator(colors, s);
              }
              return _bubble(_messages[index], colors, s);
            },
          ),
        ),
        if (_messages.length <= 3)
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _quickPrompts(s).length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final prompt = _quickPrompts(s)[index];
                return ActionChip(
                  label: Text(
                    prompt,
                    style: GoogleFonts.poppins(fontSize: 10),
                  ),
                  onPressed: () => _send(prompt),
                  backgroundColor: colors.cardBackground,
                  side: BorderSide(
                    color: colors.primary.withValues(alpha: 0.2),
                  ),
                );
              },
            ),
          ),
        _inputBar(colors, s),
      ],
    );

    if (widget.embedded) {
      return Container(color: colors.background, child: chat);
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        titleSpacing: 4,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.auto_awesome, color: colors.primary, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.merchant
                        ? s.t('Merchant AI Assistant')
                        : s.t('GlowCare AI Assistant'),
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.text,
                    ),
                  ),
                  Text(
                    widget.merchant
                        ? s.t('Your store companion')
                        : s.t('Your skincare companion'),
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: colors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.t('AI Advisor Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: SafeArea(child: chat),
    );
  }

  Widget _typingIndicator(AppThemeColors colors, AppStrings s) => Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.primary.withValues(alpha: 0.12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  s.t('Thinking...'),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: colors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _bubble(ChatMessage message, AppThemeColors colors, AppStrings s) {
    final text = message.translationKey != null
        ? s.t(message.translationKey!)
        : (message.isUser ? message.text : stripMarkdown(message.text));
    final time = '${message.time.hour.toString().padLeft(2, '0')}:'
        '${message.time.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: message.isUser ? colors.primary : colors.cardBackground,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(message.isUser ? 16 : 4),
              bottomRight: Radius.circular(message.isUser ? 4 : 16),
            ),
            border: message.isUser
                ? null
                : Border.all(color: colors.primary.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  height: 1.45,
                  color: message.isUser ? Colors.white : colors.text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                time,
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  color: message.isUser
                      ? Colors.white70
                      : colors.mutedText.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputBar(AppThemeColors colors, AppStrings s) => Container(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          border: Border(
            top: BorderSide(color: colors.primary.withValues(alpha: 0.12)),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                onSubmitted: _send,
                decoration: InputDecoration(
                  hintText: widget.merchant
                      ? s.t('Ask about sales, orders, products or marketing...')
                      : s.t(
                          'Ask me anything about skincare, ingredients or products...',
                        ),
                  filled: true,
                  fillColor: colors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: _isTyping ? null : () => _send(_controller.text),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.send_rounded,
                  color: colors.cardBackground,
                  size: 19,
                ),
              ),
            ),
          ],
        ),
      );
}
