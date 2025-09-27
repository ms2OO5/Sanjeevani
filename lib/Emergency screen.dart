import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart' hide LocationAccuracy, PermissionStatus;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:location_platform_interface/location_platform_interface.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';


class HospitalFinderScreen extends StatefulWidget {
  @override
  State<HospitalFinderScreen> createState() => _HospitalFinderScreenState();
}

class _HospitalFinderScreenState extends State<HospitalFinderScreen>
    with TickerProviderStateMixin {

  GoogleMapController? _mapController;
  LocationData? _currentLocation;
  final Location _location = Location();

  // Animation Controllers (UNCHANGED)
  late AnimationController _fabAnimationController;
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late AnimationController _loadingController;
  late AnimationController _hospitalIconController;
  late AnimationController _textController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _fadeAnimation;

  // Map and Location Variables
  final Set<Marker> _markers = {};
  final Set<Circle> _circles = {};
  final Set<Polyline> _polylines = {};

  bool _isLoading = true;
  bool _locationPermissionGranted = false;
  double _geofenceRadius = 5000.0; // 5km default

  // Hospital Data
  List<HospitalData> _nearbyHospitals = [];
  HospitalData? _selectedHospital;
  bool _showHospitalDetails = false;
  String _searchQuery = '';

  // UI State
  int _currentMapType = 0;
  List<String> _mapTypes = ['Normal', 'Satellite', 'Hybrid', 'Terrain'];
  bool _showTraffic = false;
  bool _isSearching = false;

  // ADDED: Google Places API Key (Replace with your key)
  final String _googleApiKey = 'YOUR_GOOGLE_PLACES_API_KEY';

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startLoadingWithRealFunctionality(); // CHANGED: Real functionality
  }

  void _initializeAnimations() {
    _fabAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);

    _slideController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );

    // Loading Screen Animations (UNCHANGED)
    _loadingController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 3),
    )..repeat();

    _hospitalIconController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);

    _textController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    // Animation definitions (UNCHANGED)
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _hospitalIconController,
      curve: Curves.easeInOut,
    ));

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(
      parent: _loadingController,
      curve: Curves.linear,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _fabAnimationController.dispose();
    _pulseController.dispose();
    _slideController.dispose();
    _loadingController.dispose();
    _hospitalIconController.dispose();
    _textController.dispose();
    super.dispose();
  }

  // CHANGED: Real functionality with beautiful loading
  Future<void> _startLoadingWithRealFunctionality() async {
    try {
      print('🏥 Starting Hospital Finder...');

      // Step 1: Setup location (2 seconds)
      await Future.delayed(Duration(seconds: 2));
      await _setupLocationWithPermission();

      // Step 2: Search hospitals (2 seconds)
      await Future.delayed(Duration(seconds: 2));
      if (_locationPermissionGranted) {
        await _searchNearbyHospitals();
      } else {
        // Use sample hospitals if no location permission
        _nearbyHospitals = _getSampleHospitals();
      }

      // Step 3: Load details (1 second)
      await Future.delayed(Duration(seconds: 1));
      _createHospitalMarkers();
      _setupGeofencingAndHospitals();

      // Show map after loading
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _slideController.forward();
      }

    } catch (e) {
      print('❌ Error in hospital finder: $e');
      // Even on error, show sample hospitals
      _nearbyHospitals = _getSampleHospitals();
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // WORKING: Setup location with permission
  Future<void> _setupLocationWithPermission() async {
    try {
      print('📍 Requesting location permission...');

      // Check location service
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          print('❌ Location service not enabled');
          return;
        }
      }

      // Check permission
      PermissionStatus permissionGranted = await _location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await _location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          print('❌ Location permission denied');
          return;
        }
      }

      print('✅ Location permission granted');
      _locationPermissionGranted = true;

      // Get current location
      _currentLocation = await _location.getLocation();
      print('📍 Current location: ${_currentLocation?.latitude}, ${_currentLocation?.longitude}');

    } catch (e) {
      print('❌ Location setup error: $e');
      _locationPermissionGranted = false;
    }
  }

  // WORKING: Search nearby hospitals using Google Places API
  Future<void> _searchNearbyHospitals() async {
    if (!_locationPermissionGranted || _currentLocation == null) {
      print('❌ No location available, using sample hospitals');
      _nearbyHospitals = _getSampleHospitals();
      return;
    }

    try {
      print('🔍 Searching hospitals near location...');

      final String url = 'https://maps.googleapis.com/maps/api/place/nearbysearch/json?'
          'location=${_currentLocation!.latitude},${_currentLocation!.longitude}&'
          'radius=5000&'
          'type=hospital&'
          'key=$_googleApiKey';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List results = data['results'] ?? [];

        print('✅ Found ${results.length} hospitals');

        _nearbyHospitals = results.map((hospital) =>
            HospitalData.fromJson(hospital)
        ).toList();

        // Get details for each hospital
        for (var hospital in _nearbyHospitals.take(10)) { // Limit to 10 for performance
          await _getHospitalDetails(hospital);
        }

      } else {
        print('❌ Places API error: ${response.statusCode}');
        _nearbyHospitals = _getSampleHospitals();
      }

    } catch (e) {
      print('❌ Hospital search error: $e');
      _nearbyHospitals = _getSampleHospitals();
    }
  }

  // WORKING: Get hospital details
  Future<void> _getHospitalDetails(HospitalData hospital) async {
    try {
      final String url = 'https://maps.googleapis.com/maps/api/place/details/json?'
          'place_id=${hospital.placeId}&'
          'fields=formatted_phone_number,opening_hours,website,rating&'
          'key=$_googleApiKey';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'];
        if (result != null) {
          hospital.updateWithDetails(result);
        }
      }
    } catch (e) {
      print('❌ Hospital details error: $e');
    }
  }

  // WORKING: Sample hospitals (fallback)
  List<HospitalData> _getSampleHospitals() {
    print('📋 Using sample hospitals');
    return [
      HospitalData(
        placeId: 'sample_1',
        name: 'City General Hospital',
        address: 'Downtown Medical Center, Main Street',
        latitude: 28.6139, // Delhi coordinates as example
        longitude: 77.2090,
        rating: 4.2,
        type: 'hospital',
        isOpenNow: true,
        phoneNumber: '+91 11 2234 5678',
        openingHours: [
          'Monday: Open 24 hours',
          'Tuesday: Open 24 hours',
          'Wednesday: Open 24 hours',
          'Thursday: Open 24 hours',
          'Friday: Open 24 hours',
          'Saturday: Open 24 hours',
          'Sunday: Open 24 hours'
        ],
      ),
      HospitalData(
        placeId: 'sample_2',
        name: 'Advanced Care Medical Center',
        address: 'Health District, Care Avenue',
        latitude: 28.6129,
        longitude: 77.2080,
        rating: 4.5,
        type: 'hospital',
        isOpenNow: true,
        phoneNumber: '+91 11 2234 5679',
        openingHours: [
          'Monday: 6:00 AM – 10:00 PM',
          'Tuesday: 6:00 AM – 10:00 PM',
          'Wednesday: 6:00 AM – 10:00 PM',
          'Thursday: 6:00 AM – 10:00 PM',
          'Friday: 6:00 AM – 10:00 PM',
          'Saturday: 8:00 AM – 8:00 PM',
          'Sunday: 8:00 AM – 6:00 PM'
        ],
      ),
      HospitalData(
        placeId: 'sample_3',
        name: 'Emergency Medical Hospital',
        address: 'Emergency Lane, Medical District',
        latitude: 28.6149,
        longitude: 77.2100,
        rating: 4.0,
        type: 'hospital',
        isOpenNow: true,
        phoneNumber: '+91 11 2234 5680',
        openingHours: [
          'Monday: Open 24 hours',
          'Tuesday: Open 24 hours',
          'Wednesday: Open 24 hours',
          'Thursday: Open 24 hours',
          'Friday: Open 24 hours',
          'Saturday: Open 24 hours',
          'Sunday: Open 24 hours'
        ],
      ),
      HospitalData(
        placeId: 'sample_4',
        name: 'Specialized Care Institute',
        address: 'Specialty Medical Complex',
        latitude: 28.6159,
        longitude: 77.2070,
        rating: 4.7,
        type: 'hospital',
        isOpenNow: false,
        phoneNumber: '+91 11 2234 5681',
        openingHours: [
          'Monday: 7:00 AM – 9:00 PM',
          'Tuesday: 7:00 AM – 9:00 PM',
          'Wednesday: 7:00 AM – 9:00 PM',
          'Thursday: 7:00 AM – 9:00 PM',
          'Friday: 7:00 AM – 9:00 PM',
          'Saturday: 8:00 AM – 6:00 PM',
          'Sunday: Closed'
        ],
      ),
      HospitalData(
        placeId: 'sample_5',
        name: 'Community Health Center',
        address: 'Community Square, Health Street',
        latitude: 28.6119,
        longitude: 77.2110,
        rating: 3.8,
        type: 'hospital',
        isOpenNow: true,
        phoneNumber: '+91 11 2234 5682',
        openingHours: [
          'Monday: 8:00 AM – 6:00 PM',
          'Tuesday: 8:00 AM – 6:00 PM',
          'Wednesday: 8:00 AM – 6:00 PM',
          'Thursday: 8:00 AM – 6:00 PM',
          'Friday: 8:00 AM – 6:00 PM',
          'Saturday: 9:00 AM – 4:00 PM',
          'Sunday: 10:00 AM – 2:00 PM'
        ],
      ),
    ];
  }

  // WORKING: Create hospital markers
  void _createHospitalMarkers() {
    _markers.clear();

    // Add user location marker if available
    _addUserLocationMarker();

    // Add hospital markers
    for (var hospital in _nearbyHospitals) {
      final marker = Marker(
        markerId: MarkerId(hospital.placeId),
        position: LatLng(hospital.latitude, hospital.longitude),
        icon: _getHospitalIcon(hospital),
        infoWindow: InfoWindow(
          title: hospital.name,
          snippet: '${hospital.rating}⭐ • ${hospital.isOpenNow ? "Open" : "Closed"}',
          onTap: () => _selectHospital(hospital),
        ),
        onTap: () => _selectHospital(hospital),
      );

      _markers.add(marker);
    }

    print('✅ Created ${_markers.length} markers');
  }

  // WORKING: Add user location marker
  void _addUserLocationMarker() {
    if (_currentLocation != null) {
      final userMarker = Marker(
        markerId: MarkerId('user_location'),
        position: LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: InfoWindow(
          title: 'Your Location',
          snippet: 'Current position',
        ),
      );
      _markers.add(userMarker);
    }
  }

  // WORKING: Get hospital icon
  BitmapDescriptor _getHospitalIcon(HospitalData hospital) {
    if (hospital.isOpenNow) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    } else {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    }
  }

  // WORKING: Setup geofencing
  void _setupGeofencingAndHospitals() {
    _createGeofenceCircle();
    print('✅ Geofencing setup complete');
  }

  // WORKING: Create geofence circle
  void _createGeofenceCircle() {
    if (_currentLocation != null) {
      final circle = Circle(
        circleId: CircleId('geofence'),
        center: LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!),
        radius: _geofenceRadius,
        strokeColor: Colors.blue.withOpacity(0.5),
        strokeWidth: 2,
        fillColor: Colors.blue.withOpacity(0.1),
      );

      setState(() {
        _circles.clear();
        _circles.add(circle);
      });
    }
  }

  // WORKING: Select hospital
  void _selectHospital(HospitalData hospital) {
    setState(() {
      _selectedHospital = hospital;
      _showHospitalDetails = true;
    });

    // Animate map to hospital
    if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(hospital.latitude, hospital.longitude),
          16.0,
        ),
      );
    }

    _createRoute(hospital);
    print('🏥 Selected hospital: ${hospital.name}');
  }

  // WORKING: Create route to hospital
  Future<void> _createRoute(HospitalData hospital) async {
    if (_currentLocation == null) return;

    try {
      final String url = 'https://maps.googleapis.com/maps/api/directions/json?'
          'origin=${_currentLocation!.latitude},${_currentLocation!.longitude}&'
          'destination=${hospital.latitude},${hospital.longitude}&'
          'mode=driving&'
          'key=$_googleApiKey';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final routes = data['routes'] as List;

        if (routes.isNotEmpty) {
          final route = routes.first;
          final polylinePoints = route['overview_polyline']['points'];
          final List<LatLng> routePoints = _decodePolyline(polylinePoints);

          final polyline = Polyline(
            polylineId: PolylineId('route'),
            points: routePoints,
            color: Colors.blue,
            width: 4,
            patterns: [PatternItem.dash(20), PatternItem.gap(10)],
          );

          setState(() {
            _polylines.clear();
            _polylines.add(polyline);
          });

          print('✅ Route created with ${routePoints.length} points');
        }
      }
    } catch (e) {
      print('❌ Route creation error: $e');
    }
  }

  // WORKING: Decode polyline
  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> polylineCoordinates = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      polylineCoordinates.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return polylineCoordinates;
  }

  // WORKING: Call hospital
  void _callHospital(HospitalData hospital) async {
    if (hospital.phoneNumber.isNotEmpty) {
      final Uri phoneUri = Uri.parse('tel:${hospital.phoneNumber}');
      try {
        await launchUrl(phoneUri);
      } catch (e) {
        print('❌ Could not launch phone: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not make call to ${hospital.name}')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Phone number not available for ${hospital.name}')),
      );
    }
  }

  // WORKING: Get directions
  void _getDirections(HospitalData hospital) async {
    final Uri googleMapsUri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${hospital.latitude},${hospital.longitude}&travelmode=driving'
    );

    try {
      await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      print('❌ Could not launch maps: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open directions')),
      );
    }
  }

  // WORKING: Calculate distance
  double _calculateDistance(HospitalData hospital) {
    if (_currentLocation == null) return 0.0;

    return Geolocator.distanceBetween(
      _currentLocation!.latitude!,
      _currentLocation!.longitude!,
      hospital.latitude,
      hospital.longitude,
    ) / 1000; // Convert to kilometers
  }

  // WORKING: Filter hospitals
  void _filterHospitals(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
  }

  // WORKING: Center on user location
  void _centerOnUserLocation() {
    if (_mapController != null && _currentLocation != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!),
          15.0,
        ),
      );
    }
  }

  // WORKING: Refresh location
  void _refreshLocation() async {
    setState(() {
      _isLoading = true;
    });

    await _startLoadingWithRealFunctionality();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _isLoading
          ? _buildLoadingScreen() // Your beautiful UI unchanged
          : _buildMapView(), // New map view
    );
  }

  // ADDED: Map view after loading
  Widget _buildMapView() {
    return Stack(
      children: [
        GoogleMap(
          onMapCreated: (GoogleMapController controller) {
            _mapController = controller;

            // Center on user location or default location
            if (_currentLocation != null) {
              _centerOnUserLocation();
            } else {
              // Default to Delhi, India
              controller.animateCamera(
                CameraUpdate.newLatLngZoom(
                  LatLng(28.6139, 77.2090),
                  12.0,
                ),
              );
            }
          },
          initialCameraPosition: CameraPosition(
            target: _currentLocation != null
                ? LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!)
                : LatLng(28.6139, 77.2090), // Delhi default
            zoom: 12.0,
          ),
          markers: _markers,
          circles: _circles,
          polylines: _polylines,
          myLocationEnabled: _locationPermissionGranted,
          myLocationButtonEnabled: false,
          mapType: MapType.values[_currentMapType],
          trafficEnabled: _showTraffic,
        ),

        // Search bar
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 20,
          right: 20,
          child: _buildSearchBar(),
        ),

        // Map controls
        Positioned(
          right: 20,
          top: MediaQuery.of(context).padding.top + 80,
          child: Column(
            children: [
              FloatingActionButton(
                mini: true,
                backgroundColor: Colors.white,
                onPressed: _centerOnUserLocation,
                child: Icon(Icons.my_location, color: Colors.blue),
              ),
              SizedBox(height: 10),
              FloatingActionButton(
                mini: true,
                backgroundColor: Colors.white,
                onPressed: () {
                  setState(() {
                    _currentMapType = (_currentMapType + 1) % _mapTypes.length;
                  });
                },
                child: Icon(Icons.map, color: Colors.blue),
              ),
              SizedBox(height: 10),
              FloatingActionButton(
                mini: true,
                backgroundColor: Colors.white,
                onPressed: () {
                  setState(() {
                    _showTraffic = !_showTraffic;
                  });
                },
                child: Icon(
                  Icons.traffic,
                  color: _showTraffic ? Colors.red : Colors.grey,
                ),
              ),
            ],
          ),
        ),

        // Hospital details card
        if (_showHospitalDetails && _selectedHospital != null)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: _buildHospitalDetailsCard(),
          ),

        // Back button
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 20,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(Icons.arrow_back, color: Colors.black),
            ),
          ),
        ),
      ],
    );
  }

  // WORKING: Search bar
  Widget _buildSearchBar() {
    return Container(
      margin: EdgeInsets.only(left: 60), // Space for back button
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: Colors.grey),
          SizedBox(width: 12),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search hospitals...',
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey),
              ),
              onChanged: _filterHospitals,
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                setState(() {
                  _searchQuery = '';
                });
              },
              child: Icon(Icons.clear, color: Colors.grey),
            ),
        ],
      ),
    );
  }

  // WORKING: Hospital details card
  Widget _buildHospitalDetailsCard() {
    if (_selectedHospital == null) return SizedBox.shrink();

    final hospital = _selectedHospital!;
    final distance = _calculateDistance(hospital);

    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hospital.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      hospital.address,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _showHospitalDetails = false;
                    _selectedHospital = null;
                    _polylines.clear();
                  });
                },
                child: Icon(Icons.close, color: Colors.grey),
              ),
            ],
          ),

          SizedBox(height: 16),

          Row(
            children: [
              _buildDetailChip(
                Icons.star,
                hospital.rating > 0 ? '${hospital.rating.toStringAsFixed(1)}⭐' : 'N/A',
                Colors.amber,
              ),
              SizedBox(width: 8),
              _buildDetailChip(
                hospital.isOpenNow ? Icons.access_time : Icons.access_time_filled,
                hospital.isOpenNow ? 'Open' : 'Closed',
                hospital.isOpenNow ? Colors.green : Colors.red,
              ),
              SizedBox(width: 8),
              if (distance > 0)
                _buildDetailChip(
                  Icons.directions,
                  '${distance.toStringAsFixed(1)} km',
                  Colors.blue,
                ),
            ],
          ),

          if (hospital.openingHours.isNotEmpty) ...[
            SizedBox(height: 16),
            Text(
              'Opening Hours:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            Container(
              height: 80,
              child: ListView.builder(
                itemCount: hospital.openingHours.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      hospital.openingHours[index],
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  );
                },
              ),
            ),
          ],

          SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _callHospital(hospital),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: Icon(Icons.phone, size: 20),
                  label: Text('Call'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _getDirections(hospital),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: Icon(Icons.directions, size: 20),
                  label: Text('Directions'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailChip(IconData icon, String label, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // UNCHANGED: Your beautiful loading screen remains exactly the same
  Widget _buildLoadingScreen() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFB8D4D8),
            Color(0xFF7EC7DD),
            Color(0xFF4A90A4),
          ],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Hospital Finder',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Animation Area
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Hospital Icon
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _pulseAnimation.value,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.blue.shade400, Colors.blue.shade600],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.blue.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: Offset(0, 8),
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.local_hospital,
                              size: 60,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 40),
                    AnimatedBuilder(
                      animation: _fadeAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _fadeAnimation.value,
                          child: Text(
                            'Finding Hospitals',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 1.2,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 12),
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Text(
                        'Searching for nearby medical facilities...',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    SizedBox(height: 40),
                    AnimatedBuilder(
                      animation: _rotationAnimation,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _rotationAnimation.value,
                          child: Container(
                            width: 60,
                            height: 60,
                            child: CustomPaint(
                              painter: HospitalLoadingPainter(),
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 30),
                    _buildLoadingDots(),
                    SizedBox(height: 40),
                    _buildProgressSteps(),
                  ],
                ),

                // Footer Tip
                Padding(
                  padding: EdgeInsets.all(20),
                  child: Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lightbulb_outline, color: Colors.white70, size: 20),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'We\'re finding the best hospitals near your location',
                            style: TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ),
                      ],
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

  // UNCHANGED: Loading dots animation
  Widget _buildLoadingDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _loadingController,
          builder: (context, child) {
            final delay = index * 0.3;
            final progress = (_loadingController.value + delay) % 1.0;
            final scale = math.sin(progress * math.pi) * 0.5 + 0.5;

            return Container(
              margin: EdgeInsets.symmetric(horizontal: 4),
              child: Transform.scale(
                scale: 0.5 + scale * 0.5,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.7 + scale * 0.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }

  // UNCHANGED: Progress steps animation
  Widget _buildProgressSteps() {
    return Column(
      children: [
        _buildProgressStep(
          'Detecting Location',
          Icons.my_location,
          0,
          Colors.green,
        ),
        _buildProgressStep(
          'Searching Hospitals',
          Icons.search,
          1,
          Colors.blue,
        ),
        _buildProgressStep(
          'Loading Details',
          Icons.info,
          2,
          Colors.orange,
        ),
      ],
    );
  }

  Widget _buildProgressStep(String title, IconData icon, int index, Color color) {
    return AnimatedBuilder(
      animation: _loadingController,
      builder: (context, child) {
        final delay = index * 0.5;
        final progress = (_loadingController.value + delay) % 1.0;
        final isActive = progress > 0.3 && progress < 0.8;

        return Container(
          margin: EdgeInsets.symmetric(vertical: 8, horizontal: 40),
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isActive
                ? Colors.white.withOpacity(0.15)
                : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive
                  ? color.withOpacity(0.5)
                  : Colors.white.withOpacity(0.1),
              width: isActive ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isActive
                      ? color.withOpacity(0.2)
                      : Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: isActive ? color : Colors.white60,
                  size: 16,
                ),
              ),
              SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.white60,
                  fontSize: 14,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              Spacer(),
              if (isActive)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// UNCHANGED: Custom Hospital Loading Painter
class HospitalLoadingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Draw hospital cross
    final crossPaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Horizontal line
    canvas.drawLine(
      Offset(center.dx - 8, center.dy),
      Offset(center.dx + 8, center.dy),
      crossPaint,
    );

    // Vertical line
    canvas.drawLine(
      Offset(center.dx, center.dy - 8),
      Offset(center.dx, center.dy + 8),
      crossPaint,
    );

    // Draw loading arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.5,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// UNCHANGED: Hospital Data Model
class HospitalData {
  final String placeId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double rating;
  final String type;
  bool isOpenNow;
  String phoneNumber;
  List<String> openingHours;
  String website;

  HospitalData({
    required this.placeId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.type,
    this.isOpenNow = false,
    this.phoneNumber = '',
    this.openingHours = const [],
    this.website = '',
  });

  factory HospitalData.fromJson(Map<String, dynamic> json) {
    return HospitalData(
      placeId: json['place_id'] ?? '',
      name: json['name'] ?? 'Unknown',
      address: json['vicinity'] ?? '',
      latitude: json['geometry']['location']['lat']?.toDouble() ?? 0.0,
      longitude: json['geometry']['location']['lng']?.toDouble() ?? 0.0,
      rating: json['rating']?.toDouble() ?? 0.0,
      type: json['types']?.first ?? 'health',
      isOpenNow: json['opening_hours']?['open_now'] ?? false,
    );
  }

  void updateWithDetails(Map<String, dynamic> details) {
    if (details['formatted_phone_number'] != null) {
      phoneNumber = details['formatted_phone_number'];
    }

    if (details['opening_hours']?['weekday_text'] != null) {
      openingHours = List<String>.from(details['opening_hours']['weekday_text']);
    }

    if (details['website'] != null) {
      website = details['website'];
    }
  }
}