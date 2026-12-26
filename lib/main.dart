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
  final String photo;

  const DevInfo({
    required this.name,
    required this.role,
    required this.team,
    required this.email,
    this.github = '',
    this.photo = '',
  });
}

const List<DevInfo> developers = [
  DevInfo(
    name: 'Satendra Dohar',
    role: 'Flutter Developer • AI/ML',
    team: 'Team Volcaz',
    email: 'satendradohar50@gmail.com',
    github: 'https://github.com/satendradohar50-sketch',
    photo: 'assets/images/satendra.png',
  ),
  DevInfo(
    name: 'Tanishk Dehariya',
    role: 'Flutter Developer',
    team: 'Team Volcaz',
    email: 'tanishkdehariya@gmail.com',
    photo: 'assets/images/tanishk.png',
  ),
];

// ---------------- HELPERS ----------------

String? activeChatId;

Widget logoImage(double height) {
  return Image.asset(
    'assets/images/logo.png',
    height: height,
    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
  );
}

String hm(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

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

class ChatInfo {
  final String id;
  final String itemId;
  final String itemTitle;
  final String reporterUid;
  final String reporterName;
  final String requesterUid;
  final String requesterName;
  final String lastMessage;
  final String lastSenderUid;
  final DateTime? lastTime;
  final Map<String, DateTime> lastRead;

  ChatInfo({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.reporterUid,
    required this.reporterName,
    required this.requesterUid,
    required this.requesterName,
    this.lastMessage = '',
    this.lastSenderUid = '',
    this.lastTime,
    this.lastRead = const {},
  });

  String otherName(String uid) =>
      uid == reporterUid ? requesterName : reporterName;

  bool isUnread(String uid) {
    if (lastMessage.isEmpty || lastSenderUid == uid || lastTime == null) {
      return false;
    }
    final r = lastRead[uid];
    return r == null || lastTime!.isAfter(r);
  }

  Map<String, dynamic> toNewMap() => {
    'participants': [reporterUid, requesterUid],
    'itemId': itemId,
    'itemTitle': itemTitle,
    'reporterUid': reporterUid,
    'reporterName': reporterName,
    'requesterUid': requesterUid,
    'requesterName': requesterName,
    'lastMessage': '',
    'lastSenderUid': '',
    'lastTime': Timestamp.now(),
    'lastRead': {},
  };

  factory ChatInfo.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final read = <String, DateTime>{};
    final lr = m['lastRead'];
    if (lr is Map) {
      lr.forEach((k, v) {
        if (v is Timestamp) read[k.toString()] = v.toDate();
      });
    }
    return ChatInfo(
      id: d.id,
      itemId: m['itemId'] ?? '',
      itemTitle: m['itemTitle'] ?? '',
      reporterUid: m['reporterUid'] ?? '',
      reporterName: m['reporterName'] ?? 'User',
      requesterUid: m['requesterUid'] ?? '',
      requesterName: m['requesterName'] ?? 'User',
      lastMessage: m['lastMessage'] ?? '',
      lastSenderUid: m['lastSenderUid'] ?? '',
      lastTime: (m['lastTime'] as Timestamp?)?.toDate(),
      lastRead: read,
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
                    Row(
                      children: [
                        logoImage(52),
                        const SizedBox(width: 12),
                        const Text(
                          'FINDIT',
                          style: TextStyle(
                            color: purpleColor,
                            letterSpacing: 4,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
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
  StreamSubscription? chatsSub;
  List<ChatInfo> chats = [];
  bool chatsLoaded = false;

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

    db.collection('users').doc(uid).set({
      'uid': uid,
      'name': displayName,
      'email': user.email ?? '',
      'createdAt':
      Timestamp.fromDate(user.metadata.creationTime ?? DateTime.now()),
      'lastActive': Timestamp.now(),
    }, SetOptions(merge: true)).catchError((_) {});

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

    chatsSub = db
        .collection('chats')
        .where('participants', arrayContains: uid)
        .snapshots()
        .listen(
          (snap) {
        ChatInfo? fresh;
        if (chatsLoaded) {
          for (final c in snap.docChanges) {
            if (c.type == DocumentChangeType.removed) continue;
            final ch = ChatInfo.fromDoc(c.doc);
            if (ch.isUnread(uid) &&
                ch.id != activeChatId &&
                !c.doc.metadata.hasPendingWrites) {
              fresh = ch;
            }
          }
        }
        setState(() {
          chats = snap.docs.map((d) => ChatInfo.fromDoc(d)).toList();
        });
        chatsLoaded = true;
        if (fresh != null) showMessageBanner(fresh);
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    itemsSub?.cancel();
    claimsSub?.cancel();
    chatsSub?.cancel();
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

  // ---------------- MESSAGES ----------------

  int get unreadChats => chats.where((c) => c.isUnread(uid)).length;

  void openChat(LostItem item) {
    final chat = ChatInfo(
      id: '${item.id}_$uid',
      itemId: item.id,
      itemTitle: item.title,
      reporterUid: item.reporterUid,
      reporterName: item.reporterName,
      requesterUid: uid,
      requesterName: displayName,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(chat: chat, uid: uid)),
    );
  }

  void openAdmin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminScreen(items: items)),
    );
  }

  void openMessages() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MessagesScreen(uid: uid)),
    );
  }

  void showMessageBanner(ChatInfo ch) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${ch.otherName(uid)}: ${ch.lastMessage}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: purpleColor,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'OPEN',
            textColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(chat: ch, uid: uid),
              ),
            ),
          ),
        ),
      );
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
      buildDevelopers(),
      ReviewsPage(uid: uid, userName: displayName, isAdmin: isAdmin),
      build3DCampus(),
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
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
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
          NavigationDestination(
            icon: Icon(Icons.code),
            selectedIcon: Icon(Icons.code),
            label: 'Dev Team',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_outline),
            selectedIcon: Icon(Icons.star),
            label: 'Reviews',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_in_ar_outlined),
            selectedIcon: Icon(Icons.view_in_ar),
            label: '3D Campus',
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
                children: [
                  Row(
                    children: [
                      logoImage(28),
                      const SizedBox(width: 8),
                      const Text(
                        'FINDIT',
                        style: TextStyle(
                          color: purpleColor,
                          letterSpacing: 4,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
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
                    onPressed: openMessages,
                    icon: Badge(
                      isLabelVisible: unreadChats > 0,
                      label: Text('$unreadChats'),
                      child: const Icon(Icons.chat_bubble_outline, size: 26),
                    ),
                  ),
                  IconButton(
                    onPressed: showNotifications,
                    icon: Badge(
                      isLabelVisible: unreadCount > 0,
                      label: Text('$unreadCount'),
                      child: const Icon(Icons.notifications_outlined, size: 28),
                    ),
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
                          openChat(item);
                        },
                        icon: const Icon(Icons.chat),
                        label: const Text('Message Reporter'),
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
              'Admin Dashboard',
              'All users, logins and posts',
              openAdmin,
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
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget build3DCampus() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          '3D Campus',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ये जो 3D व्यू का फीचर है, ये ओनली कॉलेज आईडी पर ही विज़ुअल है '
                    'और अभी इस पर काम चल रहा है।',
                style: TextStyle(fontSize: 15, height: 1.5),
              ),
              SizedBox(height: 14),
              Text(
                'The work is under processing on 3D Campus View. This feature '
                    'is visible only with a college ID, or if you are within the '
                    'college distance range.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildDevelopers() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Developers',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'The team behind FindIt.',
          style: TextStyle(color: Colors.white60),
        ),
        const SizedBox(height: 20),
        for (final d in developers) devCard(d),
        const SizedBox(height: 6),
        const Center(
          child: Text(
            'Made with Flutter and Firebase',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget devAvatar(DevInfo d, {double radius = 36}) {
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: Colors.white24,
      child: Icon(Icons.person, size: radius, color: Colors.white),
    );
    if (d.photo.isEmpty) return fallback;
    return ClipOval(
      child: Image.asset(
        d.photo,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  Widget devCard(DevInfo d) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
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
          Row(
            children: [
              devAvatar(d),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      d.role,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
      ),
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

  Widget profileTile(IconData icon, String title, String subtitle,
      [VoidCallback? onTap]) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: purpleColor),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: onTap != null ? const Icon(Icons.chevron_right) : null,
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


// ---------------- MESSAGES (INBOX) ----------------

class MessagesScreen extends StatefulWidget {
  final String uid;

  const MessagesScreen({super.key, required this.uid});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  StreamSubscription? sub;
  List<ChatInfo> chats = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    sub = FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: widget.uid)
        .snapshots()
        .listen(
          (snap) {
        final list = snap.docs
            .map((d) => ChatInfo.fromDoc(d))
            .where((c) => c.lastMessage.isNotEmpty)
            .toList();
        list.sort((a, b) => (b.lastTime ?? DateTime(2000))
            .compareTo(a.lastTime ?? DateTime(2000)));
        if (mounted) {
          setState(() {
            chats = list;
            loading = false;
          });
        }
      },
      onError: (_) {
        if (mounted) setState(() => loading = false);
      },
    );
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF151D32),
        title: const Text('Messages'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : chats.isEmpty
          ? const Center(
        child: Text(
          'No messages yet.',
          style: TextStyle(color: Colors.white60),
        ),
      )
          : ListView.builder(
        itemCount: chats.length,
        itemBuilder: (context, i) {
          final c = chats[i];
          final unread = c.isUnread(widget.uid);
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: purpleColor.withOpacity(0.2),
              child: const Icon(Icons.person),
            ),
            title: Text(
              c.otherName(widget.uid),
              style: TextStyle(
                fontWeight:
                unread ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            subtitle: Text(
              '${c.itemTitle}\n${c.lastMessage}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            trailing: unread
                ? const Icon(Icons.circle,
                size: 12, color: purpleColor)
                : null,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ChatScreen(chat: c, uid: widget.uid),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------- CHAT SCREEN ----------------

class ChatScreen extends StatefulWidget {
  final ChatInfo chat;
  final String uid;

  const ChatScreen({super.key, required this.chat, required this.uid});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final textC = TextEditingController();
  final scrollC = ScrollController();
  StreamSubscription? sub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> docs = [];
  bool ready = false;
  String? error;

  late final DocumentReference<Map<String, dynamic>> ref =
  FirebaseFirestore.instance.collection('chats').doc(widget.chat.id);

  @override
  void initState() {
    super.initState();
    activeChatId = widget.chat.id;
    init();
  }

  Future<void> init() async {
    try {
      final snap = await ref.get();
      if (!snap.exists) await ref.set(widget.chat.toNewMap());
      sub = ref.collection('messages').orderBy('time').snapshots().listen(
            (s) {
          if (!mounted) return;
          setState(() {
            docs = s.docs;
            ready = true;
          });
          markSeen(s.docs);
          scrollDown();
        },
        onError: (e) {
          if (mounted) {
            setState(() {
              error = '$e';
              ready = true;
            });
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
          ready = true;
        });
      }
    }
  }

  // Doosre ke bheje messages "seen" mark karo (sender ko blue tick dikhega)
  Future<void> markSeen(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> list,
      ) async {
    final unseen = list.where((d) {
      final m = d.data();
      return m['senderUid'] != widget.uid && m['seen'] != true;
    }).toList();
    if (unseen.isEmpty) return;
    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final d in unseen) {
        batch.update(d.reference, {'seen': true});
      }
      batch.update(ref, {'lastRead.${widget.uid}': Timestamp.now()});
      await batch.commit();
    } catch (_) {}
  }

  void scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollC.hasClients) {
        scrollC.jumpTo(scrollC.position.maxScrollExtent);
      }
    });
  }

  Future<void> send() async {
    final text = textC.text.trim();
    if (text.isEmpty) return;
    textC.clear();
    final now = Timestamp.now();
    try {
      final batch = FirebaseFirestore.instance.batch();
      batch.set(ref.collection('messages').doc(), {
        'senderUid': widget.uid,
        'text': text,
        'time': now,
        'seen': false,
      });
      batch.update(ref, {
        'lastMessage': text,
        'lastSenderUid': widget.uid,
        'lastTime': now,
        'lastRead.${widget.uid}': now,
      });
      await batch.commit();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message nahi gaya: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    if (activeChatId == widget.chat.id) activeChatId = null;
    sub?.cancel();
    textC.dispose();
    scrollC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final other = widget.chat.otherName(widget.uid);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF151D32),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              other,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.chat.itemTitle,
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: !ready
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                  ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Chat load nahi hua.\nFirestore rules publish kiye?\n\n$error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              )
                  : docs.isEmpty
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Say hello! Item ke baare me poochho.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
              )
                  : ListView.builder(
                controller: scrollC,
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final m = docs[i].data();
                  final mine = m['senderUid'] == widget.uid;
                  final seen = m['seen'] == true;
                  final t = (m['time'] as Timestamp?)?.toDate();
                  return Align(
                    alignment: mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth:
                        MediaQuery.of(context).size.width *
                            0.75,
                      ),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: mine
                            ? purpleColor.withOpacity(0.35)
                            : Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${m['text'] ?? ''}'),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (t != null)
                                Text(
                                  hm(t),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white54,
                                  ),
                                ),
                              if (mine) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  seen
                                      ? Icons.done_all
                                      : Icons.done,
                                  size: 15,
                                  color: seen
                                      ? Colors.lightBlueAccent
                                      : Colors.white54,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: textC,
                      onSubmitted: (_) => send(),
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- ADMIN DASHBOARD ----------------

class AdminScreen extends StatefulWidget {
  final List<LostItem> items;

  const AdminScreen({super.key, required this.items});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String q = '';
  late final Future<AggregateQuerySnapshot> totalPosts =
  FirebaseFirestore.instance.collection('items').count().get();

  Widget statCard(String label, Widget value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: purpleColor),
            const SizedBox(height: 8),
            value,
            Text(label, style: const TextStyle(color: Colors.white60)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF151D32),
        title: const Text('Admin Dashboard'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('lastActive', descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Data load nahi hua.\nFirestore rules publish kiye?\n\n${snap.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final byUid = <String, Map<String, dynamic>>{};
          for (final d in snap.data!.docs) {
            final u = d.data();
            byUid['${u['uid'] ?? d.id}'] = u;
          }
          // Purane users: jinhone abhi naya version nahi khola, unhe posts se nikalo
          for (final it in widget.items) {
            byUid.putIfAbsent(
              it.reporterUid,
                  () => {
                'uid': it.reporterUid,
                'name': it.reporterName,
                'email': it.contact,
                'lastActive': Timestamp.fromDate(it.createdAt),
                'fromPosts': true,
              },
            );
          }
          final all = byUid.values.toList();
          all.sort((a, b) {
            final ta = a['lastActive'] is Timestamp
                ? (a['lastActive'] as Timestamp).toDate()
                : DateTime(2000);
            final tb = b['lastActive'] is Timestamp
                ? (b['lastActive'] as Timestamp).toDate()
                : DateTime(2000);
            return tb.compareTo(ta);
          });
          final list = all.where((u) {
            final text = q.toLowerCase();
            return '${u['name']}'.toLowerCase().contains(text) ||
                '${u['email']}'.toLowerCase().contains(text);
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  statCard(
                    'Users',
                    Text(
                      '${all.length}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Icons.people,
                  ),
                  const SizedBox(width: 12),
                  statCard(
                    'Total posts',
                    FutureBuilder<AggregateQuerySnapshot>(
                      future: totalPosts,
                      builder: (context, s) => Text(
                        '${s.data?.count ?? '-'}',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Icons.inventory_2,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => q = v),
                decoration: const InputDecoration(
                  hintText: 'Search by name or email...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No users found.',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
              for (final u in list) _UserTile(data: u),
            ],
          );
        },
      ),
    );
  }
}

class _UserTile extends StatefulWidget {
  final Map<String, dynamic> data;

  const _UserTile({required this.data});

  @override
  State<_UserTile> createState() => _UserTileState();
}

class _UserTileState extends State<_UserTile> {
  late final Future<AggregateQuerySnapshot> posts = FirebaseFirestore.instance
      .collection('items')
      .where('reporterUid', isEqualTo: '${widget.data['uid']}')
      .count()
      .get();

  String fmt(dynamic ts) {
    if (ts is! Timestamp) return '-';
    final d = ts.toDate();
    return '${d.day}/${d.month}/${d.year} ${hm(d)}';
  }

  @override
  Widget build(BuildContext context) {
    final name = '${widget.data['name'] ?? 'User'}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: purpleColor.withOpacity(0.25),
            child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${widget.data['email'] ?? ''}',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  'ID: ${widget.data['uid'] ?? ''}',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.data['fromPosts'] == true ? 'Last post' : 'Last active'}: ${fmt(widget.data['lastActive'])}',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          FutureBuilder<AggregateQuerySnapshot>(
            future: posts,
            builder: (context, s) => Column(
              children: [
                Text(
                  '${s.data?.count ?? '-'}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: greenColor,
                  ),
                ),
                const Text(
                  'posts',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// ---------------- REVIEWS ----------------

class ReviewsPage extends StatefulWidget {
  final String uid;
  final String userName;
  final bool isAdmin;

  const ReviewsPage({
    super.key,
    required this.uid,
    required this.userName,
    required this.isAdmin,
  });

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  final textC = TextEditingController();
  int rating = 0;
  bool saving = false;
  bool loadedMine = false;

  CollectionReference<Map<String, dynamic>> get col =>
      FirebaseFirestore.instance.collection('reviews');

  @override
  void dispose() {
    textC.dispose();
    super.dispose();
  }

  void snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> submit() async {
    final text = textC.text.trim();
    if (rating == 0) {
      snack('Pehle star rating chuno.');
      return;
    }
    if (text.isEmpty) {
      snack('Review likho.');
      return;
    }
    setState(() => saving = true);
    try {
      await col.doc(widget.uid).set({
        'uid': widget.uid,
        'name': widget.userName,
        'rating': rating,
        'text': text,
        'createdAt': Timestamp.now(),
      });
      if (mounted) snack('Review save ho gaya. Thank you!');
    } catch (e) {
      if (mounted) snack('Review save nahi hua: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> deleteReview(DocumentReference<Map<String, dynamic>> r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this review?'),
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
      await r.delete();
      if (r.id == widget.uid && mounted) {
        setState(() {
          rating = 0;
          textC.clear();
        });
      }
    } catch (e) {
      if (mounted) snack('Delete nahi hua: $e');
    }
  }

  Widget stars(int value, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
            (i) => Icon(
          i < value ? Icons.star : Icons.star_border,
          size: size,
          color: Colors.amber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: col.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Reviews load nahi hue.\nFirestore rules publish kiye?\n\n${snap.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data!.docs;

        if (!loadedMine) {
          loadedMine = true;
          final mine = docs.where((d) => d.id == widget.uid).toList();
          if (mine.isNotEmpty) {
            final m = mine.first.data();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                rating = (m['rating'] as num?)?.toInt() ?? 0;
                textC.text = '${m['text'] ?? ''}';
              });
            });
          }
        }

        final total = docs.fold<int>(
          0,
              (sum, d) => sum + ((d.data()['rating'] as num?)?.toInt() ?? 0),
        );
        final avg = docs.isEmpty ? 0.0 : total / docs.length;
        final hasMine = docs.any((d) => d.id == widget.uid);

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Reviews',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tell us what you think about FindIt.',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 16),

            // SUMMARY
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6558C9), Color(0xFF344C91)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Text(
                    avg.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      stars(avg.round(), size: 20),
                      const SizedBox(height: 4),
                      Text(
                        '${docs.length} reviews',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // WRITE / EDIT
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasMine ? 'Edit your review' : 'Write a review',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(
                      5,
                          (i) => IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => setState(() => rating = i + 1),
                        icon: Icon(
                          i < rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: textC,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'Your review...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving ? null : submit,
                      child: Text(saving ? 'Saving...' : 'Submit review'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // LIST
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'No reviews yet. Be the first!',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
              ),
            for (final d in docs)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: purpleColor.withOpacity(0.25),
                      child: Text(
                        '${d.data()['name'] ?? '?'}'.isEmpty
                            ? '?'
                            : '${d.data()['name']}'[0].toUpperCase(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${d.data()['name'] ?? 'User'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              stars(
                                (d.data()['rating'] as num?)?.toInt() ?? 0,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                    () {
                                  final t = (d.data()['createdAt']
                                  as Timestamp?)
                                      ?.toDate();
                                  return t == null
                                      ? ''
                                      : '${t.day}/${t.month}/${t.year}';
                                }(),
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('${d.data()['text'] ?? ''}'),
                        ],
                      ),
                    ),
                    if (widget.isAdmin || d.id == widget.uid)
                      IconButton(
                        tooltip: widget.isAdmin ? 'Delete (Admin)' : 'Delete',
                        onPressed: () => deleteReview(d.reference),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }
}