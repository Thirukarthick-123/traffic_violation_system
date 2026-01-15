import 'package:flutter/material.dart';
import 'package:traffic_violation_system/ui/camera_view.dart';
import 'package:traffic_violation_system/ui/history_screen.dart';
import 'package:traffic_violation_system/services/sync_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    bool connected = await SyncService.checkConnection();
    if (mounted) {
      setState(() {
        _isConnected = connected;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Traffic Patrol AI'),
        actions: [
          // CONNECTION INDICATOR
          Container(
            margin: const EdgeInsets.only(right: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _isConnected ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _isConnected ? Colors.green : Colors.red),
            ),
            child: Row(
              children: [
                Icon(Icons.circle, color: _isConnected ? Colors.green : Colors.red, size: 12),
                const SizedBox(width: 8),
                Text(
                  _isConnected ? "ONLINE" : "OFFLINE",
                  style: TextStyle(
                    color: _isConnected ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 12
                  ),
                ),
              ],
            ),
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.security, size: 100, color: Colors.deepPurple),
            const SizedBox(height: 20),
            const Text(
              "Traffic Violation System",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            
            // PATROL BUTTON
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const CameraView()),
                );
              },
              icon: const Icon(Icons.camera_alt),
              label: const Text("START PATROL", style: TextStyle(fontSize: 18)),
            ),
            
            const SizedBox(height: 20),

            // HISTORY BUTTON
            OutlinedButton.icon(
              onPressed: () {
                 Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const HistoryScreen()),
                );
              },
              icon: const Icon(Icons.history),
              label: const Text("View Evidence Log"),
            ),

            const SizedBox(height: 20),

            // SYNC BUTTON
            TextButton.icon(
              onPressed: () async {
                // Show Loading Dialog
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (ctx) => const Center(child: CircularProgressIndicator()),
                );

                try {
                   int count = await SyncService.syncData();
                   // Re-check connection after sync attempt
                   _checkServer();
                   
                   // Close Loading
                   Navigator.of(context).pop();

                   // Show Result
                   showDialog(context: context, builder: (ctx) => AlertDialog(
                      title: const Text("Sync Complete"),
                      content: Text("Successfully uploaded $count violations."),
                      actions: [TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text("OK"))],
                   ));
                } catch (e) {
                   // Close Loading
                   Navigator.of(context).pop();
                   _checkServer(); // Update status to red likely
                   
                   // Show Error
                   showDialog(context: context, builder: (ctx) => AlertDialog(
                      title: const Text("Sync Failed"),
                      content: Text("Error: $e\n\nCheck IP in .env and ensure Laptop Server is running."),
                      actions: [TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text("OK"))],
                   ));
                }
              },
              icon: const Icon(Icons.cloud_upload),
              label: const Text("Manual Cloud Sync"),
            ),
            
            // Re-check button (optional convenience)
            IconButton(
              icon: const Icon(Icons.refresh), 
              onPressed: () {
                _checkServer();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Checking connection...")));
              },
              tooltip: "Refresh Connection Status",
            )
          ],
        ),
      ),
    );
  }
}

