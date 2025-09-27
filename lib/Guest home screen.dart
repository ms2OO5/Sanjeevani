
// ---------------------- GUEST HOME SCREEN ----------------------


import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'Registration Screen.dart';
class GuestHomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFE4F8F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: ListView(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("You are login as a Guest", style: TextStyle(fontSize: 14)),
                RichText(
                  text: TextSpan(
                    text: 'Click to → ',
                    style: TextStyle(color: Colors.black),
                    children: [
                      TextSpan(
                        text: 'Sign up',
                        style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterScreen()));
                          },
                      )
                    ],
                  ),
                )
              ],
            ),
            SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: Icon(Icons.edit),
                  label: Text("Edit Profile"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                ),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: Icon(Icons.language),
                  label: Text("Language"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                )
              ],
            ),
            SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children:[
                _circleImage('assets/images/shield 1.png', "MShield"),
                _circleImage('assets/images/safe with security shield.png', "Mitra Vault"),
                _circleImage('assets/images/Help.png', "Help"),
                _circleImage('assets/images/Vector.png', "More"),
              ],
            ),
            SizedBox(height: 30),
            _sectionTitle("Fun Zone"),
            _infoCard('assets/images/questions mark in speech bubble.png', "Quiz Section", "lvl . 22"),
            _infoCard('assets/images/Clipboard and watch for daily routine (1).png', "Daily Challenges", "Day 30"),
            _sectionTitle("Rewards Sections"),
            _rewardsCard("Cash Backs", 'assets/images/expensive price (1).png'),
            _rewardsCard("Gift Cards", 'assets/images/quiz cards.png'),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.shield), label: 'Mitra AI'),
          BottomNavigationBarItem(icon: Icon(Icons.grid_view), label: 'F. Tools'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _circleImage(String assetPath, String label ) {
    return Column(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: Colors.white,
          child: Image.asset(assetPath, height: 30),
        ),
        SizedBox(height: 6),
        Text(label)
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text("View All", style: TextStyle(color: Colors.blue))
      ],
    );
  }

  Widget _infoCard(String iconPath, String title, String status) {
    return Card(
      color: Colors.teal[100],
      child: ListTile(
        leading: Image.asset(iconPath, width: 30),
        title: Text(title),
        subtitle: Text("user id"),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(status, style: TextStyle(fontWeight: FontWeight.bold)),
            Text("02/25", style: TextStyle(fontSize: 12))
          ],
        ),
      ),
    );
  }

  Widget _rewardsCard(String title, String iconPath) {
    return Card(
      color: Colors.green[300],
      child: ListTile(
        leading: Image.asset(iconPath, width: 30),
        title: Text(title),

      ),
    );
  }
}
