# THE LEGENDS ROLE PLAY

A 3D multiplayer roleplay prototype for Android, built with Godot 4. The city
includes Police, FBI, and BRI facilities; Mafia and Gang headquarters; and a
hidden villa with an underground black-market room. It also has character
names, shared roleplay chat, touch movement, host/join controls, police roles,
and dispatch reports. Multiplayer uses an authoritative ENet server.

## Run the game

Open `project.godot` in Godot 4.4.1, then press **F6/F5** or export the Android
APK with the Android export templates installed. In the game, enter a character
name and press **Host**, or enter the host's address and press **Join**. Use
WASD or the on-screen controls to move; approach a named location and press
**E/ACT**. The villa entrance leads to its underground room.

Type `/job police` to become a police officer or `/job citizen` to return to the
Resident role. Type `/crime <description>` to create a dispatch report. Police
officers can accept a report with `/accept <call number>`.

The host and clients communicate over UDP port `2456`. To invite players over
the internet, the server host must allow/forward UDP port 2456 through its
firewall and router. The prototype does not include accounts, persistence, or
production anti-cheat.

## Dedicated server

Install Godot 4.4.1 on a server machine, open this project once to import its
resources, then run:

```sh
godot --headless --path . -- --server
```

The dedicated server listens on UDP port `2456` and accepts up to 32 players.
The same game project can be hosted from the in-game **Host** button for local
testing.

## Android build

The GitHub Actions workflow builds the Android debug APK on pushes and manual
workflow dispatches. Download `the-legends-role-play-android` from the workflow
run's artifacts. For local builds, install the Godot Android export templates,
Android SDK, and Java 17, then run:

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . --export-debug Android build/the-legends-role-play.apk
```

This is an early prototype inspired by roleplay servers; it is not FiveM/GTA V
and does not include GTA assets or connect to FiveM servers.
