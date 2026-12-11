import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/config/supabase_client.dart';
import '../../core/theme/app_theme.dart';
import '../chat/live_chat_screen.dart';
import '../location_picker_screen.dart';

String _newSubmissionToken() {
  final random = math.Random.secure();
  return List<int>.generate(16, (_) => random.nextInt(256))
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
}

class OrderFormScreen extends StatefulWidget {
  final String serviceType;
  final String serviceName;
  const OrderFormScreen(
      {super.key, required this.serviceType, required this.serviceName});
  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final pickup = TextEditingController();
  final destination = TextEditingController();
  final notes = TextEditingController();
  final _submissionToken = _newSubmissionToken();
  DateTime? scheduledAt;
  LatLng? pickupLocation;
  LatLng? destinationLocation;
  bool saving = false;

  IconData get _serviceIcon => switch (widget.serviceType) {
        'JUJUG_PENUMPANG' => Icons.two_wheeler,
        'JUJUG_PESANAN' => Icons.restaurant,
        'JUJUG_PAKETAN' => Icons.inventory_2_outlined,
        'RESIKI' => Icons.cleaning_services_outlined,
        'UMBAIH' => Icons.local_laundry_service_outlined,
        'JAGA' => Icons.shield_outlined,
        _ => Icons.local_shipping_outlined,
      };

  Future<void> _getGps() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Izin lokasi belum diberikan.');
    }
    final position = await Geolocator.getCurrentPosition();
    pickupLocation = LatLng(position.latitude, position.longitude);
    if (mounted) setState(() {});
  }

  Future<LatLng> _initialPickerLocation(LatLng? selectedLocation) async {
    if (selectedLocation != null) return selectedLocation;

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi ditolak.');
      }
      final position = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 8));
      return LatLng(position.latitude, position.longitude);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Lokasi perangkat tidak tersedia; pilih titik di peta. ($error)'),
          ),
        );
      }
      return const LatLng(-6.9175, 107.6191);
    }
  }

  Future<void> _pickAddress({required bool isPickup}) async {
    final selectedLocation = isPickup ? pickupLocation : destinationLocation;
    final initialLocation = await _initialPickerLocation(selectedLocation);
    if (!mounted) return;

    final result = await Navigator.of(context).push<LocationPickerResult>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(initialLocation: initialLocation),
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      if (isPickup) {
        pickup.value = TextEditingValue(
          text: result.address,
          selection: TextSelection.collapsed(offset: result.address.length),
        );
        pickupLocation = result.location;
      } else {
        destination.value = TextEditingValue(
          text: result.address,
          selection: TextSelection.collapsed(offset: result.address.length),
        );
        destinationLocation = result.location;
      }
    });
  }

  Future<void> _submit() async {
    if (saving) return;
    if (pickup.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Isi alamat penjemputan terlebih dahulu.')));
      return;
    }
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Silakan login terlebih dahulu.')));
      return;
    }
    setState(() => saving = true);
    try {
      final orderData = {
        'customer_id': user.id,
        'service_type': widget.serviceType,
        'pickup_address': pickup.text.trim(),
        'pickup_lat': pickupLocation?.latitude,
        'pickup_lng': pickupLocation?.longitude,
        'destination_address':
            destination.text.trim().isEmpty ? null : destination.text.trim(),
        'destination_lat': destinationLocation?.latitude,
        'destination_lng': destinationLocation?.longitude,
        'notes': notes.text.trim(),
        'scheduled_at': scheduledAt?.toIso8601String(),
        'status': 'NEGOTIATING',
        'submission_token': _submissionToken,
      };
      Map<String, dynamic> order;
      try {
        order =
            await supabase.from('orders').insert(orderData).select().single();
      } catch (_) {
        final existingOrder = await supabase
            .from('orders')
            .select()
            .eq('customer_id', user.id)
            .eq('submission_token', _submissionToken)
            .maybeSingle();
        if (existingOrder == null) rethrow;
        order = existingOrder;
      }

      final existingRoom = await supabase
          .from('chat_rooms')
          .select('id')
          .eq('order_id', order['id'])
          .maybeSingle();
      final room = existingRoom ??
          await supabase
              .from('chat_rooms')
              .insert({
                'order_id': order['id'],
              })
              .select()
              .single();
      final welcomeMessage =
          'Pesanan ${widget.serviceName} dibuat. Admin akan membantu menentukan ongkos.';
      final existingMessage = await supabase
          .from('chat_messages')
          .select('id')
          .eq('room_id', room['id'])
          .eq('sender_id', user.id)
          .eq('message_type', 'SYSTEM')
          .eq('message', welcomeMessage)
          .maybeSingle();
      if (existingMessage == null) {
        await supabase.from('chat_messages').insert({
          'room_id': room['id'],
          'sender_id': user.id,
          'sender_role': 'SYSTEM',
          'message': welcomeMessage,
          'message_type': 'SYSTEM',
        });
      }
      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  LiveChatScreen(order: order, roomId: room['id'])));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal membuat pesanan: $e')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    pickup.dispose();
    destination.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Pesan ${widget.serviceName}')),
        body: Column(children: [
          const LinearProgressIndicator(
            value: .34,
            color: AppColors.teal,
            backgroundColor: AppColors.line,
            minHeight: 3,
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(18), children: [
              Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.tosca,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child:
                      Icon(_serviceIcon, color: AppColors.deepTeal, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.serviceName,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark)),
                    const Text('Isi detail layanan yang kamu butuhkan.',
                        style: TextStyle(fontSize: 10, color: AppColors.muted)),
                  ],
                )),
              ]),
              const SizedBox(height: 20),
              const Text('Detail lokasi',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark)),
              const SizedBox(height: 10),
              Container(
                height: 155,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  color: AppColors.tosca,
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.location_on,
                        color: AppColors.teal, size: 38),
                    Text(
                      pickupLocation == null
                          ? 'Tentukan titik penjemputan'
                          : '${pickupLocation!.latitude.toStringAsFixed(5)}, '
                              '${pickupLocation!.longitude.toStringAsFixed(5)}',
                      style:
                          const TextStyle(fontSize: 11, color: AppColors.dark),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        try {
                          await _getGps();
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('$e')));
                        }
                      },
                      icon: const Icon(Icons.my_location, size: 17),
                      label: const Text('Gunakan lokasi saya'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              TextField(
                controller: pickup,
                onChanged: (_) => pickupLocation = null,
                decoration: InputDecoration(
                  labelText: 'Alamat penjemputan',
                  prefixIcon:
                      const Icon(Icons.trip_origin, color: AppColors.teal),
                  suffixIcon: IconButton(
                    tooltip: 'Pilih lokasi penjemputan di peta',
                    onPressed:
                        saving ? null : () => _pickAddress(isPickup: true),
                    icon: const Icon(Icons.location_pin, color: AppColors.teal),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: destination,
                onChanged: (_) => destinationLocation = null,
                decoration: InputDecoration(
                  labelText: 'Alamat tujuan (opsional)',
                  prefixIcon:
                      const Icon(Icons.place_outlined, color: AppColors.teal),
                  suffixIcon: IconButton(
                    tooltip: 'Pilih lokasi tujuan di peta',
                    onPressed:
                        saving ? null : () => _pickAddress(isPickup: false),
                    icon: const Icon(Icons.location_pin, color: AppColors.teal),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Keterangan layanan',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark)),
              const SizedBox(height: 10),
              TextField(
                controller: notes,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan untuk admin / driver (opsional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                    initialDate: DateTime.now(),
                  );
                  if (date != null && mounted) {
                    setState(() => scheduledAt = date);
                  }
                },
                icon: const Icon(Icons.calendar_month, color: AppColors.teal),
                label: Text(scheduledAt == null
                    ? 'Atur jadwal (opsional)'
                    : '${scheduledAt!.day}/${scheduledAt!.month}/${scheduledAt!.year}'),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Row(children: [
                  Icon(Icons.shield_outlined, color: AppColors.teal),
                  SizedBox(width: 10),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Harga dihitung oleh admin',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              color: AppColors.dark)),
                      Text('Tidak ada biaya sebelum kamu menyetujui penawaran.',
                          style:
                              TextStyle(fontSize: 9, color: AppColors.muted)),
                    ],
                  )),
                ]),
              ),
            ]),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saving ? null : _submit,
                  child: Text(saving ? 'Memproses...' : 'Lanjutkan'),
                ),
              ),
            ),
          ),
        ]),
      );
}
