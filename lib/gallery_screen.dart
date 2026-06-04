import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// A premium, dark-themed calendar gallery view of captured photos.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  bool _isLoading = true;
  final Map<int, String> _photoPaths = {}; // Maps calendar day to local file path
  late DateTime _currentMonth;
  late int _daysInMonth;
  late int _firstWeekday; // 1 = Monday, 7 = Sunday
  late int _paddingOffset;

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime.now();
    _calculateMonthData();
    _loadPhotos();
  }

  /// Calculates calendar metrics for the target month to build the grid.
  void _calculateMonthData() {
    final year = _currentMonth.year;
    final month = _currentMonth.month;

    // Fetch the total number of days in the month by querying day 0 of the next month
    _daysInMonth = DateTime(year, month + 1, 0).day;

    // Weekday of the 1st of the month (1 = Monday, 7 = Sunday)
    _firstWeekday = DateTime(year, month, 1).weekday;

    // Grid starts on Monday. Offset is the number of empty padding blocks needed.
    // E.g., if 1st is Wednesday (3), we need 2 padding cells (index 0 for Mon, 1 for Tue).
    _paddingOffset = _firstWeekday - 1;
  }

  /// Scans the application documents directory for daily photo files.
  Future<void> _loadPhotos() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _photoPaths.clear();
    });

    try {
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      if (await appDocDir.exists()) {
        final List<FileSystemEntity> entities = appDocDir.listSync();
        final String yearStr = _currentMonth.year.toString();
        final String monthStr = _currentMonth.month.toString().padLeft(2, '0');

        for (var entity in entities) {
          if (entity is File) {
            // Extract the filename from the path
            final String fileName = entity.path.split(Platform.pathSeparator).last;
            // File pattern: dump_yyyy_MM_dd.jpg
            if (fileName.startsWith('dump_') && fileName.endsWith('.jpg')) {
              final parts = fileName.substring(5, fileName.length - 4).split('_');
              if (parts.length == 3) {
                final String fileYear = parts[0];
                final String fileMonth = parts[1];
                final int? fileDay = int.tryParse(parts[2]);

                if (fileYear == yearStr && fileMonth == monthStr && fileDay != null) {
                  _photoPaths[fileDay] = entity.path;
                }
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading gallery files: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getMonthName(int month) {
    const months = [
      'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE',
      'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String monthName = _getMonthName(_currentMonth.month);
    final String yearName = _currentMonth.year.toString();
    final int totalGridItems = _daysInMonth + _paddingOffset;

    return Scaffold(
      backgroundColor: const Color(0xFF0C0E12),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '$monthName $yearName',
          style: const TextStyle(
            fontSize: 20.0,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12.0),
              
              // Weekday Header Labels Row
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    _WeekdayLabel(label: 'M'),
                    _WeekdayLabel(label: 'T'),
                    _WeekdayLabel(label: 'W'),
                    _WeekdayLabel(label: 'T'),
                    _WeekdayLabel(label: 'F'),
                    _WeekdayLabel(label: 'S'),
                    _WeekdayLabel(label: 'S'),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF1F2430), height: 1),
              const SizedBox(height: 12.0),

              // Calendar Grid Section
              Expanded(
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(color: theme.colorScheme.primary),
                      )
                    : GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          crossAxisSpacing: 8.0,
                          mainAxisSpacing: 8.0,
                          childAspectRatio: 1.0, // Clean square aspect ratio
                        ),
                        itemCount: totalGridItems,
                        itemBuilder: (context, index) {
                          // Case 1: Padding cell before day 1 of the month
                          if (index < _paddingOffset) {
                            return const SizedBox.shrink();
                          }

                          // Case 2: Calendar day cell
                          final day = index - _paddingOffset + 1;
                          final hasPhoto = _photoPaths.containsKey(day);
                          final photoPath = _photoPaths[day];
                          
                          // Highlight today's calendar square
                          final now = DateTime.now();
                          final bool isToday = now.year == _currentMonth.year &&
                              now.month == _currentMonth.month &&
                              now.day == day;

                          return _CalendarCell(
                            day: day,
                            hasPhoto: hasPhoto,
                            photoPath: photoPath,
                            isToday: isToday,
                          );
                        },
                      ),
              ),
              
              // Footer Tag
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Text(
                  'Daily raw snaps history • Tap photo to view',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.0,
                    color: Colors.grey[600],
                    letterSpacing: 0.5,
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

/// Renders a simple, clean label for weekday columns.
class _WeekdayLabel extends StatelessWidget {
  final String label;
  const _WeekdayLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32.0,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13.0,
          fontWeight: FontWeight.w700,
          color: Color(0xFF6B7280), // Slate gray
        ),
      ),
    );
  }
}

/// Renders an individual grid cell representing a calendar day.
class _CalendarCell extends StatelessWidget {
  final int day;
  final bool hasPhoto;
  final String? photoPath;
  final bool isToday;

  const _CalendarCell({
    required this.day,
    required this.hasPhoto,
    this.photoPath,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Render with Photo and Hero transition
    if (hasPhoto && photoPath != null) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  _PhotoLightboxScreen(photoPath: photoPath!, day: day),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            ),
          );
        },
        child: Hero(
          tag: 'photo_$day',
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10.0),
              border: isToday
                  ? Border.all(color: theme.colorScheme.primary, width: 1.5)
                  : Border.all(color: const Color(0xFF1E222B), width: 1.0),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9.0),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(photoPath!),
                    fit: BoxFit.cover,
                  ),
                  // Semi-transparent day index tag overlay
                  Positioned(
                    bottom: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$day',
                        style: const TextStyle(
                          fontSize: 10.0,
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
        ),
      );
    }

    // Render empty placeholder
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF14171E),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(
          color: isToday
              ? theme.colorScheme.primary.withValues(alpha: 0.6)
              : const Color(0xFF1E222B),
          width: isToday ? 1.5 : 1.0,
        ),
      ),
      child: Center(
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: 14.0,
            fontWeight: isToday ? FontWeight.w900 : FontWeight.w500,
            color: isToday ? theme.colorScheme.primary : Colors.grey[600],
          ),
        ),
      ),
    );
  }
}

/// A fullscreen interactive zoomable viewer for captured photo files.
class _PhotoLightboxScreen extends StatelessWidget {
  final String photoPath;
  final int day;

  const _PhotoLightboxScreen({required this.photoPath, required this.day});

  @override
  Widget build(BuildContext context) {
    // Current locale date formatter helper
    final now = DateTime.now();
    final String monthName = _getMonthName(now.month);
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Interactive Pinch-To-Zoom image viewport
            Center(
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: Hero(
                  tag: 'photo_$day',
                  child: Image.file(
                    File(photoPath),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            
            // Header top controls
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30.0),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Text(
                      '$monthName $day, ${now.year}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.0,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48.0), // Spacer for centering overlay title
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
}
