import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BukuApp());

class BukuApp extends StatefulWidget {
  const BukuApp({super.key});

  @override
  State<BukuApp> createState() => _BukuAppState();
}

class _BukuAppState extends State<BukuApp> {
  bool _modeGelap = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((preferences) {
      if (mounted) {
        setState(() => _modeGelap = preferences.getBool('mode_gelap') ?? false);
      }
    });
  }

  Future<void> _ubahTema(bool gelap) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('mode_gelap', gelap);
    if (mounted) setState(() => _modeGelap = gelap);
  }

  @override
  Widget build(BuildContext context) {
    final palette = ColorScheme.fromSeed(seedColor: Colors.deepPurple);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Katalog Buku',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: palette,
        scaffoldBackgroundColor: palette.surfaceContainerLowest,
        appBarTheme: AppBarTheme(
          backgroundColor: palette.surfaceContainerLowest,
          foregroundColor: palette.onSurface,
          centerTitle: false,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: _modeGelap ? ThemeMode.dark : ThemeMode.light,
      home: AplikasiBuku(modeGelap: _modeGelap, onThemeChanged: _ubahTema),
    );
  }
}

class DataBuku {
  const DataBuku({
    required this.id,
    required this.judul,
    required this.penulis,
    required this.kategori,
    required this.deskripsi,
    this.gambar,
    this.lokasiGambar,
    this.gambarAsset,
  });

  final String id;
  final String judul;
  final String penulis;
  final String kategori;
  final String deskripsi;
  final Uint8List? gambar;
  final String? lokasiGambar;
  final String? gambarAsset;

  Map<String, Object?> toJson() => {
    'id': id,
    'judul': judul,
    'penulis': penulis,
    'kategori': kategori,
    'deskripsi': deskripsi,
    'lokasiGambar': lokasiGambar,
    'gambarAsset': gambarAsset,
  };
}

class PenyimpananLokal {
  static const _kunciKoleksi = 'katalog_buku_v1';

  static Future<List<DataBuku>> bacaBuku() async {
    final preferences = await SharedPreferences.getInstance();
    final json = preferences.getString(_kunciKoleksi);
    if (json == null) {
      final contoh = <DataBuku>[
        const DataBuku(
          id: 'contoh-aksara',
          judul: 'Jejak di Balik Aksara',
          penulis: 'Nara Pradipta',
          kategori: 'Fiksi',
          deskripsi: 'Sebuah cerita tentang perjalanan, keluarga, dan arti pulang yang ditemukan di antara halaman-halaman lama.',
          gambarAsset: 'assets/book_covers/cover_klasik.jpg',
        ),
        const DataBuku(
          id: 'contoh-bertumbuh',
          judul: 'Ruang untuk Bertumbuh',
          penulis: 'Senja Kirana',
          kategori: 'Pengembangan Diri',
          deskripsi: 'Catatan ringan untuk mengenali diri, membangun kebiasaan baik, dan memberi ruang bagi proses bertumbuh.',
          gambarAsset: 'assets/book_covers/cover_bacaan.jpg',
        ),
        const DataBuku(
          id: 'contoh-esok',
          judul: 'Peta Menuju Esok',
          penulis: 'Aruna Prameswari',
          kategori: 'Inspirasi',
          deskripsi: 'Kumpulan kisah tentang keberanian memulai hal baru dan menemukan arah di tengah perubahan.',
          gambarAsset: 'assets/book_covers/cover_perpustakaan.jpg',
        ),
      ];
      await simpanBuku(contoh);
      return contoh;
    }
    final daftar = jsonDecode(json) as List<dynamic>;
    final buku = <DataBuku>[];
    for (final value in daftar) {
      final item = value as Map<String, dynamic>;
      final path = item['lokasiGambar'] as String?;
      final file = path == null ? null : File(path);
      final image = file != null && await file.exists()
          ? await file.readAsBytes()
          : null;
      buku.add(
        DataBuku(
          id:
              item['id'] as String? ??
              DateTime.now().microsecondsSinceEpoch.toString(),
          judul: item['judul'] as String? ?? '',
          penulis: item['penulis'] as String? ?? '',
          kategori: item['kategori'] as String? ?? 'Umum',
          deskripsi: item['deskripsi'] as String? ?? '',
          gambar: image,
          lokasiGambar: path,
          gambarAsset: item['gambarAsset'] as String?,
        ),
      );
    }
    return buku;
  }

  static Future<void> simpanBuku(List<DataBuku> buku) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _kunciKoleksi,
      jsonEncode(buku.map((item) => item.toJson()).toList()),
    );
  }

  static Future<String> simpanGambar(String id, Uint8List bytes) async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory('${documents.path}/sampul_buku');
    await directory.create(recursive: true);
    final path =
        '${directory.path}/$id-${DateTime.now().microsecondsSinceEpoch}.img';
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }

  static Future<void> hapusGambar(String? path) async {
    if (path == null) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}

class AplikasiBuku extends StatefulWidget {
  const AplikasiBuku({
    required this.modeGelap,
    required this.onThemeChanged,
    super.key,
  });
  final bool modeGelap;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<AplikasiBuku> createState() => _AplikasiBukuState();
}

class _AplikasiBukuState extends State<AplikasiBuku> {
  bool _memuat = true;
  bool _sudahMasuk = false;
  bool _halamanDaftar = false;
  String _nama = '';
  String _nim = '2405001';
  String _email = '';
  String _username = '';
  List<DataBuku> _buku = [];

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final buku = await PenyimpananLokal.bacaBuku();
      if (!mounted) return;
      setState(() {
        _buku = buku;
        _nama = preferences.getString('nama_pengguna') ?? '';
        _nim = preferences.getString('nim_pengguna') ?? '2405001';
        _memuat = false;
      });
    } catch (_) {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<bool> _masuk(String identifier, String password) async {
    final preferences = await SharedPreferences.getInstance();
    final accounts = (jsonDecode(
      preferences.getString('akun_pengguna') ?? '[]',
    ) as List<dynamic>).cast<Map<String, dynamic>>();
    final account = accounts.cast<Map<String, dynamic>?>().firstWhere(
      (item) =>
          item != null &&
          ((item['username'] as String).toLowerCase() ==
                  identifier.toLowerCase() ||
              (item['email'] as String).toLowerCase() ==
                  identifier.toLowerCase()) &&
          item['passwordHash'] == _hashPassword(password),
      orElse: () => null,
    );
    if (account == null) return false;
    await preferences.setString('nama_pengguna', account['nama'] as String);
    await preferences.setString('nim_pengguna', account['nim'] as String);
    if (!mounted) return false;
    setState(() {
      _nama = account['nama'] as String;
      _nim = account['nim'] as String;
      _email = account['email'] as String;
      _username = account['username'] as String;
      _sudahMasuk = true;
      _halamanDaftar = false;
    });
    return true;
  }

  String _hashPassword(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  Future<String?> _daftarAkun({
    required String nama,
    required String nim,
    required String email,
    required String username,
    required String password,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final accounts = (jsonDecode(
      preferences.getString('akun_pengguna') ?? '[]',
    ) as List<dynamic>).cast<Map<String, dynamic>>();
    final exists = accounts.any(
      (item) =>
          (item['username'] as String).toLowerCase() ==
              username.toLowerCase() ||
          (item['email'] as String).toLowerCase() == email.toLowerCase(),
    );
    if (exists) return 'Email atau nama pengguna sudah digunakan.';
    final account = <String, dynamic>{
      'nama': nama,
      'nim': nim,
      'email': email,
      'username': username,
      'passwordHash': _hashPassword(password),
    };
    accounts.add(account);
    await preferences.setString('akun_pengguna', jsonEncode(accounts));
    await preferences.setString('nama_pengguna', nama);
    await preferences.setString('nim_pengguna', nim);
    if (!mounted) return null;
    setState(() {
      _nama = nama;
      _nim = nim;
      _email = email;
      _username = username;
      _sudahMasuk = true;
      _halamanDaftar = false;
    });
    return null;
  }

  Future<void> _simpanProfil(String nama, String nim) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('nama_pengguna', nama);
    await preferences.setString('nim_pengguna', nim);
    final accounts = (jsonDecode(
      preferences.getString('akun_pengguna') ?? '[]',
    ) as List<dynamic>).cast<Map<String, dynamic>>();
    for (final account in accounts) {
      if (account['email'] == _email) {
        account['nama'] = nama;
        account['nim'] = nim;
      }
    }
    await preferences.setString('akun_pengguna', jsonEncode(accounts));
    if (mounted) {
      setState(() {
        _nama = nama;
        _nim = nim;
      });
    }
  }

  Future<DataBuku?> _bukaForm({DataBuku? awal}) async {
    final hasil = await Navigator.of(context).push<DataBuku>(
      MaterialPageRoute(builder: (_) => FormBukuPage(dataAwal: awal)),
    );
    if (hasil == null) return null;

    String? pathGambar = awal?.lokasiGambar;
    if (hasil.gambar != null) {
      pathGambar = await PenyimpananLokal.simpanGambar(hasil.id, hasil.gambar!);
      if (awal?.lokasiGambar != null && awal!.lokasiGambar != pathGambar) {
        await PenyimpananLokal.hapusGambar(awal.lokasiGambar);
      }
    }
    final tersimpan = DataBuku(
      id: hasil.id,
      judul: hasil.judul,
      penulis: hasil.penulis,
      kategori: hasil.kategori,
      deskripsi: hasil.deskripsi,
      gambar: hasil.gambar ?? awal?.gambar,
      lokasiGambar: pathGambar,
      gambarAsset: hasil.gambar != null
          ? null
          : (hasil.gambarAsset ?? awal?.gambarAsset),
    );
    setState(() {
      final index = _buku.indexWhere((buku) => buku.id == tersimpan.id);
      if (index < 0) {
        _buku.insert(0, tersimpan);
      } else {
        _buku[index] = tersimpan;
      }
    });
    await PenyimpananLokal.simpanBuku(_buku);
    return tersimpan;
  }

  Future<void> _hapusBuku(DataBuku buku) async {
    setState(() => _buku.removeWhere((item) => item.id == buku.id));
    await PenyimpananLokal.hapusGambar(buku.lokasiGambar);
    await PenyimpananLokal.simpanBuku(_buku);
  }

  Future<void> _bukaDetail(DataBuku buku) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DetailBukuPage(
          dataBuku: buku,
          onEdit: (data) => _bukaForm(awal: data),
          onDelete: _hapusBuku,
        ),
      ),
    );
  }

  void _keluar() => setState(() => _sudahMasuk = false);

  @override
  Widget build(BuildContext context) {
    if (_memuat) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_sudahMasuk) {
      if (_halamanDaftar) {
        return HalamanDaftarAkun(
          onBack: () => setState(() => _halamanDaftar = false),
          onRegister: _daftarAkun,
        );
      }
      return HalamanLogin(
        onLogin: _masuk,
        onRegister: () => setState(() => _halamanDaftar = true),
      );
    }
    return HalamanUtama(
      buku: _buku,
      nama: _nama,
      nim: _nim,
      username: _username,
      email: _email,
      modeGelap: widget.modeGelap,
      saatTambah: () => _bukaForm(),
      saatPilihBuku: _bukaDetail,
      saatSimpanProfil: _simpanProfil,
      saatKeluar: _keluar,
      onThemeChanged: widget.onThemeChanged,
    );
  }
}

class HalamanLogin extends StatefulWidget {
  const HalamanLogin({
    required this.onLogin,
    required this.onRegister,
    super.key,
  });
  final Future<bool> Function(String, String) onLogin;
  final VoidCallback onRegister;

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

class _HalamanLoginState extends State<HalamanLogin> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _lihatPassword = false;
  bool _memproses = false;
  String? _error;

  @override
  void dispose() {
    _namaController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset(
                          'assets/app_logo/katalog_buku_logo.png',
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Katalog Buku',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Masuk untuk mengelola koleksi bacaanmu',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.onSurfaceVariant),
                    ),
                    const SizedBox(height: 34),
                    TextFormField(
                      controller: _namaController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Email atau nama pengguna',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nama pengguna wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_lihatPassword,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _lihatPassword = !_lihatPassword),
                          icon: Icon(
                            _lihatPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Kata sandi wajib diisi'
                          : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _memproses ? null : _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _memproses
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Masuk'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: palette.error),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: widget.onRegister,
                      child: const Text('Belum punya akun? Daftar'),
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _memproses = true;
      _error = null;
    });
    final success = await widget.onLogin(
      _namaController.text.trim(),
      _passwordController.text,
    );
    if (!mounted) return;
    setState(() {
      _memproses = false;
      if (!success) _error = 'Akun tidak ditemukan atau kata sandi salah.';
    });
  }
}

class HalamanDaftarAkun extends StatefulWidget {
  const HalamanDaftarAkun({
    required this.onBack,
    required this.onRegister,
    super.key,
  });

  final VoidCallback onBack;
  final Future<String?> Function({
    required String nama,
    required String nim,
    required String email,
    required String username,
    required String password,
  })
  onRegister;

  @override
  State<HalamanDaftarAkun> createState() => _HalamanDaftarAkunState();
}

class _HalamanDaftarAkunState extends State<HalamanDaftarAkun> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _nim = TextEditingController(text: '2405001');
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _memproses = false;
  String? _error;

  @override
  void dispose() {
    _nama.dispose();
    _nim.dispose();
    _email.dispose();
    _username.dispose();
    _password.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Pendaftaran Akun'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
            children: [
              const Text(
                'Buat akun baru',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Isi data di bawah untuk mulai memakai katalog buku.',
                style: TextStyle(color: palette.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama lengkap',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: _required,
              ),
              const SizedBox(height: 13),
              TextFormField(
                controller: _nim,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'NIM',
                  prefixIcon: Icon(Icons.numbers_rounded),
                ),
                validator: _required,
              ),
              const SizedBox(height: 13),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (value) => value == null || !value.contains('@')
                    ? 'Masukkan alamat email yang valid'
                    : null,
              ),
              const SizedBox(height: 13),
              TextFormField(
                controller: _username,
                decoration: const InputDecoration(
                  labelText: 'Nama pengguna',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
                validator: _required,
              ),
              const SizedBox(height: 13),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Kata sandi (minimal 6 karakter)',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
                validator: (value) => value == null || value.length < 6
                    ? 'Kata sandi minimal 6 karakter'
                    : null,
              ),
              const SizedBox(height: 13),
              TextFormField(
                controller: _konfirmasi,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Ulangi kata sandi',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
                validator: (value) =>
                    value != _password.text ? 'Kata sandi belum sama' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: palette.error)),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _memproses ? null : _daftar,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _memproses
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Daftar dan Masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _memproses = true;
      _error = null;
    });
    final error = await widget.onRegister(
      nama: _nama.text.trim(),
      nim: _nim.text.trim(),
      email: _email.text.trim(),
      username: _username.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() {
      _memproses = false;
      _error = error;
    });
  }
}

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({
    required this.buku,
    required this.nama,
    required this.nim,
    required this.username,
    required this.email,
    required this.modeGelap,
    required this.saatTambah,
    required this.saatPilihBuku,
    required this.saatSimpanProfil,
    required this.saatKeluar,
    required this.onThemeChanged,
    super.key,
  });

  final List<DataBuku> buku;
  final String nama;
  final String nim;
  final String username;
  final String email;
  final bool modeGelap;
  final VoidCallback saatTambah;
  final ValueChanged<DataBuku> saatPilihBuku;
  final Future<void> Function(String, String) saatSimpanProfil;
  final VoidCallback saatKeluar;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HalamanBeranda(
            buku: widget.buku,
            saatTambah: widget.saatTambah,
            saatPilihBuku: widget.saatPilihBuku,
          ),
          HalamanProfil(
            nama: widget.nama,
            nim: widget.nim,
            username: widget.username,
            email: widget.email,
            modeGelap: widget.modeGelap,
            saatSimpan: widget.saatSimpanProfil,
            saatKeluar: widget.saatKeluar,
            onThemeChanged: widget.onThemeChanged,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab == 0 ? 0 : 2,
        onDestinationSelected: (index) {
          if (index == 1) {
            widget.saatTambah();
          } else {
            setState(() => _tab = index == 2 ? 1 : 0);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Tambah',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class HalamanBeranda extends StatelessWidget {
  const HalamanBeranda({
    required this.buku,
    required this.saatTambah,
    required this.saatPilihBuku,
    super.key,
  });

  final List<DataBuku> buku;
  final VoidCallback saatTambah;
  final ValueChanged<DataBuku> saatPilihBuku;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: const Text(
              'Katalog Buku',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            sliver: SliverList.list(
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: palette.primaryContainer,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KOLEKSI PRIBADI',
                        style: TextStyle(
                          color: palette.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Temukan bacaan\nfavoritmu.',
                        style: TextStyle(
                          color: palette.onPrimaryContainer,
                          height: 1.12,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(
                            Icons.auto_stories_rounded,
                            size: 17,
                            color: palette.primary,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            '${buku.length} buku tersimpan',
                            style: TextStyle(
                              color: palette.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Daftar Buku',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${buku.length} item',
                      style: TextStyle(color: palette.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (buku.isEmpty)
                  _KoleksiKosong(saatTambah: saatTambah)
                else
                  ...buku.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _KartuBuku(
                        data: item,
                        onTap: () => saatPilihBuku(item),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KoleksiKosong extends StatelessWidget {
  const _KoleksiKosong({required this.saatTambah});
  final VoidCallback saatTambah;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: 42,
            color: palette.primary.withValues(alpha: 0.72),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada buku',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            'Tambahkan buku pertama ke katalog.',
            style: TextStyle(color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: saatTambah,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah buku'),
          ),
        ],
      ),
    );
  }
}

class GambarSampul extends StatelessWidget {
  const GambarSampul({required this.data, required this.fit, super.key});

  final DataBuku data;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (data.gambar != null) return Image.memory(data.gambar!, fit: fit);
    if (data.gambarAsset != null) {
      return Image.asset(data.gambarAsset!, fit: fit);
    }
    final palette = Theme.of(context).colorScheme;
    return ColoredBox(
      color: palette.secondaryContainer,
      child: Icon(Icons.menu_book_rounded, color: palette.primary, size: 36),
    );
  }
}

class _KartuBuku extends StatelessWidget {
  const _KartuBuku({required this.data, required this.onTap});
  final DataBuku data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: palette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: palette.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 74,
                  height: 92,
                  child: GambarSampul(data: data, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.secondaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        data.kategori,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.penulis,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DetailBukuPage extends StatefulWidget {
  const DetailBukuPage({
    required this.dataBuku,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final DataBuku dataBuku;
  final Future<DataBuku?> Function(DataBuku) onEdit;
  final Future<void> Function(DataBuku) onDelete;

  @override
  State<DetailBukuPage> createState() => _DetailBukuPageState();
}

class _DetailBukuPageState extends State<DetailBukuPage> {
  late DataBuku _data = widget.dataBuku;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Buku'),
        actions: [
          IconButton(
            tooltip: 'Edit buku',
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Hapus buku',
            onPressed: _hapus,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 250,
                child: GambarSampul(data: _data, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 22),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text(_data.kategori)),
            ),
            const SizedBox(height: 8),
            Text(
              _data.judul,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            Text(
              'Oleh ${_data.penulis}',
              style: TextStyle(color: palette.onSurfaceVariant, fontSize: 15),
            ),
            const SizedBox(height: 24),
            const Text(
              'Deskripsi',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _data.deskripsi.isEmpty
                  ? 'Belum ada deskripsi buku.'
                  : _data.deskripsi,
              style: TextStyle(
                color: palette.onSurfaceVariant,
                height: 1.5,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit data buku'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit() async {
    final updated = await widget.onEdit(_data);
    if (updated != null && mounted) setState(() => _data = updated);
  }

  Future<void> _hapus() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus buku?'),
        content: Text('Data "${_data.judul}" akan dihapus dari katalog.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.onDelete(_data);
    if (mounted) Navigator.pop(context);
  }
}

class FormBukuPage extends StatefulWidget {
  const FormBukuPage({this.dataAwal, super.key});
  final DataBuku? dataAwal;

  @override
  State<FormBukuPage> createState() => _FormBukuPageState();
}

class _FormBukuPageState extends State<FormBukuPage> {
  final _formKey = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: widget.dataAwal?.judul ?? '');
  late final _penulis = TextEditingController(
    text: widget.dataAwal?.penulis ?? '',
  );
  late final _kategori = TextEditingController(
    text: widget.dataAwal?.kategori ?? '',
  );
  late final _deskripsi = TextEditingController(
    text: widget.dataAwal?.deskripsi ?? '',
  );
  final _picker = ImagePicker();
  Uint8List? _gambarBaru;
  bool _memilihGambar = false;

  @override
  void dispose() {
    _judul.dispose();
    _penulis.dispose();
    _kategori.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  Future<void> _pilihGambar() async {
    setState(() => _memilihGambar = true);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
      );
      if (file != null && mounted) _gambarBaru = await file.readAsBytes();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gambar tidak dapat dibuka.')),
        );
      }
    } finally {
      if (mounted) setState(() => _memilihGambar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    final editing = widget.dataAwal != null;
    final image = _gambarBaru ?? widget.dataAwal?.gambar;
    final imageAsset = widget.dataAwal?.gambarAsset;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit Data Buku' : 'Tambah Data Buku'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              GestureDetector(
                onTap: _memilihGambar ? null : _pilihGambar,
                child: Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color: palette.secondaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: image != null || imageAsset != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              image != null
                                  ? Image.memory(image, fit: BoxFit.cover)
                                  : Image.asset(imageAsset!, fit: BoxFit.cover),
                              Positioned(
                                right: 10,
                                top: 10,
                                child: IconButton.filledTonal(
                                  onPressed: _pilihGambar,
                                  tooltip: 'Ganti gambar',
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _memilihGambar
                                ? const CircularProgressIndicator()
                                : Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 38,
                                    color: palette.primary,
                                  ),
                            const SizedBox(height: 9),
                            Text(
                              _memilihGambar
                                  ? 'Membuka galeri…'
                                  : 'Pilih gambar sampul buku',
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _judul,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Judul buku',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                validator: _wajibDiisi,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _penulis,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama penulis',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: _wajibDiisi,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _kategori,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: _wajibDiisi,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _deskripsi,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi buku',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _simpan,
                icon: Icon(editing ? Icons.save_outlined : Icons.add_rounded),
                label: Text(editing ? 'Simpan Perubahan' : 'Simpan Buku'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _wajibDiisi(String? value) =>
      value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi' : null;

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;
    final awal = widget.dataAwal;
    Navigator.of(context).pop(
      DataBuku(
        id: awal?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        judul: _judul.text.trim(),
        penulis: _penulis.text.trim(),
        kategori: _kategori.text.trim(),
        deskripsi: _deskripsi.text.trim(),
        gambar: _gambarBaru,
        lokasiGambar: awal?.lokasiGambar,
        gambarAsset: _gambarBaru == null ? awal?.gambarAsset : null,
      ),
    );
  }
}

class HalamanProfil extends StatefulWidget {
  const HalamanProfil({
    required this.nama,
    required this.nim,
    required this.username,
    required this.email,
    required this.modeGelap,
    required this.saatSimpan,
    required this.saatKeluar,
    required this.onThemeChanged,
    super.key,
  });

  final String nama;
  final String nim;
  final String username;
  final String email;
  final bool modeGelap;
  final Future<void> Function(String, String) saatSimpan;
  final VoidCallback saatKeluar;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<HalamanProfil> createState() => _HalamanProfilState();
}

class _HalamanProfilState extends State<HalamanProfil> {
  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
        children: [
          const Text(
            'Profil',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 22),
          Card(
            elevation: 0,
            color: palette.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: palette.surface,
                    child: Icon(
                      Icons.person_rounded,
                      size: 46,
                      color: palette.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.nama.isEmpty ? 'Nama Mahasiswa' : widget.nama,
                    style: TextStyle(
                      color: palette.onPrimaryContainer,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.email.isEmpty ? '@${widget.username}' : widget.email,
                    style: TextStyle(color: palette.onPrimaryContainer),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Card(
            elevation: 0,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.edit_outlined, color: palette.primary),
                  title: const Text('Edit Profil'),
                  subtitle: const Text('Ubah nama dan NIM'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _editProfil,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: palette.primary,
                  ),
                  title: const Text('Tentang Aplikasi'),
                  subtitle: const Text('Informasi Katalog Buku'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HalamanTentang()),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Icon(
                    Icons.settings_outlined,
                    color: palette.primary,
                  ),
                  title: const Text('Pengaturan'),
                  subtitle: const Text('Tema dan penyimpanan'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _pengaturan,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: widget.saatKeluar,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Future<void> _editProfil() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilPage(
          nama: widget.nama,
          nim: widget.nim,
          saatSimpan: widget.saatSimpan,
        ),
      ),
    );
  }

  Future<void> _pengaturan() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanPengaturan(
          modeGelap: widget.modeGelap,
          onThemeChanged: widget.onThemeChanged,
        ),
      ),
    );
  }
}

class EditProfilPage extends StatefulWidget {
  const EditProfilPage({
    required this.nama,
    required this.nim,
    required this.saatSimpan,
    super.key,
  });
  final String nama;
  final String nim;
  final Future<void> Function(String, String) saatSimpan;

  @override
  State<EditProfilPage> createState() => _EditProfilPageState();
}

class _EditProfilPageState extends State<EditProfilPage> {
  late final _nama = TextEditingController(text: widget.nama);
  late final _nim = TextEditingController(text: widget.nim);

  @override
  void dispose() {
    _nama.dispose();
    _nim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: palette.primaryContainer,
            child: Icon(Icons.person_rounded, size: 46, color: palette.primary),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama lengkap',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nim,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'NIM',
              prefixIcon: Icon(Icons.numbers_rounded),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () async {
              await widget.saatSimpan(_nama.text.trim(), _nim.text.trim());
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Simpan Profil'),
          ),
        ],
      ),
    );
  }
}

class HalamanTentang extends StatelessWidget {
  const HalamanTentang({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  'assets/app_logo/katalog_buku_logo.png',
                  width: 84,
                  height: 84,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Katalog Buku',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Versi 1.0.3',
                style: TextStyle(color: palette.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              Text(
                'Aplikasi katalog untuk mencatat, melihat, mengubah, dan mengelola koleksi buku secara lokal.',
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.onSurfaceVariant, height: 1.5),
              ),
              const SizedBox(height: 20),
              const Text('UAS Pemrograman Mobile • Ilmu Komputer'),
            ],
          ),
        ),
      ),
    );
  }
}

class HalamanPengaturan extends StatefulWidget {
  const HalamanPengaturan({
    required this.modeGelap,
    required this.onThemeChanged,
    super.key,
  });
  final bool modeGelap;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<HalamanPengaturan> createState() => _HalamanPengaturanState();
}

class _HalamanPengaturanState extends State<HalamanPengaturan> {
  late bool _modeGelap = widget.modeGelap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Mode gelap'),
            subtitle: const Text('Ubah tampilan aplikasi'),
            value: _modeGelap,
            onChanged: (value) {
              setState(() => _modeGelap = value);
              widget.onThemeChanged(value);
            },
          ),
          const ListTile(
            leading: Icon(Icons.storage_outlined),
            title: Text('Penyimpanan data'),
            subtitle: Text('Data buku disimpan di perangkat ini'),
          ),
        ],
      ),
    );
  }
}
