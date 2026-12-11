# Packet Routing XR

**Team members:** Shane, Darius, Seanan

## Our idea

We made an educational XR game based on packet routing from Data Communications. You start at a router with a packet and a routing table. You use a wand to send the packet to the next router and keep going until it reaches the destination PC.

## How it teaches

The aim is to understand the difference between the destination and the next hop. You work out which address range the packet belongs to and send it to the router on that row. At the last hop you pick the PC with the exact destination IP.

The first packet has hints. Then you try a different destination on your own. If you get it wrong, the game explains which entry to follow and lets you try again.

## Scope

We kept a small network for the tutorial. After that you get random rounds with longer routes and bigger tables. You have 12 seconds per hop and 3 lives per round. Each correct hop earns a point. A wrong hop or a timeout costs a life.

## How to play

- On Quest, grab the wand with the grip button or make a fist near it with either hand. Aim until the laser turns green, then flick your wrist down to select a button or send a packet. You can also use the trigger or pinch with your free hand. To put the wand down with bare hands, point it at the floor and hold your palm open.
- On a laptop, open [ca/project.godot](ca/project.godot) in Godot 4.7, press F5 and click the routers.

## Screenshots

These are from the laptop version.

The first packet is going to `10.0.0.20`. The last number, 20, is between 16 and 23, so Router B is the next hop.

![Guided packet at Router A](screenshots/tutorial.png)

A wrong hop costs a life in a timed round. The board shows which range the destination falls in.

![Routing table and feedback after a wrong hop](screenshots/wrong-hop.png)

At the last router, pick the PC that matches the packet's destination.

![The two PCs at the last hop](screenshots/pc-hop.png)

## How it works

Each router uses a dictionary to look up the next hop. We build each random route backwards from the PC so there's always a way to get there.

Keeping the [routing code](ca/routing) separate from the controls helped a lot. We could test whole rounds on a laptop when we didn't have the Quest.

## Gameplay Demo
YouTube: https://youtu.be/lYMHpnFTsm8

## Technologies and credits

- Godot, GDScript and OpenXR.
- Our additions include the routing game, the router and wand models, the soundtrack and the two answer sounds.
- We started with [Godó Hands](https://github.com/skooter500/hands). We use [Godot XR Tools](https://github.com/GodotVR/godot-xr-tools) for pointing and grabbing, [Hand Pose Detector](https://github.com/Malcolmnixon/GodotXRHandPoseDetector) for gestures and [OpenXR Vendors](https://github.com/GodotVR/godot_openxr_vendors) for Quest support.
- FL Studio for background music.
