import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/route_paths.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/widgets/home_dashboard_app_bar.dart';
import '../../../map_search/presentation/providers/location_provider.dart';
import '../../data/services/gemini_recipe_service.dart';
import '../../data/services/chat_history_service.dart';
import '../../data/services/received_food_service.dart';

class RecipeCopilotScreen extends ConsumerStatefulWidget {
  const RecipeCopilotScreen({super.key});

  @override
  ConsumerState<RecipeCopilotScreen> createState() =>
      _RecipeCopilotScreenState();
}

class _RecipeCopilotScreenState extends ConsumerState<RecipeCopilotScreen> {
  final _draft = TextEditingController();
  final _scroll = ScrollController();
  final _api = GeminiRecipeService();
  final _history = ChatHistoryService();
  final _foodService = ReceivedFoodService();
  final _messages = <ChatMessage>[];
  bool _sending = false;
  bool _historyLoaded = false;

  @override
  void initState() {
    super.initState();
    _history.load().then((messages) {
      if (mounted) {
        setState(() {
          _messages.addAll(messages);
          _historyLoaded = true;
        });
      }
    }).catchError((_) {
      if (mounted) setState(() => _historyLoaded = true);
    });
  }

  String _label(String vi, String en) =>
      Localizations.localeOf(context).languageCode == 'en' ? en : vi;

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    _api.close();
    super.dispose();
  }

  void _toLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  Future<void> _send() async {
    final prompt = _draft.text.trim();
    if (!_historyLoaded || _sending || prompt.isEmpty) return;
    if (prompt.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_label('Hãy rút gọn tin nhắn còn tối đa 1000 ký tự.',
              'Keep your message within 1000 characters.'))));
      return;
    }
    final language = Localizations.localeOf(context).languageCode;
    final history = _messages
        .where((message) => message.role != 'error')
        .toList()
        .reversed
        .take(12)
        .toList()
        .reversed
        .map((message) => {
              'role': message.role,
              'content': message.content.length > 3000
                  ? message.content.substring(0, 3000)
                  : message.content,
            })
        .toList();
    final userMessage =
        ChatMessage(role: 'user', content: prompt, createdAt: DateTime.now());
    setState(() {
      _sending = true;
      _messages.add(userMessage);
      _draft.clear();
    });
    _toLatest();
    try {
      final answer = await _api.sendMessage(
          message: prompt, history: history, languageCode: language);
      if (!mounted) return;
      setState(() => _messages.add(ChatMessage(
          role: 'assistant', content: answer, createdAt: DateTime.now())));
      try {
        await _history.save(_messages);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(_label('Chưa lưu được cuộc trò chuyện trên máy.',
                  'Could not save this conversation locally.'))));
        }
      }
    } catch (e) {
      if (!mounted) return;
      final error = e is GeminiRecipeException
          ? e.message
          : _label('Không kết nối được với trợ lý. Hãy thử lại.',
              'Could not reach the assistant. Please try again.');
      setState(() {
        _messages.remove(userMessage);
        _draft.text = prompt;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickFood() async {
    final foods = _foodService.getCompletedReceivedFoods();
    final selected = await showModalBottomSheet<String>(
        context: context,
        builder: (ctx) => SafeArea(
            child: FutureBuilder<List<Map<String, String>>>(
                future: foods,
                builder: (_, snapshot) {
                  if (snapshot.hasError) {
                    return ListTile(
                        title: Text(_label('Không tải được món đã nhận.',
                            'Could not load received food.')));
                  }
                  if (!snapshot.hasData) {
                    return const ListTile(title: LinearProgressIndicator());
                  }
                  if (snapshot.data!.isEmpty) {
                    return ListTile(
                        title: Text(_label('Bạn chưa có món đã nhận.',
                            'No received food yet.')));
                  }
                  return ListView(shrinkWrap: true, children: [
                    for (final food in snapshot.data!)
                      ListTile(
                          title: Text(food['name']!),
                          subtitle: Text(food['qty'] ?? ''),
                          onTap: () {
                            final text = [
                              food['name'],
                              food['qty'],
                              if ((food['allergens'] ?? '').isNotEmpty)
                                '${_label("Dị ứng", "Allergens")}: ${food["allergens"]}',
                              food['description']
                            ]
                                .whereType<String>()
                                .where((v) => v.isNotEmpty)
                                .join('; ');
                            Navigator.pop(ctx, text);
                          })
                  ]);
                })));
    if (mounted && selected != null) {
      final text =
          [_draft.text.trim(), selected].where((v) => v.isNotEmpty).join(', ');
      _draft.value = TextEditingValue(
          text: text, selection: TextSelection.collapsed(offset: text.length));
    }
  }

  Future<void> _clearConversation() async {
    setState(() => _messages.clear());
    await _history.save(_messages);
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final user = ref.watch(authStateProvider).user;
    final locationState = ref.watch(locationProvider);
    final accountLabel = user != null
        ? (user.displayName != null && user.displayName!.isNotEmpty
            ? user.displayName
            : (user.phoneNumber.isNotEmpty
                ? user.phoneNumber
                : (isEnglish ? 'Signed in' : 'Đã đăng nhập')))
        : (isEnglish ? 'Not signed in' : 'Chưa đăng nhập');
    final locationLabel = locationState.hasPosition
        ? accountLabel
        : (isEnglish
            ? 'Enable location to find food near you'
            : 'Bật định vị để tìm món gần bạn');

    const green = Color(0xFF006B2C);
    return Scaffold(
        backgroundColor: const Color(0xFFFAF8FF),
        bottomNavigationBar:
            AppBottomNavBar(items: _buildNavItems(), centerIndex: 2),
        body: SafeArea(
            bottom: false,
            child: Column(children: [
              HomeDashboardAppBar(
                locationLabel: locationLabel,
                onLocationTap: () => context.go(RoutePaths.mapSearch),
                onProfileTap: () => context.push(RoutePaths.profile),
                onSettingsTap: () => context.push(RoutePaths.settings),
                onHelpTap: () => showAboutDialog(
                  context: context,
                  applicationName: AppConstants.appName,
                  applicationVersion: '1.0.0',
                  children: [
                    AppText(
                      isEnglish
                          ? 'OptiMeal connects the community to share and receive food that is still safe to eat, helping reduce food waste.'
                          : 'OptiMeal kết nối cộng đồng để chia sẻ và nhận thực phẩm còn sử dụng được, góp phần giảm lãng phí thực phẩm.',
                    ),
                  ],
                ),
                onLogoutTap: () async {
                  await ref.read(authStateProvider.notifier).signOut();
                  if (context.mounted) context.go(RoutePaths.login);
                },
                displayName: user?.displayName,
                email: user?.email,
                phoneNumber: user?.phoneNumber,
                avatarUrl: user?.avatarUrl,
              ),
              Expanded(
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: Column(children: [
                            ListTile(
                                leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFE1F5E5),
                                    child: Icon(Icons.soup_kitchen_outlined,
                                        color: green)),
                                title: Text(
                                    _label('Trợ lý bếp', 'Kitchen assistant'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                trailing: IconButton(
                                    icon:
                                        const Icon(Icons.add_comment_outlined),
                                    tooltip: _label('Cuộc trò chuyện mới',
                                        'New conversation'),
                                    onPressed: _clearConversation)),
                            const Divider(height: 1),
                            Expanded(
                              child: _messages.isEmpty
                                  ? Center(
                                      child: Text(
                                          _label(
                                              'Hỏi về nguyên liệu, cách nấu hoặc an toàn thực phẩm.',
                                              'Ask about ingredients, cooking or food safety.'),
                                          textAlign: TextAlign.center))
                                  : ListView.builder(
                                      controller: _scroll,
                                      reverse: true,
                                      padding: const EdgeInsets.all(16),
                                      itemCount:
                                          _messages.length + (_sending ? 1 : 0),
                                      itemBuilder: (_, index) {
                                        if (_sending && index == 0) {
                                          return const Align(
                                            alignment: Alignment.centerLeft,
                                            child: Padding(
                                                padding: EdgeInsets.all(12),
                                                child:
                                                    CircularProgressIndicator(
                                                        strokeWidth: 2)),
                                          );
                                        }
                                        final offset = _sending ? 1 : 0;
                                        final message = _messages[
                                            _messages.length -
                                                1 -
                                                index +
                                                offset];
                                        final mine = message.role == 'user';
                                        return Align(
                                          alignment: mine
                                              ? Alignment.centerRight
                                              : Alignment.centerLeft,
                                          child: Container(
                                            constraints: const BoxConstraints(
                                                maxWidth: 560),
                                            margin: const EdgeInsets.only(
                                                bottom: 12),
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                                color:
                                                    mine ? green : Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(16)),
                                            child: SelectableText(
                                                message.content,
                                                style: TextStyle(
                                                    color: mine
                                                        ? Colors.white
                                                        : Colors.black87)),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 0, 12, 8),
                                child: Column(children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: _pickFood,
                                      icon:
                                          const Icon(Icons.add_circle_outline),
                                      label: Text(_label(
                                          'Món đã nhận', 'Received food')),
                                    ),
                                  ),
                                  Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                            child: TextField(
                                                controller: _draft,
                                                minLines: 1,
                                                maxLines: 3,
                                                textInputAction: TextInputAction
                                                    .send,
                                                onSubmitted: (_) => _send(),
                                                decoration: InputDecoration(
                                                    hintText: _label(
                                                        'Nhập nguyên liệu hoặc món ăn…',
                                                        'Enter ingredients or a dish…'),
                                                    isDense: true,
                                                    filled: true,
                                                    fillColor: Colors.white,
                                                    border: OutlineInputBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(
                                                                    20))))),
                                        const SizedBox(width: 8),
                                        ValueListenableBuilder<
                                                TextEditingValue>(
                                            valueListenable: _draft,
                                            builder: (_, v, child) =>
                                                IconButton.filled(
                                                    style: IconButton.styleFrom(
                                                        backgroundColor: green,
                                                        foregroundColor:
                                                            Colors.white),
                                                    tooltip:
                                                        _label('Gửi', 'Send'),
                                                    onPressed:
                                                        !_historyLoaded ||
                                                                _sending ||
                                                                v.text
                                                                    .trim()
                                                                    .isEmpty
                                                            ? null
                                                            : _send,
                                                    icon: const Icon(
                                                        Icons.arrow_upward))),
                                      ])
                                ])),
                          ])))),
            ])));
  }

  List<AppBottomNavItem> _buildNavItems() => [
        AppBottomNavItem(
          icon: Icons.eco_rounded,
          label: 'Home',
          onTap: () => context.go(RoutePaths.home),
        ),
        AppBottomNavItem(
          icon: Icons.near_me_rounded,
          label: 'Food Map',
          onTap: () => context.go(RoutePaths.mapSearch),
        ),
        AppBottomNavItem(
          icon: Icons.add,
          label: '',
          isCenter: true,
          onTap: () => context.push(RoutePaths.createListing),
        ),
        AppBottomNavItem(
          icon: Icons.auto_awesome_rounded,
          label: 'AI Copilot',
          isActive: true,
          onTap: () {},
        ),
        AppBottomNavItem(
          icon: Icons.person_outline_rounded,
          label: 'Profile',
          onTap: () => context.push(RoutePaths.profile),
        ),
      ];
}
