import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Coordinate Converter',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: CoordinateConverter(),
    );
  }
}

class CoordinateConverter extends StatefulWidget {
  const CoordinateConverter({super.key});

  @override
  State<CoordinateConverter> createState() => _CoordinateConverterState();
}

class _CoordinateConverterState extends State<CoordinateConverter> {
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _dmsResult = '';
  LatLng _currentLocation = LatLng(27.9506, -82.4572); // Tampa Bay, FL
  final MapController _mapController = MapController();

  // Backend URL - Replace with your hosted backend URL
  final String _backendUrl =
      'https://coordinate-converter-backend-om9x.onrender.com/api';

  @override
  void initState() {
    super.initState();
    // Set default Tampa Bay coordinates
    _latController.text = '27.9506';
    _lngController.text = '-82.4572';
  }

  String _convertToDMS(double decimal, bool isLatitude) {
    String direction;
    if (isLatitude) {
      direction = decimal >= 0 ? 'N' : 'S';
    } else {
      direction = decimal >= 0 ? 'E' : 'W';
    }

    decimal = decimal.abs();
    int degrees = decimal.floor();
    double minutesDecimal = (decimal - degrees) * 60;
    int minutes = minutesDecimal.floor();
    double seconds = (minutesDecimal - minutes) * 60;

    return '$degrees° $minutes\' ${seconds.toStringAsFixed(2)}" $direction';
  }

  void _convertCoordinates() {
    try {
      double lat = double.parse(_latController.text);
      double lng = double.parse(_lngController.text);

      if (lat < -90 || lat > 90) {
        throw Exception('Latitude must be between -90 and 90');
      }
      if (lng < -180 || lng > 180) {
        throw Exception('Longitude must be between -180 and 180');
      }

      String latDMS = _convertToDMS(lat, true);
      String lngDMS = _convertToDMS(lng, false);

      setState(() {
        _dmsResult = 'Lat: $latDMS\nLng: $lngDMS';
        _currentLocation = LatLng(lat, lng);
      });

      // Move map to new location
      _mapController.move(_currentLocation, 13.0);
    } catch (e) {
      setState(() {
        _dmsResult = 'Error: ${e.toString()}';
      });
    }
  }

  Future<void> _saveToDatabase() async {
    try {
      double lat = double.parse(_latController.text);
      double lng = double.parse(_lngController.text);

      final response = await http.post(
        Uri.parse('$_backendUrl/coordinates'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'lat': lat,
          'lng': lng,
          'notes': _notesController.text,
        }),
      );

      if (response.statusCode == 201) {
        if (!mounted) return; // Check if widget is still mounted
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Coordinates saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('Failed to save coordinates');
      }
    } catch (e) {
      if (!mounted) return; // Check if widget is still mounted
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Coordinate Converter'),
        backgroundColor: Colors.blue[700],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 4,
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter Coordinates (Decimal Degrees)',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    TextField(
                      controller: _latController,
                      decoration: InputDecoration(
                        labelText: 'Latitude',
                        hintText: 'e.g., 27.9506',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: _lngController,
                      decoration: InputDecoration(
                        labelText: 'Longitude',
                        hintText: 'e.g., -82.4572',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: _notesController,
                      decoration: InputDecoration(
                        labelText: 'Notes (Optional)',
                        hintText: 'Add any notes about this location',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.note),
                      ),
                      maxLines: 2,
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _convertCoordinates,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue[700],
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text('Convert Coords'),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _saveToDatabase,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[700],
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text('Save to DB'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            if (_dmsResult.isNotEmpty)
              Card(
                elevation: 4,
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DMS Format',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        _dmsResult,
                        style: TextStyle(fontSize: 16, fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ),
              ),
            SizedBox(height: 16),
            Card(
              elevation: 4,
              child: SizedBox(
                height: 300,
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentLocation,
                    initialZoom: 13.0,
                    onMapReady: () {
                      // _convertCoordinates();
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.coordinate_converter',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          width: 80.0,
                          height: 80.0,
                          point: _currentLocation,
                          child: Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}
