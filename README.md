# Autonomous Firetruck: IoT Control Web App
 
Web app for monitoring and controlling an autonomous fire-fighting robot. The robot detects fire and smoke, drives toward it and puts it out with a water pump. The app lets an admin drive the robot by hand or switch it to automatic mode, and lets every user watch the robot status in real time.
 
Live app: https://carmen-6a07c.web.app
 
![App screenshot](screenshot.png)
 
## Features
 
- Login with username or email and password
- Registration with email, username and password
- Two roles: admin can control the robot, viewer can only watch
- Manual control: forward, backward, left, right, stop
- Water pump on and off
- Automatic mode switch (the robot drives and acts on its own, the control buttons are disabled)
- Live message box that shows the same messages as the display on the robot
- Live sensor cards for flame, smoke and distance, with a red alert when fire or smoke is detected
- Command history with time

## Technologies
 
- Flutter (Dart), built for web
- Firebase Authentication
- Cloud Firestore for real-time data
- Firebase Hosting
- Robot firmware: C++ on Raspberry Pi Pico 2 W

## How it works
 
The app and the robot never talk to each other directly. They share one database, Cloud Firestore, and every change shows up on the other side in real time.
 
When the admin presses a button, the app writes the command in the database and the robot reads it and moves. The robot also writes what its sensors see, and the app shows it on the page right away.
 
The robot signs in with its own Firebase account, which has the robot role.
 
Data in Firestore:
 
- commands/robot: direction, pump, mode (written by the app)
- status/robot: message, flame, smoke, distance (written by the robot)
- history: a message and a time for every command
- users and usernames: the accounts and their roles

Login with a username works like this: Firebase only knows emails, so the app first looks up the email that belongs to the username, then signs in with it.
 
## Hardware
 
- Raspberry Pi Pico 2 W (Wi-Fi, runs the robot firmware and talks to Firestore)
- Flame sensors
- MQ-2 smoke sensor
- HC-SR04 distance sensor
- L298N motor driver with four BO motors
- Relay module and water pump
- OLED display

## Run locally
 
1. Install Flutter and Google Chrome.
2. Clone the repository and open the folder.
3. Run flutter pub get.
4. Run flutter run -d chrome.

To make an admin account: register in the app, then in the Firebase console open the users collection, find your document and change role from viewer to admin.
 
## Deploy
 
flutter build web
 
firebase deploy --only hosting
 
## Security
 
Firestore rules allow reading only for signed-in users, except for looking up a username at login. Writing commands is allowed only for admin and for the robot account. A new user can only create their own profile, and only with the viewer role.

## Author

Carmen-Ana-Maria Ioniță, Computer Science and Information Technology, Internet of Things Engineering, FILS, Universitatea Politehnica București