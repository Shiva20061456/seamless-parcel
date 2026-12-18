import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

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
        fontFamily: 'Roboto',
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
  static const platform =
      MethodChannel('com.example.rapido_parcel/share');

  final TextEditingController destinationController =
      TextEditingController();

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
        await receiveSharedText(call.arguments as String);
      }
    });

    getInitialSharedText();
  }

  Future<void> getInitialSharedText() async {
    try {
      final String? sharedText =
          await platform.invokeMethod('getSharedText');

      if (sharedText != null && sharedText.isNotEmpty) {
        await receiveSharedText(sharedText);
      }
    } on PlatformException catch (e) {
      debugPrint('Share error: ${e.message}');
    }
  }

  Future<String> resolveShortLink(String sharedText) async {
    final uri = Uri.tryParse(sharedText.trim());

    if (uri == null ||
        !uri.host.toLowerCase().contains('share.google')) {
      return sharedText;
    }

    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 15));

      return response.request?.url.toString() ?? sharedText;
    } catch (e) {
      debugPrint('Short link resolution failed: $e');
      return sharedText;
    }
  }

  String extractDestination(String sharedText) {
    final uri = Uri.tryParse(sharedText.trim());

    if (uri != null) {
      final query = uri.queryParameters;

      final location = query['q'] ??
          query['query'] ??
          query['destination'];

      if (location != null && location.isNotEmpty) {
        return location.replaceAll('+', ' ');
      }

      final placeIndex = uri.path.indexOf('/place/');

      if (placeIndex != -1) {
        final place = uri.path.substring(placeIndex + 7);
        return Uri.decodeComponent(
          place.replaceAll('+', ' '),
        );
      }
    }

    return sharedText;
  }

  Future<void> receiveSharedText(String text) async {
    if (!mounted) return;

    final resolvedText = await resolveShortLink(text);

    if (!mounted) return;

    final readableDestination = extractDestination(resolvedText);

    setState(() {
      destinationController.text = readableDestination;
      destination = readableDestination;
      selectedService = 'Bike';
    });
  }

  void selectLocation(String location) {
    setState(() {
      destination = location;
      destinationController.text = location;
    });
  }

  void continueBooking() {
    if (destination == null || destination!.trim().isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) {
        return Padding(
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
                previewRow(Icons.my_location, 'Pickup',
                    'Current location'),
                const SizedBox(height: 16),
                previewRow(Icons.location_on, 'Destination',
                    destination!),
                const SizedBox(height: 16),
                previewRow(
                  Icons.local_shipping_outlined,
                  'Selected service',
                  selectedService,
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6CC),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'This is a prototype. No actual ride or parcel booking will be made.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: appYellow,
                      foregroundColor: appBlack,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Got it',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget previewRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: appBlack),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget serviceCard(
    String name,
    String description,
    IconData icon,
  ) {
    final bool isSelected = selectedService == name;
    final bool isParcel = name == 'Parcel';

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
            color: isSelected
                ? appBlack
                : isParcel
                    ? appYellow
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
                  const Icon(
                    Icons.star,
                    size: 17,
                    color: appBlack,
                  ),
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
        titleSpacing: 20,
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
            Text(
              ' parcel',
              style: TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 20,
              ),
            ),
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
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w400,
                  color: appBlack,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a service and get going.',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),

              // Location section
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE8E8E8)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.my_location,
                          color: Colors.green,
                          size: 22,
                        ),
                        const SizedBox(width: 13),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PICKUP LOCATION',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Current location',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.gps_fixed, size: 20),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 34, right: 4),
                      child: Divider(height: 25),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.redAccent,
                          size: 24,
                        ),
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
                              labelStyle: TextStyle(
                                color: Colors.grey,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                              hintText: 'Where should we go?',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        const Icon(Icons.search, size: 22),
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
                        leading: const Icon(
                          Icons.location_on_outlined,
                        ),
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
                childAspectRatio: 1.55,
                children: [
                  serviceCard(
                    'Bike',
                    'Quick everyday rides',
                    Icons.two_wheeler,
                  ),
                  serviceCard(
                    'Auto',
                    'Comfortable city travel',
                    Icons.electric_rickshaw,
                  ),
                  serviceCard(
                    'Car',
                    'Travel with comfort',
                    Icons.directions_car,
                  ),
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
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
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
                    disabledBackgroundColor: const Color(0xFFE0E0E0),
                    foregroundColor: appBlack,
                    disabledForegroundColor: Colors.grey,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Continue',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      SizedBox(width: 9),
                      Icon(Icons.arrow_forward),
                    ],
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
