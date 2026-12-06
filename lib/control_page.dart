import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'main.dart';

class ControlPage extends StatelessWidget {
  const ControlPage({super.key});

  void showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Command rejected: $error')),
    );
  }

  Future<void> logHistory(String message) async {
    await FirebaseFirestore.instance.collection('history').add({
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> sendDirection(BuildContext context, String direction) async {
    try {
      await FirebaseFirestore.instance.collection('commands').doc('robot').set({
        'direction': direction,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await logHistory('Command: $direction');
    } catch (e) {
      if (!context.mounted) return;
      showError(context, e);
    }
  }

  Future<void> sendPump(BuildContext context, bool pumpOn) async {
    try {
      await FirebaseFirestore.instance.collection('commands').doc('robot').set({
        'pump': pumpOn,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await logHistory(pumpOn ? 'Pump on' : 'Pump off');
    } catch (e) {
      if (!context.mounted) return;
      showError(context, e);
    }
  }

  Future<void> sendMode(BuildContext context, bool auto) async {
    try {
      await FirebaseFirestore.instance.collection('commands').doc('robot').set({
        'mode': auto ? 'auto' : 'manual',
        'direction': 'stop',
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await logHistory(auto ? 'Automatic mode on' : 'Manual mode on');
    } catch (e) {
      if (!context.mounted) return;
      showError(context, e);
    }
  }

  Widget directionButton(
    BuildContext context,
    String label,
    String direction,
    bool enabled,
  ) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: 150,
        height: 80,
        child: ElevatedButton(
          onPressed: enabled ? () => sendDirection(context, direction) : null,
          child: Text(label, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }

  Widget sensorCard(String label, String value, bool alert) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: alert ? Colors.red.shade100 : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: alert ? Colors.red : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: alert ? Colors.red.shade900 : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  String formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '--:--:--';
    final DateTime time = timestamp.toDate();
    final String hour = time.hour.toString().padLeft(2, '0');
    final String minute = time.minute.toString().padLeft(2, '0');
    final String second = time.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Robot control'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid ?? 'none')
            .snapshots(),
        builder: (context, userSnapshot) {
          final Map<String, dynamic>? userData =
              userSnapshot.data?.data() as Map<String, dynamic>?;
          final String role = userData?['role']?.toString() ?? 'viewer';
          final bool canControl = role == 'admin';

          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('commands')
                .doc('robot')
                .snapshots(),
            builder: (context, snapshot) {
              final Map<String, dynamic>? data =
                  snapshot.data?.data() as Map<String, dynamic>?;
              final bool autoMode = data?['mode'] == 'auto';
              final bool manual = !autoMode && canControl;

              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        canControl ? 'Role: $role' : 'Role: $role (View only)',
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('status')
                            .doc('robot')
                            .snapshots(),
                        builder: (context, statusSnapshot) {
                          final Map<String, dynamic>? statusData =
                              statusSnapshot.data?.data()
                                  as Map<String, dynamic>?;
                          final String message = statusData?['message']?.toString() ?? 'No message yet';
                          final bool flame = statusData?['flame'] == true;
                          final bool smoke = statusData?['smoke'] == true;
                          final String distance = statusData?['distance']?.toString() ?? '-';
                          final int? distanceValue = int.tryParse(distance);
                          final bool tooClose = distanceValue != null && distanceValue < 20;
                          final bool alert = flame || smoke || tooClose;
                          String displayMessage = message;
                          if (flame && smoke) {
                            displayMessage = 'Fire and smoke detected';
                          } else if (flame) {
                            displayMessage = 'Fire detected';
                          } else if (smoke) {
                            displayMessage = 'Smoke detected';
                          } else if (tooClose) {
                            displayMessage = 'Obstacle too close';
                          }

                          return Column(
                            children: [
                              Container(
                                width: 420,
                                padding: const EdgeInsets.all(16),
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: alert ? Colors.red : Colors.grey,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  displayMessage,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: alert ? Colors.redAccent : Colors.greenAccent,
                                    fontSize: 22,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  sensorCard('Flame', flame ? 'Detected' : 'None', flame,),
                                  sensorCard('Smoke', smoke ? 'Detected' : 'None', smoke),
                                  sensorCard('Distance', distance == '-' ? '-' : '$distance cm', tooClose,),
                                ],
                              ),
                              const SizedBox(height: 24),
                            ],
                          );
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Automatic mode',
                            style: TextStyle(fontSize: 20),
                          ),
                          const SizedBox(width: 12),
                          Switch(
                            value: autoMode,
                            onChanged: canControl
                                ? (value) => sendMode(context, value)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      directionButton(context, 'Forward', 'forward', manual),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          directionButton(context, 'Left', 'left', manual),
                          directionButton(context, 'Stop', 'stop', manual),
                          directionButton(context, 'Right', 'right', manual),
                        ],
                      ),
                      directionButton(context, 'Backward', 'backward', manual),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 150,
                            height: 80,
                            child: ElevatedButton(
                              onPressed:
                                  manual ? () => sendPump(context, true) : null,
                              child: const Text(
                                'Pump on',
                                style: TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 150,
                            height: 80,
                            child: ElevatedButton(
                              onPressed: manual
                                  ? () => sendPump(context, false)
                                  : null,
                              child: const Text(
                                'Pump off',
                                style: TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: 420,
                        height: 220,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('history')
                              .orderBy('timestamp', descending: true)
                              .limit(10)
                              .snapshots(),
                          builder: (context, historySnapshot) {
                            if (!historySnapshot.hasData ||
                                historySnapshot.data!.docs.isEmpty) {
                              return const Center(child: Text('No history yet'));
                            }
                            return ListView(
                              children: historySnapshot.data!.docs.map((document) {
                                final Map<String, dynamic> entry =
                                    document.data() as Map<String, dynamic>;
                                return ListTile(
                                  dense: true,
                                  title: Text(entry['message']?.toString() ?? ''),
                                  trailing: Text(
                                    formatTime(entry['timestamp'] as Timestamp?),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}