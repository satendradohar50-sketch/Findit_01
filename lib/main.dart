import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const FindItApp());
}

// ---------------- APP ----------------

class FindItApp extends StatelessWidget {
  const FindItApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FindIt',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1020),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B7CFF),
          brightness: Brightness.dark,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const FindItHome(),
    );
  }
}

// ---------------- COLORS ----------------

const Color bgColor = Color(0xFF0B1020);
const Color cardColor = Color(0xFF1B2440);
const Color purpleColor = Color(0xFF8B7CFF);
const Color blueColor = Color(0xFF5BA8FF);
const Color greenColor = Color(0xFF48D6A0);


// ---------------- IMAGE HELPER (web + mobile) ----------------

Widget pickedImage(
    String path, {
      double? height,
      double? width,
      BoxFit? fit,
    }) {
  if (kIsWeb) {
    return Image.network(path, height: height, width: width, fit: fit);
  }
  return Image.file(File(path), height: height, width: width, fit: fit);
}

IconData placeIcon(String placeType) {
  switch (placeType) {
    case 'Train':
      return Icons.train;
    case 'Bus':
      return Icons.directions_bus;
    case 'Public Place':
      return Icons.place;
    default:
      return Icons.school;
  }
}

// ---------------- MODELS ----------------

class ClaimRecord {
  final String name;
  final String phone;
  final String idNumber;
  final String proofNote;
  final String handedBy;
  final DateTime time;

  ClaimRecord({
    required this.name,
    required this.phone,
    required this.idNumber,
    required this.proofNote,
    required this.handedBy,
    required this.time,
  });

  String get timeText =>
      '${time.day}/${time.month}/${time.year} '
          '${time.hour}:${time.minute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'idNumber': idNumber,
    'proofNote': proofNote,
    'handedBy': handedBy,
    'time': time.toIso8601String(),
  };

  factory ClaimRecord.fromMap(Map<String, dynamic> m) => ClaimRecord(
    name: m['name'] ?? '',
    phone: m['phone'] ?? '',
    idNumber: m['idNumber'] ?? '',
    proofNote: m['proofNote'] ?? '',
    handedBy: m['handedBy'] ?? '',
    time: DateTime.tryParse(m['time'] ?? '') ?? DateTime.now(),
  );
}

class LostItem {
  String? id;
  String title;
  String category;
  String location;
  String description;
  String type;
  String date;
  String contact;
  String reporterName;
  bool resolved;
  int reward;
  String placeType;
  String transportNo;
  String coach;
  String seat;
  String fromPlace;
  String toPlace;
  String? imagePath;
  double? lat;
  double? lng;
  final List<ClaimRecord> claims;

  LostItem({
    this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.description,
    required this.type,
    required this.date,
    required this.contact,
    this.reporterName = 'Unknown',
    this.resolved = false,
    this.reward = 0,
    this.placeType = 'College',
    this.transportNo = '',
    this.coach = '',
    this.seat = '',
    this.fromPlace = '',
    this.toPlace = '',
    this.imagePath,
    this.lat,
    this.lng,
    List<ClaimRecord>? claims,
  }) : claims = claims ?? [];
}

// ---------------- SAMPLE DATA ----------------

List<LostItem> sampleItems = [
  LostItem(
    title: 'Black Wallet',
    category: 'Wallet',
    location: 'College Library',
    description: 'Black leather wallet. Owner can identify contents.',
    type: 'Lost',
    date: 'Today',
    contact: 'student@example.com',
    reporterName: 'Student A',
  ),
  LostItem(
    title: 'Blue Water Bottle',
    category: 'Bottle',
    location: 'Canteen',
    description: 'Blue bottle found near the canteen.',
    type: 'Found',
    date: 'Yesterday',
    contact: 'finder@example.com',
    reporterName: 'Finder A',
  ),
  LostItem(
    title: 'Engineering Book',
    category: 'Books',
    location: 'Classroom 204',
    description: 'Engineering mathematics book.',
    type: 'Lost',
    date: '12 Dec 2026',
    contact: 'student2@example.com',
    reporterName: 'Student B',
  ),
  LostItem(
    title: 'Black Backpack',
    category: 'Bag',
    location: 'Sports Ground',
    description: 'A black backpack was found near the ground.',
    type: 'Found',
    date: '14 Dec 2026',
    contact: 'finder2@example.com',
    reporterName: 'Finder B',
  ),
  LostItem(
    title: 'Grey Laptop Bag',
    category: 'Bag',
    location: 'Train 12919 • Coach B2 • Seat 45',
    description: 'Left on the seat while getting down.',
    type: 'Lost',
    date: '15 Dec 2026',
    contact: 'student3@example.com',
    reporterName: 'Student C',
    placeType: 'Train',
    transportNo: '12919',
    coach: 'B2',
    seat: '45',
    fromPlace: 'Delhi',
    toPlace: 'Indore',
  ),
];

// ---------------- MAIN HOME ----------------

class FindItHome extends StatefulWidget {
  const FindItHome({super.key});

  @override
  State<FindItHome> createState() => _FindItHomeState();
}

class _FindItHomeState extends State<FindItHome> {
  int selectedIndex = 0;
  String searchQuery = '';
  String claimSearch = '';
  String selectedFilter = 'All';

  List<LostItem> items = List.from(sampleItems);

  List<LostItem> get filteredItems {
    return items.where((item) {
      final q = searchQuery.toLowerCase();
      final matchesSearch = item.title.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.location.toLowerCase().contains(q) ||
          item.transportNo.toLowerCase().contains(q) ||
          item.fromPlace.toLowerCase().contains(q) ||
          item.toPlace.toLowerCase().contains(q);

      final matchesFilter =
          selectedFilter == 'All' || item.type == selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList();
  }

  List<MapEntry<LostItem, ClaimRecord>> get allClaims {
    final list = <MapEntry<LostItem, ClaimRecord>>[];
    for (final item in items) {
      for (final c in item.claims) {
        list.add(MapEntry(item, c));
      }
    }
    list.sort((a, b) => b.value.time.compareTo(a.value.time));
    return list;
  }

  void addItem(LostItem item) {
    setState(() {
      items.insert(0, item);
    });
  }

  void markResolved(LostItem item) {
    setState(() {
      item.resolved = true;
    });
  }

  void addClaim(LostItem item, ClaimRecord record) {
    setState(() {
      item.claims.add(record);
      item.resolved = true;
    });
  }

  Future<void> openMap(LostItem item) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${item.lat},${item.lng}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void openReportForm(String type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      builder: (context) => ReportForm(
        type: type,
        onSubmit: addItem,
      ),
    );
  }

  void openClaimForm(LostItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      builder: (context) => ClaimForm(
        item: item,
        onSubmit: (record) => addClaim(item, record),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildHome(),
      buildMyReports(),
      buildClaimLog(),
      buildProfile(),
    ];

    return Scaffold(
      body: SafeArea(
        child: pages[selectedIndex],
      ),
      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton.extended(
        backgroundColor: purpleColor,
        foregroundColor: Colors.white,
        onPressed: () => openReportForm('Found'),
        icon: const Icon(Icons.add),
        label: const Text('Report Item'),
      )
          : null,
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF151D32),
        selectedIndex: selectedIndex,
        indicatorColor: purpleColor.withOpacity(0.25),
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'My Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Claim Log',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ---------------- HOME SCREEN ----------------

  Widget buildHome() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'FINDIT',
                        style: TextStyle(
                          color: purpleColor,
                          letterSpacing: 4,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Find what matters.',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const CircleAvatar(
                    backgroundColor: cardColor,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // SEARCH
              TextField(
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                decoration: const InputDecoration(
                  hintText: 'Search item, train/bus no, station...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),

              const SizedBox(height: 18),

              // BANNER
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF6558C9),
                      Color(0xFF344C91),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LOST SOMETHING?',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 2,
                        color: Colors.white70,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Let’s find it together.',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Report lost or found belongings easily.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // QUICK ACTIONS
              Row(
                children: [
                  Expanded(
                    child: actionButton(
                      'I Lost Something',
                      Icons.search,
                      blueColor,
                          () => openReportForm('Lost'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: actionButton(
                      'I Found Something',
                      Icons.volunteer_activism,
                      greenColor,
                          () => openReportForm('Found'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // FILTERS
              const Text(
                'Recent Reports',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Lost', 'Found'].map((filter) {
                    final selected = selectedFilter == filter;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            selectedFilter = filter;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        // ITEM LIST
        Expanded(
          child: filteredItems.isEmpty
              ? const Center(
            child: Text(
              'No matching items found.',
              style: TextStyle(color: Colors.white60),
            ),
          )
              : ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 5, 20, 90),
            itemCount: filteredItems.length,
            itemBuilder: (context, index) {
              return itemCard(filteredItems[index]);
            },
          ),
        ),
      ],
    );
  }

  // ---------------- ACTION BUTTON ----------------

  Widget actionButton(
      String title,
      IconData icon,
      Color color,
      VoidCallback onTap,
      ) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 10,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- ITEM CARD ----------------

  Widget itemCard(LostItem item) {
    final isLost = item.type == 'Lost';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => showItemDetails(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.055),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withOpacity(0.12),
          ),
        ),
        child: Row(
          children: [
            item.imagePath != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: pickedImage(item.imagePath!,
                height: 55,
                width: 55,
                fit: BoxFit.cover,
              ),
            )
                : Container(
              height: 55,
              width: 55,
              decoration: BoxDecoration(
                color:
                (isLost ? blueColor : greenColor).withOpacity(0.15),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                categoryIcon(item.category),
                color: isLost ? blueColor : greenColor,
                size: 27,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Icon(
                          placeIcon(item.placeType),
                          size: 13,
                          color: Colors.white54,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          item.location,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (item.lat != null)
                        const Padding(
                          padding: EdgeInsets.only(left: 5),
                          child: Icon(Icons.map, size: 13, color: blueColor),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    item.resolved ? 'Resolved' : item.date,
                    style: TextStyle(
                      color: item.resolved ? greenColor : Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                  if (item.reward > 0 && !item.resolved)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Reward ₹${item.reward}',
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: (isLost ? blueColor : greenColor).withOpacity(0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.resolved ? 'Closed' : item.type,
                    style: TextStyle(
                      color: item.resolved
                          ? greenColor
                          : (isLost ? blueColor : greenColor),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (item.resolved)
                  const Icon(Icons.check_circle, color: greenColor, size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData categoryIcon(String category) {
    switch (category) {
      case 'Wallet':
        return Icons.account_balance_wallet;
      case 'Books':
        return Icons.menu_book;
      case 'Bag':
        return Icons.backpack;
      case 'ID Card':
        return Icons.badge;
      case 'Electronics':
        return Icons.headphones;
      default:
        return Icons.category;
    }
  }

  // ---------------- ITEM DETAILS ----------------

  void showItemDetails(LostItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      height: 5,
                      width: 45,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: purpleColor.withOpacity(0.2),
                      child: Icon(categoryIcon(item.category)),
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text('${item.type} • ${item.category}'),
                  ),
                  const Divider(height: 30),
                  if (item.imagePath != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: pickedImage(item.imagePath!,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  detailRow(placeIcon(item.placeType), item.location),
                  if (item.fromPlace.isNotEmpty || item.toPlace.isNotEmpty)
                    detailRow(
                      Icons.route,
                      '${item.fromPlace} → ${item.toPlace}',
                    ),
                  detailRow(Icons.calendar_today, item.date),
                  detailRow(Icons.description, item.description),
                  detailRow(Icons.person, 'Reported by ${item.reporterName}'),
                  if (item.reward > 0)
                    detailRow(
                      Icons.card_giftcard,
                      'Reward offered: ₹${item.reward} (owner seedha finder ko dega)',
                    ),
                  if (item.lat != null && item.lng != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => openMap(item),
                          icon: const Icon(Icons.map, color: blueColor),
                          label: const Text('View on Google Maps'),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (!item.resolved)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          showContactDialog(item);
                        },
                        icon: const Icon(Icons.chat),
                        label: const Text('Contact Reporter'),
                      ),
                    ),
                  if (!item.resolved && item.type == 'Found')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: greenColor,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            openClaimForm(item);
                          },
                          icon: const Icon(Icons.handshake),
                          label: const Text('Hand over to owner'),
                        ),
                      ),
                    ),
                  if (!item.resolved && item.type == 'Found')
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          showClaimInfo(item);
                        },
                        child: const Text('I think this item is mine'),
                      ),
                    ),
                  if (item.claims.isNotEmpty) ...[
                    const Divider(height: 30),
                    const Text(
                      'Handover history',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...item.claims.map(
                          (c) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.verified_user,
                          color: greenColor,
                        ),
                        title: Text(c.name),
                        subtitle: Text(
                          '${c.phone} • ID: ${c.idNumber}\n${c.timeText}',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: purpleColor, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  // ---------------- CONTACT ----------------

  void showContactDialog(LostItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact information'),
        content: Text(
          'Reporter contact: ${item.contact}\n\n'
              'Demo only: In the live app, contact details will be shared '
              'through a secure messaging system.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ---------------- CLAIM INFO ----------------

  void showClaimInfo(LostItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ownership verification'),
        content: const Text(
          'Before collecting this item, provide private identifying '
              'details to the authorized finder or administrator. '
              'Do not reveal sensitive information publicly.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }

  // ---------------- MY REPORTS ----------------

  Widget buildMyReports() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Reports',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Manage your lost and found listings.',
            style: TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('No reports yet.'))
                : ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Column(
                  children: [
                    itemCard(item),
                    if (!item.resolved)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => markResolved(item),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('Mark resolved'),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- CLAIM LOG ----------------

  Widget buildClaimLog() {
    final q = claimSearch.toLowerCase();
    final list = allClaims.where((e) {
      final c = e.value;
      return c.name.toLowerCase().contains(q) ||
          c.phone.contains(q) ||
          c.idNumber.toLowerCase().contains(q) ||
          e.key.title.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Claim Log',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Kisne kaunsa saman liya — poora record.',
            style: TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (v) => setState(() => claimSearch = v),
            decoration: const InputDecoration(
              hintText: 'Search by name, phone, ID, item...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: list.isEmpty
                ? const Center(
              child: Text(
                'No claims recorded.',
                style: TextStyle(color: Colors.white60),
              ),
            )
                : ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, i) {
                final item = list[i].key;
                final c = list[i].value;
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Liya: ${c.name}  •  ${c.phone}'),
                      Text('ID: ${c.idNumber}'),
                      Text(
                        'Proof: ${c.proofNote}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Diya by ${c.handedBy} • ${c.timeText}',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- PROFILE ----------------

  Widget buildProfile() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 30),
          const CircleAvatar(
            radius: 45,
            backgroundColor: purpleColor,
            child: Icon(Icons.person, size: 48),
          ),
          const SizedBox(height: 15),
          const Text(
            'FindIt User',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Satendra@gmail.com',
            style: TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 30),
          profileTile(
            Icons.inventory_2,
            'My Reports',
            '${items.length} reports',
          ),
          profileTile(
            Icons.check_circle,
            'Resolved Items',
            '${items.where((e) => e.resolved).length} resolved',
          ),
          profileTile(
            Icons.fact_check,
            'Handovers',
            '${allClaims.length} recorded',
          ),
          profileTile(
            Icons.info_outline,
            'About FindIt',
            'Find it. Return it.',
          ),
          profileTile(
            Icons.privacy_tip_outlined,
            'Privacy',
            'Your information matters',
          ),
        ],
      ),
    );
  }

  Widget profileTile(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        leading: Icon(icon, color: purpleColor),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }
}

// ---------------- REPORT FORM ----------------

class ReportForm extends StatefulWidget {
  final String type;
  final Function(LostItem) onSubmit;

  const ReportForm({
    super.key,
    required this.type,
    required this.onSubmit,
  });

  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  final formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final locationController = TextEditingController();
  final descriptionController = TextEditingController();
  final contactController = TextEditingController();
  final nameController = TextEditingController();
  final rewardController = TextEditingController();
  final transportC = TextEditingController();
  final coachC = TextEditingController();
  final seatC = TextEditingController();
  final fromC = TextEditingController();
  final toC = TextEditingController();

  String category = 'Books';
  String placeType = 'College';
  DateTime? pickedDate;

  String? imagePath;
  double? lat, lng;
  bool locating = false;

  final categories = [
    'Books',
    'Wallet',
    'ID Card',
    'Bag',
    'Electronics',
    'Other',
  ];

  @override
  void dispose() {
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    contactController.dispose();
    nameController.dispose();
    rewardController.dispose();
    transportC.dispose();
    coachC.dispose();
    seatC.dispose();
    fromC.dispose();
    toC.dispose();
    super.dispose();
  }

  void snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  String get dateText => pickedDate == null
      ? 'Today'
      : '${pickedDate!.day}/${pickedDate!.month}/${pickedDate!.year}';

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: pickedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => pickedDate = d);
  }

  Future<void> pickImage(ImageSource source) async {
    final x = await ImagePicker()
        .pickImage(source: source, imageQuality: 70, maxWidth: 1200);
    if (x != null) setState(() => imagePath = x.path);
  }

  Future<void> getLocation() async {
    setState(() => locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        snack('Location permission denied');
        return;
      }
      final p = await Geolocator.getCurrentPosition();
      setState(() {
        lat = p.latitude;
        lng = p.longitude;
      });
    } catch (e) {
      snack('Could not get location');
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  void submitForm() {
    if (!formKey.currentState!.validate()) return;

    String loc = locationController.text.trim();
    final coach = coachC.text.trim();
    final seat = seatC.text.trim();
    if (placeType == 'Train') {
      loc = 'Train ${transportC.text.trim()}';
      if (coach.isNotEmpty) loc += ' • Coach $coach';
      if (seat.isNotEmpty) loc += ' • Seat $seat';
    } else if (placeType == 'Bus') {
      loc = 'Bus ${transportC.text.trim()}';
      if (seat.isNotEmpty) loc += ' • Seat $seat';
    }
    final isTransport = placeType == 'Train' || placeType == 'Bus';

    final newItem = LostItem(
      title: titleController.text.trim(),
      category: category,
      location: loc,
      placeType: placeType,
      transportNo: isTransport ? transportC.text.trim() : '',
      coach: placeType == 'Train' ? coach : '',
      seat: isTransport ? seat : '',
      fromPlace: isTransport ? fromC.text.trim() : '',
      toPlace: isTransport ? toC.text.trim() : '',
      description: descriptionController.text.trim(),
      contact: contactController.text.trim(),
      reporterName: nameController.text.trim(),
      type: widget.type,
      date: dateText,
      reward: int.tryParse(rewardController.text.trim()) ?? 0,
      imagePath: imagePath,
      lat: lat,
      lng: lng,
    );

    widget.onSubmit(newItem);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.type} item report added successfully!'),
        backgroundColor: greenColor,
      ),
    );
  }

  Widget buildField(
      String label,
      TextEditingController controller, {
        int maxLines = 1,
        TextInputType keyboardType = TextInputType.text,
        bool required = true,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'Please enter $label';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  height: 5,
                  width: 45,
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Report ${widget.type} Item',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              buildField('Your Name', nameController),
              buildField('Item Name', titleController),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories.map((item) {
                  return DropdownMenuItem(
                    value: item,
                    child: Text(item),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      category = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 15),
              const Text(
                'Where was it lost / found?',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['College', 'Train', 'Bus', 'Public Place'].map((t) {
                  return ChoiceChip(
                    avatar: Icon(placeIcon(t), size: 16),
                    label: Text(t),
                    selected: placeType == t,
                    onSelected: (_) => setState(() => placeType = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 15),
              if (placeType == 'Train' || placeType == 'Bus') ...[
                buildField(
                  placeType == 'Train' ? 'Train Number' : 'Bus Number',
                  transportC,
                ),
                if (placeType == 'Train')
                  Row(
                    children: [
                      Expanded(
                        child: buildField('Coach (optional)', coachC,
                            required: false),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: buildField('Seat (optional)', seatC,
                            required: false),
                      ),
                    ],
                  ),
                if (placeType == 'Bus')
                  buildField('Seat (optional)', seatC, required: false),
                buildField(
                  placeType == 'Train'
                      ? 'Boarding Station (kahan se chadhe)'
                      : 'From (kahan se chadhe)',
                  fromC,
                ),
                buildField(
                  placeType == 'Train'
                      ? 'Destination Station'
                      : 'Destination',
                  toC,
                ),
              ] else
                buildField(
                  placeType == 'Public Place'
                      ? 'Place name (e.g. Sarafa Bazar)'
                      : 'Location',
                  locationController,
                ),
              buildField('Description', descriptionController, maxLines: 3),
              buildField(
                'Contact Email',
                contactController,
                keyboardType: TextInputType.emailAddress,
              ),
              if (widget.type == 'Lost')
                Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: TextFormField(
                    controller: rewardController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Reward in ₹ (optional)',
                      prefixIcon: Icon(Icons.card_giftcard),
                    ),
                  ),
                ),

              // DATE
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Date: $dateText'),
                ),
              ),
              const SizedBox(height: 12),

              // PHOTO
              if (imagePath != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: pickedImage(imagePath!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // MAP LOCATION
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: locating ? null : getLocation,
                  icon: locating
                      ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Icon(
                    lat == null ? Icons.my_location : Icons.check_circle,
                    color: lat == null ? null : greenColor,
                  ),
                  label: Text(
                    lat == null
                        ? 'Save current location (Google Maps)'
                        : 'Location saved (${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)})',
                  ),
                ),
              ),
              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: submitForm,
                  icon: const Icon(Icons.check),
                  label: const Text('Submit Report'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- CLAIM FORM ----------------

class ClaimForm extends StatefulWidget {
  final LostItem item;
  final Function(ClaimRecord) onSubmit;

  const ClaimForm({super.key, required this.item, required this.onSubmit});

  @override
  State<ClaimForm> createState() => _ClaimFormState();
}

class _ClaimFormState extends State<ClaimForm> {
  final formKey = GlobalKey<FormState>();
  final nameC = TextEditingController();
  final phoneC = TextEditingController();
  final idC = TextEditingController();
  final proofC = TextEditingController();
  final handedByC = TextEditingController();

  @override
  void dispose() {
    nameC.dispose();
    phoneC.dispose();
    idC.dispose();
    proofC.dispose();
    handedByC.dispose();
    super.dispose();
  }

  Widget field(
      String label,
      TextEditingController c, {
        int maxLines = 1,
        TextInputType type = TextInputType.text,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        maxLines: maxLines,
        keyboardType: type,
        decoration: InputDecoration(labelText: label),
        validator: (v) =>
        (v == null || v.trim().isEmpty) ? 'Please enter $label' : null,
      ),
    );
  }

  void submit() {
    if (!formKey.currentState!.validate()) return;

    widget.onSubmit(
      ClaimRecord(
        name: nameC.text.trim(),
        phone: phoneC.text.trim(),
        idNumber: idC.text.trim(),
        proofNote: proofC.text.trim(),
        handedBy: handedByC.text.trim(),
        time: DateTime.now(),
      ),
    );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Handover recorded.'),
        backgroundColor: greenColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Hand over: ${widget.item.title}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Owner ki details fill karo (record ke liye).',
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 18),
              field('Claimer Name', nameC),
              field('Phone Number', phoneC, type: TextInputType.phone),
              field('College ID / Roll No', idC),
              field('Proof (item ki pehchaan jo unhone batayi)', proofC,
                  maxLines: 2),
              field('Handed over by (your name)', handedByC),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: submit,
                  icon: const Icon(Icons.check),
                  label: const Text('Confirm Handover'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}