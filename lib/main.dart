import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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
      home: const AuthGate(),
    );
  }
}

// ---------------- COLORS ----------------

const Color bgColor = Color(0xFF0B1020);
const Color cardColor = Color(0xFF1B2440);
const Color purpleColor = Color(0xFF8B7CFF);
const Color blueColor = Color(0xFF5BA8FF);
const Color greenColor = Color(0xFF48D6A0);

// ---------------- DEVELOPERS (yahan details badlo) ----------------

class DevInfo {
  final String name;
  final String role;
  final String team;
  final String email;
  final String github;

  const DevInfo({
    required this.name,
    required this.role,
    required this.team,
    required this.email,
    this.github = '',
  });
}

const List<DevInfo> developers = [
  DevInfo(
    name: 'Satendra Dohar',
    role: 'Flutter Developer • AI/ML',
    team: 'Team Volcaz',
    email: 'satendradohar@gmail.com',
    github: 'https://github.com/satendradohar50-sketch',
  ),
  DevInfo(
    name: 'Tanishk Dehariya',
    role: 'Flutter Developer',
    team: 'Team Volcaz',
    email: 'tanishkdehariya@gmail.com',
  ),
];

// ---------------- HELPERS ----------------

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

Widget memImage(
    Uint8List bytes, {
      double? height,
      double? width,
      BoxFit fit = BoxFit.cover,
    }) {
  return Image.memory(
    bytes,
    height: height,
    width: width,
    fit: fit,
    gaplessPlayback: true,
  );
}

String authMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Email ya password galat hai.';
    case 'email-already-in-use':
      return 'Is email se account pehle se bana hai. Login karo.';
    case 'weak-password':
      return 'Password kam se kam 6 characters ka rakho.';
    case 'invalid-email':
      return 'Email sahi nahi hai.';
    case 'network-request-failed':
      return 'Internet check karo.';
    case 'too-many-requests':
      return 'Bahut koshish ho gayi, thodi der baad try karo.';
    default:
      return e.message ?? 'Kuch gadbad hui.';
  }
}

// ---------------- MODELS ----------------

class ClaimRecord {
  final String itemId;
  final String itemTitle;
  final String ownerUid;
  final String name;
  final String phone;
  final String idNumber;
  final String proofNote;
  final String handedBy;
  final DateTime time;

  ClaimRecord({
    required this.itemId,
    required this.itemTitle,
    required this.ownerUid,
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
    'itemId': itemId,
    'itemTitle': itemTitle,
    'ownerUid': ownerUid,
    'name': name,
    'phone': phone,
    'idNumber': idNumber,
    'proofNote': proofNote,
    'handedBy': handedBy,
    'time': Timestamp.fromDate(time),
  };

  factory ClaimRecord.fromMap(Map<String, dynamic> m) => ClaimRecord(
    itemId: m['itemId'] ?? '',
    itemTitle: m['itemTitle'] ?? '',
    ownerUid: m['ownerUid'] ?? '',
    name: m['name'] ?? '',
    phone: m['phone'] ?? '',
    idNumber: m['idNumber'] ?? '',
    proofNote: m['proofNote'] ?? '',
    handedBy: m['handedBy'] ?? '',
    time: (m['time'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );
}

class LostItem {
  final String id;
  final String reporterUid;
  final String reporterName;
  final String title;
  final String category;
  final String location;
  final String description;
  final String type;
  final String date;
  final String contact;
  final bool resolved;
  final int reward;
  final String placeType;
  final String transportNo;
  final String coach;
  final String seat;
  final String fromPlace;
  final String toPlace;
  final String? imageB64;
  final double? lat;
  final double? lng;
  final DateTime createdAt;

  Uint8List? _bytes;

  LostItem({
    this.id = '',
    required this.reporterUid,
    required this.reporterName,
    required this.title,
    required this.category,
    required this.location,
    required this.description,
    required this.type,
    required this.date,
    required this.contact,
    this.resolved = false,
    this.reward = 0,
    this.placeType = 'College',
    this.transportNo = '',
    this.coach = '',
    this.seat = '',
    this.fromPlace = '',
    this.toPlace = '',
    this.imageB64,
    this.lat,
    this.lng,
    required this.createdAt,
  });

  Uint8List? get imageBytes {
    if (imageB64 == null || imageB64!.isEmpty) return null;
    return _bytes ??= base64Decode(imageB64!);
  }

  Map<String, dynamic> toMap() => {
    'reporterUid': reporterUid,
    'reporterName': reporterName,
    'title': title,
    'category': category,
    'location': location,
    'description': description,
    'type': type,
    'date': date,
    'contact': contact,
    'resolved': resolved,
    'reward': reward,
    'placeType': placeType,
    'transportNo': transportNo,
    'coach': coach,
    'seat': seat,
    'fromPlace': fromPlace,
    'toPlace': toPlace,
    'imageB64': imageB64,
    'lat': lat,
    'lng': lng,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  factory LostItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return LostItem(
      id: d.id,
      reporterUid: m['reporterUid'] ?? '',
      reporterName: m['reporterName'] ?? 'Unknown',
      title: m['title'] ?? '',
      category: m['category'] ?? 'Other',
      location: m['location'] ?? '',
      description: m['description'] ?? '',
      type: m['type'] ?? 'Lost',
      date: m['date'] ?? '',
      contact: m['contact'] ?? '',
      resolved: m['resolved'] ?? false,
      reward: (m['reward'] as num?)?.toInt() ?? 0,
      placeType: m['placeType'] ?? 'College',
      transportNo: m['transportNo'] ?? '',
      coach: m['coach'] ?? '',
      seat: m['seat'] ?? '',
      fromPlace: m['fromPlace'] ?? '',
      toPlace: m['toPlace'] ?? '',
      imageB64: m['imageB64'],
      lat: (m['lat'] as num?)?.toDouble(),
      lng: (m['lng'] as num?)?.toDouble(),
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

// ---------------- AUTH GATE ----------------

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snap.data;
        if (user == null) return const LoginScreen();
        return FindItHome(user: user);
      },
    );
  }
}

// ---------------- LOGIN SCREEN ----------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final nameC = TextEditingController();
  final emailC = TextEditingController();
  final passC = TextEditingController();

  bool isLogin = true;
  bool loading = false;
  bool hidePass = true;
  String? error;

  @override
  void dispose() {
    nameC.dispose();
    emailC.dispose();
    passC.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (isLogin) {
        await auth.signInWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text,
        );
      } else {
        final cred = await auth.createUserWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text,
        );
        await cred.user?.updateDisplayName(nameC.text.trim());
        await cred.user?.reload();
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = authMessage(e));
    } catch (e) {
      if (mounted) setState(() => error = 'Kuch gadbad hui: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> forgotPassword() async {
    final email = emailC.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => error = 'Pehle upar apna email daalo.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email bhej diya.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = authMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'FINDIT',
                      style: TextStyle(
                        color: purpleColor,
                        letterSpacing: 4,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Find what matters.',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isLogin
                          ? 'Login karo, aapka data hamesha safe rahega.'
                          : 'Naya account banao.',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    const SizedBox(height: 26),
                    if (!isLogin)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: TextFormField(
                          controller: nameC,
                          decoration: const InputDecoration(
                            labelText: 'Your Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please enter your name'
                              : null,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: TextFormField(
                        controller: emailC,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (v) =>
                        (v == null || !v.trim().contains('@'))
                            ? 'Please enter a valid email'
                            : null,
                      ),
                    ),
                    TextFormField(
                      controller: passC,
                      obscureText: hidePass,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            hidePass ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: () =>
                              setState(() => hidePass = !hidePass),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? 'Password kam se kam 6 characters ka ho'
                          : null,
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: loading ? null : submit,
                        child: loading
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child:
                          CircularProgressIndicator(strokeWidth: 2),
                        )
                            : Text(isLogin ? 'Login' : 'Create account'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: loading
                              ? null
                              : () => setState(() {
                            isLogin = !isLogin;
                            error = null;
                          }),
                          child: Text(
                            isLogin
                                ? 'Naya account banao'
                                : 'Pehle se account hai? Login',
                          ),
                        ),
                        if (isLogin)
                          TextButton(
                            onPressed: loading ? null : forgotPassword,
                            child: const Text('Forgot password?'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- MAIN HOME ----------------

class FindItHome extends StatefulWidget {
  final User user;

  const FindItHome({super.key, required this.user});

  @override
  State<FindItHome> createState() => _FindItHomeState();
}

class _FindItHomeState extends State<FindItHome> {
  int selectedIndex = 0;
  String searchQuery = '';
  String claimSearch = '';
  String selectedFilter = 'All';

  bool loading = true;
  String? loadError;
  List<LostItem> items = [];
  List<ClaimRecord> claims = [];

  bool isAdmin = false;
  bool initialItemsLoaded = false;
  DateTime lastSeen = DateTime.now();
  final searchC = TextEditingController();

  StreamSubscription? itemsSub;
  StreamSubscription? claimsSub;

  User get user => widget.user;
  String get uid => widget.user.uid;

  String get displayName {
    final n = user.displayName ?? '';
    if (n.isNotEmpty) return n;
    return user.email ?? 'FindIt User';
  }

  @override
  void initState() {
    super.initState();
    final db = FirebaseFirestore.instance;

    lastSeen = user.metadata.creationTime ?? DateTime.now();
    db.collection('users').doc(uid).get().then((d) {
      final ts = d.data()?['lastSeen'];
      if (ts is Timestamp && mounted) setState(() => lastSeen = ts.toDate());
    }).catchError((_) {});
    db.collection('admins').doc(uid).get().then((d) {
      if (mounted) setState(() => isAdmin = d.exists);
    }).catchError((_) {});

    itemsSub = db
        .collection('items')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snap) {
        final fresh = <LostItem>[];
        if (initialItemsLoaded) {
          for (final c in snap.docChanges) {
            if (c.type == DocumentChangeType.added &&
                !c.doc.metadata.hasPendingWrites) {
              final it = LostItem.fromDoc(c.doc);
              if (it.reporterUid != uid) fresh.add(it);
            }
          }
        }
        setState(() {
          items = snap.docs.map((d) => LostItem.fromDoc(d)).toList();
          loading = false;
          loadError = null;
        });
        initialItemsLoaded = true;
        if (fresh.isNotEmpty) showNewItemBanner(fresh.first, fresh.length);
      },
      onError: (e) {
        setState(() {
          loadError = '$e';
          loading = false;
        });
      },
    );

    claimsSub = db
        .collection('claims')
        .where('ownerUid', isEqualTo: uid)
        .snapshots()
        .listen(
          (snap) {
        final list = snap.docs.map((d) => ClaimRecord.fromMap(d.data())).toList();
        list.sort((a, b) => b.time.compareTo(a.time));
        setState(() => claims = list);
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    itemsSub?.cancel();
    claimsSub?.cancel();
    searchC.dispose();
    super.dispose();
  }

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

  List<LostItem> get myItems =>
      items.where((i) => i.reporterUid == uid).toList();

  Future<void> addItem(LostItem item) async {
    await FirebaseFirestore.instance.collection('items').add(item.toMap());
  }

  Future<void> markResolved(LostItem item) async {
    try {
      await FirebaseFirestore.instance
          .collection('items')
          .doc(item.id)
          .update({'resolved': true});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update nahi hua: $e')),
        );
      }
    }
  }

  Future<void> addClaim(LostItem item, ClaimRecord record) async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    batch.set(db.collection('claims').doc(), record.toMap());
    batch.update(db.collection('items').doc(item.id), {'resolved': true});
    await batch.commit();
  }

  // ---------------- NOTIFICATIONS ----------------

  List<LostItem> get othersItems =>
      items.where((i) => i.reporterUid != uid).toList();

  int get unreadCount =>
      othersItems.where((i) => i.createdAt.isAfter(lastSeen)).length;

  Future<void> markSeen() async {
    final now = DateTime.now();
    setState(() => lastSeen = now);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {'lastSeen': Timestamp.fromDate(now)},
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  void showNewItemBanner(LostItem item, int count) {
    if (!mounted) return;
    final msg = count > 1
        ? '$count new reports posted'
        : (item.type == 'Found'
        ? 'Someone found: ${item.title} • ${item.location}'
        : 'Someone lost: ${item.title} • ${item.location}');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          backgroundColor: purpleColor,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'VIEW',
            textColor: Colors.white,
            onPressed: () =>
            count > 1 ? showNotifications() : showItemDetails(item),
          ),
        ),
      );
  }

  void showNotifications() {
    final before = lastSeen;
    final list = othersItems.take(30).toList();
    markSeen();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 22, 24, 8),
                child: Text(
                  'Notifications',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              Flexible(
                child: list.isEmpty
                    ? const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No notifications yet.',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                )
                    : ListView.builder(
                  shrinkWrap: true,
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final it = list[i];
                    final isNew = it.createdAt.isAfter(before);
                    final verb = it.type == 'Found' ? 'found' : 'lost';
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: purpleColor.withOpacity(0.2),
                        child: Icon(placeIcon(it.placeType)),
                      ),
                      title: Text(
                        '${it.reporterName} $verb: ${it.title}',
                        style: TextStyle(
                          fontWeight:
                          isNew ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text('${it.location} • ${it.date}'),
                      trailing: isNew
                          ? const Icon(Icons.circle,
                          size: 10, color: purpleColor)
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        showItemDetails(it);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- ADMIN DELETE ----------------

  Future<void> deleteItem(LostItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this report?'),
        content: Text('"${item.title}" sabke liye hamesha ke liye hat jayega.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await FirebaseFirestore.instance
          .collection('items')
          .doc(item.id)
          .delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report delete ho gayi.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete nahi hua: $e')),
        );
      }
    }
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
        ownerUid: uid,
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
    final list = filteredItems;

    final Widget? status = loading
        ? const Padding(
      padding: EdgeInsets.all(40),
      child: Center(child: CircularProgressIndicator()),
    )
        : loadError != null
        ? Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        'Data load nahi hua.\nFirestore rules publish kiye?\n\n$loadError',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.redAccent),
      ),
    )
        : list.isEmpty
        ? const Padding(
      padding: EdgeInsets.all(40),
      child: Center(
        child: Text(
          'No matching items found.',
          style: TextStyle(color: Colors.white60),
        ),
      ),
    )
        : null;

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: 1 + (status != null ? 1 : list.length),
      itemBuilder: (context, i) {
        if (i == 0) return homeHeader();
        if (status != null) return status;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: itemCard(list[i - 1]),
        );
      },
    );
  }

  Widget homeHeader() {
    return Padding(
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
              Row(
                children: [
                  IconButton(
                    onPressed: showNotifications,
                    icon: Badge(
                      isLabelVisible: unreadCount > 0,
                      label: Text('$unreadCount'),
                      child: const Icon(Icons.notifications_outlined, size: 28),
                    ),
                  ),
                  const CircleAvatar(
                    backgroundColor: cardColor,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),

          // SEARCH
          TextField(
            controller: searchC,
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
    final bytes = item.imageBytes;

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
            bytes != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: memImage(bytes, height: 55, width: 55),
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
    final isOwner = item.reporterUid == uid;
    final bytes = item.imageBytes;
    final itemClaims = claims.where((c) => c.itemId == item.id).toList();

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
                  if (bytes != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: memImage(
                          bytes,
                          height: 200,
                          width: double.infinity,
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
                  if (!item.resolved && !isOwner)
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
                  if (!item.resolved && item.type == 'Found' && isOwner)
                    SizedBox(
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
                  if (!item.resolved && item.type == 'Found' && !isOwner)
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          showClaimInfo(item);
                        },
                        child: const Text('I think this item is mine'),
                      ),
                    ),
                  if (isAdmin)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            deleteItem(item);
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete report (Admin)'),
                        ),
                      ),
                    ),
                  if (isOwner && itemClaims.isNotEmpty) ...[
                    const Divider(height: 30),
                    const Text(
                      'Handover history',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...itemClaims.map(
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
        content: SelectableText(
          'Reporter: ${item.reporterName}\n'
              'Email: ${item.contact}\n\n'
              'Apni pehchaan ki details sirf reporter ko private me batana.',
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
    final mine = myItems;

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
            child: mine.isEmpty
                ? const Center(child: Text('No reports yet.'))
                : ListView.builder(
              itemCount: mine.length,
              itemBuilder: (context, index) {
                final item = mine[index];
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
    final list = claims.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.phone.contains(q) ||
          c.idNumber.toLowerCase().contains(q) ||
          c.itemTitle.toLowerCase().contains(q);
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
            'Kisne kaunsa saman liya — sirf aapko dikhta hai.',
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
                final c = list[i];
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
                        c.itemTitle,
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
    final mine = myItems;

    return SingleChildScrollView(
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
          Text(
            displayName,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            user.email ?? '',
            style: const TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 30),
          profileTile(
            Icons.inventory_2,
            'My Reports',
            '${mine.length} reports',
          ),
          profileTile(
            Icons.check_circle,
            'Resolved Items',
            '${mine.where((e) => e.resolved).length} resolved',
          ),
          profileTile(
            Icons.fact_check,
            'Handovers',
            '${claims.length} recorded',
          ),
          if (isAdmin)
            profileTile(
              Icons.admin_panel_settings,
              'Admin',
              'You can delete wrong reports',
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
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: confirmLogout,
              icon: const Icon(Icons.logout, color: Colors.redAccent),
              label: const Text(
                'Logout',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ),
          const SizedBox(height: 24),
          developerCard(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget developerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6558C9), Color(0xFF344C91)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DEVELOPERS',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 2,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < developers.length; i++) ...[
            if (i > 0) const Divider(height: 24, color: Colors.white24),
            devBlock(developers[i]),
          ],
          const SizedBox(height: 14),
          const Center(
            child: Text(
              'Made with Flutter and Firebase',
              style: TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget devBlock(DevInfo d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 24,
              backgroundColor: Colors.white24,
              child: Icon(Icons.code, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(d.role, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        devRow(Icons.groups, d.team),
        devRow(
          Icons.email_outlined,
          d.email,
              () => launchUrl(Uri.parse('mailto:${d.email}')),
        ),
        if (d.github.isNotEmpty)
          devRow(
            Icons.link,
            'GitHub',
                () => launchUrl(
              Uri.parse(d.github),
              mode: LaunchMode.externalApplication,
            ),
          ),
      ],
    );
  }

  Widget devRow(IconData icon, String text, [VoidCallback? onTap]) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.white70),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }

  void confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Aapka data safe rahega. Dobara login karke wapas aa sakte ho.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              FirebaseAuth.instance.signOut();
            },
            child: const Text('Logout'),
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
  final Future<void> Function(LostItem) onSubmit;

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
  final contactController = TextEditingController(
    text: FirebaseAuth.instance.currentUser?.email ?? '',
  );
  final rewardController = TextEditingController();
  final transportC = TextEditingController();
  final coachC = TextEditingController();
  final seatC = TextEditingController();
  final fromC = TextEditingController();
  final toC = TextEditingController();

  String category = 'Books';
  String placeType = 'College';
  DateTime? pickedDate;

  Uint8List? imageBytes;
  double? lat, lng;
  bool locating = false;
  bool saving = false;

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
    try {
      final x = await ImagePicker()
          .pickImage(source: source, imageQuality: 50, maxWidth: 800);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 700 * 1024) {
        snack('Photo bahut badi hai, chhoti photo chuno.');
        return;
      }
      setState(() => imageBytes = bytes);
    } catch (e) {
      snack('Photo nahi mil payi.');
    }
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

  Future<void> submitForm() async {
    if (!formKey.currentState!.validate()) return;

    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;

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
      reporterUid: u.uid,
      reporterName: (u.displayName ?? '').isNotEmpty
          ? u.displayName!
          : (u.email ?? 'User'),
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
      type: widget.type,
      date: dateText,
      reward: int.tryParse(rewardController.text.trim()) ?? 0,
      imageB64: imageBytes == null ? null : base64Encode(imageBytes!),
      lat: lat,
      lng: lng,
      createdAt: DateTime.now(),
    );

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => saving = true);
    try {
      await widget.onSubmit(newItem);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('${widget.type} item report added successfully!'),
          backgroundColor: greenColor,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        snack('Save nahi hua: $e');
      }
    }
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
              if (imageBytes != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: memImage(
                      imageBytes!,
                      height: 160,
                      width: double.infinity,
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
                  onPressed: saving ? null : submitForm,
                  icon: saving
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.check),
                  label: Text(saving ? 'Saving...' : 'Submit Report'),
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
  final String ownerUid;
  final Future<void> Function(ClaimRecord) onSubmit;

  const ClaimForm({
    super.key,
    required this.item,
    required this.ownerUid,
    required this.onSubmit,
  });

  @override
  State<ClaimForm> createState() => _ClaimFormState();
}

class _ClaimFormState extends State<ClaimForm> {
  final formKey = GlobalKey<FormState>();
  final nameC = TextEditingController();
  final phoneC = TextEditingController();
  final idC = TextEditingController();
  final proofC = TextEditingController();
  final handedByC = TextEditingController(
    text: FirebaseAuth.instance.currentUser?.displayName ?? '',
  );

  bool saving = false;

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

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => saving = true);
    try {
      await widget.onSubmit(
        ClaimRecord(
          itemId: widget.item.id,
          itemTitle: widget.item.title,
          ownerUid: widget.ownerUid,
          name: nameC.text.trim(),
          phone: phoneC.text.trim(),
          idNumber: idC.text.trim(),
          proofNote: proofC.text.trim(),
          handedBy: handedByC.text.trim(),
          time: DateTime.now(),
        ),
      );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Handover recorded.'),
          backgroundColor: greenColor,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        messenger.showSnackBar(
          SnackBar(content: Text('Save nahi hua: $e')),
        );
      }
    }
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
                  onPressed: saving ? null : submit,
                  icon: saving
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.check),
                  label: Text(saving ? 'Saving...' : 'Confirm Handover'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}