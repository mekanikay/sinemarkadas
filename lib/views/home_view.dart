import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Şık fontlar için
import 'package:google_sign_in/google_sign_in.dart'; // Çıkış için
import '../services/room_service.dart';
import 'watch_view.dart';

class HomeView extends StatefulWidget {
  // <-- Değişti
  const HomeView({Key? key}) : super(key: key); // <-- Değişti

  @override
  _HomeViewState createState() => _HomeViewState(); // <-- Değişti
}

class _HomeViewState extends State<HomeView> {
  // <-- Değişti
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final RoomService _roomService = RoomService();
  final TextEditingController _roomNameController = TextEditingController();
  final TextEditingController _roomPasswordController = TextEditingController();

  @override
  void dispose() {
    _roomNameController.dispose();
    _roomPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    try {
      await GoogleSignIn().signOut(); // Google hesabından çıkış yap
      await FirebaseAuth.instance.signOut(); // Firebase'den çıkış yap
      // AuthGate bunu algılayıp LoginPage'e yönlendirecek
    } catch (e) {
      print("Çıkış hatası: $e");
    }
  }

  void _createRoom() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                )
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Yeni Oda Oluştur',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Oda Adı
                  Text(
                    'Oda Adı',
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D2D2D),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[700]!, width: 1),
                    ),
                    child: TextField(
                      controller: _roomNameController,
                      cursorColor: Colors.orange,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Örn: Aile İzleme Odası',
                        hintStyle: TextStyle(color: Colors.grey[500]),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Şifre (Opsiyonel)
                  Text(
                    'Şifre (İsteğe Bağlı)',
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D2D2D),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[700]!, width: 1),
                    ),
                    child: TextField(
                      controller: _roomPasswordController,
                      obscureText: true,
                      cursorColor: Colors.orange,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Şifre belirleyin (isteğe bağlı)',
                        hintStyle: TextStyle(color: Colors.grey[500]),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Oluştur Butonu
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () async {
                        final roomName = _roomNameController.text.trim();

                        print('🔵 Oda oluşturma başladı: $roomName');

                        // Oda adı kontrolü
                        if (roomName.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lütfen bir oda adı girin'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        // Dialog'u kapat
                        Navigator.pop(context);

                        // Odayı oluşturmayı başlat
                        _createRoomAsync(
                            roomName, _roomPasswordController.text);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Oluştur',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _createRoomAsync(String roomName, String password) async {
    // Loading göster
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const Center(
        child: CircularProgressIndicator(color: Colors.orange),
      ),
    );

    try {
      print('🔵 RoomService.createRoom çağrılıyor...');

      // Odayı oluştur
      final room = await _roomService.createRoom(
        name: roomName,
        password: password.isEmpty ? null : password,
      );

      print('🔵 Oda oluşturuldu: ${room?.id}');

      // Widget hala mounted mı kontrol et
      if (!mounted) {
        print('❌ Widget artık mounted değil');
        return;
      }

      // Loading dialog'unu kapat
      Navigator.pop(context);

      // Sonuç kontrolü
      if (room == null) {
        print('❌ Oda null döndü');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Oda oluşturulurken bir hata oluştu'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        print('✅ Başarılı! WatchView\'a yönlendiriliyor...');
        // Text controller'ları temizle
        _roomNameController.clear();
        _roomPasswordController.clear();

        // Film izleme ekranına geç
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WatchView(roomId: room.id),
          ),
        );
      }
    } catch (e) {
      print('❌ Hata: $e');

      if (!mounted) return;

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _joinRoom() {
    final TextEditingController roomIdController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                )
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Odaya Katıl',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () {
                          roomIdController.dispose();
                          passwordController.dispose();
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Oda ID
                  Text(
                    'Oda Kodu',
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D2D2D),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[700]!, width: 1),
                    ),
                    child: TextField(
                      controller: roomIdController,
                      cursorColor: Colors.purple,
                      style: GoogleFonts.poppins(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Oda kodunu girin',
                        hintStyle: GoogleFonts.poppins(
                          color: Colors.grey[400],
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Şifre
                  Text(
                    'Şifre (Gerekirse)',
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D2D2D),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[700]!, width: 1),
                    ),
                    child: TextField(
                      controller: passwordController,
                      obscureText: true,
                      cursorColor: Colors.purple,
                      style: GoogleFonts.poppins(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Oda şifresi',
                        hintStyle: GoogleFonts.poppins(
                          color: Colors.grey[400],
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Katıl Butonu
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () async {
                        final roomId = roomIdController.text.trim();

                        if (roomId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lütfen oda kodunu girin'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        // Loading göster
                        Navigator.pop(context);
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );

                        // Odaya katıl
                        final success = await _roomService.joinRoom(
                          roomId: roomId,
                          password: passwordController.text.isEmpty
                              ? null
                              : passwordController.text,
                        );

                        // Loading'i kapat
                        if (context.mounted) {
                          Navigator.pop(context);
                        }

                        // Controllers'ı temizle
                        roomIdController.dispose();
                        passwordController.dispose();

                        // Sonuç kontrolü
                        if (success && context.mounted) {
                          // Film izleme ekranına geç
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => WatchView(roomId: roomId),
                            ),
                          );
                        } else {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Odaya katılırken bir hata oluştu. Lütfen oda kodunu ve şifreyi kontrol edin.'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Katıl',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Arka planı siyah yaparak gradient geçişini yumuşatıyoruz
      backgroundColor: Colors.black,
      // AppBar'ın body'nin arkasında durmasını sağlar
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  /// -------------------------------------
  /// AppBar (Üst Kısım)
  /// -------------------------------------
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent, // Arka planı şeffaf
      elevation: 0, // Gölge yok
      leadingWidth: 200, // Logo ve yazı için geniş alan
      leading: Padding(
        padding: const EdgeInsets.only(left: 16.0),
        child: Row(
          children: [
            const Icon(Icons.movie_filter_sharp,
                color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            Text(
              "SİNEMARKADAŞ",
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
      actions: [
        // Kullanıcı Profili ve Çıkış
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.grey.shade800,
                // Kullanıcının Google fotoğrafı varsa onu da gösterebilirsiniz
                // backgroundImage: _currentUser?.photoURL != null
                //    ? NetworkImage(_currentUser!.photoURL!)
                //    : null,
                child: Text(
                  _currentUser?.displayName?.substring(0, 1) ?? "M",
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _signOut,
                child: Text(
                  "Logout",
                  style:
                      GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// -------------------------------------
  /// Body (Ana Gövde)
  /// -------------------------------------
  Widget _buildBody() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      // Ana arka plan (Gradient + Nebula Resmi)
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.deepPurple.shade900.withOpacity(0.8),
            Colors.black,
          ],
          stops: const [0.0, 0.7], // Gradient'in nerede biteceği
        ),
        // Tasarımdaki o hafif galaksi/bulutsu efekti için
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height - 100,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 1. Üst Başlık
                  Text(
                    "Film Gecesi Başlasın!",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [
                        const Shadow(blurRadius: 10, color: Colors.purple),
                      ],
                    ),
                  ),

                  // 2. Ana Butonlar
                  const SizedBox(height: 60),
                  _buildGradientButton(
                    text: "Oda Kur",
                    icon: Icons.video_call_rounded,
                    onPressed: _createRoom,
                    gradient: const LinearGradient(
                      colors: [Colors.orange, Colors.deepOrange],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),

                  const SizedBox(height: 24),
                  _buildGradientButton(
                    text: "Odaya Katıl",
                    icon: Icons.group_add_rounded,
                    onPressed: _joinRoom,
                    gradient: const LinearGradient(
                      colors: [Colors.purple, Colors.deepPurple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),

                  // 3. Slogan
                  const SizedBox(height: 40),
                  Text(
                    "Birlikte izle, birlikte sohbet et.",
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),

                  // 4. Alt Kısım (Popüler Odalar) - Spacer ile en alta iteriz
                  const SizedBox(height: 60),
                  // _buildBottomSection(), şimdilik devre dışı
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// -------------------------------------
  /// Yardımcı Widget: Gradient Buton
  /// -------------------------------------
  Widget _buildGradientButton({
    required String text,
    required IconData icon,
    required VoidCallback onPressed,
    required Gradient gradient,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        padding: EdgeInsets.zero, // İç padding'i sıfırla
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20), // Köşeleri yuvarla
        ),
        elevation: 10, // Göze çarpan gölge
        shadowColor: gradient.colors.first.withOpacity(0.5),
      ),
      child: Ink(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          width: double.infinity, // Buton genişliği tam olsun
          height: 65,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Text(
                text,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// -------------------------------------
  /// Yardımcı Widget: Alt Kısım (Popüler Odalar)
  /// -------------------------------------
  Widget _buildBottomSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Popüler Odalar",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140, // Yatay liste için sabit yükseklik
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 3, // Şimdilik 3 örnek kart
            itemBuilder: (context, index) {
              List<Color> colors = [Colors.orange, Colors.purple, Colors.teal];
              return _buildRoomCard(
                borderColor: colors[index],
                title: "Oda ${index + 1}",
              );
            },
          ),
        )
      ],
    );
  }

  /// -------------------------------------
  /// Yardımcı Widget: Örnek Oda Kartı
  /// -------------------------------------
  Widget _buildRoomCard({required Color borderColor, required String title}) {
    return Container(
      width: 110,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Center(
        child: Text(
          title, // Burası dinamik olacak
          style: GoogleFonts.poppins(color: Colors.white),
        ),
      ),
    );
  }
}
