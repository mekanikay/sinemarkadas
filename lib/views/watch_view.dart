import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/room_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/room_service.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';

class WatchView extends StatefulWidget {
  final String roomId;

  const WatchView({Key? key, required this.roomId}) : super(key: key);

  @override
  State<WatchView> createState() => _WatchViewState();
}

class _WatchViewState extends State<WatchView> {
  // Services
  final RoomService _roomService = RoomService();
  final ChatService _chatService = ChatService();
  final UserService _userService = UserService();

  // Controllers
  final TextEditingController _videoUrlController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _messageFocusNode = FocusNode();

  // State
  YoutubePlayerController? _youtubeController;
  String? _currentVideoUrl;
  int _selectedTab = 0;
  Map<String, UserModel> _participantUsers = {};
  bool _isLoadingParticipants = false;
  RoomModel? _currentRoom;
  StreamSubscription<RoomModel?>? _roomSubscription;

  @override
  void initState() {
    super.initState();
    _initializeRoomSubscription();
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    _videoUrlController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
    _youtubeController?.dispose();
    super.dispose();
  }

  void _initializeRoomSubscription() {
    _roomSubscription = _roomService.getRoomStream(widget.roomId).listen(
      (room) {
        if (mounted && room != null) {
          print(
              '📊 Room data received: ${room.name}, participants: ${room.participants.length}');
          setState(() => _currentRoom = room);

          // Video player'ı sadece URL değiştiğinde initialize et
          if (room.currentVideoUrl != null &&
              room.currentVideoUrl != _currentVideoUrl) {
            print(
                '🎬 Initializing YouTube player for URL: ${room.currentVideoUrl}');
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _initializeYoutubePlayer(room.currentVideoUrl!);
            });
          }

          // Katılımcıları her güncellemede yükle
          if (room.participants.isNotEmpty) {
            print('👥 Loading participants: ${room.participants.length}');
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _loadParticipants(room.participants);
            });
          }
        }
      },
      onError: (error) {
        print('❌ Room subscription error: $error');
      },
    );
  }

  Future<void> _initializeYoutubePlayer(String url) async {
    if (_currentVideoUrl == url && _youtubeController != null) {
      return; // Aynı video, yeniden initialize etme
    }

    try {
      String? videoId = YoutubePlayer.convertUrlToId(url);
      if (videoId != null) {
        print('Video ID: $videoId');
        
        if (_youtubeController != null) {
          _youtubeController!.removeListener(_onPlayerStateChange);
          _youtubeController!.dispose();
        }

        _youtubeController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(
            autoPlay: false,
            mute: false,
            enableCaption: true,
            showLiveFullscreenButton: true,
            controlsVisibleAtStart: true,
            hideControls: false,
            hideThumbnail: false,
            disableDragSeek: false,
            useHybridComposition: true,
            forceHD: true,
            captionLanguage: 'tr',
          ),
        );

        _youtubeController!.addListener(() {
          if (mounted && _currentRoom != null) {
            final isPlaying = _youtubeController!.value.isPlaying;
            if (isPlaying != _currentRoom!.isPlaying) {
              _roomService.updateRoom(
                roomId: _currentRoom!.id,
                isPlaying: isPlaying,
              ).then((_) {
                print('Video durumu güncellendi: ${isPlaying ? 'Oynatılıyor' : 'Duraklatıldı'}');
              }).catchError((error) {
                print('Video durumu güncellenirken hata: $error');
              });
            }
          }
        });

        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);

        _currentVideoUrl = url;
        print('YouTube player initialized');
      } else {
        print('Geçersiz YouTube URL\'si');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Geçersiz YouTube URL\'si'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('YouTube player başlatma hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Video yüklenirken hata oluştu: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onPlayerStateChange() {
    if (_youtubeController == null || !mounted || _currentRoom == null) return;

    try {
      final isPlaying = _youtubeController!.value.isPlaying;
      if (isPlaying != _currentRoom!.isPlaying) {
        _roomService.updateRoom(
          roomId: _currentRoom!.id,
          isPlaying: isPlaying,
        );
      }
    } catch (e) {
      print('Player durum değişikliği hatası: $e');
    }
  }

  Future<void> _loadParticipants(List<String> participantIds) async {
    if (_isLoadingParticipants) return;

    setState(() => _isLoadingParticipants = true);

    try {
      final users = await _userService.getUsersByIds(participantIds);
      if (mounted) {
        setState(() {
          _participantUsers = users;
          _isLoadingParticipants = false;
        });
      }
    } catch (e) {
      print('Katılımcı yükleme hatası: $e');
      if (mounted) {
        setState(() => _isLoadingParticipants = false);
      }
    }
  }

  Future<void> _togglePlayPause(RoomModel room) async {
    if (_youtubeController == null) return;

    try {
      final isCurrentlyPlaying = _youtubeController!.value.isPlaying;
      
      if (isCurrentlyPlaying) {
        _youtubeController!.pause();
      } else {
        _youtubeController!.play();
      }

      // Durumu Firestore'da güncelle
      await _roomService.updateRoom(
        roomId: room.id,
        isPlaying: !isCurrentlyPlaying,
      );

      print('Video durumu değiştirildi: ${!isCurrentlyPlaying ? 'Oynatılıyor' : 'Duraklatıldı'}');
    } catch (e) {
      print('Oynatma durumu değiştirme hatası: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Video kontrol hatası: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }  void _showAddVideoDialog(BuildContext context, String roomId) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Video URL Ekle',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _videoUrlController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'YouTube URL girin',
                    hintStyle: TextStyle(color: Colors.grey[500]),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'İptal',
                      style: GoogleFonts.poppins(color: Colors.white70),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final url = _videoUrlController.text.trim();
                      if (url.isNotEmpty) {
                        await _roomService.updateRoom(
                          roomId: roomId,
                          videoUrl: url,
                        );
                        _videoUrlController.clear();
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Ekle',
                      style: GoogleFonts.poppins(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    try {
      // Önce mesajı gönder
      await _chatService.sendMessage(
        roomId: widget.roomId,
        message: message,
      );

      // Mesaj başarıyla gönderildikten sonra temizle
      _messageController.clear();
    } catch (e) {
      print('Mesaj gönderme hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Mesaj gönderilemedi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Eğer oda henüz yüklenmediyse loading göster
    if (_currentRoom == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Colors.orange),
        ),
      );
    }

    final room = _currentRoom!;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          _buildAppBar(room),
          // Video Player
          Expanded(
            flex: 3,
            child: _buildVideoSection(room),
          ),

          // Kontroller
          _buildControlPanel(room),

          // Chat ve Katılımcılar
          Expanded(
            flex: 2,
            child: _buildBottomSection(room),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(RoomModel room) {
    return AppBar(
      backgroundColor: Colors.grey[900],
      elevation: 0,
      title: Text(
        room.name,
        style: GoogleFonts.poppins(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.copy, color: Colors.white70, size: 20),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: widget.roomId));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Oda kodu kopyalandı: ${widget.roomId}',
                  style: GoogleFonts.poppins(),
                ),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: Center(
            child: Row(
              children: [
                const Icon(Icons.people, color: Colors.white70, size: 20),
                const SizedBox(width: 4),
                Text(
                  '${room.participants.length}',
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.exit_to_app, color: Colors.white70),
          onPressed: () async {
            await _roomService.leaveRoom(widget.roomId);
            if (context.mounted) {
              Navigator.pop(context);
            }
          },
        ),
      ],
    );
  }

  Widget _buildVideoSection(RoomModel room) {
    return Container(
      color: Colors.black,
      child: room.currentVideoUrl != null
          ? _buildVideoPlayer()
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.movie_outlined,
                    size: 80,
                    color: Colors.white24,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Henüz video eklenmedi',
                    style: GoogleFonts.poppins(
                      color: Colors.white54,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Video Ekle butonuna tıklayın',
                    style: GoogleFonts.poppins(
                      color: Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildVideoPlayer() {
    if (_youtubeController == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.orange),
      );
    }

    return Container(
      color: Colors.black,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: YoutubePlayerBuilder(
              player: YoutubePlayer(
                controller: _youtubeController!,
                showVideoProgressIndicator: true,
                progressIndicatorColor: Colors.orange,
                progressColors: const ProgressBarColors(
                  playedColor: Colors.orange,
                  handleColor: Colors.orangeAccent,
                  bufferedColor: Colors.orange,
                  backgroundColor: Colors.grey,
                ),
                actionsPadding: const EdgeInsets.all(8),
                topActions: [
                  IconButton(
                    icon: Icon(
                      Icons.settings,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () {
                      // Video kalitesi ayarları için
                      _youtubeController?.reload();
                    },
                  ),
                ],
                bottomActions: [
                  IconButton(
                    icon: Icon(
                      _youtubeController!.value.isPlaying 
                          ? Icons.pause 
                          : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    onPressed: () => _togglePlayPause(_currentRoom!),
                  ),
                  const SizedBox(width: 8),
                  CurrentPosition(),
                  ProgressBar(
                    isExpanded: true,
                    colors: const ProgressBarColors(
                      playedColor: Colors.orange,
                      handleColor: Colors.orangeAccent,
                      bufferedColor: Colors.orange,
                      backgroundColor: Colors.grey,
                    ),
                  ),
                  RemainingDuration(),
                ],
              ),
              builder: (context, player) {
                return player;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlPanel(RoomModel room) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[850],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ElevatedButton.icon(
            onPressed: () => _showAddVideoDialog(context, room.id),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.add_circle_outline, color: Colors.white),
            label: Text(
              'Video Ekle',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: room.currentVideoUrl != null
                ? () => _togglePlayPause(room)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              disabledBackgroundColor: Colors.grey[700],
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(
              room.isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
            ),
            label: Text(
              room.isPlaying ? 'Duraklat' : 'Oynat',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSection(RoomModel room) {
    return Container(
      color: Colors.grey[900],
      child: Column(
        children: [
          _buildTabBar(),
          const Divider(color: Colors.white24, height: 1),
          Expanded(
            child: _selectedTab == 0
                ? _buildChatArea()
                : _buildParticipantsArea(room),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          GestureDetector(
            onTap: () => setState(() => _selectedTab = 0),
            child: Text(
              'Sohbet',
              style: GoogleFonts.poppins(
                color: _selectedTab == 0 ? Colors.orange : Colors.white54,
                fontWeight:
                    _selectedTab == 0 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _selectedTab = 1),
            child: Text(
              'Katılımcılar',
              style: GoogleFonts.poppins(
                color: _selectedTab == 1 ? Colors.orange : Colors.white54,
                fontWeight:
                    _selectedTab == 1 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatArea() {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<MessageModel>>(
            stream: _chatService.getRoomMessages(widget.roomId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Mesajlar yüklenirken hata oluştu',
                    style: GoogleFonts.poppins(color: Colors.red),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.orange),
                );
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(
                  child: Text(
                    'Henüz mesaj yok. İlk mesajı siz gönderin!',
                    style: GoogleFonts.poppins(color: Colors.white38),
                  ),
                );
              }

              final messages = snapshot.data!;

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_scrollController.hasClients) {
                  _scrollController.jumpTo(
                    _scrollController.position.maxScrollExtent,
                  );
                }
              });

              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  return _buildMessageBubble(message);
                },
              );
            },
          ),
        ),
        _buildMessageInput(),
      ],
    );
  }

  Widget _buildMessageBubble(MessageModel message) {
    final isMe = message.senderId == FirebaseAuth.instance.currentUser?.uid;
    final time = DateFormat('HH:mm').format(message.timestamp);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isMe ? Colors.orange : Colors.grey[800],
          borderRadius: BorderRadius.circular(12),
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Text(
                message.senderName,
                style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 2),
            Text(
              message.message,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              time,
              style: GoogleFonts.poppins(
                color: isMe ? Colors.white70 : Colors.white54,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[850],
        border: const Border(top: BorderSide(color: Colors.white24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _messageController,
                    focusNode: _messageFocusNode,
                    style: const TextStyle(color: Colors.white),
                    maxLines: 1,
                    decoration: InputDecoration(
                      hintText: 'Mesaj yazın...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                    textInputAction: TextInputAction.send,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.send, color: Colors.orange),
                onPressed: _sendMessage,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParticipantsArea(RoomModel room) {
    if (_participantUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.orange),
            const SizedBox(height: 16),
            Text(
              'Katılımcılar yükleniyor...',
              style: GoogleFonts.poppins(color: Colors.white54),
            ),
          ],
        ),
      );
    }

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final participants = room.participants
        .map((id) => _participantUsers[id])
        .where((user) => user != null)
        .cast<UserModel>()
        .toList();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: participants.length,
      itemBuilder: (context, index) {
        final participant = participants[index];
        final isCurrentUser = participant.uid == currentUserId;
        final isHost = participant.uid == room.hostId;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[850],
            borderRadius: BorderRadius.circular(12),
            border: isCurrentUser
                ? Border.all(color: Colors.orange, width: 2)
                : null,
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.orange,
                child: Text(
                  participant.displayName?.substring(0, 1).toUpperCase() ?? 'A',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          participant.displayName ?? 'Anonim',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        if (isHost) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'EV SAHİBİ',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                        if (isCurrentUser) ...[
                          const SizedBox(width: 8),
                          Text(
                            '(Siz)',
                            style: GoogleFonts.poppins(
                              color: Colors.orange,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
