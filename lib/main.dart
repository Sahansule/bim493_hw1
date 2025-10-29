import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const DeptApp());

class DeptApp extends StatelessWidget {
  const DeptApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Department Application',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: false),
      navigatorKey: navigatorKey,
      home: const Gate(),
    );
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  Future<bool> _isLoggedIn() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('logged_in') ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isLoggedIn(),
      builder: (c, s) {
        if (!s.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return s.data! ? const HomePage() : const LoginPage();
      },
    );
  }
}

Future<Map<String, String>> _loadUsers() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getString('users_json');
  if (raw == null || raw.isEmpty) return {};
  final obj = jsonDecode(raw);
  return (obj as Map).map((k, v) => MapEntry(k.toString(), v.toString()));
}

Future<void> _saveUsers(Map<String, String> users) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('users_json', jsonEncode(users));
}


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final u = TextEditingController();
  final p = TextEditingController();

  Future<void> _login() async {
    final uname = u.text.trim();
    final pass = p.text;

    final users = await _loadUsers();
    final ok = users[uname] == pass;

    if (ok) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('logged_in', true);

      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ok(context, 'Log In Successful!', 'You will be redirected to the Main Page!'),
      );
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
    } else {
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ok(context, 'Log In Failed!', 'Please try again!'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ScaffoldForm(
      title: 'Login',
      children: [
        TextField(
          controller: u,
          decoration: const InputDecoration(labelText: 'Username', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: p,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _login, child: const Text('Log In'))),
        TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpPage())),
          child: const Text('Sign Up'),
        ),
      ],
    );
  }
}


class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});
  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final u = TextEditingController();
  final p = TextEditingController();

  Future<void> _signUp() async {
    final uname = u.text.trim();
    final pass = p.text;

    if (uname.isEmpty || pass.isEmpty) {
      if (!mounted) return;
      await showDialog(context: context, builder: (_) => _ok(context, 'Eksik Bilgi', 'Alanlar boş olamaz.'));
      return;
    }

    final users = await _loadUsers();
    if (users.containsKey(uname)) {
      if (!mounted) return;
      await showDialog(context: context, builder: (_) => _ok(context, 'Sign Up Unsuccessful', 'Username already exists.'));
      return;
    }

    users[uname] = pass;
    await _saveUsers(users);

    if (!mounted) return;
    await showDialog(context: context, builder: (_) => _ok(context, 'Sign Up Successful', 'Now you can Log In.'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return _ScaffoldForm(
      title: 'Sign Up',
      children: [
        TextField(
          controller: u,
          decoration: const InputDecoration(labelText: 'Username', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: p,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _signUp, child: const Text('Sign Up'))),
      ],
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late final TabController _tab;

  Future<void> _logout() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('logged_in', false);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this, initialIndex: 1);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Department Application'),
        actions: [
          IconButton(tooltip: 'Logout', icon: const Icon(Icons.logout), onPressed: _logout),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          labelPadding: const EdgeInsets.symmetric(horizontal: 18),
          tabs: const [
            Tab(text: 'HAKKINDA'),
            Tab(text: 'KİŞİLER'),
            Tab(text: 'ALTYAPI'),
            Tab(text: 'DERSLER'),
          ],
          onTap: (i) {
            if (i == 1 || i == 2) {
              _tab.index = i;
            } else {
              final prev = _tab.previousIndex;
              Future.microtask(() => _tab.index = prev);
            }
          },
        ),
      ),
      body: TabBarView(
        controller: _tab,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          _AboutTabPlaceholder(),
          PeoplePage(),
          InfrastructurePage(),
          _CoursesTabPlaceholder(),
        ],
      ),
    );
  }
}

class _AboutTabPlaceholder extends StatelessWidget {
  const _AboutTabPlaceholder({super.key});
  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(child: Center(child: Text('About (placeholder)')));
}

class _CoursesTabPlaceholder extends StatelessWidget {
  const _CoursesTabPlaceholder({super.key});
  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(child: Center(child: Text('Courses (placeholder)')));
}


class Instructor {
  final String name;
  final String email;
  final String phone;
  final String imageAsset;
  const Instructor({
    required this.name,
    required this.email,
    required this.phone,
    required this.imageAsset,
  });
}

class RoomInfo {
  final String name;
  final int capacity;
  final String imageAsset;
  const RoomInfo({required this.name, required this.capacity, required this.imageAsset});
}

class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key});

  static final List<Instructor> instructors = [
    Instructor(
      name: 'Dr. Öğr. Üyesi Murat ÖZTÜRK',
      email: 'murat@uni.edu.tr',
      phone: '05050000000',
      imageAsset: 'assets/insan1.jpg',
    ),
    Instructor(
      name: 'Doç. Dr. Emine KARAHAN',
      email: 'emine@uni.edu.tr',
      phone: '05050000001',
      imageAsset: 'assets/insan2.jpg',
    ),
    Instructor(
      name: 'Dr. Öğr. Üyesi Hakan YILDIZ',
      email: 'hakan@uni.edu.tr',
      phone: '05050000002',
      imageAsset: 'assets/insan3.jpg',
    ),
    Instructor(
      name: 'Dr. Öğr. Üyesi Ayşe YILMAZ',
      email: 'ayse@uni.edu.tr',
      phone: '05050000003',
      imageAsset: 'assets/insan4.jpg',
    ),
  ];

  Future<void> _confirmAndCall(BuildContext context, Instructor i) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Dial a Number'),
        content: Text('Would you like to call ${i.name}?\n${i.phone}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ],
      ),
    ) ??
        false;

    if (!ok) return;

    final uri = Uri(scheme: 'tel', path: i.phone);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dialer could not be opened')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: instructors.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (c, idx) {
        final i = instructors[idx];
        return Card(
          elevation: 1.5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(i.imageAsset, width: 56, height: 56, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(i.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(i.email, style: const TextStyle(color: Colors.black54)),
                      Text('GSM: ${i.phone}', style: const TextStyle(color: Colors.black54)),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => _confirmAndCall(c, i),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  child: const Text('CALL'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class InfrastructurePage extends StatelessWidget {
  const InfrastructurePage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<RoomInfo> rooms = List.generate(
      8,
          (i) => RoomInfo(name: 'Derslik-B${i + 1}', capacity: 15 + i * 3, imageAsset: 'assets/classroom.jpg'),
    );

    return ListView.separated(
      itemCount: rooms.length,
      separatorBuilder: (_, __) => const Divider(height: 0),
      itemBuilder: (c, i) {
        final r = rooms[i];
        return ListTile(
          title: Text(r.name),
          subtitle: Text('Kapasite: ${r.capacity}'),
          trailing: InkWell(
            onDoubleTap: () => Navigator.push(
              c,
              MaterialPageRoute(builder: (_) => ImageFullscreenPage(imagePath: r.imageAsset)),
            ),
            child: const Icon(Icons.photo),
          ),
        );
      },
    );
  }
}

class ImageFullscreenPage extends StatelessWidget {
  final String imagePath;
  const ImageFullscreenPage({super.key, required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black),
      body: Center(child: InteractiveViewer(child: Image.asset(imagePath))),
    );
  }
}

class _ScaffoldForm extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _ScaffoldForm({required this.title, required this.children, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Department Application')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

AlertDialog _ok(BuildContext context, String title, String msg) => AlertDialog(
  title: Text(title),
  content: Text(msg),
  actions: [
    TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
  ],
);
