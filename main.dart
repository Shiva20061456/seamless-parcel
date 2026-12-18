import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

const Color appYellow = Color(0xFFFFD400);
const Color appBlack = Color(0xFF171717);
const Color pageColor = Color(0xFFF5F5F2);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Seamless Parcel',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: pageColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: appYellow,
          primary: appBlack,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const platform = MethodChannel(
    'com.example.rapido_parcel/share',
  );

  final destinationController = TextEditingController();

  String selectedService = 'Bike';
  String? destination;

  final List<String> locations = [
    'Guntur Railway Station',
    'Brodipet',
    'Lakshmipuram',
    'Vijayawada Bus Stand',
    'Benz Circle',
    'Sompeta',
    'Bengaluru, Karnataka',
    'New Delhi',
  ];

  @override
  void initState() {
    super.initState();

    platform.setMethodCallHandler((call) async {
      if (call.method == 'sharedText') {
        receiveSharedText(call.arguments as String);
      }
    });

    getInitialSharedText();
  }

  Future<void> getInitialSharedText() async {
    try {
      final String? text =
          await platform.invokeMethod('getSharedText');

      if (text != null && text.isNotEmpty) {
        receiveSharedText(text);
      }
    } on PlatformException catch (e) {
      debugPrint('Share error: ${e.message}');
    }
  }

  String extractDestination(String text) {
    final uri = Uri.tryParse(text.trim());

    if (uri != null) {
      final query = uri.queryParameters;

      final location = query['q'] ??
          query['query'] ??
          query['destination'];

      if (location != null && location.isNotEmpty) {
        return location.replaceAll('+', ' ');
      }

      final index = uri.path.indexOf('/place/');

      if (index != -1) {
        return Uri.decodeComponent(
          uri.path.substring(index + 7).replaceAll('+', ' '),
        );
      }
    }

    return text;
  }

  void receiveSharedText(String text) {
    if (!mounted) return;

    final place = extractDestination(text);

    setState(() {
      destinationController.text = place;
      destination = place;
      selectedService = 'Bike';
    });
  }

  void selectLocation(String location) {
    setState(() {
      destination = location;
      destinationController.text = location;
    });
  }

  void openParcelScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ParcelBookingPage(
          destination: destinationController.text,
        ),
      ),
    );
  }

  void continueBooking() {
    if (destination == null || destination!.trim().isEmpty) return;

    if (selectedService == 'Parcel') {
      openParcelScreen();
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Booking preview',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              previewRow(Icons.my_location, 'Pickup', 'Current location'),
              const SizedBox(height: 16),
              previewRow(Icons.location_on, 'Destination', destination!),
              const SizedBox(height: 16),
              previewRow(Icons.directions_bike, 'Service', selectedService),
              const SizedBox(height: 20),
              const Text(
                'Concept prototype only. No actual booking will be made.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget previewRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: appBlack),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey)),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget serviceCard(String name, String description, IconData icon) {
    final isSelected = selectedService == name;
    final isParcel = name == 'Parcel';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        setState(() {
          selectedService = name;
        });

      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: isSelected ? appYellow : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected || isParcel
                ? appBlack
                : const Color(0xFFE5E5E5),
            width: isSelected || isParcel ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 29, color: appBlack),
                const Spacer(),
                if (isParcel)
                  const Icon(Icons.star, size: 17, color: appBlack),
                if (isSelected)
                  const Icon(
                    Icons.check_circle,
                    size: 19,
                    color: appBlack,
                  ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: appBlack,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                color: Color(0xFF555555),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    destinationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredLocations = locations
        .where((location) => location.toLowerCase().contains(
              destinationController.text.toLowerCase(),
            ))
        .toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: appYellow,
        foregroundColor: appBlack,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.bolt, size: 27),
            SizedBox(width: 7),
            Text(
              'seamless',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
            Text(' parcel', style: TextStyle(fontSize: 20)),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 18),
            child: Icon(Icons.account_circle_outlined, size: 28),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Move anything.',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  color: appBlack,
                ),
              ),
              const Text(
                'Anywhere you need.',
                style: TextStyle(fontSize: 27, color: appBlack),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a service and get going.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE8E8E8)),
                ),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.my_location, color: Colors.green),
                        SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PICKUP LOCATION',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Current location',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.gps_fixed),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 34),
                      child: Divider(height: 25),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red),
                        const SizedBox(width: 13),
                        Expanded(
                          child: TextField(
                            controller: destinationController,
                            onChanged: (value) {
                              setState(() {
                                destination = value.trim().isEmpty
                                    ? null
                                    : value.trim();
                              });
                            },
                            decoration: const InputDecoration(
                              labelText: 'DESTINATION',
                              hintText: 'Where should we go?',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        const Icon(Icons.search),
                      ],
                    ),
                  ],
                ),
              ),
              if (destinationController.text.isNotEmpty &&
                  filteredLocations.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: filteredLocations.take(4).map((location) {
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(location),
                        onTap: () => selectLocation(location),
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 27),
              const Row(
                children: [
                  Text(
                    'Choose your ride',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: appBlack,
                    ),
                  ),
                  Spacer(),
                  Text(
                    '4 SERVICES',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: [
                  serviceCard('Bike', 'Quick everyday rides', Icons.two_wheeler),
                  serviceCard('Auto', 'Comfortable city travel', Icons.local_taxi),
                  serviceCard('Car', 'Travel with comfort', Icons.directions_car),
                  serviceCard(
                    'Parcel',
                    'Send packages easily',
                    Icons.local_shipping_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5C2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lightbulb_outline, size: 25),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Got a location link? Share it with Seamless Parcel and choose the service you need.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: destination == null ||
                          destination!.trim().isEmpty
                      ? null
                      : continueBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appYellow,
                    foregroundColor: appBlack,
                    disabledBackgroundColor: const Color(0xFFE0E0E0),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Continue  →',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              const Center(
                child: Text(
                  'SEAMLESS PARCEL • CONCEPT PROTOTYPE',
                  style: TextStyle(
                    color: Colors.black38,
                    fontSize: 9,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// PARCEL BOOKING SCREEN

class ParcelBookingPage extends StatefulWidget {
  final String destination;

  const ParcelBookingPage({
    super.key,
    required this.destination,
  });

  @override
  State<ParcelBookingPage> createState() => _ParcelBookingPageState();
}

class _ParcelBookingPageState extends State<ParcelBookingPage> {
  final senderName = TextEditingController();
  final senderPhone = TextEditingController();
  final receiverName = TextEditingController();
  final receiverPhone = TextEditingController();
  final pickupAddress = TextEditingController(
    text: 'Current location',
  );
  late final TextEditingController deliveryAddress;
  final parcelDescription = TextEditingController();

  String parcelType = 'Documents';
  String packageSize = 'Medium';

  @override
  void initState() {
    super.initState();
    deliveryAddress = TextEditingController(
      text: widget.destination,
    );
  }

  @override
  void dispose() {
    senderName.dispose();
    senderPhone.dispose();
    receiverName.dispose();
    receiverPhone.dispose();
    pickupAddress.dispose();
    deliveryAddress.dispose();
    parcelDescription.dispose();
    super.dispose();
  }

  Widget sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 20),
      child: Row(
        children: [
          Icon(icon, color: appBlack),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget inputField(
    String label,
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  void showParcelPreview() {
    final fields = [
      senderName,
      senderPhone,
      receiverName,
      receiverPhone,
      pickupAddress,
      deliveryAddress,
    ];

    if (fields.any((field) => field.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required details.'),
        ),
      );
      return;
    }

    if (senderPhone.text.trim().length != 10 ||
        receiverPhone.text.trim().length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid 10-digit phone numbers.'),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Parcel booking preview',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 18),
                previewLine('Sender', senderName.text),
                previewLine('Sender phone', senderPhone.text),
                previewLine('Receiver', receiverName.text),
                previewLine('Receiver phone', receiverPhone.text),
                previewLine('Pickup', pickupAddress.text),
                previewLine('Delivery', deliveryAddress.text),
                previewLine('Parcel type', parcelType),
                previewLine('Package size', packageSize),
                previewLine(
                  'Description',
                  parcelDescription.text.isEmpty
                      ? 'Not provided'
                      : parcelDescription.text,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5C2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Concept prototype only. This does not create a real parcel booking.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: appYellow,
                      foregroundColor: appBlack,
                    ),
                    child: const Text('Close preview'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget previewLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: appYellow,
        foregroundColor: appBlack,
        title: const Text(
          'Parcel booking',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Send a parcel.',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Enter the sender and receiver details.',
                style: TextStyle(color: Colors.black54),
              ),

              sectionTitle('Sender details', Icons.person_outline),
              inputField('Sender name *', senderName),
              inputField(
                'Sender phone number *',
                senderPhone,
                keyboard: TextInputType.phone,
              ),
              inputField('Pickup address *', pickupAddress),

              sectionTitle('Receiver details', Icons.person_pin_outlined),
              inputField('Receiver name *', receiverName),
              inputField(
                'Receiver phone number *',
                receiverPhone,
                keyboard: TextInputType.phone,
              ),
              inputField('Delivery address *', deliveryAddress),

              sectionTitle('Parcel information', Icons.inventory_2_outlined),
              DropdownButtonFormField<String>(
                initialValue: parcelType,
                decoration: InputDecoration(
                  labelText: 'Parcel type',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Documents',
                    child: Text('Documents'),
                  ),
                  DropdownMenuItem(
                    value: 'Clothes',
                    child: Text('Clothes'),
                  ),
                  DropdownMenuItem(
                    value: 'Electronics',
                    child: Text('Electronics'),
                  ),
                  DropdownMenuItem(
                    value: 'Food',
                    child: Text('Food items'),
                  ),
                  DropdownMenuItem(
                    value: 'Other',
                    child: Text('Other'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      parcelType = value;
                    });
                  }
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: packageSize,
                decoration: InputDecoration(
                  labelText: 'Package size',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Small',
                    child: Text('Small package'),
                  ),
                  DropdownMenuItem(
                    value: 'Medium',
                    child: Text('Medium package'),
                  ),
                  DropdownMenuItem(
                    value: 'Large',
                    child: Text('Large package'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      packageSize = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              inputField(
                'Package description (optional)',
                parcelDescription,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: showParcelPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appYellow,
                    foregroundColor: appBlack,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Review parcel booking  →',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'SEAMLESS PARCEL • CONCEPT PROTOTYPE',
                  style: TextStyle(
                    color: Colors.black38,
                    fontSize: 9,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
