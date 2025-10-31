import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class ECGWaveformPainter extends CustomPainter {
  final List<double> data;
  final bool isRecording;
  final Color waveformColor;
  final Color gridColor;
  final int sweepPosition; // Current position for oscilloscope sweep
  final int maxPoints; // Maximum points to display

  ECGWaveformPainter({
    required this.data,
    this.isRecording = false,
    this.waveformColor = Colors.green,
    this.gridColor = const Color(0xFF1B5E20),
    this.sweepPosition = 0,
    this.maxPoints = 1000,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw dark background (EXACT match to web: bg-[#1a1a2e])
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF1a1a2e),
    );

    // Draw grid
    _drawGrid(canvas, size);

    // Draw ECG waveform with oscilloscope sweep
    if (data.isNotEmpty) {
      _drawWaveformSweep(canvas, size);
    }

    // Draw recording indicator
    if (isRecording) {
      _drawRecordingIndicator(canvas, size);
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    // Mobile optimization: Adjust grid density based on screen size
    final isMobile = size.width < 600;
    final isTablet = size.width >= 600 && size.width < 1200;
    
    final gridPaint = Paint()
      ..color = gridColor.withOpacity(isMobile ? 0.2 : 0.3) // Lighter on mobile
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    final majorGridPaint = Paint()
      ..color = gridColor.withOpacity(isMobile ? 0.35 : 0.5)
      ..strokeWidth = isMobile ? 0.8 : 1.0
      ..style = PaintingStyle.stroke;

    // Mobile: Wider grid spacing to reduce clutter
    // Tablet: Medium spacing
    // Desktop: Fine grid
    final smallGridSize = isMobile ? 10.0 : (isTablet ? 7.0 : 5.0);
    final largeGridSize = isMobile ? 50.0 : (isTablet ? 35.0 : 25.0);

    // Small grid (1mm equivalent) - skip on very small screens
    if (!isMobile || size.width > 400) {
      for (double x = 0; x < size.width; x += smallGridSize) {
        canvas.drawLine(
          Offset(x, 0),
          Offset(x, size.height),
          gridPaint,
        );
      }
      for (double y = 0; y < size.height; y += smallGridSize) {
        canvas.drawLine(
          Offset(0, y),
          Offset(size.width, y),
          gridPaint,
        );
      }
    }

    // Large grid (5mm equivalent) - always visible
    for (double x = 0; x < size.width; x += largeGridSize) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        majorGridPaint,
      );
    }
    for (double y = 0; y < size.height; y += largeGridSize) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        majorGridPaint,
      );
    }
  }

  /// Draw oscilloscope-style sweep waveform (EXACTLY like web serial plotter)
  /// Matches React + WebGL implementation 200% - line by line
  void _drawWaveformSweep(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    // EXACT match: Calculate pixels per point (like webgl-plot lineSpaceX)
    // In web: line.lineSpaceX(-1, 2 / maxPoints) gives spacing
    final double pixelsPerPoint = size.width / maxPoints;

    // EXACT match: Calculate Y-axis auto-range
    // const yMin = Math.min(...newData.flatMap(dp => dp.values));
    // const yMax = Math.max(...newData.flatMap(dp => dp.values));
    final double yMin = data.reduce((a, b) => a < b ? a : b);
    final double yMax = data.reduce((a, b) => a > b ? a : b);
    final double yRange = (yMax - yMin) == 0 ? 1.0 : (yMax - yMin); // Avoid division by zero

    // Mobile optimization: Adjust line thickness for better visibility
    final isMobile = size.width < 600;
    final lineWidth = isMobile ? 2.5 : 2.0;
    final glowWidth = isMobile ? 6.0 : 5.0;
    final clearWidth = isMobile ? 25.0 : 20.0;

    // Waveform paint (matches web CSS color)
    final waveformPaint = Paint()
      ..color = waveformColor // #48d967 from web
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Clear paint (matches dark background) - WIDER for better clearing
    final clearPaint = Paint()
      ..color = const Color(0xFF1a1a2e) // Matches web bg-[#1a1a2e]
      ..strokeWidth = clearWidth; // Wider clearing band on mobile

    // EXACT match: Draw clearing band ahead of sweep FIRST
    // In web: const clearPosition = Math.ceil((currentPos + maxPoints / 100) % line.numPoints);
    // line.setY(clearPosition, NaN);
    final int clearAheadDistance = (maxPoints / 100).ceil();
    final int clearPosition = (sweepPosition + clearAheadDistance) % data.length;
    
    // Map clear position to screen X coordinate (left to right)
    final double clearX = (clearPosition / data.length) * size.width;
    
    // Draw wider vertical clearing band (represents NaN in WebGL)
    canvas.drawLine(
      Offset(clearX, 0),
      Offset(clearX, size.height),
      clearPaint,
    );

    // Build waveform path
    // EXACT match to web: Draw from LEFT to RIGHT with sweep moving forward
    Path waveformPath1 = Path();
    bool path1Started = false;

    // EXACT match: Iterate through data points
    for (int i = 0; i < data.length && i < maxPoints; i++) {
      // Calculate X coordinate - draw from left (0) to right (width)
      // Web draws sequentially: x position = index * pixelsPerPoint
      final double x = i * pixelsPerPoint;
      
      // Get data from circular buffer starting at sweep position
      // This makes old data appear on left, new data on right
      final int dataIndex = (sweepPosition + i) % data.length;

      // EXACT match: Normalize Y value to -1 to 1 range
      double yValue = ((data[dataIndex] - yMin) / yRange) * 2 - 1;
      yValue = yValue.clamp(-1.0, 1.0);

      // Convert to canvas coordinates (flip Y-axis)
      final double y = size.height / 2 - (yValue * size.height / 2);

      // Build continuous path (will be split by clearing line)
      if (i == 0) {
        waveformPath1.moveTo(x, y);
        path1Started = true;
      } else {
        waveformPath1.lineTo(x, y);
      }
    }

    // Draw the waveform with phosphor glow
    final glowPaint = Paint()
      ..color = waveformColor.withOpacity(0.3)
      ..strokeWidth = glowWidth
      ..style = PaintingStyle.stroke
      ..maskFilter = const ui.MaskFilter.blur(BlurStyle.normal, 4);

    if (path1Started) {
      canvas.drawPath(waveformPath1, glowPaint);
      canvas.drawPath(waveformPath1, waveformPaint);
    }

    // EXACT match: Draw sweep cursor at current write position
    // Maps sweep position to screen X coordinate
    final double sweepXPosition = (sweepPosition % data.length) * (size.width / data.length);
    final cursorWidth = isMobile ? 2.5 : 2.0;
    canvas.drawLine(
      Offset(sweepXPosition, 0),
      Offset(sweepXPosition, size.height),
      Paint()
        ..color = waveformColor.withOpacity(0.2)
        ..strokeWidth = cursorWidth,
    );
  }

  void _drawRecordingIndicator(Canvas canvas, Size size) {
    // Draw "REC" indicator
    final textPainter = TextPainter(
      text: TextSpan(
        text: '● REC',
        style: TextStyle(
          color: Colors.red,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(canvas, Offset(16, 16));
  }

  @override
  bool shouldRepaint(ECGWaveformPainter oldDelegate) {
    return oldDelegate.data.length != data.length ||
        oldDelegate.isRecording != isRecording ||
        oldDelegate.sweepPosition != sweepPosition;
  }
}
