import 'package:flutter/material.dart';
import '../../core/config/supabase_client.dart';
import '../../core/theme/app_theme.dart';

class LiveChatScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  final String roomId;
  const LiveChatScreen({super.key, required this.order, required this.roomId});
  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  final input = TextEditingController();
  final _scrollController = ScrollController();
  Future<void> _send() async {
    final text = input.text.trim();
    if (text.isEmpty) return;
    final user = supabase.auth.currentUser;
    if (user == null) return;
    input.clear();
    await supabase.from('chat_messages').insert({
      'room_id': widget.roomId,
      'sender_id': user.id,
      'sender_role': 'CUSTOMER',
      'message': text,
      'message_type': 'TEXT'
    });
  }

  Future<void> _acceptFee(Map<String, dynamic> message) async {
    final fee = (message['quoted_fee'] as num?)?.toInt();
    if (fee == null) return;
    await supabase.from('orders').update({
      'agreed_fee': fee,
      'is_fee_accepted': true,
      'status': 'CONFIRMED'
    }).eq('id', widget.order['id']);
    await supabase.from('chat_messages').insert({
      'room_id': widget.roomId,
      'sender_id': supabase.auth.currentUser?.id,
      'sender_role': 'SYSTEM',
      'message': 'Pelanggan menyetujui ongkos Rp $fee.',
      'message_type': 'SYSTEM'
    });
  }

  @override
  void dispose() {
    input.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Chat pesanan'), actions: [
          StreamBuilder<List<Map<String, dynamic>>>(
              stream: supabase
                  .from('orders')
                  .stream(primaryKey: ['id']).eq('id', widget.order['id']),
              builder: (context, snapshot) => Center(
                  child: Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 6),
                        decoration: BoxDecoration(
                            color: AppColors.tosca,
                            borderRadius: BorderRadius.circular(30)),
                        child: Text(
                          (snapshot.data?.firstOrNull?['status']?.toString() ??
                                  widget.order['status']?.toString() ??
                                  '')
                              .replaceAll('_', ' '),
                          style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppColors.deepTeal),
                        ),
                      )))),
        ]),
        body: Column(children: [
          StreamBuilder<List<Map<String, dynamic>>>(
              stream: supabase
                  .from('orders')
                  .stream(primaryKey: ['id']).eq('id', widget.order['id']),
              builder: (context, snapshot) {
                final order = snapshot.data?.firstOrNull ?? widget.order;
                return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              order['service_type']
                                      ?.toString()
                                      .replaceAll('_', ' ') ??
                                  'Pesanan',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dark)),
                          const SizedBox(height: 4),
                          Text(
                              order['pickup_address']?.toString() ??
                                  'Alamat penjemputan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 10)),
                          if (order['status'] == 'ON_PROGRESS') ...[
                            const SizedBox(height: 7),
                            const Text('Driver sedang menjalankan pesanan.',
                                style: TextStyle(
                                    color: AppColors.teal, fontSize: 10)),
                          ],
                        ]));
              }),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: supabase
                    .from('chat_messages')
                    .stream(primaryKey: ['id'])
                    .eq('room_id', widget.roomId)
                    .order('created_at', ascending: true),
                builder: (context, snapshot) {
                  final messages = snapshot.data ?? [];
                  if (snapshot.hasError) {
                    return Center(
                        child: Text('Chat gagal dimuat: ${snapshot.error}'));
                  }
                  if (messages.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _scrollController.hasClients) {
                        _scrollController
                            .jumpTo(_scrollController.position.maxScrollExtent);
                      }
                    });
                  }
                  return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: messages.length,
                      itemBuilder: (context, i) {
                        final m = messages[i];
                        final role = m['sender_role'] ?? 'SYSTEM';
                        if (role == 'SYSTEM') {
                          return Center(
                              child: Padding(
                                  padding: const EdgeInsets.all(9),
                                  child: Text(m['message'] ?? '',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 10))));
                        }
                        if (m['message_type'] == 'PRICE_QUOTE') {
                          final fee = (m['quoted_fee'] as num?)?.toInt() ?? 0;
                          return Card(
                              color: const Color(0xFFFFFBE8),
                              child: Padding(
                                  padding: const EdgeInsets.all(15),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('PENAWARAN ONGKOS',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.deepTeal,
                                                fontSize: 10)),
                                        Text('Rp ${fee.toString()} ',
                                            style: const TextStyle(
                                                fontSize: 25,
                                                fontWeight: FontWeight.w900)),
                                        Text(m['message'] ?? ''),
                                        ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.yellow,
                                                foregroundColor:
                                                    const Color(0xFF004D4A)),
                                            onPressed: () => _acceptFee(m),
                                            child:
                                                const Text('Setujui Ongkos')),
                                      ])));
                        }
                        final mine = role == 'CUSTOMER';
                        return Align(
                            alignment: mine
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(12),
                              constraints: const BoxConstraints(maxWidth: 290),
                              decoration: BoxDecoration(
                                color: mine ? AppColors.teal : Colors.white,
                                border: mine
                                    ? null
                                    : Border.all(color: AppColors.line),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(role,
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: mine
                                                ? Colors.white70
                                                : AppColors.teal)),
                                    Text(m['message'] ?? '',
                                        style: TextStyle(
                                            color: mine
                                                ? Colors.white
                                                : AppColors.dark)),
                                  ]),
                            ));
                      });
                }),
          ),
          SafeArea(
              child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(children: [
                    Expanded(
                        child: TextField(
                            controller: input,
                            decoration: const InputDecoration(
                                hintText: 'Tulis pesan...'))),
                    const SizedBox(width: 8),
                    IconButton.filled(
                        onPressed: _send,
                        icon: const Icon(Icons.send),
                        style: IconButton.styleFrom(
                            backgroundColor: AppColors.teal)),
                  ]))),
        ]),
      );
}
