import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const PMusicApp());
}

class PMusicApp extends StatelessWidget {
  const PMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'P Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF1DB954),
          secondary: Color(0xFF1DB954),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF181818),
          selectedItemColor: Color(0xFF1DB954),
          unselectedItemColor: Colors.grey,
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class Song {
  final String title;
  final String artist;
  final String duration;
  final bool isPremium;

  const Song({
    required this.title,
    required this.artist,
    required this.duration,
    this.isPremium = false,
  });
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);
  bool _isLoggedIn = false;
  bool _isLoading = true;
  String _userName = 'Guest User';
  String _userEmail = 'guest@pmusic.app';

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
      _userName = prefs.getString('userName') ?? 'Guest User';
      _userEmail = prefs.getString('userEmail') ?? 'guest@pmusic.app';
      _isLoading = false;
    });
  }

  Future<void> _signInWithGoogle() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userName', account.displayName ?? 'P Music User');
        await prefs.setString('userEmail', account.email);
        setState(() {
          _isLoggedIn = true;
          _userName = account.displayName ?? 'P Music User';
          _userEmail = account.email;
        });
      }
    } catch (_) {
      if (!mounted) return;
      _continueAsGuest();
    }
  }

  Future<void> _continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userName', 'Guest User');
    await prefs.setString('userEmail', 'guest@pmusic.app');
    setState(() {
      _isLoggedIn = true;
      _userName = 'Guest User';
      _userEmail = 'guest@pmusic.app';
    });
  }

  Future<void> _signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    setState(() {
      _isLoggedIn = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_isLoggedIn) {
      return Scaffold(
        body: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1DB954), Color(0xFF121212)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.45],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.music_note_rounded, size: 96, color: Colors.white),
              const SizedBox(height: 16),
              const Text(
                'P Music',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Stream your favorite music from Telegram channels',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _signInWithGoogle,
                  icon: const Icon(Icons.login, color: Colors.black),
                  label: const Text(
                    'Continue with Google',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _continueAsGuest,
                child: const Text(
                  'Continue as Guest',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return MainHomePage(
      userName: _userName,
      userEmail: _userEmail,
      onSignOut: _signOut,
    );
  }
}

class MainHomePage extends StatefulWidget {
  final String userName;
  final String userEmail;
  final VoidCallback onSignOut;

  const MainHomePage({
    super.key,
    required this.userName,
    required this.userEmail,
    required this.onSignOut,
  });

  @override
  State<MainHomePage> createState() => _MainHomePageState();
}

class _MainHomePageState extends State<MainHomePage> {
  int _selectedIndex = 0;
  bool _isPremium = false;
  bool _isPlaying = false;
  Song? currentSong;
  String _telegramChannel = '@pmusic_channel';

  final List<Song> _songs = const [
    Song(title: 'It\'s Okay', artist: 'Hlwan Paing', duration: '3:45'),
    Song(title: 'No More Cry', artist: 'Yair Yint Aung & Htet Yan', duration: '4:12'),
    Song(title: 'Lwan Po Taung', artist: 'Featured Artist', duration: '3:58'),
    Song(title: 'Midnight Vibe', artist: 'P Music Exclusive', duration: '3:30', isPremium: true),
    Song(title: 'City Lights', artist: 'Lo-Fi Beats', duration: '2:55', isPremium: true),
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isPremium = prefs.getBool('isPremium') ?? false;
      _telegramChannel = prefs.getString('telegramChannel') ?? '@pmusic_channel';
    });
  }

  Future<void> _activatePremium() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isPremium', true);
    setState(() {
      _isPremium = true;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Premium activated!')),
    );
  }

  void _playSong(Song song) {
    if (song.isPremium && !_isPremium) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upgrade to Premium to play this track')),
      );
      setState(() => _selectedIndex = 1);
      return;
    }
    setState(() {
      currentSong = song;
      _isPlaying = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(),
      _buildPremiumTab(),
      _buildSettingsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('P Music', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF181818),
        elevation: 0,
        actions: [
          if (_isPremium)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Chip(
                label: Text('PRO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                backgroundColor: Color(0xFF1DB954),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: pages[_selectedIndex]),
          if (currentSong != null) _buildMiniPlayer(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.workspace_premium_rounded), label: 'Premium'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.telegram, color: Colors.lightBlueAccent, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Connected Telegram Channel',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    Text(
                      _telegramChannel,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Tracks',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._songs.map((song) {
          final isCurrent = currentSong?.title == song.title;
          return Card(
            color: isCurrent ? const Color(0xFF282828) : const Color(0xFF181818),
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isCurrent ? const Color(0xFF1DB954) : Colors.grey[800],
                child: Icon(
                  song.isPremium && !_isPremium ? Icons.lock : Icons.music_note,
                  color: Colors.white,
                ),
              ),
              title: Text(song.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${song.artist} • ${song.duration}'),
              trailing: song.isPremium
                  ? const Text('PRO', style: TextStyle(color: Color(0xFF1DB954), fontWeight: FontWeight.bold))
                  : const Icon(Icons.play_arrow_rounded),
              onTap: () => _playSong(song),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPremiumTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1DB954), Color(0xFF0E5E2A)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.workspace_premium, size: 42, color: Colors.white),
              const SizedBox(height: 12),
              Text(
                _isPremium ? 'Premium Active' : 'Upgrade to P Music Pro',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 8),
              const Text(
                '• Ad-free listening\n• Unlock exclusive PRO tracks\n• High quality Telegram audio streaming',
                style: TextStyle(color: Colors.white, height: 1.5),
              ),
              const SizedBox(height: 20),
              if (!_isPremium)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _activatePremium,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: const Text('Activate Premium (Demo)', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(widget.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(widget.userEmail),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.telegram, color: Colors.lightBlueAccent),
          title: const Text('Telegram Channel'),
          subtitle: Text(_telegramChannel),
          onTap: () {
            final controller = TextEditingController(text: _telegramChannel);
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Set Telegram Channel'),
                content: TextField(
                  controller: controller,
                  decoration: const InputDecoration(hintText: '@your_channel'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final value = controller.text.trim();
                      if (value.isNotEmpty) {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('telegramChannel', value);
                        setState(() => _telegramChannel = value);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
            );
          },
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.redAccent),
          title: const Text('Sign Out', style: TextStyle(color: Colors.redAccent)),
          onTap: widget.onSignOut,
        ),
      ],
    );
  }

  Widget _buildMiniPlayer() {
    return Container(
      color: const Color(0xFF222222),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.music_note, color: Color(0xFF1DB954)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  currentSong!.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  currentSong!.artist,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 32),
            onPressed: () => setState(() => _isPlaying = !_isPlaying),
          ),
        ],
      ),
    );
  }
}
