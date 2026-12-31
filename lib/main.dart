import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const String kOwnerEmail = 'satpying5@gmail.com';
const String kTelegramChannelUrl = 'https://t.me/pmusic320066';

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
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE50914),
          secondary: Color(0xFF8B0000),
          surface: Color(0xFF141414),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isLoading = true;
  String? _userEmail;
  String? _userName;

  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userEmail = prefs.getString('userEmail');
      _userName = prefs.getString('userName');
      _isLoading = false;
    });
  }

  Future<void> _signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(scopes: ['email']);
      final GoogleSignInAccount? account = await googleSignIn.signIn();

      if (account != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userEmail', account.email);
        await prefs.setString('userName', account.displayName ?? 'User');

        // Owner အကောင့်ဖြစ်ပါက Forever Premium အလိုအလျောက် ပေးမည်
        if (account.email.toLowerCase() == kOwnerEmail.toLowerCase()) {
          await prefs.setBool('isPremium', true);
          await prefs.setBool('isOwnerForever', true);
        }

        setState(() {
          _userEmail = account.email;
          _userName = account.displayName ?? 'User';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Google Login မအောင်မြင်ပါ: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFE50914)),
        ),
      );
    }

    if (_userEmail == null) {
      return Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF4A0404), Color(0xFF0A0A0A), Color(0xFF000000)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.music_note, size: 80, color: Color(0xFFE50914)),
                const SizedBox(height: 16),
                const Text(
                  'P Music',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'ဆက်လက်အသုံးပြုရန် Google အကောင့်ဖြင့် ဝင်ရောက်ပါ',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 40),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE50914),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(Icons.login),
                  label: const Text(
                    'Google အကောင့်ဖြင့် ဝင်မည်',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _signInWithGoogle,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return MainHomePage(
      userEmail: _userEmail!,
      userName: _userName ?? 'User',
      onSignOut: () async {
        final GoogleSignIn googleSignIn = GoogleSignIn();
        await googleSignIn.signOut();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('userEmail');
        await prefs.remove('userName');
        setState(() {
          _userEmail = null;
          _userName = null;
        });
      },
    );
  }
}

class Song {
  final String id;
  final String title;
  final String artist;
  final String duration;
  bool isFavorite;
  bool isDownloaded;

  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.duration,
    this.isFavorite = false,
    this.isDownloaded = false,
  });
}

class MainHomePage extends StatefulWidget {
  final String userEmail;
  final String userName;
  final VoidCallback onSignOut;

  const MainHomePage({
    super.key,
    required this.userEmail,
    required this.userName,
    required this.onSignOut,
  });

  @override
  State<MainHomePage> createState() => _MainHomePageState();
}

class _MainHomePageState extends State<MainHomePage> {
  int _currentIndex = 0;
  bool isPremium = false;
  bool isOwnerForever = false;
  bool isPlaying = false;
  int playedSongsThisMonth = 0;
  DateTime? lastBackPressed;
  Song? currentSong;
  String searchQuery = "";

  final List<Song> songs = [
    Song(id: '1', title: 'မိုးရေစက်များ', artist: 'Demo Artist 1', duration: '3:45'),
    Song(id: '2', title: 'ရန်ကုန်ည', artist: 'Demo Artist 2', duration: '4:12'),
    Song(id: '3', title: 'အိပ်မက်လှလှ', artist: 'Demo Artist 3', duration: '3:28'),
    Song(id: '4', title: 'လမ်းခွဲ', artist: 'Demo Artist 4', duration: '4:05'),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final bool ownerCheck =
        widget.userEmail.toLowerCase() == kOwnerEmail.toLowerCase();
    setState(() {
      isOwnerForever = ownerCheck;
      isPremium = ownerCheck ? true : (prefs.getBool('isPremium') ?? false);
      playedSongsThisMonth = prefs.getInt('playedCount') ?? 0;
    });
  }

  Future<void> _openTelegramChannel() async {
    final Uri uri = Uri.parse(kTelegramChannelUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Telegram လင့်ခ်ကို ဖွင့်၍မရပါ။')),
        );
      }
    }
  }

  Future<void> _playSong(Song song) async {
    if (!isPremium && playedSongsThisMonth >= 10) {
      _showLimitDialog();
      return;
    }

    setState(() {
      currentSong = song;
      isPlaying = true;
      if (!isPremium) playedSongsThisMonth++;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('playedCount', playedSongsThisMonth);
  }

  void _showLimitDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('ကန့်သတ်ချက် ပြည့်ပါပြီ'),
        content: const Text(
          'Normal User များ တစ်လလျှင် သီချင်း ၁၀ ပုဒ်သာ နားထောင်ခွင့်ရှိပါသည်။ အကန့်အသတ်မရှိ နားထောင်ရန် Premium ဝယ်ယူပါ။',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ပိတ်မည်', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
            onPressed: () {
              Navigator.pop(context);
              setState(() => _currentIndex = 3);
            },
            child: const Text('Premium ဝယ်မည်'),
          ),
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (isPremium) {
      return true;
    }

    if (isPlaying) {
      final now = DateTime.now();
      if (lastBackPressed != null &&
          now.difference(lastBackPressed!) < const Duration(seconds: 2)) {
        setState(() => isPlaying = false);
        SystemNavigator.pop();
        return true;
      }

      lastBackPressed = now;
      bool? shouldExit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1C1C1C),
          title: const Text('သတိပေးချက်'),
          content: const Text(
            'Normal user များ apk ထဲကထွက်ရင် သီချင်းပိတ်ပါမည်။\n(Background တွင် ဆက်နားထောင်ရန် Premium ဝယ်ယူနိုင်ပါသည်။)',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('မထွက်ပါ', style: TextStyle(color: Colors.white)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
              onPressed: () {
                setState(() => isPlaying = false);
                Navigator.pop(context, true);
              },
              child: const Text('ထွက်ရန်'),
            ),
          ],
        ),
      );
      if (shouldExit == true) {
        SystemNavigator.pop();
      }
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _onWillPop();
      },
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4A0404), Color(0xFF0A0A0A), Color(0xFF000000)],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text(
              'P Music',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
            ),
            actions: [
              if (isOwnerForever)
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber),
                  ),
                  child: const Center(
                    child: Text(
                      'Owner • Forever',
                      style: TextStyle(fontSize: 11, color: Colors.amber),
                    ),
                  ),
                )
              else if (!isPremium)
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE50914)),
                  ),
                  child: Center(
                    child: Text(
                      '$playedSongsThisMonth/10 ပုဒ်',
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              if (!isPremium && _currentIndex == 0)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'ကြော်ငြာနေရာ (Premium ဝယ်လျှင် ကြော်ငြာမပါ)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ),
              Expanded(child: _buildCurrentTab()),
              if (currentSong != null) _buildMiniPlayer(),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            backgroundColor: const Color(0xFF0F0F0F),
            selectedItemColor: const Color(0xFFE50914),
            unselectedItemColor: Colors.grey,
            type: BottomNavigationBarType.fixed,
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'ပင်မ'),
              BottomNavigationBarItem(icon: Icon(Icons.search), label: 'ရှာမည်'),
              BottomNavigationBarItem(icon: Icon(Icons.favorite), label: 'သိမ်းထားမှု'),
              BottomNavigationBarItem(icon: Icon(Icons.workspace_premium), label: 'Premium'),
              BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTab() {
    switch (_currentIndex) {
      case 0:
        return _buildSongList(songs);
      case 1:
        return _buildSearchTab();
      case 2:
        return _buildLibraryTab();
      case 3:
        return _buildPremiumTab();
      case 4:
        return _buildSettingsTab();
      default:
        return _buildSongList(songs);
    }
  }

  Widget _buildSongList(List<Song> list) {
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, index) {
        final song = list[index];
        return ListTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                colors: [Color(0xFFE50914), Color(0xFF330000)],
              ),
            ),
            child: const Icon(Icons.music_note, color: Colors.white),
          ),
          title: Text(song.title, style: const TextStyle(color: Colors.white)),
          subtitle: Text('${song.artist} • ${song.duration}',
              style: const TextStyle(color: Colors.grey)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  song.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: song.isFavorite ? const Color(0xFFE50914) : Colors.grey,
                ),
                onPressed: () {
                  setState(() => song.isFavorite = !song.isFavorite);
                },
              ),
              IconButton(
                icon: Icon(
                  song.isDownloaded ? Icons.download_done : Icons.download,
                  color: song.isDownloaded ? Colors.greenAccent : Colors.grey,
                ),
                onPressed: () {
                  if (!isPremium) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Download လုပ်ရန် Premium ဝယ်ယူရန် လိုအပ်ပါသည်။'),
                      ),
                    );
                    return;
                  }
                  setState(() => song.isDownloaded = true);
                },
              ),
            ],
          ),
          onTap: () => _playSong(song),
        );
      },
    );
  }

  Widget _buildSearchTab() {
    final filtered = songs
        .where((s) =>
            s.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
            s.artist.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'သီချင်း သို့မဟုတ် အဆိုတော် ရှာပါ...',
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.search, color: Color(0xFFE50914)),
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) => setState(() => searchQuery = val),
          ),
        ),
        Expanded(child: _buildSongList(filtered)),
      ],
    );
  }

  Widget _buildLibraryTab() {
    final favs = songs.where((s) => s.isFavorite).toList();
    final downloads = songs.where((s) => s.isDownloaded).toList();
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            indicatorColor: Color(0xFFE50914),
            tabs: [
              Tab(text: 'Favorites'),
              Tab(text: 'Downloads (Offline)'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                favs.isEmpty
                    ? const Center(child: Text('Favorite သီချင်း မရှိသေးပါ။'))
                    : _buildSongList(favs),
                downloads.isEmpty
                    ? const Center(child: Text('Download ထားသော သီချင်း မရှိသေးပါ။'))
                    : ListView.builder(
                        itemCount: downloads.length,
                        itemBuilder: (context, i) {
                          final s = downloads[i];
                          return ListTile(
                            leading: Icon(
                              isPremium ? Icons.offline_pin : Icons.lock,
                              color: isPremium ? Colors.greenAccent : Colors.orange,
                            ),
                            title: Text(s.title),
                            subtitle: Text(
                              isPremium
                                  ? 'Offline နားထောင်နိုင်သည်'
                                  : 'Premium ကုန်ဆုံးသွားပါသဖြင့် Lock ကျနေသည်',
                            ),
                            onTap: () {
                              if (!isPremium) {
                                _showLimitDialog();
                              } else {
                                _playSong(s);
                              }
                            },
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumTab() {
    return ListView(
      padding: cons
