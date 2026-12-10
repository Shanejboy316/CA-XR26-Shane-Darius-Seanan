# Packet Routing XR

**Team members:** Shane, Darius, Seanan

## Our idea

We made an educational XR game based on packet routing from Data Communications. You start at a router with a packet and a routing table. You use a wand to send the packet to the next router and keep going until it reaches the destination PC.

## How it teaches

The aim is to understand the difference between the destination and the next hop. For example, the first packet is going to 10.0.0.20, but at Router A you need to pick Router B to get there.

The first packet has hints. Then you try a different destination on your own. If you get it wrong, the game explains which entry to follow and lets you try again.

## Scope

We kept the small network from our [proposal](https://github.com/Shanejboy316/CA-XR26-Shane-Darius-Seanan/blob/06beea7dedfe79a3a634f5a9886f01374d3ab382/README.md) for the tutorial. After that you get random rounds with longer routes and bigger tables. You have 12 seconds per hop, 3 lives per round and get a point for each correct hop.

## How to play

- On Quest, press grip to pick up the wand and use the trigger to send the packet. With hand tracking, make a fist to grab it and pinch with your free hand.
- On a laptop, open [ca/project.godot](ca/project.godot) in Godot 4.7, press F5 and click the routers.

## How it works

Each router uses a dictionary to look up the next hop. We build each random route backwards from the PC so there's always a way to get there.

Keeping the [routing code](ca/routing) separate from the controls helped a lot. We could test whole rounds on a laptop when we didn't have the Quest.

## Technologies and credits

- Godot, GDScript and OpenXR.
- Our additions include the routing game, the router and wand models, the soundtrack and the two answer sounds.
- We started with Bryan Duggan's [Godó Hands](https://github.com/skooter500/hands). We use [Godot XR Tools](https://github.com/GodotVR/godot-xr-tools) for pointing and grabbing, [Hand Pose Detector](https://github.com/Malcolmnixon/GodotXRHandPoseDetector) for gestures and [OpenXR Vendors](https://github.com/GodotVR/godot_openxr_vendors) for Quest support.
